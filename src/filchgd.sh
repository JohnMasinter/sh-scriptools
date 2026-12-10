#!/bin/bash
# filechgd - diff two log files from filechg.sh
ME="$(basename $0)"  # e.g. filechg.sh

#--------------------------------------------------------------------------------
cmdlin() {
    if [ $# -ne 2 ]; then
        echo '
    Usage: '$ME' [file1] [file2]

    Show what fields change in these two filechg log files.
    '
        exit 1
    fi

    F1="$1"
    F2="$2"
    [ ! -f "$F1" ] && { echo "Bad file: [$F1]"; exit 1; }
    [ ! -f "$F2" ] && { echo "Bad file: [$F2]"; exit 1; }
} # cmdlin

#--------------------------------------------------------------------------------
prnlist() {
    i=0
    j=${#L[@]}
    echo "Array has $j items"

    while [ $i -lt $j ]; do
       B="${L[i]}"
       C="${B%%:*}"
       D="${B#*:}"
       echo "$i: [$B] [$C] [$D]"
       ((i++))
    done
} # prnlist

#--------------------------------------------------------------------------------
# parse files into arrays
parseit() {
    IFS='|' read -ra L1 <"$F1"
    j1=${#L1[@]}

    IFS='|' read -ra L2 <"$F2"
    j2=${#L2[@]}
} # parseit

#--------------------------------------------------------------------------------
# Main
cmdlin "$@"
parseit

i=0
while [ $i -lt $j1 ]; do
    # parse entry "name:value" into vars (N)ame, (V)alue
    D1="${L1[i]}"; N1="${D1%%:*}"; V1="${D1#*:}"
    D2="${L2[i]}"; N2="${D2%%:*}"; V2="${D2#*:}"

    if [ "$V1" != "$V2" ]; then
        echo "$N1: [$V1] == [$V2]"
    fi

    ((i++))
done

exit 0
#--------------------------------------------------------------------------------

