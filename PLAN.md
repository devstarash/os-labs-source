# План выполнения лабораторных работ

Дата начала: 2026-12-27
Среда: ALT Linux Workstation 11.2 (Prometheus), aarch64, UTM VM
Рабочий каталог: `/home/snd/labs`
Исходные материалы: `/home/snd/labs/os-labs-source` (не изменяются)

## 1. Результаты анализа методических материалов

Изучены все файлы репозитория `os-labs-source`:

| № | Каталог-источник | Файл | Работа | Краткое содержание требований |
|---|---|---|---|---|
| 1 | `bash_scripts` | `laboratornaya-01-bash-s-postanovkoy-zadachi.docx` | ЛР №01. Рабочий каталог и первый сценарий | Создать `~/bash-dpo/lab-01/project/{src,data,reports}`, файл с пробелом в имени, копию, проверить `cmp`, посчитать файлы, оформить `work.sh`; самостоятельная часть — второй файл и проверка 2 пар; 5 контрольных вопросов |
| 2 | `bash_scripts` | `laboratornaya-02-bash-s-postanovkoy-zadachi.docx` | ЛР №02. Потоки, переменные и окружение | Сохранить строку с `\` через `IFS= read -r`, разделить stdout/stderr, показать наследование переменной до/после `export`, перехватить код 7 без остановки сценария; самостоятельная часть — «Ошибка подключения» и «Проверка завершена»; 5 вопросов |
| 3 | `alt_packages` | `laboratornaya-rabota-5-pakety-alt.docx` | ЛР №5. Репозитории, управление пакетами и обновление ОС «Альт» | 9 заданий: снапшот/диагностика, репозитории, цикл APT, RPM и локальный пакет, обновление системы/ядра, Synaptic и Центр приложений, Flatpak, epm, итоговая проверка; 4–6+ скриншотов, сравнение способов установки |
| 4 | `systemic_processes` | `lab-7-issledovanie-sistemnykh-protsessov-linux.docx` | ЛР №7. Исследование системных процессов Linux | 5 опытов: PID/PPID и `/proc`, задания Bash (`Ctrl+Z`, `bg`, `fg`, `Ctrl+C`), сигналы STOP/CONT/TERM/KILL, CPU/nice/renice, процесс и служба systemd; таблицы наблюдений и вопросы |
| 5 | `testing_archivers` | `lab-sravnenie-arkhivatorov.docx` | ЛР. Сравнение архиваторов и алгоритмов сжатия | Набор данных, архивы tar/tar.gz/tar.bz2/tar.xz/zip/tar.zst, время создания и распаковки, размеры и коэффициент сжатия, SHA-256, атрибуты и symlink, таблица, доп. задания (уровни, защищённый ZIP), скрипт `make-report.sh` |
| 6 | `information_security` | `altsec-edu-prakticheskaya-rabota-2.docx` | Практическая работа 2. Парольная политика и вход на сервер | Кейсы 1–4 (Т1–Т10): учётные записи и ГОСТ-хеши, passwdqc/pwhistory/chage, faillock/maxlogins/Banner/TMOUT, TOTP по SSH; таблица проверки, вопросы самопроверки |
| 7 | `disk_structures` | `laboratornaya-rabota-6-faylovye-sistemy-i-diskovye-struktury.pdf` (ЛР 6) | ЛР 6. Работа с разделами, дисками и файловыми системами | Виртуальный диск, fdisk, mkfs.ext4, монтирование, UUID, запись в `/etc/fstab`, проверка после перезагрузки |
| 8 | `disk_structures` | тот же PDF (ЛР 7) | ЛР 7. Работа с логическими томами LVM | Два диска, разделы 8e, pvcreate, vgcreate my_vg, lvcreate my_lv 1G, mkfs.ext4, mount, fstab, lvextend +500M, resize2fs, df |
| 9 | `disk_structures` | тот же PDF (ЛР 8) | ЛР 8. Создание дисковых массивов mdadm | Пять дисков, разделы fd, RAID1 (md0) из 2 и RAID5 (md1) из 3, mdstat, mkfs.ext4, mount, UUID в fstab, reboot-проверка |
| 10 | `docker` | `task.md` | Docker | Установить Docker, добавить пользователя в группу docker, перезайти, `docker run -it ubuntu`, создать файл, выйти, `docker ps -a`, `docker start -ai` и убедиться в сохранности файла |
| 11 | `owncloud` | `task.md` | OwnCloud в контейнере | Развернуть облако в контейнере (официальный образы или Docker Compose: MySQL, PHP, NGINX), настроить сайт, права, модули PHP, БД и пользователя, установить ownCloud 10.13.x, проверить веб-интерфейс |
| 12 | `proxy` | `task.md` | Прокси-сервер 3proxy | Выбрать и настроить прокси, конфиг `auth none/log/proxy -p8001`, запустить, проверить смену IP и скорость скачивания `https://download.teleguide.su/download/new3/xmltv.xml.gz`, скриншот консоли прокси с адресами и скачанным файлом |
| 13 | `various_archivers` | `task.md` | Сравнение архиваторов и параллельных реализаций | Создать filezero/filernd (10×10 МБ), измерить время gzip/bzip2/xz/7z и многопоточных (pigz/pbzip2/pixz/7z -mmt), сравнить ускорение, вывод по выбору |

## 2. План подготовки окружения

1. Проверить/установить пакеты из официальных репозиториев ALT p11:
   `pixz`, `expect`, `sshpass`, `tcb-hash-prefix-control`, `libpam-google-authenticator`, `oathtool`, `eepm`, `synaptic`, `docker-engine`, `docker-compose`, `3proxy`, `gnome-screenshot` (уже установлен).
   `util-linux`, `e2fsprogs`, `lvm2`, `mdadm`, `zip`, `unzip`, `7-zip`, `zstd`, `pigz`, `pbzip2`, `time` уже есть.
2. Настроить автоматизацию терминальных скриншотов: `kgx` + `gnome-screenshot -f` (через разрешённое имя D-Bus `org.gnome.Screenshot`), максимизация окна через `ydotool`.
3. Подготовить общие инструменты: `/home/snd/labs/tools/make_shot.sh`, `/home/snd/labs/tools/render_log.sh`, шаблон отчёта.
4. Переключить apt на неинтерактивный режим только в автоматизации; в учебных заданиях фиксировать план изменений без `-y` там, где это требует методичка.

## 3. План по лабораторным работам

Для каждой работы создаётся каталог `/home/snd/labs/<номер-имя>/` с `report.md`, `report.docx`, `screenshots/`, `scripts/`, `logs/`. Все команды выполняются реально, вывод сохраняется в `logs/`, снимки экрана делаются реально (`gnome-screenshot`), скриншоты нумеруются и подписываются.

1. **lab-01-bash-workdir** — создать `example.sh`, `work.sh`, выполнить, проверить 2/4 файла, отказ (отсутствующая копия), исправить, снять 2–3 скриншота; ответить на 5 вопросов.
2. **lab-02-bash-streams** — создать `example.sh`, `work.sh`, проверить потоки, `read -r`, export, код 7, «Проверка завершена», перенаправления `>file 2>&1` и `2>&1 >file`; 2–3 скриншота; 5 вопросов.
3. **lab-03-alt-packages** — выполнить 9 заданий (снапшот отметить как отсутствие GUI VirtualBox — зафиксировать; локальный RPM собрать самостоятельно через `rpmbuild` или взять `rpm`-файл из кеша/собрать простой пакет); установить/удалить neofetch (или замену), Synaptic и Центр приложений (скриншоты), Flatpak+Flathub VLC (скриншот окна), epm (скриншот), сравнить состояние пакетов; 6+ скриншотов.
4. **lab-04-processes** — выполнить 5 опытов в одном Bash-сценарии/сессии (фоновый sleep, задания, сигналы, yes/nice/renice, systemd-journald), зафиксировать таблицы и реальные PID/STAT/время, 4–5 скриншотов.
5. **lab-05-archivers-compare** — сгенерировать набор данных (~30–40 МБ), создать 6 архивов, измерить `/usr/bin/time`, распаковать, проверить `sha256sum -c`, сравнить права/symlink, дополнительные уровни и защищённый ZIP (пароль через интерактив/`zip -P` с фиктивным паролем в логе), `make-report.sh`; 4–5 скриншотов.
6. **lab-06-info-security** — адаптировать стенд «srv+ws» на одну ВМ (localhost, 127.0.0.1; отметить ограничение), выполнить кейсы 1–4 с бэкапами PAM, проверить `tcb-hash-prefix`, пароли, историю, chage, faillock, maxlogins, Banner/TMOUT, TOTP через SSH; заполнить таблицу Т1–Т10, ответить на 5 вопросов; 5–6 скриншотов.
7. **lab-07-disk-partitions** — использовать loop-устройство `/dev/loopN` (файл-образ 256 МБ) вместо добавления диска в UTM; fdisk, mkfs.ext4, mount, blkid, fstab, `mount -a`/`findmnt --verify` (перезагрузка не выполняется — фиксируется ограничение), df; 3–4 скриншота; очистка после проверки.
8. **lab-08-lvm** — два loop-диска по 1.2 ГБ, разделы 8e, pvcreate/vgcreate/lvcreate 1G, mkfs.ext4, mount, fstab, lvextend +500M, resize2fs, df; 3–4 скриншота; очистка.
9. **lab-09-raid** — пять loop-дисков по 256 МБ, разделы fd, mdadm RAID1 и RAID5, mdstat, mkfs.ext4, mount, blkid, fstab, проверка; 3–4 скриншота; очистка.
10. **lab-10-docker** — установить docker-engine и docker-compose, включить службу, добавить snd в docker, выполнить `docker run -it ubuntu` через pty, создать файл, `docker ps -a`, `docker start -ai` с проверкой файла; 3–4 скриншота.
11. **lab-11-owncloud** — Docker Compose: nginx + php-fpm (7.4) + mariadb, скачать ownCloud 10.13.2, настроить nginx (`root`, `index.php`, `php-fpm.sock`, rewrite), права, модули PHP, БД, установку завершить через веб-интерфейс (chromium) либо CLI occ; скриншот веб-интерфейса/страницы входа ownCloud и `docker ps`; 4–5 скриншотов.
12. **lab-12-proxy** — установить 3proxy из репозитория ALT (aarch64; x64 zip несовместим — отметить), конфиг `auth none`, `log`, `proxy -p8001`, запустить, проверить curl через прокси, скачать xmltv.xml.gz (если URL недоступен — зафиксировать точную ошибку и проверить на альтернативном URL), скриншот лога 3proxy и файла; браузер chromium с прокси и 2ip.ru; 3–4 скриншота.
13. **lab-13-archivers-parallel** — `dd` filezero/filernd по 100 МБ, замерить gzip/pigz, bzip2/pbzip2, xz/pixz, 7z/7zz (-mmt=on/off), zstd, вычислить ускорение, оформить таблицу, 3–4 скриншота.

## 4. Порядок выполнения и фиксация

- Вести `PROGRESS.md` после каждого этапа/лабы.
- Промежуточные логи хранить в `logs/` соответствующей лабы; скрипты — в `scripts/`.
- Отчёт каждой лабы: `report.md` (источник) → `pandoc report.md -o report.docx` с проверкой вложенных изображений и таблиц.
- Ограничения среды (отсутствие второго узла сети, недоступность внешнего URL, отказ от перезагрузки, отсутствие VirtualBox GUI/снапшота, локальный прокси не меняет внешний IP) честно фиксировать в отчётах и в `SUMMARY.md`.
- После всех работ проверить каждый отчёт на соответствие методичке, создать `SUMMARY.md`.

## 5. Критерии готовности

- 13 каталогов лабораторных работ, в каждом `report.md`, `report.docx`, `screenshots/`, `scripts/`, `logs/`.
- Все скриншоты реальные, пронумерованы и подписаны.
- Все команды выполнены в ВМ, логи отражают реальные выводы.
- `PLAN.md`, `PROGRESS.md`, `SUMMARY.md` заполнены и актуальны.
