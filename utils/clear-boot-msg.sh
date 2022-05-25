#!/bin/bash

# backup /etc/issue
sudo cp -p /etc/issue /etc/issue.orig

# appded clear command to the /etc/isue file
clear | sudo tee -a /etc/issue > /dev/null
