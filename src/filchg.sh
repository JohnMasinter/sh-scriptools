#!/bin/bash
# filechg.sh - monitor a file for any change, size, date, attributes
# also see filechgd.sh to diff two filechg log files .
#
ME="$(basename $0)"  # e.g. filechg.sh
MED="$(dirname $0)"  # e.g. maybe "." or "bin" or full path "/Users/john/filechg.sh"
MED="$(readlink -f $MED)"   # make sure it's full path


DIF="$MED/filechgd.sh"      # diff two filechg log files
[ ! -f "$DIF" ] && { DIF=""; echo "filechgd.sh (diff function) not found."; }

# temp dir and files
TDIR="/var/tmp/$ME.tmp"
/bin/rm -rf "$TDIR"
mkdir -p "$TDIR"
TMP="$TDIR/$ME.tmp.$RANDOM"

SEC=3   # check every 3 seconds
CNT=1   # count of attribute files

ATP="$TMP.$CNT"; ((CNT++)); # previous attribe file
ATN="$TMP.$CNT"; ((CNT++)); # next     attribe file

XTP="$TMP.$CNT"; ((CNT++)); # previous x-attribe file
XTN="$TMP.$CNT"; ((CNT++)); # next     x-attribe file

# GNU style stat cmd (Apple MacOS is more limited)
STAT="/opt/homebrew/Cellar/coreutils/9.12_1/libexec/gnubin/stat"
# example:
# $STAT -c "size:%s|access:%x|modify:%y|change:%z|birth:%w|name:%n" t.txt
# size:4889|access:2026-12-08 10:22:10.580757283 -0700|modify:2026-10-02 10:04:31.116838337 -0600|change:2026-12-08 10:22:08.912126520 -0700|birth:2026-10-02 10:04:31.108075772 -0600|name:t.txt

#--------------------------------------------------------------------------------
if [ $# -ne 1 ]; then
    echo '
Usage: '$ME' [file]

Monitor given file for any change in size, date, attributes.

'
    exit 1
fi

[ ! -f "$1" ] && { echo "Error: not a valid file: [$1]"; exit 1; }

FIL="$1"

#--------------------------------------------------------------------------------
# get file checksum
getsum() {
    md5sum "$1" | awk '{print $1}'
} # getsum

#--------------------------------------------------------------------------------
# get standard linux file stat: size, timestamps, inode info, file checksum
getatr() {
    SUM=$(getsum "$FIL") # include file md5sum in attr output, keep it all together
    $STAT -c "name:%n|size:%s|access:%x|modify:%y|change:%z|birth:%w|inode:%i|perm:%A|blocks:%b|md5:$SUM|" "$FIL"
} # getatr

# A file's inode number changes only when the original file is replaced by a newly created file or moved
# to a different filesystem. Modifying a file's contents in place, renaming it, or moving it within the
# same filesystem keeps the same inode

# inode change time (ctime) updates whenever the inode's metadata or file contents change

#--------------------------------------------------------------------------------
# get mac extended attributes of file (reduce whitespace for reliable compares)
getatx() {
    /bin/ls -l@ "$FIL" | gsed -e 's/^[[:space:]]*//' -e 's/[[:space:]]\+/ /g'
} # getatx

#--------------------------------------------------------------------------------
chkattr() {
    chg=0

    # ATP = atr previous, ATN = atr next, e.g. some change from first to second
    # XTP = atx previous, XTN = atx next, e.g. some change from first to second

    # initial attr & checksum
    if [ ! -f "$ATP" ]; then
        getatr > "$ATP"; AMP=$(getsum "$ATP") # atr prev
        getatx > "$XTP"; XMP=$(getsum "$XTP") # atx prev
    fi

    # get current attr & checksum
    getatr > "$ATN"; AMN=$(getsum "$ATN") # attr prev
    getatx > "$XTN"; XMN=$(getsum "$XTN") # xaddr prev

    # any attr change?
    if [ "$AMP" != "$AMN" ]; then
        chg=1
        DAT=$(date '+%y%m%d_%H%M%S')
        # display two files before/after change
        #echo "$DAT:attr: [$FIL], previous [$ATP][$AMP], next [$ATN][$AMN]" # with md5 of attr file
        echo "$DAT:attr: [$FIL], previous [$ATP], next [$ATN]" # without md5 of attr file
        # diff the fields of two files
        [ -n "$DIF" ] && bash $DIF "$ATP" "$ATN"
        # save original, start new "next" file
        ATP="$ATN"; AMP="$AMN"; ATN="$TMP.$CNT"; ((CNT++))
    fi

    # any xattr change?
    if [ "$XMP" != "$XMN" ]; then
        chg=1
        DAT=$(date '+%y%m%d_%H%M%S')
        #echo "$DAT:atrx: [$FIL], previous [$XTP][$XMP], next [$XTN][$XMN]" # with md5 of attrx file
        echo "$DAT:atrx: [$FIL], previous [$XTP], next [$XTN]" # without md5 of attrx file
        # save original, start new "next" file
        XTP="$XTN"; XMP="$XMN"; XTN="$TMP.$CNT"; ((CNT++))
    fi

    # print separator if it printed any stats
    [ $chg -gt 0 ] && echo "--------------------"

} # chkattr

#--------------------------------------------------------------------------------

while true; do          # check file every SEC seconds
    chkattr
    sleep $SEC
done

# detect ctl-C, to clean up the tmp files?

