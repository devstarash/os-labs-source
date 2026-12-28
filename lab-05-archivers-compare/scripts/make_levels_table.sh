#!/bin/bash
set -eu
B="$HOME/archive-lab"
{
echo 'Формат   Уровень  Байт       Время_с  Файл'
for spec in 'gzip:1:fast:gz:gzip-1' 'gzip:9:max:gz:gzip-9' 'xz:0:fast:xz:xz-0' 'xz:9:max:xz:xz-9' 'zstd:1:fast:zst:zstd-1' 'zstd:19:max:zst:zstd-19'; do
  IFS=: read -r alg lvl tag ext tf <<< "$spec"
  f="$B/archives/test-data-${tag}.tar.${ext}"
  sz=$(stat -c '%s' "$f"); tm=$(grep -oP '(?<=Время: )[0-9.]+' "$B/results/time-level-$tf.txt")
  printf '%-8s %-8s %-10s %-8s %s\n' "$alg" "$lvl" "$sz" "$tm" "$(basename "$f")"
done
} > "$B/results/levels-table.txt"
cat "$B/results/levels-table.txt"
