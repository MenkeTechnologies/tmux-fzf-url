#!/usr/bin/env zunit
#{{{                    MARK:Header
#**************************************************************
##### Purpose: extra edge-case contract pins for the URL
#####          extraction pipeline (tests/lib/extract.sh, a
#####          byte-for-byte mirror of fzf-url.sh). Covers two
#####          behaviours NOT exercised by t-fzf-url.zsh:
#####            1. left-to-right order of MULTIPLE URLs on the
#####               SAME line (existing order test only pins
#####               newest-line-first across DIFFERENT lines).
#####            2. the IPv4 fallback's dotted-decimal boundary:
#####               4-octet version strings false-match (known,
#####               pinned) while 3-octet versions do NOT.
#}}}***********************************************************

@setup {
    0="${${0:#$ZSH_ARGZERO}:-${(%):-%N}}"
    0="${${(M)0:#/*}:-$PWD/$0}"
    pluginDir="${0:h:A}"
    extract="$pluginDir/tests/lib/extract.sh"
}

@test 'URL extractor keeps left-to-right order of two URLs on ONE line' {
    # Pin: the `while m{...}g` push loop walks each line forward, so two
    # URLs on a single captured line must surface in the order they
    # appear left-to-right. The existing order test (t-fzf-url.zsh) only
    # pins newest-LINE-first across separate lines via @l=reverse<>; it
    # never exercises intra-line ordering. A future refactor that
    # reverses the per-line match push (or swaps to a non-greedy split)
    # would flip these two and silently mis-rank the picker without
    # tripping any current test.
    local out first second
    out=$(printf 'x https://AAA.example/1 y https://BBB.example/2 z\n' | "$extract")
    first=$(printf '%s\n' "$out" | head -1)
    second=$(printf '%s\n' "$out" | sed -n '2p')
    assert "$first" same_as 'https://AAA.example/1'
    assert "$second" same_as 'https://BBB.example/2'
}

@test 'IPv4 fallback false-matches 4-octet version but NOT 3-octet version' {
    # Pin the exact dotted-decimal boundary of the IPv4 fallback regex
    # [0-9]{1,3}(\.[0-9]{1,3}){3}. This is an adversarial input: prose
    # often contains version strings. A 4-octet string (1.2.3.4) IS a
    # known false positive — it is emitted as http://1.2.3.4 — while a
    # 3-octet string (3.11.2) is correctly ignored because the regex
    # requires four octets. Pinning both halves catches the two failure
    # directions: (a) someone "tightening" the regex and breaking real
    # IPv4 detection, and (b) someone loosening it to 3 octets and
    # flooding the picker with every semver on screen.
    local four three
    four=$(printf 'upgraded to 1.2.3.4 today\n' | "$extract")
    assert "$four" same_as 'http://1.2.3.4'

    three=$(printf 'python 3.11.2 released\n' | "$extract")
    [[ -z "$three" ]]
    assert $? equals 0
}
