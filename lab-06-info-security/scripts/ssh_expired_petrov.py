#!/usr/bin/env python3
# Интерактивный SSH-вход при просроченном пароле petrov (реальный pty) и смена пароля.
import os, pty, select, time, sys
LOG = os.path.expanduser('~/labs/lab-06-info-security/logs/02_expired_ssh.log')
cur = sys.argv[1] if len(sys.argv) > 1 else 'Petrov-2026-Osen'
new = sys.argv[2] if len(sys.argv) > 2 else 'Petrov-2026-New1'
argv = ['ssh', '-tt', '-o', 'StrictHostKeyChecking=no', '-o', 'UserKnownHostsFile=/dev/null',
        '-o', 'PubkeyAuthentication=no', '-o', 'PreferredAuthentications=password,keyboard-interactive',
        'petrov@127.0.0.1', 'exit']
pid, fd = pty.fork()
if pid == 0:
    os.environ['LC_ALL'] = 'C'
    os.environ['LANG'] = 'C'
    os.execvp(argv[0], argv)
out = b''
sent_new = False
sent_retype = False
sent_cur = False
password_round = 0
end = time.time() + 40
while time.time() < end:
    r, _, _ = select.select([fd], [], [], 0.2)
    if r:
        try:
            data = os.read(fd, 4096)
        except OSError:
            break
        if not data:
            break
        out += data
        low = out.lower()
        # respond based on last prompt suffix
        last = low[-200:]
        if b'retype new password' in last or b're-type new password' in last:
            if not sent_retype:
                os.write(fd, (new + '\n').encode()); sent_retype = True
        elif b'new password' in last:
            if not sent_new:
                os.write(fd, (new + '\n').encode()); sent_new = True
        elif b'current password' in last:
            if not sent_cur:
                os.write(fd, (cur + '\n').encode()); sent_cur = True
        elif b'password:' in last:
            # первичный запрос пароля SSH; при просрочке может прийти ещё раз как текущий
            password_round += 1
            os.write(fd, (cur + '\n').encode())
            out = b''  # сбросить, чтобы не сработал тот же шаблон
    wpid, status = os.waitpid(pid, os.WNOHANG)
    if wpid == pid:
        break
else:
    try: os.kill(pid, 9)
    except ProcessLookupError: pass
try: os.waitpid(pid, 0)
except ChildProcessError: pass
try: os.close(fd)
except OSError: pass
text = out.decode('utf-8', 'replace').replace('\r', '')
open(LOG, 'a', encoding='utf-8').write(text + '\n')
print(text)
