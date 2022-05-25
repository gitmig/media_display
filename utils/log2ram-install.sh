#!/bin/bash

echo "deb [signed-by=/usr/share/keyrings/azlux-archive-keyring.gpg] http://packages.azlux.fr/debian/ bullseye main" | sudo tee /etc/apt/sources.list.d/azlux.list
sudo wget -O /usr/share/keyrings/azlux-archive-keyring.gpg  https://azlux.fr/repo.gpg
sudo apt update
sudo apt install log2ram

# increase log size
sudo sed -i 's/SIZE=40M/SIZE=128M/' /etc/log2ram.conf

echo -e  '\nNOTE: need to reboot to finsh log2ram setup\n'
