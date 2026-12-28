#!/bin/bash
# ЛР 8: RAID1 (md0) и RAID5 (md1) из пяти loop-дисков, ext4, mount, fstab.
set -eu
export PATH="/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin"
L="$HOME/labs/lab-09-raid"
W="$L/work"
mkdir -p "$W" "$L/logs"
LOG="$L/logs/01_raid_session.log"
: > "$LOG"
log() { echo "$@" | tee -a "$LOG"; }
DEVS=()
log '$ # Создание пяти дисков-образов по 256M (loop-устройства вместо пяти дисков VirtualBox)'
for i in 1 2 3 4 5; do
  IMG="$W/disk${i}.img"
  truncate -s 256M "$IMG"
  D=$(sudo -n losetup -f --show "$IMG")
  DEVS+=("$D")
  log "disk${i}: $D"
done
log '$ sudo fdisk -l '"${DEVS[*]}"
sudo -n fdisk -l "${DEVS[@]}" 2>&1 | tee -a "$LOG"
PARTS=()
for D in "${DEVS[@]}"; do
  log "\$ printf 'o\\nn\\np\\n1\\n\\n\\nt\\nfd\\nw\\n' | sudo fdisk $D"
  printf 'o\nn\np\n1\n\n\nt\nfd\nw\n' | sudo -n fdisk "$D" 2>&1 | tee -a "$LOG"
  sudo -n partx -u "$D" 2>&1 | tee -a "$LOG" || true
  PARTS+=("${D}p1")
done
sudo -n udevadm settle || true
log '$ sudo fdisk -l (типы разделов fd)'
sudo -n fdisk -l "${DEVS[@]}" 2>&1 | grep -E 'Диск /dev/loop|^/dev/loop' | tee -a "$LOG"
log '$ sudo mdadm --create /dev/md0 --level=1 --raid-devices=2 '"${PARTS[0]} ${PARTS[1]}"
yes | sudo -n mdadm --create /dev/md0 --level=1 --raid-devices=2 "${PARTS[0]}" "${PARTS[1]}" 2>&1 | tee -a "$LOG"
log '$ sudo mdadm --create /dev/md1 --level=5 --raid-devices=3 '"${PARTS[2]} ${PARTS[3]} ${PARTS[4]}"
yes | sudo -n mdadm --create /dev/md1 --level=5 --raid-devices=3 "${PARTS[2]}" "${PARTS[3]}" "${PARTS[4]}" 2>&1 | tee -a "$LOG"
sleep 2
log '$ cat /proc/mdstat'
cat /proc/mdstat 2>&1 | tee -a "$LOG"
log '$ sudo mdadm --detail /dev/md0 | head -25; sudo mdadm --detail /dev/md1 | head -25'
sudo -n mdadm --detail /dev/md0 2>&1 | head -25 | tee -a "$LOG"
sudo -n mdadm --detail /dev/md1 2>&1 | head -25 | tee -a "$LOG"
log '$ sudo mkfs.ext4 -F /dev/md0; sudo mkfs.ext4 -F /dev/md1'
sudo -n mkfs.ext4 -F /dev/md0 2>&1 | tail -8 | tee -a "$LOG"
sudo -n mkfs.ext4 -F /dev/md1 2>&1 | tail -8 | tee -a "$LOG"
sudo -n mkdir -p /mnt/my_raid1 /mnt/my_raid5
sudo -n mount /dev/md0 /mnt/my_raid1
sudo -n mount /dev/md1 /mnt/my_raid5
echo "RAID1 test $(date)" | sudo -n tee /mnt/my_raid1/test.txt >/dev/null
echo "RAID5 test $(date)" | sudo -n tee /mnt/my_raid5/test.txt >/dev/null
log '$ df -h /mnt/my_raid1 /mnt/my_raid5'
df -h /mnt/my_raid1 /mnt/my_raid5 2>&1 | tee -a "$LOG"
log '$ sudo blkid /dev/md0 /dev/md1'
sudo -n blkid /dev/md0 /dev/md1 2>&1 | tee -a "$LOG"
U0=$(sudo -n blkid -s UUID -o value /dev/md0)
U1=$(sudo -n blkid -s UUID -o value /dev/md1)
sudo -n cp -a /etc/fstab /root/backup-fstab-lab8
echo "UUID=$U0  /mnt/my_raid1  ext4  defaults  0  2" | sudo -n tee -a /etc/fstab >/dev/null
echo "UUID=$U1  /mnt/my_raid5  ext4  defaults  0  2" | sudo -n tee -a /etc/fstab >/dev/null
log '$ echo "UUID='"$U0"'  /mnt/my_raid1  ext4  defaults  0  2" | sudo tee -a /etc/fstab'
log '$ echo "UUID='"$U1"'  /mnt/my_raid5  ext4  defaults  0  2" | sudo tee -a /etc/fstab'
log '$ tail -n 4 /etc/fstab'
tail -n 4 /etc/fstab 2>&1 | tee -a "$LOG"
log '$ sudo umount /mnt/my_raid1 /mnt/my_raid5; sudo mount -a'
sudo -n umount /mnt/my_raid1 /mnt/my_raid5
sudo -n mount -a 2>&1 | tee -a "$LOG"
log '$ findmnt /mnt/my_raid1 /mnt/my_raid5; sudo findmnt --verify'
findmnt /mnt/my_raid1 /mnt/my_raid5 2>&1 | tee -a "$LOG"
sudo -n findmnt --verify 2>&1 | tee -a "$LOG" || true
log '$ df -h /mnt/my_raid1 /mnt/my_raid5; cat /proc/mdstat'
df -h /mnt/my_raid1 /mnt/my_raid5 2>&1 | tee -a "$LOG"
cat /proc/mdstat 2>&1 | tee -a "$LOG"
log '$ sudo cat /mnt/my_raid1/test.txt; sudo cat /mnt/my_raid5/test.txt'
sudo -n cat /mnt/my_raid1/test.txt 2>&1 | tee -a "$LOG"
sudo -n cat /mnt/my_raid5/test.txt 2>&1 | tee -a "$LOG"
printf '%s\n' "${DEVS[@]}" > "$W/raid_devs.txt"
printf '%s\n' "${PARTS[@]}" >> "$W/raid_devs.txt"
