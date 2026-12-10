#!/bin/bash
S="-----------------------"

P1=$(echo "$PATH" | tr ':' '\n')   # each path on separate line, leave in search order
P2=$(echo "$P1" | sort )           # sorted
P3=$(echo "$P2" | uniq )           # de-duplicate
#echo "$P3" | od -c                # debug
#printf -- "$S\nP1=$P1\n$S\nP2=$P2\n$S\nP3=$P3\n$S\n" # debug

# print path in search order, one path per line
echo "$P1"

# check for duplicate paths
P2c=$(echo "$P2" | wc -l | awk '{printf "%s", $1}')
P3c=$(echo "$P3" | wc -l | awk '{printf "%s", $1}')
# printf "P2c = $P2c\nP3c = $P3c\n"
[ $P2c -ne $P3c ] && echo "Warning: Duplicate paths: $((P2c-P3c))"

