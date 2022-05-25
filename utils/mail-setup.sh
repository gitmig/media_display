#!/bin/bash

conf=/etc/ssmtp/ssmtp.conf

# instal ssmtp
sudo apt install ssmtp mailutils

# backup ssmtp.conf
sudo cp ${conf} ${conf}-orig

# copy example ssmtp.conf
# sudo cp ./ssmtp.conf ${conf}

# commend out mailhub
sudo sed -i "s/mailhub=mail/#mailhub=mail/" ${conf}

# update hostname
sudo sed -i -e "s/hostname=.*/hostname=$(hostname)/" ${conf}

# setup rewriteDomain
sudo sed -i "s/#rewriteDomain=/rewriteDomain=comcast.net/" ${conf}


# append to ssmtp.conf file
sudo tee -a ${conf}  > /dev/null << EOF

AuthUser=migcable
AuthPass=Mig-cable1
FromLineOverride=NO
mailhub=smtp.comcast.net:587
UseSTARTTLS=YES

Debug=YES

EOF

