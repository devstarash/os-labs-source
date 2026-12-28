#!/usr/bin/env python3
# Интерактивный SSH-вход smirnov с паролем и одноразовым кодом (keyboard-interactive).
import os, pty, select, time, sys
user, password, code, cmd = sys.argv[1], sys.argv[2], sys.argv[3], sys.argv[4]
LOG = os.path.expanduser('~/labs/lab-06-info-security/logs/04_totp_ssh.log')
argv = ['ssh', '-tt', '-o', 'StrictHostKeyChecking=no', '-o', 'UserKnownHostsFile=/dev/null',
        '-o', 'PubkeyAuthentication=no', '-o', 'PreferredAuthentications=keyboard-interactive,password',
        f'{user}@127.0.0.1', cmd]
pid, fd = pty.fork()
if pid == 0:
    os.environ['LC_ALL'] = 'C'; os.environ['LANG'] = 'C'
    os.execvp(argv[0], argv)
out = b''; sent_pw = False; sent_code = False
end = time.time() + 25
while time.time() < end:
    r, _, _ = select.select([fd], [], [], 0.2)
    if r:
        try: data = os.read(fd, 4096)
        except OSError: break
        if not data: break
        out += data
        low = out.lower()
        if (b'password:' in low) and not sent_pw:
            os.write(fd, (password + '\n').encode()); sent_pw = True
        if (b'verification code' in low or b'one-time password' in low) and not sent_code:
            os.write(fd, (code + '\n').encode()); sent_code = True
    wpid, status = os.waitpid(pid, os.WNOHANG)
    if wpid == pid:
        break
else:
    try: os.kill(pid, 9)
    except ProcessLookupError: pass
try: _, status = os.waitpid(pid, 0)
except ChildProcessError: status = 0
try: os.close(fd)
except OSError: pass
text = out.decode('utf-8', 'replace').replace('\r', '')
rc = os.WEXITSTATUS(status) if os.WIFEXITED(status) else 255
line = f'\n--- ssh {user} code={code} rc={rc} ---\n' + text
open(LOG, 'a', encoding='utf-8').write(line + '\n')
print(line)
print('RESULT_RC=' + str(rc))
