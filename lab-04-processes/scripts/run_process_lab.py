#!/usr/bin/env python3
# Интерактивный PTY-драйвер для реального выполнения опытов с заданиями Bash.
import os, pty, select, time, re, sys, signal

LOG = os.path.expanduser('~/labs/lab-04-processes/logs/01_session.log')
transcript = bytearray()
fd = None

def drain(timeout=0.3):
    out = b''
    end = time.time() + timeout
    while time.time() < end:
        r, _, _ = select.select([fd], [], [], 0.05)
        if r:
            try:
                data = os.read(fd, 65536)
            except OSError:
                break
            if not data:
                break
            out += data
            end = time.time() + 0.15
    transcript.extend(out)
    return out.decode('utf-8', 'replace')

def read_until(marker=b'__PROMPT__ ', timeout=15):
    data = b''
    end = time.time() + timeout
    while time.time() < end:
        r, _, _ = select.select([fd], [], [], 0.1)
        if r:
            try:
                chunk = os.read(fd, 65536)
            except OSError:
                break
            if not chunk:
                break
            data += chunk
            transcript.extend(chunk)
            if marker in data:
                # прочитать возможный остаток
                data += drain(0.1).encode()
                return data.decode('utf-8', 'replace')
    return data.decode('utf-8', 'replace')

def send(s, wait=True, marker=b'__PROMPT__ ', timeout=15):
    os.write(fd, s.encode())
    if wait:
        return read_until(marker, timeout)
    return ''

def cmd(s, timeout=20):
    return send(s + '\n', True, b'__PROMPT__ ', timeout)

pid, fd = pty.fork()
if pid == 0:
    os.environ['TERM'] = 'xterm-256color'
    os.environ['PS1'] = '__PROMPT__ '
    os.environ['HISTFILE'] = '/dev/null'
    os.execvpe('bash', ['bash', '--norc', '--noprofile', '-i'], os.environ)

try:
    read_until(b'__PROMPT__ ', 10)
    cmd("export PS1='__PROMPT__ '; stty echo; cd ~; mkdir -p ~/lab-processes; cd ~/lab-processes")
    cmd('cat /etc/os-release')
    cmd('echo "PID оболочки: $$"')
    cmd('ps -p $$ -o pid,ppid,user,tty,stat,comm')
    print('=== PREP OK ===')

    # ОПЫТ 1
    cmd('sleep 7200 &')
    cmd('pid_sleep=$!; echo "PID sleep: $pid_sleep"')
    cmd('ps -p "$$,$pid_sleep" -o pid,ppid,user,tty,stat,etime,time,args')
    cmd('ps -ef --forest | grep -E "bash|sleep" | grep -v grep | head -12')
    cmd('ps -p $$ -o pid,ppid,comm')
    cmd('p=$$; while [ "$p" -gt 1 ]; do ps -p $p -o pid,ppid,comm --no-headers; p=$(ps -p $p -o ppid= | tr -d " "); done; ps -p 1 -o pid,ppid,comm --no-headers')
    cmd('grep -E "^(Name|State|Pid|PPid|Uid|Threads):" "/proc/$pid_sleep/status"')
    cmd('tr "\\0" " " < "/proc/$pid_sleep/cmdline"; echo')
    cmd('readlink "/proc/$pid_sleep/exe"')
    print('=== EXP1 OK ===')

    # ОПЫТ 2
    os.write(fd, b'sleep 7200\n')
    time.sleep(0.7)
    os.write(fd, b'\x1a')   # Ctrl+Z
    out = read_until(b'__PROMPT__ ', 10)
    cmd('jobs -l')
    jobs_out = cmd('jobs -l')
    m = re.search(r'\[(\d+)\][^\n]*(?:Stopped|Остановлен)[^\n]*sleep 7200', jobs_out)
    n = m.group(1) if m else '2'
    pids = re.findall(r'\[%s\]\S*\s+(\d+)\s' % n, jobs_out)
    pid_job = pids[0] if pids else ''
    print('JOB', n, pid_job, repr(jobs_out[-300:]))
    cmd(f'bg %{n}')
    cmd('jobs -l')
    cmd(f'ps -p {pid_job} -o pid,ppid,stat,args')
    os.write(fd, f'fg %{n}\n'.encode())
    time.sleep(0.7)
    os.write(fd, b'\x03')  # Ctrl+C
    out = read_until(b'__PROMPT__ ', 10)
    cmd('jobs -l')
    cmd(f'ps -p {pid_job} -o pid,stat,args')
    print('=== EXP2 OK ===', n, pid_job)

    # ОПЫТ 3
    cmd('ps -p "$pid_sleep" -o pid,ppid,stat,etime,time,args')
    cmd('kill -STOP "$pid_sleep"')
    cmd('ps -p "$pid_sleep" -o pid,stat,args')
    cmd('kill -CONT "$pid_sleep"')
    cmd('ps -p "$pid_sleep" -o pid,stat,args')
    cmd('kill -TERM "$pid_sleep"')
    cmd('wait "$pid_sleep"; echo "Код ожидания: $?"')
    cmd('ps -p "$pid_sleep" -o pid,stat,args')
    cmd('test -d "/proc/$pid_sleep" && echo "Есть" || echo "Нет"')
    cmd('sleep 7200 &')
    cmd('pid_force=$!')
    cmd('kill -KILL "$pid_force"')
    cmd('wait "$pid_force"; echo "Код ожидания: $?"')
    print('=== EXP3 OK ===')

    # ОПЫТ 4
    cmd('sleep 7200 &')
    cmd('pid_idle=$!')
    cmd('yes > /dev/null &')
    cmd('pid_cpu=$!')
    cmd('top -b -n 2 -d 1 -p "$pid_idle,$pid_cpu" | tail -n 14')
    cmd('renice -n 10 -p "$pid_cpu"')
    cmd('ps -p "$pid_idle,$pid_cpu" -o pid,ni,pri,stat,pcpu,time,comm')
    cmd('top -b -n 2 -d 1 -p "$pid_idle,$pid_cpu" | tail -n 14')
    cmd('nice -n 5 sleep 7200 &')
    cmd('pid_nice=$!')
    cmd('ps -p "$pid_idle,$pid_nice" -o pid,ni,stat,comm')
    cmd('kill -TERM "$pid_idle" "$pid_cpu" "$pid_nice"')
    cmd('wait "$pid_idle" "$pid_cpu" "$pid_nice"; echo "wait_rc=$?"')
    cmd('jobs -l')
    print('=== EXP4 OK ===')

    # ОПЫТ 5
    cmd('ps -p 1 -o pid,ppid,comm,args')
    cmd('systemctl get-default')
    cmd('systemctl show systemd-journald.service -p ActiveState -p MainPID')
    cmd('systemctl status systemd-journald.service --no-pager | head -n 14')
    cmd('mp=$(systemctl show systemd-journald.service -p MainPID --value); ps -p "$mp" -o pid,ppid,user,stat,args')
    cmd('jobs -l')
    cmd('exit')
    print('=== DONE ===')
finally:
    os.close(fd)
    with open(LOG, 'wb') as f:
        f.write(bytes(transcript))
