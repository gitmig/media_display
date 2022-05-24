#!/bin/bash

echo -n "Hostname: "
hostname
# echo "IP Addresses: "  
ip -4 -br addr | grep -v lo

echo "--- Hardware ---"
cat /sys/firmware/devicetree/base/model
echo ""
echo "--- OS Software ---"
uname -a
cat /etc/os-release

