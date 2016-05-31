#!/bin/bash
#
# File: mailLogFile.sh
#

# scriptname 
scriptName=$(basename "$0")

# log date string format
logDate=$(/bin/date +%m-%d)

# full path to log files
logPath="/var/log"
mdLogFile=${logPath}/mediaDisplay/mediaDisplay.log.${logDate}
cecLogFile=${logPath}/cecCmd/cecCmd.log.${logDate}

dest="mig@migsworld.com"

eval "cat $cecLogFile $mdLogFile | mail -s \"Daily Display Log\" $dest"
