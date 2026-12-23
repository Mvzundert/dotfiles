function __acme_dns_check_nameservers
    set -l query_name $argv[1]
    set -l labels (string split '.' -- "$query_name")

    for start in (seq (count $labels))
        set -l zone (string join '.' -- $labels[$start..-1])
        set -l answer (dig +time=3 +tries=1 +noall +answer NS "$zone" 2>&1)
        set -l nameservers (printf '%s\n' $answer | awk '$4 == "NS" { print $5 }' | sort -u)

        if test (count $nameservers) -gt 0
            for nameserver in $nameservers
                if string match -rq '^[A-Za-z0-9.-]+\.?$' -- "$nameserver"
                    echo "$nameserver"
                end
            end
            return 0
        end
    end

    return 1
end

function acme-dns-check --description "Check common DNS records, ACME DNS-01 CNAMEs, and DNSSEC status"
    set -l input
    set -l expected
    set -l expected_www
    set -l resolver 1.1.1.1
    set -l check_www false
    set -l args $argv
    set -l i 1

    while test $i -le (count $args)
        switch $args[$i]
            case -h --help
                printf '%s\n' \
                    'Usage: acme-dns-check [--www] [--expected TARGET] [--expected-www TARGET] [--resolver IP] DOMAIN_OR_URL' \
                    '' \
                    'Checks common DNS records (A, AAAA, CNAME, MX, NS, TXT, CAA, SOA) and' \
                    '_acme-challenge CNAMEs against authoritative nameservers and Cloudflare DNS' \
                    '(1.1.1.1 by default). --www also checks www.<hostname>. --expected and' \
                    '--expected-www accept the CNAME targets supplied by Forge.'
                return 0
            case --www
                set check_www true
            case --expected
                set i (math $i + 1)
                if test $i -gt (count $args)
                    echo "acme-dns-check: --expected requires a CNAME target" >&2
                    return 2
                end
                set expected $args[$i]
            case --expected-www
                set i (math $i + 1)
                if test $i -gt (count $args)
                    echo "acme-dns-check: --expected-www requires a CNAME target" >&2
                    return 2
                end
                set expected_www $args[$i]
                set check_www true
            case --resolver
                set i (math $i + 1)
                if test $i -gt (count $args)
                    echo "acme-dns-check: --resolver requires a resolver address" >&2
                    return 2
                end
                set resolver $args[$i]
            case '-*'
                echo "acme-dns-check: unknown option: $args[$i]" >&2
                return 2
            case '*'
                if test -n "$input"
                    echo "acme-dns-check: provide only one domain or URL" >&2
                    return 2
                end
                set input $args[$i]
        end
        set i (math $i + 1)
    end

    if test -z "$input"
        echo "Usage: acme-dns-check [--www] [--expected TARGET] [--expected-www TARGET] [--resolver IP] DOMAIN_OR_URL" >&2
        return 2
    end
    if not type -q dig
        echo "acme-dns-check: dig is required but was not found in PATH" >&2
        return 127
    end

    set -l domain_host "$input"
    if string match -rq '^[A-Za-z][A-Za-z0-9+.-]*://' -- "$domain_host"
        if not string match -rq '^https?://' -- "$domain_host"
            echo "acme-dns-check: only http:// and https:// URLs are supported" >&2
            return 2
        end
        set domain_host (string replace -r '^https?://' '' -- "$domain_host")
    end
    set domain_host (string replace -r '[/\?#].*$' '' -- "$domain_host")
    set domain_host (string replace -r ':[0-9]+$' '' -- "$domain_host")
    set domain_host (string replace -r '\.$' '' -- "$domain_host")

    if test -z "$domain_host"
        echo "acme-dns-check: could not extract a hostname from: $input" >&2
        return 2
    end
    if not string match -rq '^[A-Za-z0-9-]+(\.[A-Za-z0-9-]+)*$' -- "$domain_host"
        echo "acme-dns-check: invalid hostname: $domain_host" >&2
        return 2
    end
    for label in (string split '.' -- "$domain_host")
        if not string match -rq '^[A-Za-z0-9]([A-Za-z0-9-]*[A-Za-z0-9])?$' -- "$label"
            echo "acme-dns-check: invalid hostname label: $label" >&2
            return 2
        end
    end

    for target in $expected $expected_www
        if test -n "$target"
            set -l normalized_target (string replace -r '\.$' '' -- "$target")
            if not string match -rq '^[A-Za-z0-9-]+(\.[A-Za-z0-9-]+)*$' -- "$normalized_target"
                echo "acme-dns-check: invalid expected CNAME target: $target" >&2
                return 2
            end
            for label in (string split '.' -- "$normalized_target")
                if not string match -rq '^[A-Za-z0-9]([A-Za-z0-9-]*[A-Za-z0-9])?$' -- "$label"
                    echo "acme-dns-check: invalid expected CNAME target: $target" >&2
                    return 2
                end
            end
        end
    end

    set -l failed false
    set -l hosts "$domain_host"
    if test "$check_www" = true
        set -a hosts "www.$domain_host"
    end

    for host in $hosts
        echo
        echo "DNS records: $host"
        set -l nameservers (__acme_dns_check_nameservers "$host")
        if test (count $nameservers) -eq 0
            echo "  ERROR: could not discover authoritative nameservers for $host"
            set failed true
        end

        for rrtype in A AAAA CNAME MX NS TXT CAA SOA
            echo "  $rrtype:"
            for nameserver in $nameservers
                set -l response (dig +time=3 +tries=1 +norecurse +dnssec +comments +answer "@$nameserver" "$host" "$rrtype" 2>&1)
                set -l response_text (string join \n -- $response)
                set -l status_line (string match -r 'status: [A-Z]+' -- "$response_text")
                set -l dns_status (string replace -r '^.*status: ' '' -- "$status_line")
                set -l answers (printf '%s\n' $response | awk -v type="$rrtype" '$4 == type { print }')

                printf '    Authoritative %s: ' "$nameserver"
                if test -z "$dns_status"
                    echo "LOOKUP ERROR"
                    if test (count $response) -gt 0
                        printf '      %s\n' $response
                    else
                        echo "      no DNS response"
                    end
                    set failed true
                else if test "$dns_status" != NOERROR -a "$dns_status" != NXDOMAIN
                    printf 'DNS ERROR (%s)\n' "$dns_status"
                    set failed true
                else if test (count $answers) -gt 0
                    echo
                    printf '      %s\n' $answers
                else
                    printf 'no records (%s)\n' "$dns_status"
                end
            end

            set -l public_response (dig +time=3 +tries=1 +dnssec +adflag +comments +answer "@$resolver" "$host" "$rrtype" 2>&1)
            set -l public_text (string join \n -- $public_response)
            set -l public_status_line (string match -r 'status: [A-Z]+' -- "$public_text")
            set -l public_status (string replace -r '^.*status: ' '' -- "$public_status_line")
            set -l public_answers (printf '%s\n' $public_response | awk -v type="$rrtype" '$4 == type { print }')

            printf '    Resolver %s: ' "$resolver"
            if test -z "$public_status"
                echo "LOOKUP ERROR"
                if test (count $public_response) -gt 0
                    printf '      %s\n' $public_response
                else
                    echo "      no DNS response"
                end
                set failed true
            else if test "$public_status" != NOERROR -a "$public_status" != NXDOMAIN
                printf 'DNS ERROR (%s)\n' "$public_status"
                set failed true
            else if test (count $public_answers) -gt 0
                echo
                printf '      %s\n' $public_answers
            else
                printf 'no records (%s)\n' "$public_status"
            end

            if test -n "$public_status"
                if string match -rq '(^|[[:space:]])ad([[:space:]]|;)' -- "$public_text"
                    echo "      DNSSEC: SECURE (resolver AD flag set)"
                else if test "$public_status" = SERVFAIL
                    echo "      DNSSEC: validation/lookup failure possible (SERVFAIL; AD flag absent)"
                    set failed true
                else
                    echo "      DNSSEC: not authenticated by resolver (unsigned/insecure or unavailable)"
                end
            end
        end
    end

    set -l records "_acme-challenge.$domain_host"
    set -l expectations "$expected"
    if test "$check_www" = true
        set -a records "_acme-challenge.www.$domain_host"
        set -a expectations "$expected_www"
    end

    for index in (seq (count $records))
        set -l record $records[$index]
        set -l expected_target $expectations[$index]
        echo
        echo "Record: $record"

        set -l nameservers (__acme_dns_check_nameservers "$record")
        if test (count $nameservers) -eq 0
            echo "  ERROR: could not discover authoritative nameservers for $record"
            set failed true
        else
            for nameserver in $nameservers
                set -l response (dig +time=3 +tries=1 +norecurse +dnssec +comments +answer "@$nameserver" "$record" CNAME 2>&1)
                set -l response_text (string join \n -- $response)
                set -l status_line (string match -r 'status: [A-Z]+' -- "$response_text")
                set -l dns_status (string replace -r '^.*status: ' '' -- "$status_line")
                set -l cname_targets (printf '%s\n' $response | awk '$4 == "CNAME" { print $5 }')

                printf '  Authoritative %s: ' "$nameserver"
                if test -z "$dns_status"
                    echo "LOOKUP ERROR"
                    if test (count $response) -gt 0
                        printf '    %s\n' $response
                    else
                        echo "    no DNS response"
                    end
                    set failed true
                else if test (count $cname_targets) -gt 0
                    printf 'CNAME %s (DNS status: %s)\n' (string join ', ' -- $cname_targets) "$dns_status"
                else
                    printf 'no CNAME (DNS status: %s)\n' "$dns_status"
                    set failed true
                end

                if test -n "$expected_target"
                    set -l matched false
                    for target in $cname_targets
                        set -l actual_normalized (string lower (string replace -r '\.$' '' -- "$target"))
                        set -l expected_normalized (string lower (string replace -r '\.$' '' -- "$expected_target"))
                        if test "$actual_normalized" = "$expected_normalized"
                            set matched true
                        end
                    end
                    if test "$matched" = true
                        echo "    Expected target: PASS"
                    else
                        printf '    Expected target: FAIL (wanted %s)\n' "$expected_target"
                        set failed true
                    end
                end
            end
        end

        set -l public_response (dig +time=3 +tries=1 +dnssec +adflag +comments +answer "@$resolver" "$record" CNAME 2>&1)
        set -l public_text (string join \n -- $public_response)
        set -l public_status_line (string match -r 'status: [A-Z]+' -- "$public_text")
        set -l public_status (string replace -r '^.*status: ' '' -- "$public_status_line")
        set -l public_targets (printf '%s\n' $public_response | awk '$4 == "CNAME" { print $5 }')

        printf '  Validating resolver %s: ' "$resolver"
        if test -z "$public_status"
            echo "LOOKUP ERROR"
            if test (count $public_response) -gt 0
                printf '    %s\n' $public_response
            else
                echo "    no DNS response"
            end
            set failed true
        else if test (count $public_targets) -gt 0
            printf 'CNAME %s (DNS status: %s)\n' (string join ', ' -- $public_targets) "$public_status"
        else
            printf 'no CNAME (DNS status: %s)\n' "$public_status"
            set failed true
        end

        if test -n "$public_status"
            if string match -rq '(^|[[:space:]])ad([[:space:]]|;)' -- "$public_text"
                echo "    DNSSEC: SECURE (resolver AD flag set)"
            else if test "$public_status" = SERVFAIL
                echo "    DNSSEC: validation/lookup failure possible (SERVFAIL; AD flag absent)"
                set failed true
            else
                echo "    DNSSEC: not authenticated by resolver (unsigned/insecure or unavailable)"
            end
        end

        if test -n "$expected_target"
            set -l public_matched false
            for target in $public_targets
                set -l actual_normalized (string lower (string replace -r '\.$' '' -- "$target"))
                set -l expected_normalized (string lower (string replace -r '\.$' '' -- "$expected_target"))
                if test "$actual_normalized" = "$expected_normalized"
                    set public_matched true
                end
            end
            if test "$public_matched" = true
                echo "    Expected target: PASS"
            else
                printf '    Expected target: FAIL (wanted %s)\n' "$expected_target"
                set failed true
            end
        end
    end

    if test "$failed" = true
        return 1
    end
    return 0
end
