#!/bin/bash
# findit.sh - search for files only in my common places
ME="$(basename $0)"         # e.g. findit.sh
ME2="${ME%.*}"              # e.g. findit

#--------------------------------------------------------------------------------
# display usage and exit
do_usage() {
    echo '
Usage: '$ME' [-d] [-s] [-a] [sub-str]

Search for files where filename contains given sub-string.

any args must be in this order:
-d  output extra debug messages
-s  case sensative search (insensative default)
-a  search all dirs with full depth (slower)
    default: search common dirs and limited depth

Do not include wildcard chars in sub-str, no *,?,etc.

Examples:
'$ME' mydata        # fast find files with "mydata" in filename
'$ME' -s -a pptx    # search case sensative all dirs for pptx
'
    exit 1
} # do_usage

#--------------------------------------------------------------------------------
# parse cmd line args, setup common values
cmd_arg() {
    # first parse option flags

    DBG="" # debug (must be first flag)
    [ "$1" == "-d" ] && { DBG="y"; shift; }

    NAM="-iname" # case insensative default1
    [ "$1" == "-s" ] && { NAM="-name"; shift; }

    TYP="f" # fase search default
    [ "$1" == "-a" ] && { TYP="a"; shift; }

    # then only one arg left
    [ $# -ne 1 ] && do_usage        # missing search substring arg, show usage
    TOK="$1"                        # search term

    [ "$DBG" ] && echo "DBG=[$DBG],NAM=[$NAM],TYP=[$TYP],substr=[$TOK]"

    # place for tmp working files
    TDIR="/var/tmp/findit.tmp"          # tmp dir
    TMP="$TDIR/findit.$RANDOM"          # tmp file(s)
    /bin/rm -rf "/var/tmp/findit.tmp"   # use literal path to be safe on recursive remove
    mkdir "$TDIR"
    cp /dev/null $TMP

    [ "$DBG" ] && echo "tempfile=[$TMP]"
} # cmd_arg

#--------------------------------------------------------------------------------
# fast find, search only in most common dirs and limited depth
find_fast() {
    MAX=5  # max dir depth to search

    # DL directory list, common dirs to search
    DL=("$OD" "$DL" "$HOME/Desktop" "$HOME/bin" "$HOME/John")
    DC=${#DL[@]}
    [ "$DBG" ] && echo "Dirs in list [$DC]"

    # check all dirs are valid, e.g. env vars set
    i=0
    while [ $i -lt $DC ]; do
        D="${DL[i]}"
        [ ! -d "$D" ] && { echo "Error: bad dir in list: [$D]"; exit 1; }
        [ "$DBG" ] && echo "$i [$D]"
        ((i++))
    done

    # search in common directories, save results to temp file
    i=0
    while [ $i -lt $DC ]; do
        D="${DL[i]}"
        [ "$DBG" ] && echo "find $D -maxdepth $MAX $NAM \"*$TOK*\""
        find $D -maxdepth $MAX $NAM "*$TOK*" >> $TMP
        ((i++))
    done
        # -type f -size -1M | grep -i git-prom

    # show results, replace literal paths with my env var shorthand
    gsed \
    -e "s|$OD|\$OD|" \
    -e "s|$DL|\$DL|" \
    -e "s|$HOME|\$HOME|" \
    $TMP

} # find_fast

#--------------------------------------------------------------------------------
# full find, search all dirs, full depth
find_full() {
    :
} # find_full

#--------------------------------------------------------------------------------
# main
cmd_arg "$@"                                    # parse args
[ "$TYP" == "f" ] && find_fast || find_full     # dispach cmd
/bin/rm -rf "/var/tmp/findit.tmp"               # cleanup temp files

#--------------------------------------------------------------------------------
# Mac dirs not searched
#   Applications/
#   Library/
# Mac dirs are searched
#   Desktop/
#   Documents/
#   Movies/
#   Music/
#   OneDrive@ -> OneDrive - caci_caci
#   OneDrive - caci_caci@ -> /Users/john.masinter_cn/Library/CloudStorage/OneDrive-caci_caci
#   Pictures/
#   Public/

