#!/bin/bash

sudo mkdir -p /var/log/mediaDisplay
sudo chgrp pi /var/log/mediaDisplay
sudo chmod g+w /var/log/mediaDisplay

sudo mkdir -p /var/log/cecCmd
sudo chgrp pi /var/log/cecCmd
sudo chmod g+w /var/log/cecCmd

