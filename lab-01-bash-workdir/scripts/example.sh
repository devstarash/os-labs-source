#!/usr/bin/env bash
set -euo pipefail
umask 077
base="$HOME/bash-dpo/lab-01"
mkdir -p -- "$base/project"/{src,data,reports}
cd -- "$base"
printf '%s\n' 'Учебные данные' > 'project/data/список узлов.txt'
cp -- 'project/data/список узлов.txt' 'project/reports/copy.txt'
printf 'Каталог: %s\n' "$PWD"
printf 'Обычных файлов: '
find project -type f -printf '.' | wc -c
if cmp -s -- 'project/data/список узлов.txt' 'project/reports/copy.txt'; then
    printf '%s\n' 'Копия совпадает с оригиналом'
else
    printf '%s\n' 'ОШИБКА: файлы отличаются' >&2
    exit 1
fi
