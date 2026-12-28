# Лабораторная работа. Развёртывание облачного сервиса ownCloud в контейнерах Docker

**ФИО:** студент (автоматизированное выполнение)  
**Группа:** —  
**Дата:** 27.12.2026  
**ОС:** ALT Linux Workstation 11.2 (Prometheus), aarch64; Docker 29.10.1, Docker Compose 5.8.1

## 1. Название лабораторной работы

Развёртывание облачного сервиса ownCloud внутри контейнера (Docker Compose: NGINX + PHP-FPM 7.4 + MariaDB/MySQL, ownCloud 10.13.2).

## 2. Цель работы

Научиться разворачивать облачный сервис в контейнерах: подобрать/собрать образы с СУБД MySQL, PHP 7.x и NGINX, настроить веб-сервер и права, скачать и распаковать дистрибутив ownCloud, установить необходимые модули PHP, создать базу данных и пользователя, выполнить установку ownCloud и проверить работу веб-интерфейса.

## 3. Задание

1. Найти на Docker Hub подходящий образ (MySQL, PHP 7.x, NGINX) или использовать вариант с Docker Compose.
2. Настроить веб-сайт: создать папку, конфигурацию NGINX (`root`, `index.php`, сокет/адрес php-fpm), права на папки.
3. Скачать и распаковать архив ownCloud (`owncloud-10.13.2.tar.bz2`).
4. Установить необходимые модули PHP (curl, gd, intl, mbstring, xml, zip, pdo_mysql, pgsql и др.), увеличить `max_input_time` и `max_execution_time` до 3600.
5. Создать БД, пользователя и настроить права.
6. Добавить rewrite-правила (`.well-known`, `try_files`, `index.php`) для устранения ошибок 404/504.
7. Выполнить установку ownCloud, проверить веб-интерфейс и отсутствие ошибок; сделать скриншоты.

## 4. Подробный ход выполнения

**Выбор решения.** Официальный образ `owncloud/server` использует Apache, поэтому для выполнения требования NGINX + PHP-FPM 7.x + MySQL выбран вариант **Docker Compose** с тремя сервисами: `db` (`mariadb:10.6`, MySQL-совместимая СУБД), `php` (собственный образ на базе `php:7.4-fpm`), `web` (`nginx:alpine`). Файлы проекта: `compose/docker-compose.yml`, `compose/php/Dockerfile`, `compose/php/owncloud.ini`, `compose/nginx/owncloud.conf`; общий каталог сайта `compose/www/owncloud`.

**1. Дистрибутив и права.** Скачан `https://download.owncloud.com/server/stable/owncloud-10.13.2.tar.bz2` (58 587 102 байта), распакован в `compose/www/owncloud` (`version.php`: `10.13.2`). Владелец файлов — uid/gid 33 (`www-data` в контейнере; на хосте gid 33 — `rpminst`), права `u+rwX,g+rX,o+rX`; создан `data/`, каталог `config/` доступен для записи владельцу 33.

**2. Сборка PHP 7.4-FPM.** В `Dockerfile` базовый образ `php:7.4-fpm` (Debian 11 bullseye) переключён на `archive.debian.org` (bullseye после LTS), установлены пакеты разработки и расширения: `gd` (freetype/jpeg), `intl`, `mbstring`, `pdo_mysql`, `mysqli`, `pdo_pgsql`, `pgsql`, `zip`, `bz2`, `exif`, `opcache`, `bcmath`, `xml`; в образ уже входили `curl`, `dom`, `fileinfo`, `json`, `libxml`, `openssl`, `SimpleXML`, `PDO`, `xmlwriter`, `zlib`. В `owncloud.ini`: `max_input_time=3600`, `max_execution_time=3600`, `memory_limit=512M`, `upload_max_filesize=512M`. Образ `compose-php` успешно собран (`logs/01_build.log`). Проверка `php -m` в контейнере подтвердила модули: bz2, curl, exif, gd, intl, mbstring, pdo_mysql, pdo_pgsql, pgsql, xml, zip (PHP 7.4.33).

**3. СУБД.** В `docker-compose.yml` для `mariadb:10.6` заданы переменные `MARIADB_DATABASE=owncloud`, `MARIADB_USER=owncloud`, `MARIADB_PASSWORD=owncloudpass`, `MARIADB_ROOT_PASSWORD=rootpass`; том `db_data`. После запуска проверено: `mariadb -uowncloud -powncloudpass -e 'SHOW DATABASES'` показывает базу `owncloud`, пользователь `owncloud@localhost` работает, права выданы через образ (пользователь имеет доступ к своей БД).

**4. NGINX и rewrite.** `compose/nginx/owncloud.conf`: `root /var/www/owncloud; index index.php index.html;` `client_max_body_size 512M`; в `location /` добавлены rewrite-правила из методички: `/.well-known/host-meta` → `/public.php?service=host-meta`, `host-meta.json`, `carddav` → `/remote.php/carddav/`, `caldav` → `/remote.php/caldav/`, `/core/doc/.../` → `index.html`, `try_files $uri $uri/ /index.php`. PHP-локация передаёт запросы на `php:9000` (php-fpm), `SCRIPT_FILENAME $document_root$fastcgi_script_name`, `PATH_INFO`. При первой проверке `/index.php/login` давал 404 — причина: `try_files $uri =404;` проверял файл с PATH_INFO (`/index.php/login`); исправлено на `try_files $fastcgi_script_name =404;`, после чего страница входа открылась. `nginx -t` — «syntax is ok, test is successful».

**5. Запуск и установка.** `docker compose up -d` запустил `oc-db`, `oc-php`, `oc-nginx` (порт `8080->80`). Установка выполнена консолью ownCloud от `www-data`: `docker exec -u www-data oc-php php occ maintenance:install --database=mysql --database-host=db --database-name=owncloud --database-user=owncloud --database-pass=owncloudpass --admin-user=admin --admin-pass=... --data-dir=/var/www/owncloud/data` → **«ownCloud was successfully installed»**. `occ status`: `installed: true`, `first_install_version: 10.13.2.3`, `versionstring: 10.13.2`, `edition: Community`; `occ user:list` — пользователь `admin`.

**6. Проверка работы.** `curl` на `/`: HTTP **302** → `/index.php/login`; с `-L`: **HTTP 200**, размер 10 379 байт (страница входа ownCloud). `/.well-known/caldav` → 302 `Location: .../remote.php/caldav/`, `/.well-known/carddav` → 302 `.../remote.php/carddav/`. Авторизация `admin` проверена через WebDAV: `PROPFIND /remote.php/dav/files/admin/` с `Depth: 1` → **HTTP 207**, XML `multistatus` (1835 байт). В логе nginx запросы `/index.php/login` → 200, ошибок 404/504 нет. Открыт графический Chromium с `http://127.0.0.1:8080/`: отображается страница входа ownCloud (логотип, поля Username/Password, кнопка Login) — снимок рис. 2.

## 5. Использованные команды с пояснениями

| Команда | Пояснение |
|---|---|
| `curl -L -o owncloud-10.13.2.tar.bz2 https://download.owncloud.com/server/stable/owncloud-10.13.2.tar.bz2` | Загрузка дистрибутива ownCloud 10.13.2. |
| `tar xjf owncloud-10.13.2.tar.bz2 -C www` | Распаковка архива в `compose/www/owncloud`. |
| `chown -R 33:33 www/owncloud; chmod ...` | Права владельца www-data (uid 33) для PHP-FPM. |
| `docker compose build` | Сборка образа `compose-php` с PHP 7.4-FPM и модулями из Dockerfile. |
| `docker compose up -d` | Запуск MariaDB, PHP-FPM и NGINX. |
| `docker exec oc-php php -m` | Проверка установленных модулей PHP. |
| `docker exec oc-db mariadb ... -e 'SHOW DATABASES'` | Проверка созданной БД `owncloud` и пользователя. |
| `docker exec oc-nginx nginx -t` | Проверка синтаксиса конфигурации NGINX. |
| `docker exec -u www-data oc-php php occ maintenance:install ...` | Установка ownCloud и создание администратора/конфига. |
| `curl -sS -D - http://127.0.0.1:8080/` | Проверка редиректа на `/index.php/login`. |
| `curl -sS -L ... /` | Проверка HTTP 200 и загрузки страницы входа. |
| `curl -I .../.well-known/caldav` | Проверка rewrite-правила (302 на remote.php/caldav). |
| `curl -u admin:... -X PROPFIND ... /remote.php/dav/files/admin/` | Проверка авторизации и работы ownCloud по WebDAV (HTTP 207). |
| `chromium --new-window http://127.0.0.1:8080/` | Открытие веб-интерфейса ownCloud в браузере. |

## 6. Скриншоты

![Рисунок 1. Docker Compose: контейнеры oc-db, oc-php, oc-nginx, модули PHP 7.4, БД owncloud, occ status](screenshots/01_compose_ps_modules.png){width=16cm}

![Рисунок 2. Веб-интерфейс ownCloud: страница входа http://127.0.0.1:8080/index.php/login в Chromium](screenshots/02_owncloud_login.png){width=16cm}

![Рисунок 3. Установка ownCloud 10.13.2 через occ: «ownCloud was successfully installed», статус installed:true](screenshots/03_occ_install.png){width=16cm}

![Рисунок 4. Проверка HTTP: 302 на /, 200 на странице входа, rewrite .well-known/caldav и carddav, PROPFIND 207, nginx -t](screenshots/04_http_check.png){width=16cm}

## 7. Ответы на контрольные вопросы и пояснения

1. **Почему выбран Docker Compose, а не один готовый образ?** Готовый `pensiero/nginx-php-mysql` не проверялся и может быть только amd64; Compose позволяет точно выполнить требования (NGINX + PHP 7.4-FPM + MySQL-совместимая MariaDB), настроить `root`, `index.php`, php-fpm и rewrite-правила, а также воспроизводимо собрать PHP-модули.
2. **Зачем указывать `root`, `index.php` и php-fpm в NGINX?** `root /var/www/owncloud` задаёт каталог сайта, `index index.php` — индексный файл, передача PHP в `php:9000` через fastcgi с `SCRIPT_FILENAME` обеспечивает исполнение PHP-FPM; без этого PHP-страницы отдавались бы как текст или 404/502.
3. **Какие модули PHP установлены?** В контейнере подтверждены bz2, curl, exif, gd, intl, mbstring, pdo_mysql, pdo_pgsql, pgsql, xml, zip (а также встроенные dom, fileinfo, json, openssl, SimpleXML, PDO, zlib). В `owncloud.ini` заданы `max_input_time=3600`, `max_execution_time=3600`.
4. **Как устранена ошибка 404?** В PHP-локации NGINX `try_files $uri =404` проверял путь с PATH_INFO (`/index.php/login`); заменено на `try_files $fastcgi_script_name =404` после `fastcgi_split_path_info`, поэтому `/index.php/login` корректно передаётся в `index.php`, и страница входа возвращает 200.
5. **Как созданы БД и пользователь?** Переменными окружения образа MariaDB (`MARIADB_DATABASE=owncloud`, `MARIADB_USER=owncloud`, `MARIADB_PASSWORD=owncloudpass`); проверено `SHOW DATABASES` (база `owncloud`) и подключением пользователя `owncloud@localhost`. Права предоставлены образу при инициализации; в `config/config.php` ownCloud записал параметры подключения (`dbhost=db`, `dbname=owncloud`, `dbtype=mysql`).
6. **Почему оставлены контейнеры запущенными?** Для подтверждения работы сервиса и возможности проверки; `docker compose ps` показывает `oc-db`, `oc-php`, `oc-nginx` в состоянии Up, порт 8080 проброшен.

## 8. Вывод

В ходе работы развёрнут облачный сервис ownCloud 10.13.2 в Docker Compose из трёх контейнеров: MariaDB 10.6 (СУБД MySQL-совместимая), PHP 7.4-FPM (модули gd, intl, mbstring, pdo_mysql, pgsql, zip и др., увеличенные таймауты) и NGINX (root `/var/www/owncloud`, index.php, fastcgi на php:9000, rewrite-правила `.well-known`, `try_files`). Дистрибутив скачан и распакован, права владельца 33:33 настроены, база `owncloud` и пользователь созданы и проверены. Установка through `occ` завершилась сообщением «ownCloud was successfully installed», статус `installed: true`, версия 10.13.2. Веб-интерфейс проверен: `/` → 302 на `/index.php/login`, страница входа — HTTP 200 (10 379 байт), `.well-known/caldav/carddav` дают корректные 302, WebDAV PROPFIND под admin — HTTP 207, `nginx -t` успешен; ошибка 404 после исправления `try_files` отсутствует. В Chromium открыта и снята реальная страница входа ownCloud. Все этапы задания (настройка сайта, архив, модули, БД/пользователь, установка) выполнены и подтверждены логами и скриншотами.
