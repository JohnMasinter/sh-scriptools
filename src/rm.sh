#!/bin/bash
# John Masinter, 02/15/2008
# A tiny "rm" overlay script that moves files to a trash folder, rather than deleting.
# It doesn't overwrite previously deleted files of the same name, it reanmes them.
# It automatically randomly (once every 5 runs), cleans up old files.
# warning in code below, always use full path /bin/rm to actually remove files.
VERSION="0.3"
ME="rm.sh"

TRASH="$HOME/.deleted"  # location of trash folder

MAXCNT=1000     # remove files over this count, remove oldest first
MAXAGE="60d"    # remove files older than this many days
MAXSIZ="100M"   # remove files larger than this if older than MINAGE
MINAGE="5d"     # do not remove files younger than this many days

VERB="-v"       # added to /bin/rm, e.g. -v show each file removed
WARN="y"        # if not "", then warn before rm -rf, which is unrecoverable

# working files, one set left for debugging
/bin/rm -f "$TRASH/.rm.sh."*
LOG="$TRASH/.rm.sh.log.$RANDOM"
# $LOG.0 all "rm" actions
# $LOG.1 cleanup list by file count
# $LOG.2 cleanup list by file size
# $LOG.3 cleanup list by file age

#------------------------------------------------------------
# usage
if [ $# -eq 0 ] ; then
   echo '
Usage: $HOME/bin/rm.sh [files...]

A kludge on top of /bin/rm to save recently deleted files.
This script will move files to $TRASH instead of deleting them.
Then periodically, remove files by rules:
    - remove oldest files if over '$MAXCNT' files present.
    - remove files older than '$MAXAGE' (days).
    - remove files larger than '$MAXSIZ', if older than 5 days.
Ver '$VERSION', John Masinter, 13-Sep-2008.
'
   exit 1
fi

#------------------------------------------------------------
# create trash sub-dir if it doesn't exist
if [ ! -d "$TRASH" ] ; then
    echo "$ME: Creating directory $TRASH"
    mkdir "$TRASH"
    if [ $? -ne 0 ] ; then
       echo "$ME:ERROR: Unable to create dir: $TRASH. Deleting UNSAFELY."
    fi
    echo "/bin/rm $*" | tee -a "$LOG.0"
          /bin/rm "$@"
    exit $?
fi

#------------------------------------------------------------
# if user rm cmd includes "-r" then get confirmation first
if [ "$WARN" ] ; then
   if [ "${1:0:1}" == "-" ] && [[ "$1" =~ r ]]; then
      printf 'rm.sh can not save whole directories. Permanently delete? [y/N]: '
      read ans
      if [ "_$ans" == "_y" ] || [ "_$ans" == "_Y" ] ; then
         echo "/bin/rm $*" | tee -a "$LOG.0"
               /bin/rm "$@"
         exit $?
      else
         echo "$ME: Exiting..."
         exit 1
      fi # confirm
   fi # -r
fi # WARN

#------------------------------------------------------------
# move files to trash dir
# use quoted "$@" to preservce filenames that contain spaces
for F in "$@"; do
    # don't overwrite existing files, rename them
    if [ -e "$TRASH/$F" ] ; then
        mv $VERB "$TRASH/$F" "$TRASH/$F.$RANDOM" | tee -a "$LOG.0"
    fi
    # move one file to TRASH dir
    mv $VERB "$F" "$TRASH/" | tee -a "$LOG.0"
done

#------------------------------------------------------------
# periodically clean up (random average once every 5 time we are run)
if [ $((RANDOM%5)) -eq 0 ]; then

    CHG="" # become 'y' if anything deleted at all

    # cleanup by number of files...
    ls -1t "$TRASH" > "$LOG.1" # oldest last
    cnt=$(wc -l "$LOG.1" | awk '{ print $1 }')
    if [ $cnt -gt $MAXCNT ] ; then
        CHG="y"
        old=$((cnt-MAXCNT))
        echo "$ME:Removing $old oldest files over MAX $MAXCNT files limit."
        for F in $(tail -n +$MAXCNT "$LOG.1"); do
            /bin/rm -rf $VERB "$TRASH/$F"
        done
    fi

    # cleanup by size of files... over MAXSIZ _and_ older than 5 days
    find $TRASH -type f -size +$MAXSIZ -mtime +5d > "$LOG.2"
    cnt=$(wc -l "$LOG.2" | awk '{ print $1 }')
    if [ $cnt -gt 0 ] ; then
        CHG="y"
        echo "$ME:Removing $cnt files that are larger than $MAXSIZ ..."
        for F in "$LOG.2"; do
            /bin/rm -rf $VERB "$TRASH/$F"
        done
    fi

    # cleanup by age of files... over MAXAGE days old
    find $TRASH -type f -mtime +$MAXAGE > "$LOG.3"
    cnt=$(wc -l "$LOG.3" | awk '{ print $1 }')
    if [ $cnt -gt 0 ] ; then
        CHG="y"
        echo "$ME:Removing $cnt files that are older than $MAXAGE ..."
        for F in "$LOG.3"; do
            /bin/rm -rf $VERB "$TRASH/$F"
        done
    fi

    # remove any synlinks, should not ever be here
    find $TRASH -type l -exec /bin/rm $VERB '{}' \; | tee -a "$LOG.4"

    # warn of any directories, should not every by here
    find $TRASH -type d | grep -v "^$A\$" > "$LOG.5"
    cnt=$(wc -l "$LOG.5" | awk '{ print $1 }')
    if [ $cnt -gt 0 ] ; then
        CHG="y"
        echo "$ME:WARNING:Found $cnt directories in $TRASH. Please inspect and manually remove them."
        cat "$LOG.5"
    fi

    # note if user want to review files deleted
    [ "$CHG" ] && echo "$ME: You may review cleanup file lists in $LOG{.1,.2,.3}"
        # leave last used temp working files for debug if needed
        # /bin/rm -f "$TRASH/.temp."*
fi
#------------------------------------------------------------
# END

