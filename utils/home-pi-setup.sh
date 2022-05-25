#!/bin/bash

instDir=/home/pi

# cecCmd.sh
cp cecCmd.sh ${instDir}/

# mailLogFile.sh
cp mailLogFile.sh ${instDir}/

# config file
cp ../mediaDisplay.cfg ${instDir}/

# link mediaDisplay.pl
cd ${instDir}
ln -s mediadisplay/mediaDisplay.pl mediaDisplay.pl

# shortcut for logs
ln -s /var/log logs
