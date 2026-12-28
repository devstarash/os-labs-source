#!/bin/bash
# Сводная таблица измерений (формируется из реальных файлов results/).
set -eu
BASE="$HOME/archive-lab"
RES="$BASE/results"
SOURCE_SIZE=$(du -sb "$BASE/source" | awk '{print $1}')
OUT="$RES/summary-table.txt"
{
printf '%-10s %12s %8s %10s %10s %-8s %-10s %-10s\n' 'Формат' 'Байт' 'Сжатие%' 'Создание' 'Распаковка' 'SHA-256' 'Ссылка' 'Права'
for pair in 'tar:tar:tar:tar' 'tar.gz:gzip:gzip:gzip' 'tar.bz2:bzip2:bzip2:bzip2' 'tar.xz:xz:xz:xz' 'zip:zip:zip:zip' 'tar.zst:zstd:zstd:zstd'; do
  IFS=: read -r fmt tname sname linkname <<< "$pair"
  f="$BASE/archives/test-data.$fmt"
  bytes=$(stat -c '%s' "$f")
  ratio=$(awk -v a="$bytes" -v s="$SOURCE_SIZE" 'BEGIN {printf "%.2f", (a/s)*100}')
  ct=$(grep -oP '(?<=Создание: )[0-9.]+' "$RES/time-create-$tname.txt" | head -1)
  et=$(grep -oP '(?<=Распаковка: )[0-9.]+' "$RES/time-extract-$tname.txt" | head -1)
  ok=$(grep -cE ': (OK|ЦЕЛ)$' "$RES/sha256-$tname.txt" || true)
  total=$(wc -l < "$RES/sha256-$tname.txt")
  if [ "$ok" = "$total" ]; then shast="OK $ok/$total"; else shast="FAIL $ok/$total"; fi
  if [ -L "$BASE/restore/$tname/source/nested/link-to-document_1.txt" ]; then linkst="Да"; else linkst="Нет"; fi
  perm=$(stat -c '%a' "$BASE/restore/$tname/source/documents/private.txt")
  printf '%-10s %12s %8s %10s %10s %-8s %-10s %-10s\n' "$fmt" "$bytes" "$ratio" "$ct" "$et" "$shast" "$linkst" "$perm"
done
} > "$OUT"
cat "$OUT"
