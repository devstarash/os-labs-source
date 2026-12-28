#!/bin/bash
set -u
export PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
sudo -n umount /mnt/my_lv 2>/dev/null || true
sudo -n sed -i '\#/mnt/my_lv#d' /etc/fstab 2>/dev/null || true
sudo -n lvremove -f /dev/my_vg/my_lv 2>&1 || true
sudo -n vgremove -f my_vg 2>&1 || true
sudo -n pvremove /dev/loop0p1 /dev/loop1p1 2>&1 || true
sudo -n losetup -d /dev/loop0 /dev/loop1 2>&1 || true
rm -f "$HOME/labs/lab-08-lvm/work/disk1.img" "$HOME/labs/lab-08-lvm/work/disk2.img"
echo "--- итог очистки ---"
sudo -n losetup -a || true
sudo -n vgs 2>&1 || true
sudo -n pvs 2>&1 || true
grep -n my_lv /etc/fstab || echo "fstab: запись my_lv удалена"
