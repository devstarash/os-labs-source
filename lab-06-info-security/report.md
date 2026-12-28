# Практическая работа 2. Парольная политика и вход на сервер

**ФИО:** студент (автоматизированное выполнение)  
**Группа:** —  
**Дата:** 27.12.2026  
**ОС:** ALT Linux Workstation 11.2 (Prometheus), aarch64

## 1. Название лабораторной работы

Парольная политика и вход на сервер. Реализация требований оператора ГИС «Электронный дневник» к идентификации и аутентификации (Т1–Т10).

## 2. Цель работы

Реализовать на сервере требования оператора ГИС «Электронный дневник» к идентификации и аутентификации (таблица 2.1 методических рекомендаций) и подтвердить выполнение каждого требования командой или записью журнала: персональные учётные записи и хеширование по ГОСТ Р 34.11-2012 (Т1, Т2), требования к паролю, неповторяемость и срок действия (Т3–Т5), блокирование после неуспешных попыток, ограничение сеансов, предупреждение и тайм-аут (Т6–Т9), двухфакторный вход администратора по SSH (Т10).

## 3. Задание

Выполнить кейсы 1–4 методических указаний:

1. **Кейс 1 (Т1, Т2):** группы `teachers` и `admins`, переключение `control tcb-hash-prefix` на `gost_yescrypt`, создание учётных записей `ivanov`, `petrov`, `smirnov`, проверка уникальности UID, алгоритма хеширования и запрета чтения `/etc/tcb`.
2. **Кейс 2 (Т3–Т5):** настройка `/etc/passwdqc.conf` (`min=disabled,disabled,12,12,12`, `enforce=everyone`), проверка `pwqcheck`, отказ слабого пароля, `pam_pwhistory` с историей 5 паролей, `chage -M 90 -m 1 -W 7`, проверка просроченного пароля по SSH.
3. **Кейс 3 (Т6–Т9):** `faillock` (deny=5, fail_interval=900, unlock_time=900), блокировка после 5 неудач, `maxlogins 2` для `@teachers`, `Banner /etc/issue.net`, `TMOUT=900` в `/etc/profile.d/zz-tmout.sh`.
4. **Кейс 4 (Т10):** `pam_google_authenticator` для группы `admins`, `KbdInteractiveAuthentication yes`, TOTP-секрет для `smirnov`, вход по паролю и коду, отказ при неверном коде, вход `ivanov` без кода.

В конце заполнить таблицу проверки Т1–Т10 и ответить на вопросы самопроверки.

## 4. Подробный ход выполнения

**Адаптация стенда.** По методичке требуется два узла: `srv` (Альт Сервер 11.1) и `ws` (клиент ALT 11.x). В наличии одна ВМ ALT Workstation 11.2, поэтому оба узла смоделированы на одном хосте: `srv` = `127.0.0.1`, клиент SSH — локальный `ssh`/`chromium`-независимый клиент. Все проверки выполнялись реально по SSH на `127.0.0.1`; адрес источника в `faillock` — `127.0.0.1` (аналог `ws`). Вместо отсутствующего пользователя `user`, созданного при установке, для сравнения алгоритма использован пользователь `snd` (`passwd -S snd` → yescrypt). Пакеты `tcb-hash-prefix-control`, `passwdqc-utils`, `libpam-google-authenticator`, `oathtool`, `sshpass`, `expect` установлены. Перед изменениями выполнена резервная копия `/root/backup-m2` из пяти объектов (`pam.d`, `passwdqc.conf`, `security`, `login.defs`, `sshd_config`); для безопасности запущен root-сторож `scripts/pam_watchdog.sh`, автоматически восстанавливающий PAM/SSH по файлу-флагу `ROLLBACK`.

### Кейс 1. Т1, Т2 — учётные записи и ГОСТ-хеширование

- Созданы группы `teachers` и `admins` (`groupadd`), проверено `getent group teachers admins`.
- `control tcb-hash-prefix help` показал доступные алгоритмы, среди них `gost_yescrypt: prefix=$gy$ count=8`. Выполнено `control tcb-hash-prefix gost_yescrypt`; `control tcb-hash-prefix` → `gost_yescrypt`. В строке `pam_tcb` появился `prefix=$gy$ count=8`.
- Созданы пользователи: `useradd -c "Иванов И. И." -G teachers ivanov`, `useradd -c "Петров П. П." -G teachers petrov`, `useradd -c "Смирнов С. С." -G admins,wheel smirnov`. `getent passwd` показал UID 1001, 1002, 1003; `cut -d: -f3 /etc/passwd | sort | uniq -d` пуст (дубликатов UID нет); `id smirnov` — группы `admins(1002), wheel(10)`.
- Пароли заданы длиной ≥16 символов: `ivanov`, `petrov`, `smirnov` — `passwd` завершился «all authentication tokens updated successfully».
- `passwd -S ivanov` → **«Password set, gost-yescrypt encryption.»**; `passwd -S snd` → «Password set, yescrypt encryption.» (пользователь, созданный при установке, остался на yescrypt). `su - ivanov -c "ls /etc/tcb"` → «Отказано в доступе» (код 2).

### Кейс 2. Т3–Т5 — сложность, история и срок действия

- В `/etc/passwdqc.conf` заменены строки: `min=disabled,disabled,12,12,12`, `enforce=everyone` (проверено `grep -E '^(min|enforce)='`).
- `echo "Kolokol2026" | pwqcheck -1 config=/etc/passwdqc.conf` → **Bad passphrase (too short)** (rc=1); `Kolokol-2026-Zima` → **OK** (rc=0); `Kolokolchik2026` → **Bad passphrase (not enough different characters or classes)** (rc=1).
- Попытка сменить пароль `ivanov` на слабый `Kolokol2026` через `passwd` отклонена: «Weak password: too short. Try again.» (rc=1); затем установлен пароль, удовлетворяющий Т3 (`Novyy-2026-Zima`), — успешно.
- Создана группа `pw_users`, в неё добавлены `ivanov`, `petrov`, `smirnov`; `install -Dm0660 -gpw_users /dev/null /etc/security/opasswd`; `chgrp pw_users /etc/security && chmod g+w /etc/security`; `ls -l /etc/security/opasswd` → `-rw-rw---- 1 root pw_users`. В `/etc/pam.d/system-auth-local-only` после `pam_passwdqc` добавлены строки `password [success=1 default=ignore] pam_succeed_if.so quiet user notingroup pw_users uid ne 0` и `password required pam_pwhistory.so use_authtok enforce_for_root remember=5 retry=3`.
- Выполнены две смены пароля `ivanov` (`Tretiy-2026-Zima`, затем `Chetvertyy-2026-Zima`) — обе успешны. Попытка вернуть прежний пароль (`Novyy-2026-Zima`) отклонена: **«Password has been already used. Choose another.»**, `passwd: Authentication token manipulation error.` (rc=1). `/etc/security/opasswd` имеет размер 239 байт, владелец `root:pw_users`.
- `chage -M 90 -m 1 -W 7 ivanov` и `petrov`; `chage -l petrov`: минимальное число дней **1**, максимальное **90**, предупреждение **7** дней.
- `chage -d 2026-01-01 petrov` (пароль просрочен); вход по SSH `petrov@127.0.0.1` показал «You are required to change your password immediately (password expired). WARNING: Your password has expired. You must change your password now and login again! Changing password for petrov.»; в интерактивном сеансе задан новый пароль `Zima-2027-Sneg17` (первый вариант `Petrov-2026-New1` отклонён как «is based on the old one»), после чего соединение закрылось. Повторный вход с новым паролем успешен (`LOGIN_OK`, `petrov`).

### Кейс 3. Т6–Т9 — блокировка, сеансы, предупреждение, тайм-аут

- В `/etc/security/faillock.conf` добавлены `deny = 5`, `fail_interval = 900`, `unlock_time = 900` (проверено `grep -Ev '^#|^$'`).
- В `/etc/pam.d/system-auth-local-only` стек `auth` приведён к виду:
  `auth required pam_faillock.so preauth` → `auth sufficient pam_tcb.so shadow fork nullok` → `auth [default=die] pam_faillock.so authfail` → `auth required pam_deny.so`; стек `account`: `account required pam_faillock.so` → `account required pam_tcb.so shadow fork`. В `system-auth-use_first_pass-local-only` аналогично вокруг `pam_tcb.so ... use_first_pass`. (Строка `pam_deny.so` требуется, чтобы после провала `sufficient`-модуля аутентификация гарантированно завершалась отказом; при успехе `pam_tcb` флаг `sufficient` немедленно завершает стек успехом.)
- Выполнены 5 неуспешных SSH-попыток `ivanov` с неверными паролями: все 5 вернули exit=255. После пятой неудачи вход с верным паролем также отклонён (`Permission denied`, rc=255). `sudo faillock --user ivanov` показал **5 записей** с типом RHOST и источником **127.0.0.1** (даты 11:58:12–11:58:27). В журнале: `pam_faillock(sshd:auth): Consecutive login failures for user ivanov account temporarily locked`. После `sudo faillock --user ivanov --reset` список пуст, вход с верным паролем снова успешен (`LOGIN_OK`, ivanov).
- Создан `/etc/security/limits.d/50-teachers.conf`: `@teachers - maxlogins 2`; `grep -rl pam_limits /etc/pam.d/` показал `/etc/pam.d/system-auth-common` (включается в сессию) и `runuser`. Открыты два одновременных интерактивных SSH-сеанса `petrov` (с TTY, `who` показывает `petrov pts/1` и `petrov pts/3`); третья попытка отклонена: **«There were too many logins for 'petrov'.»**, код 254.
- `Banner /etc/issue.net` добавлен в `/etc/openssh/sshd_config`, `/etc/issue.net` содержит предупреждение «ГИС «Электронный дневник». Доступ только для уполномоченных пользователей. Действия пользователей регистрируются.»; `sshd -t` без ошибок, служба перезапущена. При SSH-входе баннер выводится до запроса пароля, после входа выводится `Last login: Sun Dec 27 11:59:36 2026 from 127.0.0.1` (отдельного `pam_lastlog` в PAM нет — строку выводит sshd).
- Создан `/etc/profile.d/zz-tmout.sh` с `TMOUT=900`, `readonly TMOUT`, `export TMOUT`, права 755. В интерактивном SSH-сеансе `ivanov`: `echo $TMOUT` → **900**; `TMOUT=0` → `-bash: TMOUT: переменная только для чтения`.

### Кейс 4. Т10 — двухфакторный вход администратора по SSH

- Установлены `libpam-google-authenticator` и `oathtool` (проверено `rpm -q`).
- Для `smirnov`: `google-authenticator -t -d -f -r 3 -R 30 -w 3 -C` создал `/home/smirnov/.google_authenticator` (права `-r-------- smirnov smirnov`, 135 байт), в первой строке — секрет Base32; в отчёт секрет не включён, для генерации кода использован `oathtool --totp -b "$SECRET"`.
- `/etc/pam.d/sshd` изменён: вместо `pam_userpass` + `common-login-use_first_pass` добавлено `auth include common-login`, затем `auth [success=1 default=ignore] pam_succeed_if.so quiet user notingroup admins` (пропуск проверки кода для пользователей вне `admins`) и `auth required pam_google_authenticator.so`; account/password/session — `include common-login`.
- В `/etc/openssh/sshd_config` добавлено `KbdInteractiveAuthentication yes`; `sshd -t` успешен, служба перезапущена, `sshd -T` показал `usepam yes`, `passwordauthentication yes`, `kbdinteractiveauthentication yes`.
- Проверка `smirnov` по SSH (keyboard-interactive): запрос `Password:` и `Verification code:`. С неверным кодом `000000` — код возврата **255** (вход не выполнен); в журнале `sshd(pam_google_auth): Invalid verification code for smirnov`. С корректным кодом из `oathtool` — `TOTP_LOGIN_OK`, `smirnov`, код 0; в журнале `Accepted google_authenticator for smirnov` и `Accepted keyboard-interactive/pam for smirnov from 127.0.0.1`. Пользователь `ivanov` (не в группе `admins`) вошёл по паролю без кода: `IVANOV_WITHOUT_CODE_OK`, `ivanov`.

### Возврат стенда

После фиксации результатов выполнено восстановление из `/root/backup-m2` (флаг `ROLLBACK`, `scripts/pam_watchdog.sh`): восстановлены `/etc/pam.d`, `/etc/security`, `/etc/passwdqc.conf`, `/etc/login.defs`, `/etc/openssh/sshd_config`; удалены `/etc/issue.net`, `/etc/profile.d/zz-tmout.sh`, `/etc/security/limits.d/50-teachers.conf`, группа `pw_users`. Проверено: `system-auth-local-only` и `/etc/pam.d/sshd` в исходном виде, `/etc/security/opasswd` отсутствует, `/etc/security` снова `root:root 755`, `sshd -t` и вход `ivanov` работают; записи fstab от предыдущих работ отсутствуют. Учётные записи `ivanov`, `petrov`, `smirnov` сохранены (согласно примечанию методички модули 3/4 используют их); `faillock` очищен.

## 5. Использованные команды с пояснениями

| Команда | Пояснение |
|---|---|
| `cp -a /etc/pam.d /etc/passwdqc.conf /etc/security /etc/login.defs /etc/openssh/sshd_config /root/backup-m2/` | Резервная копия изменяемых файлов (5 объектов). |
| `groupadd teachers; groupadd admins; useradd -G ...` | Создание групп и персональных учётных записей. |
| `control tcb-hash-prefix gost_yescrypt` | Переключение алгоритма хеширования новых паролей на ГОСТ Р 34.11-2012 (gost-yescrypt). |
| `passwd -S ivanov`, `passwd -S snd` | Проверка алгоритма хеширования пароля. |
| `pwqcheck -1 config=/etc/passwdqc.conf` | Проверка сложности пароля по правилам passwdqc. |
| `pam_pwhistory.so ... remember=5 retry=3` | Запрет повторного использования 5 последних паролей. |
| `chage -M 90 -m 1 -W 7`, `chage -d`, `chage -l` | Срок действия, минимальный срок, предупреждение и просрочка пароля. |
| `pam_faillock.so preauth/sufficient/authfail`, `pam_deny.so` | Учёт неудачных попыток и блокировка после 5 попыток. |
| `faillock --user ivanov`, `faillock --user ivanov --reset` | Просмотр и сброс счётчика неудачных попыток. |
| `echo '@teachers - maxlogins 2' \| tee /etc/security/limits.d/50-teachers.conf` | Ограничение числа одновременных сеансов для группы teachers. |
| `Banner /etc/issue.net` | Вывод предупреждения до аутентификации. |
| `printf 'TMOUT=900\nreadonly TMOUT\nexport TMOUT\n' > /etc/profile.d/zz-tmout.sh` | Автоматическое завершение неактивной оболочки через 15 минут. |
| `google-authenticator -t -d -f -r 3 -R 30 -w 3 -C` | Создание TOTP-секрета для smirnov. |
| `pam_google_authenticator.so`, `KbdInteractiveAuthentication yes` | Двухфакторная проверка кода для группы admins. |
| `oathtool --totp -b "$SECRET"` | Генерация одноразового кода TOTP. |
| `sshpass`/PTY `ssh` | Автоматизированные реальные SSH-входы (успешные и неуспешные). |

## 6. Скриншоты

![Рисунок 1. Кейс 1: группы, переключение gost_yescrypt, учётные записи, passwd -S (gost-yescrypt/yescrypt), запрет /etc/tcb](screenshots/01_case1_accounts.png){width=16cm}

![Рисунок 2. Кейс 2: passwdqc, pwqcheck (отказ/принятие), отказ слабого пароля, pwhistory, chage -l petrov](screenshots/02_case2_policy.png){width=16cm}

![Рисунок 3. Кейс 2: просроченный пароль petrov по SSH, смена пароля и успешный вход с новым паролем](screenshots/03_case2_expired_ssh.png){width=16cm}

![Рисунок 4. Кейс 3 (Т6): faillock.conf, PAM-стек, 5 неудач, блокировка верного входа, 5 записей 127.0.0.1, journal, reset и восстановление входа](screenshots/04_case3_faillock.png){width=16cm}

![Рисунок 5. Кейс 3 (Т7–Т9): maxlogins 2 для teachers и отказ третьего сеанса, баннер, Last login, TMOUT=900 и readonly](screenshots/05_case3_sessions_banner_tmout.png){width=16cm}

![Рисунок 6. Кейс 4 (Т10): smirnov с неверным кодом (rc=255) и верным кодом (TOTP_LOGIN_OK), запись журнала google_authenticator](screenshots/06_case4_totp.png){width=16cm}

## 7. Таблица проверки Т1–Т10 и ответы на вопросы

| № | Требование | Команда/проверка | Подтверждение (фактический вывод) |
|---|---|---|---|
| Т1 | Персональные учётные записи, уникальные UID | `getent passwd ivanov petrov smirnov`; `cut -d: -f3 /etc/passwd \| sort \| uniq -d` | UID 1001, 1002, 1003; дубликатов нет |
| Т2 | Хеши по ГОСТ Р 34.11-2012 | `control tcb-hash-prefix gost_yescrypt`; `passwd -S ivanov` | `gost_yescrypt`; `Password set, gost-yescrypt encryption.` |
| Т3 | Пароль ≥12 символов, ≥3 классов, включая root | `pwqcheck`; `passwd` со слабым паролем | `Bad passphrase (too short)` / `Bad passphrase (not enough different characters or classes)`; `Weak password: too short`; сильный принят |
| Т4 | Не повторять 5 последних паролей | `pam_pwhistory`; попытка вернуть прежний пароль | `Password has been already used. Choose another.` (rc=1) |
| Т5 | Срок 90 дней, смена не чаще 1/сутки, предупреждение 7 дней | `chage -l petrov`; `chage -d 2026-01-01 petrov`; SSH | min=1, max=90, warn=7; «Your password has expired… must change»; вход с новым паролем |
| Т6 | 5 неудач за 15 минут → блокировка на 15 минут | 5 неудачных SSH; `faillock --user ivanov`; `journalctl` | 5 записей RHOST 127.0.0.1; верный пароль отклонён; журнал: `account temporarily locked`; после `--reset` вход OK |
| Т7 | Не более 2 одновременных сеансов у teachers | `50-teachers.conf`; три SSH-сеанса petrov с TTY | `who` — 2 сеанса petrov; третий: `There were too many logins for 'petrov'.` (rc=254) |
| Т8 | Предупреждение до входа, сведения о предыдущем входе | `Banner /etc/issue.net`; SSH-вход | Выведен текст баннера; `Last login: Sun Dec 27 11:59:36 2026 from 127.0.0.1` |
| Т9 | Завершение оболочки после 15 минут неактивности | `/etc/profile.d/zz-tmout.sh`; SSH: `echo $TMOUT; TMOUT=0` | `TMOUT=900`; `-bash: TMOUT: переменная только для чтения` |
| Т10 | Двухфакторный вход администратора по SSH (пароль + TOTP) | `pam_google_authenticator`, `KbdInteractiveAuthentication yes`; SSH smirnov; ivanov | smirnov: неверный код rc=255, `Invalid verification code`; верный код — `TOTP_LOGIN_OK`, `Accepted google_authenticator`; ivanov — вход без кода |

**Ответы на вопросы для самопроверки:**

1. **Почему после переключения `tcb-hash-prefix` хеш пароля пользователя `user` не изменился и что нужно сделать для Т2?** Переключение меняет алгоритм только для **вновь устанавливаемых** паролей; уже сохранённый хеш остаётся прежним (у `snd` — `yescrypt`, у созданного после переключения `ivanov` — `gost-yescrypt`). Для выполнения Т2 всем пользователям нужно сменить пароль (`passwd`) после переключения; в работе это подтверждено разницей `passwd -S ivanov`/`passwd -S snd`.
2. **Какой риск создаёт способ настройки `pam_pwhistory` из руководства и как его оценить?** Он даёт группе `pw_users` право записи в `/etc/security` (`chmod g+w`) и доступ к `/etc/security/opasswd`. Это позволяет членам группы изменять файлы политики безопасности и читать/подменять хеши истории паролей — недопустимо в многопользовательской ИС; в учебной работе риск зафиксирован, после выполнения стенд восстановлен.
3. **Почему в стеке auth `pam_tcb` получил флаг `sufficient` и что будет, если оставить `required`?** При успешной проверке пароля `sufficient` немедленно возвращает успех и пропускает `pam_faillock authfail` и `pam_deny`. Если оставить `required`, после успешного `pam_tcb` стек продолжит выполняться, дойдёт до `pam_deny` (или учтёт неверный результат в faillock) и отклонит даже правильный вход.
4. **Чем блокирование `passwd -l` отличается от `chage -E 0` для пользователя, входящего по ключу SSH?** `passwd -l` блокирует только пароль (хеш пароля), поэтому вход по ключу SSH может остаться возможным. `chage -E 0` устанавливает дату истечения учётной записи; проверка account-фазы PAM (при `UsePAM yes`, как в ALT) отклоняет все способы входа, включая ключевой SSH.
5. **Почему двухфакторный вход по TOTP зависит от синхронизации времени и какая мера курса это обеспечивает?** TOTP-код вычисляется из секрета и текущего 30-секундного интервала времени; расхождение часов сервера и генератора больше окна (±1 шаг) приводит к отказу. Меру обеспечивает синхронизация времени по NTP (в ALT — служба `chronyd`/`chronyc tracking`), общая для сервера и клиента; в однохостовом стенде время естественно синхронизировано.

## 8. Вывод

Выполнены все четыре кейса и подтверждены требования Т1–Т10: созданы персональные учётные записи с уникальными UID и хешированием `gost-yescrypt`; настроены passwdqc (12 символов, 3 класса, enforce=everyone), история из 5 паролей с реальным отказом повторного, срок действия 90/1/7 дней с проверкой просроченного пароля по SSH; faillock после 5 неудач блокирует вход (5 записей с 127.0.0.1, журнал фиксирует временную блокировку, `--reset` восстанавливает вход); `maxlogins 2` ограничивает сеансы teachers (третий отклонён); баннер выводится до входа, Last login — после; `TMOUT=900` защищён от изменения (`readonly`); TOTP для администратора `smirnov` работает (неверный код отклонён, верный принят, ivanov входит без кода). Зафиксированный риск групповой записи в `/etc/security` оценён; после работы PAM/SSH/security восстановлены из резервной копии, стенд возвращён в рабочее состояние. Адаптация двухузлового стенда на одну ВМ (localhost) и замена `passwd -S user` на `passwd -S snd` описаны в отчёте.
