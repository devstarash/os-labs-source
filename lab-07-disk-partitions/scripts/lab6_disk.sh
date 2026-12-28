#!/bin/bash
# ЛР 6: разделы, файловая система ext4, монтирование по UUID, /etc/fstab.
set -eu
export PATH="/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin"
L="$HOME/labs/lab-07-disk-partitions"
W="$L/work"
mkdir -p "$W"
IMG="$W/disk1.img"
MNT=/mnt/mydisk
LOG="$L/logs/01_lab6_session.log"
: > "$LOG"
log() { echo "$@" | tee -a "$LOG"; }
log '$ # Подготовка образа виртуального диска (вместо добавления диска в UTM)'
truncate -s 256M "$IMG"
log "truncate -s 256M $IMG"
DEV=$(sudo -n losetup -f --show "$IMG")
log "sudo losetup -f --show $IMG -> $DEV"
log '$ sudo fdisk -l '"$DEV"
sudo -n fdisk -l "$DEV" 2>&1 | tee -a "$LOG"
log '$ printf "o\nn\np\n1\n\n\nw\n" | sudo fdisk '"$DEV"
printf 'o\nn\np\n1\n\n\nw\n' | sudo -n fdisk "$DEV" 2>&1 | tee -a "$LOG"
sudo -n partx -u "$DEV" 2>&1 | tee -a "$LOG" || true
sudo -n udevadm settle 2>&1 | tee -a "$LOG" || true
PART="${DEV}p1"
log '$ sudo fdisk -l '"$DEV"
sudo -n fdisk -l "$DEV" 2>&1 | tee -a "$LOG"
log '$ ls -l '"$PART"
ls -l "$PART" 2>&1 | tee -a "$LOG"
log '$ sudo mkfs.ext4 -F '"$PART"
sudo -n mkfs.ext4 -F "$PART" 2>&1 | tail -20 | tee -a "$LOG"
log '$ sudo mkdir -p '"$MNT"
sudo -n mkdir -p "$MNT"
log '$ sudo mount '"$PART $MNT"
sudo -n mount "$PART" "$MNT"
log '$ echo "Учебный файл ЛР6 $(date)" | sudo tee /mnt/mydisk/test.txt'
echo "Учебный файл ЛР6 $(date)" | sudo -n tee "$MNT/test.txt" >/dev/null
log '$ df -h '"$MNT"
df -h "$MNT" 2>&1 | tee -a "$LOG"
log '$ ls -la '"$MNT"
ls -la "$MNT" 2>&1 | tee -a "$LOG"
log '$ sudo blkid '"$PART"
sudo -n blkid "$PART" 2>&1 | tee -a "$LOG"
log '$ sudo blkid -s UUID -o value '"$PART"
UUID=$(sudo -n blkid -s UUID -o value "$PART" 2>&1 | tee -a "$LOG")
log "UUID раздела: $UUID"
sudo -n cp -a /etc/fstab /root/backup-fstab-lab6
LINE="UUID=$UUID  $MNT  ext4  defaults  0  2"
echo "$LINE" | sudo -n tee -a /etc/fstab >/dev/null
log "\$ echo '$LINE' | sudo tee -a /etc/fstab"
log '$ tail -n 3 /etc/fstab'
tail -n 3 /etc/fstab 2>&1 | tee -a "$LOG"
log '$ sudo umount '"$MNT"
sudo -n umount "$MNT"
log '$ sudo mount -a   # проверка автоподключения по fstab (эмуляция этапа загрузки)'
sudo -n mount -a 2>&1 | tee -a "$LOG"
log '$ findmnt '"$MNT"
findmnt "$MNT" 2>&1 | tee -a "$LOG"
log '$ sudo findmnt --verify'
sudo -n findmnt --verify 2>&1 | tee -a "$LOG" || true
log '$ df -h '"$MNT"
df -h "$MNT" 2>&1 | tee -a "$LOG"
log '$ sudo cat /mnt/mydisk/test.txt'
sudo -n cat "$MNT/test.txt" 2>&1 | tee -a "$LOG"
# сохранить факты для отчёта
echo "$DEV $PART $UUID" > "$W/lab6_info.txt"

# Проверка очистки выполняется отдельно скриптом cleanup, чтобы снимки оставались после монтирования
