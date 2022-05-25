#!/bin/bash

# install rpi-clone sofware
#
# - put backup SD card into a USB SD reader
# - use lsblk to get backup SD card block device name
# - backup SD card is sda
# - unmount media drive
# umount /disk2 
# - to clone system SD to backup SD in USB card reader
# rpi-clone sda
# - remount media drive
# mount /disk2
#

# repo destination directory
repoDir=/home/pi/rpi-clone

# download software
git clone https://github.com/billw2/rpi-clone.git ${repoDir}

# copy file to system dir
sudo cp ${repoDir}/rpi-clone ${repoDir}/rpi-clone-setup /usr/local/sbin
