#!/bin/bash
set -u
export PATH=/usr/sbin:/sbin:/usr/bin:/bin
sudo -n umount /mnt/mydisk 2>/dev/null || true
sudo -n sed -i '\#/mnt/mydisk#d' /etc/fstab
sudo -n losetup -d /dev/loop0 2>/dev/null || true
rm -f "$HOME/labs/lab-07-disk-partitions/work/disk1.img"
echo "cleanup lab6 done: loop devices:"; sudo -n losetup -a || true
echo "/etc/fstab entries mydisk:"; grep -n mydisk /etc/fstab || echo "нет (восстановлено)"
