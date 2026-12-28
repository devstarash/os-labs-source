#!/usr/bin/env python3
# Создание и проверка защищённого паролем ZIP через интерактивный pty.
# Пароль генерируется случайно и не сохраняется в отчёт/логи.
import os, pty, select, time, secrets, sys

BASE = os.path.expanduser('~/archive-lab')
LOG = os.path.expanduser('~/labs/lab-05-archivers-compare/logs/08_protected_zip.log')
os.makedirs(os.path.join(BASE, 'restore', 'protected-zip'), exist_ok=True)
pw = secrets.token_urlsafe(12)

def run_pty(argv, responses, timeout=30):
    pid, fd = pty.fork()
    if pid == 0:
        os.chdir(BASE)
        os.execvp(argv[0], argv)
    out = b''
    end = time.time() + timeout
    idx = 0
    while time.time() < end:
        r, _, _ = select.select([fd], [], [], 0.1)
        if r:
            try:
                data = os.read(fd, 4096)
            except OSError:
                break
            if not data:
                break
            out += data
            text = out.decode('utf-8', 'replace')
            for pat, resp in responses:
                if pat in text and pat not in getattr(run_pty, '_sent', set()):
                    if not hasattr(run_pty, '_sent'):
                        run_pty._sent = set()
                    if pat not in run_pty._sent:
                        os.write(fd, (resp + '\n').encode())
                        run_pty._sent.add(pat)
        wpid, status = os.waitpid(pid, os.WNOHANG)
        if wpid == pid:
            break
    else:
        try: os.kill(pid, 9)
        except ProcessLookupError: pass
    try:
        _, status = os.waitpid(pid, 0)
    except ChildProcessError:
        status = 0
    try: os.close(fd)
    except OSError: pass
    if hasattr(run_pty, '_sent'):
        del run_pty._sent
    return out.decode('utf-8', 'replace'), status

log = []
log.append('$ zip -er archives/documents-protected.zip source/documents')
out, st = run_pty(['zip', '-er', 'archives/documents-protected.zip', 'source/documents'],
                  [('Enter password:', pw), ('Verify password:', pw)])
log.append(out.strip())
log.append(f'[exit={os.WEXITSTATUS(st) if os.WIFEXITED(st) else st}]')
log.append('$ unzip -l archives/documents-protected.zip | tail -n 6')
out2, st2 = run_pty(['unzip', '-l', 'archives/documents-protected.zip'], [])
lines = out2.splitlines()
log.extend(lines[:6])
log.append('...')
log.extend(lines[-4:])
log.append('$ unzip archives/documents-protected.zip -d restore/protected-zip  (пароль введён интерактивно)')
out3, st3 = run_pty(['unzip', '-o', 'archives/documents-protected.zip', '-d', 'restore/protected-zip'],
                    [('password:', pw), ('Password:', pw)])
tail = [l for l in out3.splitlines() if 'password' not in l.lower()]
log.extend(tail[-6:])
log.append(f'[exit={os.WEXITSTATUS(st3) if os.WIFEXITED(st3) else st3}]')
# проверить, что без пароля файл не читается
out4, st4 = run_pty(['unzip', '-p', 'archives/documents-protected.zip', 'source/documents/document_1.txt'],
                    [])
log.append('$ unzip -p archives/documents-protected.zip source/documents/document_1.txt  # без пароля')
log.append('Строки с запросом пароля: ' + str([l for l in out4.splitlines() if 'password' in l.lower() or 'парол' in l.lower()][:2]))
log.append(f'[exit={os.WEXITSTATUS(st4) if os.WIFEXITED(st4) else st4}]')
# проверить восстановленный файл
with open(os.path.join(BASE, 'restore/protected-zip/source/documents/document_1.txt'), 'r', encoding='utf-8') as f:
    log.append('Восстановленный document_1.txt (первые 2 строки): ' + ' | '.join(f.read().splitlines()[:2]))
open(LOG, 'w', encoding='utf-8').write('\n'.join(log) + '\n')
print('\n'.join(log))
