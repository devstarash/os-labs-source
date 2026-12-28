#!/bin/bash
# Сравнение однопоточных и многопоточных архиваторов/компрессоров (various_archivers).
set -u
BASE="$HOME/archivers-parallel"
LOG="$HOME/labs/lab-13-archivers-parallel/logs"
mkdir -p "$BASE" "$LOG"
cd "$BASE"
echo ">>> Создание тестовых файлов dd"
{
echo '$ dd if=/dev/zero of=filezero bs=10M count=10'
dd if=/dev/zero of=filezero bs=10M count=10 2>&1
echo '$ dd if=/dev/urandom of=filernd bs=10M count=10'
dd if=/dev/urandom of=filernd bs=10M count=10 2>&1
echo '$ ls -lh filezero filernd; nproc'
ls -lh filezero filernd; nproc
} > "$LOG/01_dd_files.log" 2>&1

CSV="$BASE/results.csv"
echo 'file;program;mode;threads;real_s;user_s;sys_s;size_bytes;ratio_percent' > "$CSV"
run_one() {
  local file="$1" prog="$2" mode="$3" threads="$4" cmd="$5"
  local out="out_${file}_${prog}_${mode}"
  [ "$prog" = "7z" ] && out="${out}.7z"
  rm -f "$out"
  local tf="$BASE/tmp_time.txt"
  /usr/bin/time -f '%e;%U;%S' -o "$tf" bash -c "$cmd" >/dev/null 2>&1
  local real user sys out_size ratio src_size
  IFS=';' read -r real user sys <<< "$(cat "$tf")"
  src_size=$(stat -c '%s' "$file")
  out_size=$(stat -c '%s' "$out")
  ratio=$(awk -v a="$out_size" -v s="$src_size" 'BEGIN {printf "%.2f", (a/s)*100}')
  echo "$file;$prog;$mode;$threads;$real;$user;$sys;$out_size;$ratio" >> "$CSV"
  echo "$file $prog $mode: real=$real user=$user sys=$sys size=$out_size ratio=$ratio%"
  rm -f "$out" "$tf"
}

for f in filezero filernd; do
  echo ">>> $f"
  run_one "$f" gzip single 1 "gzip -c -6 $f > out_${f}_gzip_single"
  run_one "$f" pigz multi 4 "pigz -p 4 -6 -c $f > out_${f}_pigz_multi"
  run_one "$f" bzip2 single 1 "bzip2 -c -9 $f > out_${f}_bzip2_single"
  run_one "$f" pbzip2 multi 4 "pbzip2 -p4 -9 -c $f > out_${f}_pbzip2_multi"
  run_one "$f" xz single 1 "xz -c -6 $f > out_${f}_xz_single"
  run_one "$f" pixz multi 4 "pixz $f out_${f}_pixz_multi"
  run_one "$f" 7z single 1 "7z a -t7z -mmt=off out_${f}_7z_single.7z $f"
  run_one "$f" 7z multi 4 "7z a -t7z -mmt=on out_${f}_7z_multi.7z $f"
  run_one "$f" zstd single 1 "zstd -T1 -q -f -o out_${f}_zstd_single $f"
  run_one "$f" zstd multi 4 "zstd -T4 -q -f -o out_${f}_zstd_multi $f"
done
echo ">>> Готово: $CSV"
