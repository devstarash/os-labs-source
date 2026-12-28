#!/usr/bin/env bash
# Самостоятельный вариант ЛР №01: две пары файлов, проверка копий и вывод числа пар.
set -euo pipefail
umask 077
base="$HOME/bash-dpo/lab-01"
mkdir -p -- "$base/project"/{src,data,reports}
cd -- "$base"

# Пара 1: исходный файл с пробелом в имени и его копия
printf '%s\n' 'Учебные данные' > "project/data/список узлов.txt"
if ! cp -- "project/data/список узлов.txt" "project/reports/copy.txt"; then
    printf 'ОШИБКА: не удалось создать копию copy.txt\n' >&2
    exit 1
fi

# Пара 2 (самостоятельная часть): второй файл и его копия
printf '%s\n' 'Учебные данные 2' > "project/data/список серверов 2.txt"
if ! cp -- "project/data/список серверов 2.txt" "project/reports/copy2.txt"; then
    printf 'ОШИБКА: не удалось создать копию copy2.txt\n' >&2
    exit 1
fi

printf 'Каталог: %s\n' "$PWD"
printf 'Обычных файлов: '
find project -type f -printf '.' | wc -c

pairs=0
check_pair() {
    local original="$1" copy="$2"
    if [ ! -f "$original" ]; then
        printf 'ОШИБКА: отсутствует оригинал %s\n' "$original" >&2
        exit 1
    fi
    if [ ! -f "$copy" ]; then
        printf 'ОШИБКА: отсутствует копия %s\n' "$copy" >&2
        exit 1
    fi
    if cmp -s -- "$original" "$copy"; then
        printf 'Пара %d (%s): Копия совпадает с оригиналом\n' "$((pairs+1))" "$(basename "$original")"
    else
        printf 'ОШИБКА: файлы отличаются: %s и %s\n' "$original" "$copy" >&2
        exit 1
    fi
    pairs=$((pairs+1))
}
check_pair "project/data/список узлов.txt" "project/reports/copy.txt"
check_pair "project/data/список серверов 2.txt" "project/reports/copy2.txt"
printf 'Проверено пар: %d\n' "$pairs"
