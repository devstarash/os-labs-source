#!/bin/bash
FLAG=/home/snd/labs/lab-06-info-security/ROLLBACK
while true; do
  if [ -f "$FLAG" ]; then
    cp -a /root/backup-m2/pam.d/. /etc/pam.d/
    cp -a /root/backup-m2/passwdqc.conf /etc/passwdqc.conf
    rm -rf /etc/security && cp -a /root/backup-m2/security /etc/security
    cp -a /root/backup-m2/login.defs /etc/login.defs
    cp -a /root/backup-m2/sshd_config /etc/openssh/sshd_config
    rm -f /etc/security/limits.d/50-teachers.conf /etc/profile.d/zz-tmout.sh
    rm -f "$FLAG"
    echo "ROLLED BACK $(date)" >> /tmp/watchdog.log
  fi
  sleep 1
done
