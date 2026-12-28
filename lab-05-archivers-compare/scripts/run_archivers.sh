#!/bin/bash
# Основной сценарий лабораторной работы: архивирование, измерение времени,
# распаковка, проверка SHA-256, атрибутов, дополнительных уровней сжатия.
set -eu
BASE="$HOME/archive-lab"
RES="$BASE/results"
LOG="$HOME/labs/lab-05-archivers-compare/logs"
cd "$BASE"
rm -f archives/test-data.* restore -r
mkdir -p archives restore/{tar,gzip,bzip2,xz,zip,zstd}

run_timed_create() {
  local label="$1" outfile="$2"; shift 2
  /usr/bin/time -f "Формат: $label\nСоздание: %e с\nПользовательское CPU: %U с\nСистемное CPU: %S с\nМаксимальная память: %M КБ" \
    -o "$RES/time-create-$outfile.txt" "$@"
}

echo ">>> Создание архивов и измерение времени"
run_timed_create "tar" tar tar -cf archives/test-data.tar source
run_timed_create "tar.gz" gzip tar -czf archives/test-data.tar.gz source
run_timed_create "tar.bz2" bzip2 tar -cjf archives/test-data.tar.bz2 source
run_timed_create "tar.xz" xz tar -cJf archives/test-data.tar.xz source
run_timed_create "zip" zip zip -r -q archives/test-data.zip source
if tar --zstd -cf /dev/null source 2>/dev/null; then
  run_timed_create "tar.zst" zstd tar --zstd -cf archives/test-data.tar.zst source
else
  /usr/bin/time -f "Формат: tar.zst\nСоздание: %e с\nПользовательское CPU: %U с\nСистемное CPU: %S с\nМаксимальная память: %M КБ" \
    -o "$RES/time-create-zstd.txt" bash -c 'tar -cf - source | zstd -T0 -o archives/test-data.tar.zst'
fi

{
echo '=== time-create файлы ==='
cat "$RES"/time-create-*.txt
echo '=== размеры (ls -lh) ==='
ls -lh archives/test-data.*
echo '=== проверка целостности контейнеров ==='
gzip -t archives/test-data.tar.gz && echo "gzip -t: OK (rc=0)"
bzip2 -t archives/test-data.tar.bz2 && echo "bzip2 -t: OK (rc=0)"
xz -t archives/test-data.tar.xz && echo "xz -t: OK (rc=0)"
unzip -tq archives/test-data.zip && echo "unzip -t: OK (rc=0)"
zstd -t archives/test-data.tar.zst && echo "zstd -t: OK (rc=0)"
echo '=== список содержимого (первые 8 строк каждого) ==='
echo '--- tar -tf ---'; tar -tf archives/test-data.tar | head -n 8
echo '--- tar -tzf ---'; tar -tzf archives/test-data.tar.gz | head -n 8
echo '--- tar -tjf ---'; tar -tjf archives/test-data.tar.bz2 | head -n 8
echo '--- tar -tJf ---'; tar -tJf archives/test-data.tar.xz | head -n 8
echo '--- unzip -l ---'; unzip -l archives/test-data.zip | head -n 12
echo '--- tar --zstd -tf ---'; tar --zstd -tf archives/test-data.tar.zst | head -n 8
echo '=== права private.txt и symlink в tar -tvf ==='
tar -tvf archives/test-data.tar | grep -E 'private.txt|link-to-document_1.txt'
} > "$LOG/02_create_check.log" 2>&1

{
echo 'Архив;Размер_байт'
stat -c '%n;%s' archives/test-data.*
} > "$RES/archive-sizes.csv"
SOURCE_SIZE=$(du -sb source | awk '{print $1}')
{
echo 'Архив;Размер_байт;Коэффициент_сжатия_процентов'
for archive in archives/test-data.*; do
  archive_size=$(stat -c '%s' "$archive")
  ratio=$(awk -v a="$archive_size" -v s="$SOURCE_SIZE" 'BEGIN {printf "%.2f", (a / s) * 100}')
  printf '%s;%s;%s\n' "$(basename "$archive")" "$archive_size" "$ratio"
done
} > "$RES/compression-ratio.csv"
{
echo "Размер исходного каталога source (байт): $SOURCE_SIZE"
echo '=== archive-sizes.csv ==='; column -s ';' -t "$RES/archive-sizes.csv"
echo '=== compression-ratio.csv ==='; column -s ';' -t "$RES/compression-ratio.csv"
} > "$LOG/03_sizes_ratio.log" 2>&1

echo ">>> Распаковка"
run_timed_extract() {
  local label="$1" outfile="$2"; shift 2
  /usr/bin/time -f "Формат: $label\nРаспаковка: %e с\nПользовательское CPU: %U с\nСистемное CPU: %S с\nМаксимальная память: %M КБ" \
    -o "$RES/time-extract-$outfile.txt" "$@"
}
run_timed_extract "tar" tar tar -xf archives/test-data.tar -C restore/tar
run_timed_extract "tar.gz" gzip tar -xzf archives/test-data.tar.gz -C restore/gzip
run_timed_extract "tar.bz2" bzip2 tar -xjf archives/test-data.tar.bz2 -C restore/bzip2
run_timed_extract "tar.xz" xz tar -xJf archives/test-data.tar.xz -C restore/xz
run_timed_extract "zip" zip unzip -q archives/test-data.zip -d restore/zip
run_timed_extract "tar.zst" zstd tar --zstd -xf archives/test-data.tar.zst -C restore/zstd

{
echo '=== time-extract файлы ==='
cat "$RES"/time-extract-*.txt
} > "$LOG/04_extract_times.log" 2>&1

echo ">>> Проверка SHA-256"
set +e
{
for fmt in tar gzip bzip2 xz zip zstd; do
  ( cd "restore/$fmt/source" && sha256sum -c ../../../results/source.sha256 > "../../../results/sha256-$fmt.txt" 2>&1 )
  rc=$?
  total=$(wc -l < "$RES/sha256-$fmt.txt")
  ok=$(grep -c ': OK$' "$RES/sha256-$fmt.txt" || true)
  bad=$(grep -vc ': OK$' "$RES/sha256-$fmt.txt" || true)
  echo "$fmt: rc=$rc, проверено строк=$total, OK=$ok, не OK=$bad"
done
echo '=== примеры строк (tail -3) ==='
for fmt in tar gzip bzip2 xz zip zstd; do echo "--- $fmt ---"; tail -n 3 "$RES/sha256-$fmt.txt"; done
} > "$LOG/05_sha256.log" 2>&1
set -e

echo ">>> Проверка атрибутов и символических ссылок"
{
echo '=== исходный symlink ==='; ls -l source/nested/link-to-document_1.txt
for fmt in tar gzip bzip2 xz zip zstd; do
  echo "=== restore/$fmt symlink ==="
  ls -l "restore/$fmt/source/nested/link-to-document_1.txt" 2>&1 || true
  file "restore/$fmt/source/nested/link-to-document_1.txt" 2>&1 || true
done
echo '=== private.txt права ==='
ls -l source/documents/private.txt
for fmt in tar gzip bzip2 xz zip zstd; do
  ls -l "restore/$fmt/source/documents/private.txt"
done
echo '=== scripts/*.sh права ==='
ls -l source/scripts/
for fmt in tar gzip bzip2 xz zip zstd; do
  echo "--- $fmt ---"; ls -l "restore/$fmt/source/scripts/"
done
} > "$LOG/06_attributes.log" 2>&1

echo ">>> Дополнительное задание: уровни сжатия"
timecmd() { local out="$1"; shift; /usr/bin/time -f "Время: %e с\nПользовательское CPU: %U с\nСистемное CPU: %S с\nПамять: %M КБ" -o "$out" bash -c "$*"; }
timecmd "$RES/time-level-gzip-1.txt" 'tar -cf - source | gzip -1 > archives/test-data-fast.tar.gz'
timecmd "$RES/time-level-gzip-9.txt" 'tar -cf - source | gzip -9 > archives/test-data-max.tar.gz'
timecmd "$RES/time-level-xz-0.txt" 'tar -cf - source | xz -0 > archives/test-data-fast.tar.xz'
timecmd "$RES/time-level-xz-9.txt" 'tar -cf - source | xz -9 > archives/test-data-max.tar.xz'
timecmd "$RES/time-level-zstd-1.txt" 'tar -cf - source | zstd -1 -o archives/test-data-fast.tar.zst'
timecmd "$RES/time-level-zstd-19.txt" 'tar -cf - source | zstd -19 -o archives/test-data-max.tar.zst'
{
echo '=== Размеры архивов дополнительных уровней ==='
ls -lh archives/test-data-fast.* archives/test-data-max.*
echo '=== Время создания уровней ==='
for f in "$RES"/time-level-*.txt; do echo "--- $(basename "$f") ---"; cat "$f"; done
} > "$LOG/07_levels.log" 2>&1

echo ">>> Готово"
