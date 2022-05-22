#!/bin/bash
#
# File: cecCmd.sh
#
#
# apt-get install cec-utils moreutils
#


logger=off
if [[ -n "$2" ]] && [[ "$2" == "-l" ]]; then
    logger=on
fi

# scriptname 
scriptName=$(basename "$0")
name="${scriptName%.*}"

# full path to log file
logPath="/var/log/$name"
logFile=${logPath}/cecCmd.log.$(/bin/date +%m-%d)

# redirect stdout to logfile
if [[ "$logger" == "on" ]]; then
    exec 1>> ${logFile} 
fi

# cec-client command with options
cec="/usr/bin/cec-client -d 1 -s"

# timestamp input command (from moreutils)
ts="/usr/bin/ts"

case $1 in
    "tv_status"|"tv_power")
    echo -n "(cec) TV Status - " | ${ts}
    eval "echo 'pow 0' | ${cec} | grep power "
    ;;
    
    "tv_on")
    echo -n "(cec) TV ON - " | ${ts}
    eval "echo 'on 0' | ${cec} | tail -n1"
    eval "/usr/bin/tvservice -s"
    ;;
    
    "tv_off") 
    echo -n "(cec) TV OFF - " | ${ts}
    eval "echo 'standby 0' | ${cec} | tail -n1"
    ;;
    
    "tv_mute")
    echo -n "(cec) TV Mute - " | ${ts}
    eval "echo 'mute' | ${cec}"
    ;;
    
    "vol_down")
    echo -n "(cec) Vol Down - " | ${ts}
    eval "echo "voldown" | ${cec}"
    ;;
    
    "vol_up")
    echo -n "(cec) Vol Up - " | ${ts}
    eval "echo "volup" | ${cec}"
    ;;
    
    "active")
    echo -n "(cec) Active - " | ${ts}
    eval "echo "as" | ${cec}"
    ;;
    
    *) echo "(cec) Unknown command '$1' " | ${ts} ;;
    
esac
