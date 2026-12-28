#!/usr/bin/env bash
# Собственный вариант ЛР №02: потоки, read -r, export, перехват кода 7.
set -u
base="$HOME/bash-dpo/lab-02"
mkdir -p -- "$base"
cd -- "$base"

# 1. Сохранить строку с обратной косой чертой без искажения
printf '%s\n' 'узел А\data' > input.txt
IFS= read -r line < input.txt
printf '%s\n' "$line" > result.txt

# 2. Разделить stdout и stderr
bash -c 'printf "готово\n"; printf "диагностика\n" >&2' > out.txt 2> err.txt

# 3. Показать наследование переменной до и после export
LAB_VALUE='локальная'
printf 'До export: %s\n' "$(bash -c 'printf "%s" "${LAB_VALUE-нет}"')"
export LAB_VALUE
printf 'После export: %s\n' "$(bash -c 'printf "%s" "$LAB_VALUE"')"

# 4. Перехватить ненулевой код завершения дочерней команды без остановки сценария
if bash -c 'printf "Ошибка подключения\n" >&2; exit 7' > failure.out 2> failure.err; then
    status=0
else
    status=$?
fi
printf 'status=%s\n' "$status"
printf 'failure.err: %s\n' "$(cat failure.err)"
printf 'Проверка завершена\n'
exit 0
