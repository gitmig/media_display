#!/bin/bash

# add the followin lines to /boot/config for 
# constant output of 1080p60 over HDMI

sudo tee -a /boot/config.txt > /dev/null << EOF 

# do not turn TV on at boot
hdmi_ignore_cec_init=1

# output HDMI always
hdmi_force_hotplug=1

# route audio to HDMI
hdmi_drive=2

# force 1080p60 on TV
hdmi_group=2

# custom resolution (1080p60)
hdmi_cvt=1920 1080 60 3 0 0 0

# use custom resolution
hdmi_mode=87

# REALLY do it!!!
hdmi_force_mode=1
EOF
