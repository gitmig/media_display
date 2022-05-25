#!/bin/bash

# copy service file
sudo cp systemd/system/mediaDisplay.service /etc/systemd/system/mediaDisplay.service

# start service file on boot
sudo systemctl enable mediaDisplay


