#!/usr/bin/env bash
set -u
base="$HOME/bash-dpo/lab-02"
mkdir -p -- "$base"
cd -- "$base"
printf '%s\n' 'узел А\data' > input.txt
IFS= read -r line < input.txt
printf '%s\n' "$line" > result.txt
bash -c 'printf "готово\n"; printf "диагностика\n" >&2' > out.txt 2> err.txt
printf 'stdout: '; cat out.txt
printf 'stderr: '; cat err.txt
LAB_VALUE='локальная'
bash -c 'printf "До export: %s\n" "${LAB_VALUE-нет}"'
export LAB_VALUE
bash -c 'printf "После export: %s\n" "$LAB_VALUE"'
if bash -c 'printf "ошибка задачи\n" >&2; exit 7' > failure.out 2> failure.err; then
    rc=0
else
    rc=$?
fi
printf 'Код отказа: %s\n' "$rc"
cat failure.err
