#!/bin/bash
# Генерация единого набора тестовых данных для сравнения архиваторов (ЛР).
set -eu
BASE="$HOME/archive-lab"
rm -rf "$BASE"
mkdir -p "$BASE"/{source/{documents,logs,scripts,binary,images,nested/level1/level2},archives,restore,results}
cd "$BASE"
echo ">>> Создание документов (200 шт.)"
for i in $(seq 1 200); do
  cat > "source/documents/document_${i}.txt" <<TXT
Лабораторная работа по архивированию и сжатию данных.
Номер тестового документа: $i
Операционная система: Linux.
Командная строка позволяет создавать архивы, сжимать данные
и проверять их целостность с помощью контрольных сумм.
TXT
done
echo ">>> Создание журналов (20 шт. по 1000 строк)"
for i in $(seq 1 20); do
  for j in $(seq 1 1000); do
    echo "$(date '+%F %T') INFO test-service[$j]: test message for compression experiment"
  done > "source/logs/application_${i}.log"
done
cat > source/scripts/backup.sh <<'SB'
#!/bin/bash
echo "Создание резервной копии"
date
df -h
SB
cat > source/scripts/check-network.sh <<'SN'
#!/bin/bash
ip -br a
ip route
ping -c 2 1.1.1.1
SN
chmod 755 source/scripts/*.sh
echo "Проверка вложенной структуры каталогов" > source/nested/level1/level2/deep-file.txt
ln -s ../documents/document_1.txt source/nested/link-to-document_1.txt
dd if=/dev/urandom of=source/binary/random-10M.bin bs=1M count=10 status=progress 2>/dev/null
tar -czf source/images/already-compressed.tar.gz source/documents
echo "Конфиденциальная учебная информация" > source/documents/private.txt
chmod 640 source/documents/private.txt
{
echo '$ find source -printf "%M %u:%g %10s %p\n" | head -n 30'
find source -printf '%M %u:%g %10s %p\n' | head -n 30
echo '$ du -sh source'
du -sh source
echo '$ find source -type f | wc -l'
find source -type f | wc -l
echo '$ ls -l source/nested/link-to-document_1.txt'
ls -l source/nested/link-to-document_1.txt
echo '$ ls -l source/documents/private.txt'
ls -l source/documents/private.txt
echo '$ ls -l source/scripts/'
ls -l source/scripts/
} > "$HOME/labs/lab-05-archivers-compare/logs/01_dataset.log" 2>&1
cd "$BASE/source"
find . -type f -print0 | sort -z | xargs -0 sha256sum > ../results/source.sha256
cd "$BASE"
{
echo '$ (cd source; find . -type f -print0 | sort -z | xargs -0 sha256sum > ../results/source.sha256)'
echo '$ head -n 10 results/source.sha256'
head -n 10 results/source.sha256
echo '$ wc -l results/source.sha256'
wc -l results/source.sha256
} > "$HOME/labs/lab-05-archivers-compare/logs/01b_checksums.log" 2>&1
