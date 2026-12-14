#!/bin/bash
# findit.sh - search for files only in my common places, fast & simple
# Author: John F Masinter

# History:
# 0.1, 02/15/2022, basic function
# 0.2, 05/15/2025, add options
# 0.3, 12/14/2026, exclude common MacOS home sub-dirs, Library etc.
VER="0.3"

# get our name first thing
ME="$(basename $0)"         # e.g. findit.sh
ME2="${ME%.*}"              # e.g. findit

# gnu date (macos date does not support seconds time formatting -d)
# if no date cmd, then format only as seconds
#GDATE=""
GDATE="/opt/homebrew/Cellar/coreutils/9.12_1/libexec/gnubin/date"
[ -x "$GDATE" ] || GDATE=""

#--------------------------------------------------------------------------------
# display usage and exit
do_usage() {
    echo '
Usage: '$ME' [-d] [-c] [-a] "string"

Search for all files where filename contains string (as sub-string).

Options:
-d  output extra debug messages
-c  case sensative search (insensative default)
-m  [num] max directory depth, default 5, use 0 for no limit
-a  search all dirs with full depth (slower)
    default: search common dirs and limited depth

Do not include wildcard chars in string; no *, ?, etc.

Examples:
'$ME' mydata        # fast find files with "mydata" in filename
'$ME' -c -a MyData  # case sensative search all dirs full depth, slower
'
    exit 1
} # do_usage

#--------------------------------------------------------------------------------
# parse cmd line args, setup common values
cmd_arg() {

    # no args? show help and exit.
    [ $# -lt 1 ] && do_usage

    # set option defaults
    DBG=""          # debug (must be first flag)
    NAM="-iname"    # case insensative default1
    TYP="f"         # fase search default
    MAXDEF="5"      # default max dir depth to search
    MAX=""          # know user opt vs default, do not set if no opt
    TOK=""          # search string

    # parse cmd line
    while [ $# -gt 0 ]; do
          case "$1" in
            -d|--debug) DBG="y"; shift;;
            -a|--all)   TYP="a"; shift;;
            -c|--case)  NAM="-name"; shift;;
            -m|--max)   shift; MAX="$1"; shift   # Max opt is an int
                        [[ "$MAX" =~ ^[0-9]+$ ]] || { echo "Error: -m requires integer."; exit 1; }
                        ;;
            -h|--help)  do_usage;;
            -*|--*)     echo "Unknown option: [$1]" >&2; exit 1;;
            *)          [ -n "$TOK" ] && \
                        { echo "Error: Too many strings. Search string not quoted?"; exit 1; }
                        TOK="$1"; shift;;
          esac
    done

    [ "$DBG" ] && echo "DBG=[$DBG],NAM=[$NAM],TYP=[$TYP],MAX=[$MAX],substr=[$TOK]"

    # no search string given? (aka token)
    [ -z "$TOK" ] && { echo "Error: No search string given."; exit 1; }

} # cmd_arg

#--------------------------------------------------------------------------------
# make tmp dir and file
mak_tmp() {
    TDIR="/var/tmp/findit.tmp"          # tmp dir for all tmp files
    /bin/rm -rf "/var/tmp/findit.tmp"   # use literal string to delete for safety
    mkdir "$TDIR"                        # create tmp dir
    TMP="$TDIR/findit.$RANDOM"          # tmp file
    cp /dev/null $TMP
    [ "$DBG" ] && echo "tmpfile=[$TMP]"
} # do_tmp

#--------------------------------------------------------------------------------
# track and report elapsed time

# save start time, as seconds
tim_beg() {
    tim_beg=$(date '+%s')
} # tim_beg

# calc elapsed time, format $tim_str as "hrs:min:sec".
# if $1 non-zero, then print elapsed time, otherwise caller may use $tim_str
tim_end() {
    tim_end=$(date '+%s')           # end time, as seconds
    tim_tot=$((tim_end-tim_beg))    # total seconds
    # if gnu-date available, format nicely hh:mm:ss, otherwise, just seconds
    [ -n "$GDATE" ] && tim_str=$($GDATE -u -d "@$tim_tot" '+%H:%M:%S') \
                    || tim_str="$tim_tot sec"
    # print mesg only if arg given, otherwise user has $tim_str
    [ -n "$1" ] && echo "Elapsed time $tim_str (hrs:min:sec)"
} # tim_end

#--------------------------------------------------------------------------------
# show results, replace literal paths with equiv env var names, easy reading
show_files() {
    CNT=$(wc -l $TMP | awk '{print $1}')
    echo "# Found $CNT files, elapsed time $tim_str, file list: $TMP"

    # show found files, map root paths to common vars
    # e.g. /home/john.doe/data/file.txt --> $HOME/data/file.txt
    gsed \
    -e "s|$OD|\$OD|" \
    -e "s|$DL|\$DL|" \
    -e "s|$HOME|\$HOME|" \
    $TMP

} # show_files

#--------------------------------------------------------------------------------
# fast find, search only in most common dirs and limited depth
find_fast() {
    # if -m given use it, otherwise use default
    OPT=""; [ -n "$MAX" ] && OPT="-maxdepth $MAX" || OPT="-maxdepth $MAXDEF"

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

    # search in common directories, save results to tmp file
    i=0
    while [ $i -lt $DC ]; do
        D="${DL[i]}"                                        # next dir name to search
        [ "${D: -1}" != "/" ] && D="$D/"                    # add trailing / for symlinks
        [ "$DBG" ] && echo "find $D $OPT $NAM \"*$TOK*\""
        find $D $OPT $NAM "*$TOK*" >>$TMP 2>/dev/null       # run the search
        ((i++))
    done
        # -type f -size -1M | grep -i git-prom
} # find_fast

#--------------------------------------------------------------------------------
# full find, search all dirs, full depth
find_full() {
    # if -a & -m given, then use max depth here, otherwise no limit
    OPT=""; [ -n "$MAX" ] && OPT="-maxdepth $MAX"

    # exclude MacOS home directories that should not be searched, pattern:
    # find $HOME/ \( -path "$HOME/Applications/" -o -path "$HOME/Library/" \) -prune -o  -name "*$TOK*" -print
    #EXC="( -path \"$HOME/Applications/\" -o -path \"$HOME/Library/\" ) -prune -o"
    EXC="( \
-path \"$HOME/Applications/\" -o \
-path \"$HOME/Library/\" -o \
-path \"$HOME/Movies/\" -o \
-path \"$HOME/Music/\" -o \
-path \"$HOME/Pictures/\" \
) -prune -o"

    # if debug, print the realy full cmd, otherwise print short version to avoid confusion
    [ "$DBG" ] && echo "find $HOME/ $EXC $OPT $NAM \"*$TOK*\" -print" \
               || echo "find $HOME/ $OPT $NAM \"*$TOK*\" -print"

    # perform full search from home downward
    find $HOME/ $EXC $OPT $NAM "*$TOK*" -print >>$TMP 2>/dev/null

} # find_full

#--------------------------------------------------------------------------------
# main
do_main() {
    cmd_arg "$@"                                    # parse args
    mak_tmp                                         # create a tmp dir and file
    tim_beg                                         # save start time
    [ "$TYP" == "f" ] && find_fast || find_full     # dispach cmd
    tim_end                                         # calc elapsed time
    show_files                                      # show results

    # leave file for user
    #/bin/rm -rf "/var/tmp/findit.tmp"              # use literal string to delete for safety
} # do_main

#--------------------------------------------------------------------------------
do_main "$@"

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

