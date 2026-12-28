#!/usr/bin/env python3
# Интерактивный PTY-запуск docker run -it ubuntu и docker start -ai с проверкой файла.
import os, pty, select, time, sys

LOG = os.path.expanduser('~/labs/lab-10-docker/logs/02_interactive_container.log')
INFO = os.path.expanduser('~/labs/lab-10-docker/logs/container_id.txt')
transcript = []

def read_until(fd, marker, timeout=40, echo=True):
    data = b''
    end = time.time() + timeout
    while time.time() < end:
        r, _, _ = select.select([fd], [], [], 0.2)
        if r:
            try:
                chunk = os.read(fd, 65536)
            except OSError:
                break
            if not chunk:
                break
            data += chunk
            if marker.encode() in data.replace(b'\r', b''):
                time.sleep(0.2)
                while True:
                    r2, _, _ = select.select([fd], [], [], 0.05)
                    if not r2: break
                    try: c2 = os.read(fd, 65536)
                    except OSError: break
                    if not c2: break
                    data += c2
                break
    text = data.decode('utf-8', 'replace').replace('\r', '')
    if echo:
        transcript.append(text)
    return text

def send(fd, s):
    os.write(fd, s.encode())

def spawn(argv, title):
    global transcript
    transcript.append('\n### ' + title + '\n$ ' + ' '.join(argv) + '\n')
    pid, fd = pty.fork()
    if pid == 0:
        os.environ['TERM'] = 'xterm'
        os.execvp(argv[0], argv)
    return pid, fd

# Фаза 1: docker run -it --name lab-docker-ubuntu ubuntu
pid, fd = spawn(['docker', 'run', '-it', '--name', 'lab-docker-ubuntu', 'ubuntu'],
                'Первый запуск контейнера (docker run -it ubuntu)')
read_until(fd, '# ', 60)
send(fd, 'echo "Данные внутри контейнера" > /root/container-file.txt\n')
read_until(fd, '# ', 20)
send(fd, 'cat /root/container-file.txt\n')
read_until(fd, '# ', 20)
send(fd, 'ls -l /root/container-file.txt\n')
read_until(fd, '# ', 20)
send(fd, 'exit\n')
time.sleep(1)
try:
    os.waitpid(pid, 0)
except ChildProcessError:
    pass
try: os.close(fd)
except OSError: pass

# Получить ID контейнера
r = os.popen("docker ps -aqf name=lab-docker-ubuntu").read().strip()
open(INFO, 'w').write(r + '\n')
transcript.append('\n$ docker ps -aqf name=lab-docker-ubuntu\n' + r + '\n')
transcript.append('\n$ docker ps -a\n' + os.popen("docker ps -a --format 'table {{.ID}}\\t{{.Image}}\\t{{.Status}}\\t{{.Names}}'").read())
transcript.append('\n$ docker diff lab-docker-ubuntu\n' + os.popen("docker diff lab-docker-ubuntu").read())

# Фаза 2: docker start -ai <ID>
pid, fd = spawn(['docker', 'start', '-ai', r], 'Повторный запуск ранее созданного контейнера (docker start -ai)')
read_until(fd, '# ', 40)
send(fd, 'cat /root/container-file.txt\n')
read_until(fd, '# ', 20)
send(fd, 'ls -l /root/container-file.txt\n')
read_until(fd, '# ', 20)
send(fd, 'echo "Файл сохранён после перезапуска"\n')
read_until(fd, '# ', 20)
send(fd, 'exit\n')
time.sleep(1)
try: os.waitpid(pid, 0)
except ChildProcessError: pass
try: os.close(fd)
except OSError: pass
transcript.append('\n$ docker ps -a\n' + os.popen("docker ps -a --format 'table {{.ID}}\\t{{.Image}}\\t{{.Status}}\\t{{.Names}}'").read())
text = ''.join(transcript)
open(LOG, 'w', encoding='utf-8').write(text)
print(text)
