#!/bin/bash
# dirsum.sh
# recursively list checksum of all files under given directory
#
# FIX-ME:
# - basename same for d1 & d1
# - save full path, but compare on last segment
# - option to compare against saved list
# - ^^^ saved list maybe same dir as cmp
#
# $ md5sum dirsum.sh
# 891c132888f4fcbbc326da7906f5984e  dirsum.sh
ME="$(basename $0)"

#--------------------------------------------------------------------------------
dousage() {
    echo '
Usage 1: '$ME' sum [dir]
    calculate checksum of every file under dir, save to file [dir].log

Usage 2: '$ME' cmp [dir1] [dir2]
    calculate checksum of every file under dir1 and dir2,
    save to file [dir1].log and [dir2].log
    display comparison of directories, what files change, added, deleted.
    '
    exit 1
} # dousage

#--------------------------------------------------------------------------------
# parse args
getargs() {
    CMD=""

    if [ $# -eq 2 ] && [ "$1" == "sum" ]; then
        CMD="sum"
        D1="$2"
        D2=""
    elif [ $# -eq 3 ] && [ "$1" == "cmp" ]; then
        CMD="cmp"
        D1="$2"
        D2="$3"
    fi

    [ -n "$CMD" ] || dousage
    [ -d "$D1"  ] || { echo "Error: arg2 bad dir: [$D1]"; dousage; }
    if [ "$CMD" == "cmp" ]; then
        [ -d "$D2" ] || { echo "Error: arg3 bad dir: [$D2]"; dousage; }
    fi
    [ "$D1" == "$D2" ] && { echo "Error: two dirs must be different"; dousage; }

} # getargs

#--------------------------------------------------------------------------------
# calc sum of of all file under directory
dirsum() {
    find $E -type f | sort | grep -v -e "^\." -e "/\." |
	while read F; do
        G="$(basename $F)"
        [ "${G:0:1}" == "." ] && continue # skip hidden files
        md5sum "$F" >>$L
	done
} # dirsum

#--------------------------------------------------------------------------------
dorept() {
    I1=0; I2=0; # index into S1, S2
    STEP="3";   # 3=step S1 & S2, 1=step S1 only, 2=step S2 only

    while [ $I1 -lt $C1 ] && [ $I2 -lt $C2 ]; do
        if [ "$STEP" == "1" ] || [ "$STEP" == "3" ]; then
            s1="${S1[I1]}"; ((I1++)); f1="${S1[I1]}"; F1="${f1#*/}"; ((I1++));
            #echo "Step S1, $I1/$C1"
        fi
        if [ "$STEP" == "2" ] || [ "$STEP" == "3" ]; then
            s2="${S2[I2]}"; ((I2++)); f2="${S2[I2]}"; F2="${f2#*/}"; ((I2++));
            #echo "Step S2, $I2/$C2"
        fi

        # debug: s1=[f9b59f5c665f803fe12b62d82e27b602] f1=[tmp/ai-gitlab-plugins.txt] F1=[ai-gitlab-plugins.txt]
        # debug: s2=[f9b59f5c665f803fe12b62d82e27b602] f2=[tmb/ai-gitlab-plugins.txt] F2=[ai-gitlab-plugins.txt]

        #echo "debug: s1=[$s1] f1=[$f1] F1=[$F1]"
        #echo "debug: s2=[$s2] f2=[$f2] F2=[$F2]"
        #echo

        # sum match, name match, file unchanged
        if [ "$s1" == "$s2" ] && [ "$F1" == "$F2" ]; then
            echo "  $f1"
            STEP="3"

        # sum mismatch, name match, file changed
        elif [ "$s1" != "$s2" ] && [ "$F1" == "$F2" ]; then
            echo "x $f1"
            STEP="3"

        # name mismatch, new or deleted file
        else # [ "$F1" != "$F2" ]; then

            if     [[ "$F1" > "$F2" ]] ; then   # f2 less than f1
                echo "+ $f2"                    # print f2 until catch up to f1
                # first mismatch after match
                [ $STEP == "3" ] && I1=$((I1-2))
                STEP="2"

            else # [[ "$F2" > "$F1" ]] ; then   # f1 less than f2
                echo "- $f1"                    # print f1 until catch up to f2
                # first mismatch after match
                [ $STEP == "3" ] && I2=$((I2-2))
                STEP="1"
            fi
        fi
    done

    # display any remaining in S1
    #echo "debug: I1=$I1 C1=$C1"
    while [ $I1 -lt $C1 ]; do
        s1="${S1[I1]}"; ((I1++)); f1="${S1[I1]}"; F1="${f1#*/}"; ((I1++));
        echo "- $f1"
    done

    # display any remaining in S2
    #echo "debug: I2=$I2 C2=$C2"
    while [ $I2 -lt $C2 ]; do
        s2="${S2[I2]}"; ((I2++)); f2="${S2[I2]}"; F2="${f2#*/}"; ((I2++));
        echo "+ $f2"
    done

} # dorept

#--------------------------------------------------------------------------------
# create sums of two directories, and compare them
docmp() {
    dosum "$D1"; L1="$L"
    dosum "$D2"; L2="$L"
    #echo "sums in $L1 $L2"
    # get file/sum into bash arrays, 0=sum 1=file, ...
    S1=( $(cat "$L1") ); C1=${#S1[*]}
    S2=( $(cat "$L2") ); C2=${#S2[*]}
    echo "$C1 S1, $C2 S2"
    dorept
} # docmp

#--------------------------------------------------------------------------------
# create sum of one directory
dosum() {
    D="$1"
    # E=$(readlink -f "$D") # full path
    E="$D"                  # relative path

    L="$(basename $E).sum"
	#echo "Saving checksums to $L"
    cp /dev/null $L

    dirsum

    C=$(wc -l $L | awk '{print $1}')
    echo "$C $L"
} # dosum

#--------------------------------------------------------------------------------
# main
main() {
    getargs "$@"
    [ "$CMD" == "sum" ] && dosum "$D1"
    [ "$CMD" == "cmp" ] && docmp
} # main

#--------------------------------------------------------------------------------
main "$@"

