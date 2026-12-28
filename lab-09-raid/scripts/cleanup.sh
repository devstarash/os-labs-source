#!/bin/bash
set -u
export PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
sudo -n umount /mnt/my_raid1 /mnt/my_raid5 2>/dev/null || true
sudo -n sed -i -E '\#/mnt/my_raid[15]#d' /etc/fstab 2>/dev/null || true
for m in /dev/md0 /dev/md1; do sudo -n mdadm --stop "$m" 2>&1 || true; done
for d in /dev/loop0 /dev/loop1 /dev/loop2 /dev/loop3 /dev/loop4; do
  sudo -n mdadm --zero-superblock "${d}p1" 2>/dev/null || true
  sudo -n losetup -d "$d" 2>/dev/null || true
done
rm -f "$HOME/labs/lab-09-raid/work"/disk*.img
echo "--- итог очистки ---"
cat /proc/mdstat
sudo -n losetup -a || true
grep -nE 'my_raid' /etc/fstab || echo "fstab: записи RAID удалены"
