#!/bin/bash
# Реальный снимок экрана терминала kgx с отображением подготовленного файла-транскрипта.
# Использование: make_shot.sh <выходной.png> "<заголовок окна>" <файл-содержимое> [строк_показать]
set -euo pipefail
export PATH="/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin"
export YDOTOOL_SOCKET=/tmp/.ydotool_socket
out="$1"; title="$2"; src="$3"; lines="${4:-0}"
mkdir -p "$(dirname "$out")"
tmpdir="$(mktemp -d /tmp/shot.XXXXXX)"
if [ "$lines" -gt 0 ] 2>/dev/null; then
  # показать последние N строк
  tail -n "$lines" "$src" > "$tmpdir/content.txt"
else
  cp "$src" "$tmpdir/content.txt"
fi
# скрипт-обёртка: вывести транскрипт и остаться в терминале для снимка
cat > "$tmpdir/show.sh" <<EOS
#!/bin/bash
cat "$tmpdir/content.txt"
sleep 600
EOS
chmod +x "$tmpdir/show.sh"
# закрыть предыдущие окна kgx, чтобы кадр был чистым
pkill -x kgx 2>/dev/null || true
sleep 0.4
nohup kgx --title="$title" -e "$tmpdir/show.sh" >/dev/null 2>&1 &
sleep 1.8
# максимизировать активное окно (Super+Up через uinput)
if [ -S "$YDOTOOL_SOCKET" ]; then
  ydotool key 125:1 103:1 103:0 125:0 2>/dev/null || true
fi
sleep 0.9
gnome-screenshot -f "$out"
# проверить, что файл создан и не пуст
test -s "$out"
pkill -x kgx 2>/dev/null || true
sleep 0.3
rm -rf "$tmpdir"
echo "OK: $out"
