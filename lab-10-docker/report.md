# Лабораторная работа. Установка Docker и запуск приложений в контейнерах

**ФИО:** студент (автоматизированное выполнение)  
**Группа:** —  
**Дата:** 27.12.2026  
**ОС:** ALT Linux Workstation 11.2 (Prometheus), aarch64, ядро 6.12.94-6.12-alt1

## 1. Название лабораторной работы

Установка Docker и запуск приложений в контейнерах (docker-engine, группа docker, `docker run -it ubuntu`, сохранение файла в контейнере, `docker start -ai`).

## 2. Цель работы

Установить в ОС программу Docker для запуска приложений в контейнерах, добавить пользователя в группу `docker`, проверить работу с интерактивным контейнером Ubuntu, убедиться, что созданный внутри контейнера файл сохраняется после выхода и повторного запуска контейнера.

## 3. Задание

1. Установить Docker (в методичке пример для Ubuntu; в ALT Linux — из официального репозитория ALT), выполнить шаги после установки.
2. Добавить пользователя в группу `docker` и войти в сеанс терминала заново:
   `sudo usermod -aG docker $USER`.
3. Запустить контейнер: `docker run -it ubuntu`.
4. Создать в нём файл, выйти из контейнера, запомнить ID контейнера или посмотреть `docker ps -a`.
5. Повторно запустить ранее созданный контейнер: `docker start -ai <ID>` и убедиться, что файл на месте.

## 4. Подробный ход выполнения

1. **Установка.** В официальном репозитории ALT p11 доступны пакеты `docker-engine` и `docker-compose`; они установлены через APT: `sudo apt-get install -y docker-engine docker-compose` (вместе с `docker-cli`, `containerd`, `runc`). Проверено: `docker-engine-29.10.1-alt1.aarch64`, `docker-compose-5.8.1-alt1.aarch64`, `docker-cli-29.10.1-alt1`, `containerd-2.4.3-alt1`; `docker --version` → Docker 29.10.1, `docker compose version` → 5.8.1.
2. **Служба.** `sudo systemctl enable --now docker`; `systemctl is-active docker` → `active`, `is-enabled` → `enabled`. `docker info` показал сервер 29.10.1, storage driver overlay2, 0 контейнеров/образов изначально. В логе dockerd есть предупреждение об отсутствии `nft` (используется iptables/iptables-nft fallback), на работу контейнеров это не повлияло.
3. **Группа docker.** Выполнено `sudo usermod -aG docker snd`; `getent group docker` → `docker:x:945:snd`. Текущий процесс агента не наследует новую группу, поэтому «новый сеанс» проверен через полноценный вход: `sudo -u snd bash -lc 'id; docker ps'` — в списке групп появилась `945(docker)`, `docker ps` отработал без sudo. Для всех дальнейших команд использовался этот новый сеанс (аналог повторного входа в терминал).
4. **Загрузка образа.** `docker pull ubuntu` загрузил `docker.io/library/ubuntu:latest` (Digest `sha256:a8417def…`, размер образа 121 MB на диске).
5. **Первый интерактивный запуск.** Через реальный PTY выполнен `docker run -it --name lab-docker-ubuntu ubuntu`. В приглашении `root@25a869ca983c:/#` создан файл: `echo "Данные внутри контейнера" > /root/container-file.txt`; проверено `cat` → «Данные внутри контейнера», `ls -l` → `-rw-r--r-- 1 root root 47 Dec 27 08:34 /root/container-file.txt`. Затем `exit` — контейнер остановился.
6. **Проверка после выхода.** `docker ps -aqf name=lab-docker-ubuntu` → ID **25a869ca983c**; `docker ps -a` → `25a869ca983c ubuntu Exited (0)`; `docker diff lab-docker-ubuntu` показывает `C /root`, `A /root/container-file.txt`, `A /root/.bash_history`.
7. **Повторный запуск.** Выполнено `docker start -ai 25a869ca983c`. В том же контейнере `cat /root/container-file.txt` вывел «Данные внутри контейнера», `ls -l` показал тот же файл 47 байт. Дополнительно `echo "Файл сохранён после перезапуска"` вывело строку; после `exit` — `docker ps -a`: `25a869ca983c ubuntu Exited (0)`.
8. **Итоговая проверка.** `docker inspect -f '{{.Name}} status={{.State.Status}} exit={{.State.ExitCode}} image={{.Config.Image}}' lab-docker-ubuntu` → `/lab-docker-ubuntu status=exited exit=0 image=ubuntu`; контейнер и образ сохранены для демонстрации. Служба docker активна и включена в автозагрузку.

## 5. Использованные команды с пояснениями

| Команда | Пояснение |
|---|---|
| `sudo apt-get install -y docker-engine docker-compose` | Установка Docker Engine и Compose из официального репозитория ALT p11. |
| `sudo systemctl enable --now docker` | Запуск и включение автозагрузки службы Docker. |
| `docker --version`, `docker info` | Проверка версии клиента/сервера и состояния daemon. |
| `sudo usermod -aG docker snd` | Добавление пользователя в группу docker для работы без sudo. |
| `sudo -u snd bash -lc 'id; docker ps'` | Проверка нового сеанса: в группах есть 945(docker), docker доступен без sudo. |
| `docker pull ubuntu` | Загрузка официального образа Ubuntu с Docker Hub. |
| `docker run -it --name lab-docker-ubuntu ubuntu` | Интерактивный контейнер с TTY и именем. |
| `echo "..." > /root/container-file.txt`, `cat`, `ls -l`, `exit` | Создание и проверка файла внутри контейнера, выход с остановкой контейнера. |
| `docker ps -a`, `docker ps -aqf name=...` | Просмотр всех контейнеров и получение ID контейнера. |
| `docker start -ai 25a869ca983c` | Повторный запуск остановленного контейнера с подключением ввода-вывода и TTY. |
| `docker diff lab-docker-ubuntu` | Список изменений файловой системы контейнера (добавлен container-file.txt). |
| `docker inspect -f ...` | Проверка статуса `exited`, кода выхода 0 и образа. |

## 6. Скриншоты

![Рисунок 1. Добавление snd в группу docker, новый сеанс с группой 945(docker), docker ps и docker pull ubuntu](screenshots/01_group_pull.png){width=16cm}

![Рисунок 2. docker run -it ubuntu: создание файла, проверка, exit, docker ps -a (ID 25a869ca983c, Exited 0), docker diff](screenshots/02_run_create_file.png){width=16cm}

![Рисунок 3. docker start -ai 25a869ca983c: файл container-file.txt на месте после перезапуска](screenshots/03_start_check_file.png){width=16cm}

![Рисунок 4. Итоговое состояние: docker ps -a, docker inspect (status=exited, exit=0), docker diff, images, служба docker active/enabled](screenshots/04_inspect.png){width=16cm}

## 7. Ответы на контрольные вопросы и пояснения

1. **Зачем добавлять пользователя в группу docker?** Доступ к `/var/run/docker.sock` (владелец root:docker, права 660) даёт права на управление Docker; членство в группе docker позволяет запускать `docker` без sudo. Изменение вступает в силу только в новом сеансе пользователя, поэтому проверка выполнена через новый вход (`bash -lc`), где `id` показал группу `945(docker)`.
2. **Чем отличается установка в Ubuntu из методички от ALT?** В методичке используется `docker-ce` из репозитория Docker; в ALT Linux Workstation 11.2 официальным репозиторием предоставляются `docker-engine` и `docker-compose` (версии 29.10.1 и 5.8.1), поэтому установка выполнена из штатного репозитория ALT без добавления сторонних репозиториев.
3. **Почему файл сохранился после выхода и повторного запуска?** Выход из интерактивной оболочки (`exit`) останавливает контейнер, но не удаляет его (в отличие от `docker run --rm`). Изменения записываются в слой контейнера на диске; `docker start -ai` запускает тот же контейнер с тем же ID 25a869ca983c и его файловой системой, поэтому `/root/container-file.txt` остался на месте.
4. **Что показывает `docker ps -a` и `docker diff`?** `docker ps -a` показывает остановленный контейнер со статусом `Exited (0)`; `docker diff` — изменения относительно образа: созданы `/root/container-file.txt` и `/root/.bash_history`.
5. **Почему проверка выполнена через `sudo -u snd bash -lc`?** Текущий процесс агента сохранил старый набор групп; новый login shell получает группу docker из `/etc/group`, что эквивалентно повторному входу пользователя в сеанс терминала после `usermod`.

## 8. Вывод

Docker установлен в ALT Linux из официального репозитория (`docker-engine 29.10.1`, `docker-compose 5.8.1`), служба `docker` запущена и добавлена в автозагрузку. Пользователь `snd` включён в группу `docker`, в новом сеансе `id` подтвердил группу 945(docker), и команды `docker ps`/`docker pull ubuntu` работают без sudo. Загружен образ Ubuntu, запущен интерактивный контейнер `lab-docker-ubuntu` (ID `25a869ca983c`), внутри создан файл `/root/container-file.txt` с текстом «Данные внутри контейнера», после `exit` контейнер находится в состоянии `Exited (0)`. Повторный запуск `docker start -ai 25a869ca983c` показал, что файл сохранился (47 байт, то же содержимое), `docker diff` подтвердил добавление файла, `docker inspect` — `status=exited exit=0 image=ubuntu`. Все требования задания выполнены и подтверждены реальными командами и снимками экрана.
