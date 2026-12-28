#!/bin/bash
# ЛР 7: LVM на двух loop-дисках: PV, VG my_vg, LV my_lv 1G, ext4, mount, fstab, lvextend +500M.
set -eu
export PATH="/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin"
L="$HOME/labs/lab-08-lvm"
W="$L/work"
mkdir -p "$W"
LOG="$L/logs/01_lvm_session.log"
: > "$LOG"
log() { echo "$@" | tee -a "$LOG"; }
IMG1="$W/disk1.img"; IMG2="$W/disk2.img"
log '$ # Подготовка двух дисков-образов по 1.2G (loop-устройства вместо двух дисков VirtualBox)'
truncate -s 1200M "$IMG1"; truncate -s 1200M "$IMG2"
DEV1=$(sudo -n losetup -f --show "$IMG1")
DEV2=$(sudo -n losetup -f --show "$IMG2")
log "losetup: $DEV1 $DEV2"
log '$ sudo fdisk -l '"$DEV1 $DEV2"
sudo -n fdisk -l "$DEV1" "$DEV2" 2>&1 | tee -a "$LOG"
for D in "$DEV1" "$DEV2"; do
  log "\$ printf 'o\\nn\\np\\n1\\n\\n\\nt\\n8e\\nw\\n' | sudo fdisk $D"
  printf 'o\nn\np\n1\n\n\nt\n8e\nw\n' | sudo -n fdisk "$D" 2>&1 | tee -a "$LOG"
  sudo -n partx -u "$D" 2>&1 | tee -a "$LOG" || true
done
sudo -n udevadm settle || true
P1="${DEV1}p1"; P2="${DEV2}p1"
log '$ ls -l '"$P1 $P2"
ls -l "$P1" "$P2" 2>&1 | tee -a "$LOG"
log '$ sudo fdisk -l '"$DEV1 $DEV2"
sudo -n fdisk -l "$DEV1" "$DEV2" 2>&1 | tee -a "$LOG"
log '$ sudo pvcreate '"$P1 $P2"
sudo -n pvcreate "$P1" "$P2" 2>&1 | tee -a "$LOG"
log '$ sudo pvdisplay'
sudo -n pvdisplay 2>&1 | tee -a "$LOG"
log '$ sudo vgcreate my_vg '"$P1 $P2"
sudo -n vgcreate my_vg "$P1" "$P2" 2>&1 | tee -a "$LOG"
log '$ sudo vgdisplay my_vg'
sudo -n vgdisplay my_vg 2>&1 | tee -a "$LOG"
log '$ sudo lvcreate -n my_lv -L 1G my_vg'
sudo -n lvcreate -n my_lv -L 1G my_vg 2>&1 | tee -a "$LOG"
log '$ sudo lvdisplay /dev/my_vg/my_lv'
sudo -n lvdisplay /dev/my_vg/my_lv 2>&1 | tee -a "$LOG"
log '$ sudo pvs; sudo vgs; sudo lvs'
{ sudo -n pvs; sudo -n vgs; sudo -n lvs; } 2>&1 | tee -a "$LOG"
log '$ sudo mkfs.ext4 -F /dev/my_vg/my_lv'
sudo -n mkfs.ext4 -F /dev/my_vg/my_lv 2>&1 | tail -15 | tee -a "$LOG"
log '$ sudo mkdir -p /mnt/my_lv; sudo mount /dev/my_vg/my_lv /mnt/my_lv'
sudo -n mkdir -p /mnt/my_lv
sudo -n mount /dev/my_vg/my_lv /mnt/my_lv
echo "Учебный файл LVM $(date)" | sudo -n tee /mnt/my_lv/test.txt >/dev/null
log '$ df -h /mnt/my_lv'
df -h /mnt/my_lv 2>&1 | tee -a "$LOG"
sudo -n cp -a /etc/fstab /root/backup-fstab-lab7
echo "/dev/my_vg/my_lv  /mnt/my_lv  ext4  defaults  0  2" | sudo -n tee -a /etc/fstab >/dev/null
log '$ echo "/dev/my_vg/my_lv  /mnt/my_lv  ext4  defaults  0  2" | sudo tee -a /etc/fstab'
log '$ tail -n 3 /etc/fstab'
tail -n 3 /etc/fstab 2>&1 | tee -a "$LOG"
log '$ sudo umount /mnt/my_lv; sudo mount -a; findmnt /mnt/my_lv; sudo findmnt --verify'
sudo -n umount /mnt/my_lv
sudo -n mount -a 2>&1 | tee -a "$LOG"
findmnt /mnt/my_lv 2>&1 | tee -a "$LOG"
sudo -n findmnt --verify 2>&1 | tee -a "$LOG" || true
log '$ sudo lvextend -L +500M /dev/my_vg/my_lv'
sudo -n lvextend -L +500M /dev/my_vg/my_lv 2>&1 | tee -a "$LOG"
log '$ sudo resize2fs /dev/my_vg/my_lv'
sudo -n resize2fs /dev/my_vg/my_lv 2>&1 | tee -a "$LOG"
log '$ df -h /mnt/my_lv'
df -h /mnt/my_lv 2>&1 | tee -a "$LOG"
log '$ sudo lvs; sudo df -h /mnt/my_lv; sudo cat /mnt/my_lv/test.txt'
sudo -n lvs 2>&1 | tee -a "$LOG"
cat /mnt/my_lv/test.txt 2>&1 | tee -a "$LOG" || true
echo "$DEV1 $DEV2 $P1 $P2" > "$W/lvm_info.txt"
