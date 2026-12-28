# Лабораторная работа 8. Создание дисковых массивов посредством mdadm

**ФИО:** студент (автоматизированное выполнение)  
**Группа:** —  
**Дата:** 27.12.2026  
**ОС:** ALT Linux Workstation 11.2 (Prometheus), aarch64

## 1. Название лабораторной работы

Создание дисковых массивов RAID посредством `mdadm` (RAID 1 и RAID 5 из разделов дисков, файловая система ext4, монтирование по UUID через `/etc/fstab`).

## 2. Цель работы

Получить практические навыки по созданию RAID-массивов на базе разделов дисков: подготовка разделов, создание RAID 1 (`/dev/md0`) и RAID 5 (`/dev/md1`) утилитой `mdadm`, создание файловых систем, монтирование и автоматическое подключение через `/etc/fstab`.

## 3. Задание

1. Восстановить состояние системы из снимка.
2. Добавить пять виртуальных жёстких дисков.
3. Установить `mdadm` (проверить `rpm -qa | grep mdadm`).
4. Просмотреть диски (`fdisk -l`).
5. На каждом диске создать первичный раздел с типом **fd (Linux RAID autodetect)**.
6. Создать RAID 1 массив `/dev/md0` из `/dev/sdb1`, `/dev/sdc1` (`mdadm --create /dev/md0 --level=1 --raid-devices=2 ...`).
7. Создать RAID 5 массив `/dev/md1` из `/dev/sdd1`, `/dev/sde1`, `/dev/sdf1` (`--level=5 --raid-devices=3`).
8. Проверить состояние `cat /proc/mdstat`.
9. Создать `ext4` на `/dev/md0` и `/dev/md1`, точки `/mnt/my_raid1` и `/mnt/my_raid5`, смонтировать, проверить `df -h`.
10. Получить UUID (`blkid`), прописать в `/etc/fstab` обе записи, перезагрузить и проверить (в работе — `umount`, `mount -a`, `findmnt --verify`).

## 4. Подробный ход выполнения

**Ограничения среды.** Внутри UTM нельзя добавить пять виртуальных дисков и сделать снапшот средствами гипервизора; `mdadm-4.4-alt3` уже установлен. Вместо `/dev/sdb…/dev/sdf` созданы пять loop-дисков `/dev/loop0…/dev/loop4` с файлами-образами по 256 МиБ (`work/disk1..5.img`). Перезагрузка не выполнялась; автоматическое монтирование проверено через `umount` + `mount -a` и `findmnt --verify`. Перед правкой `/etc/fstab` сохранена копия `/root/backup-fstab-lab8`.

Реальные команды и выводы (`scripts/lab8_raid.sh`, лог `logs/01_raid_session.log`):

1. На пяти дисках выполнено `printf 'o\nn\np\n1\n\n\nt\nfd\nw\n' | sudo fdisk /dev/loopN`. Fdisk сообщил: «Тип раздела 'Linux' изменен на **'Linux raid autodetect'**». `fdisk -l` показал пять разделов `/dev/loop0p1…loop4p1` размером 255M с типом `fd Автоопределение Linux raid`.
2. `sudo mdadm --create /dev/md0 --level=1 --raid-devices=2 /dev/loop0p1 /dev/loop1p1` (на вопросы о bitmap/продолжении отвечено `y`) — `mdadm: array /dev/md0 started`, metadata 1.2.
3. `sudo mdadm --create /dev/md1 --level=5 --raid-devices=3 /dev/loop2p1 /dev/loop3p1 /dev/loop4p1` — `mdadm: array /dev/md1 started`.
4. `cat /proc/mdstat`: `md1 : active raid5 loop4p1[3] loop3p1[1] loop2p1[0]`, 518144 blocks, level 5, 512k chunk, `[3/3] [UUU]`, bitmap; `md0 : active raid1 loop1p1[1] loop0p1[0]`, 260096 blocks, `[2/2] [UU]`. `mdadm --detail` подтвердил: RAID1 Array Size 260096 (254 MiB), RAID5 Array Size 518144 (506 MiB), состояние `clean`, все устройства активны.
5. `sudo mkfs.ext4 -F /dev/md0` и `/dev/md1` — созданы файловые системы ext4. UUID: **md0 `cd37478d-1901-450a-b3d1-d1599ee2c159`**, **md1 `076e9219-94f8-458f-ae96-daead18cafcd`**.
6. Созданы `/mnt/my_raid1`, `/mnt/my_raid5`, массивы смонтированы, записаны `test.txt`. `df -h`: `/dev/md0 233M 78K 216M 1% /mnt/my_raid1`, `/dev/md1 464M 141K 435M 1% /mnt/my_raid5`.
7. В `/etc/fstab` добавлены строки:
   `UUID=cd37478d-1901-450a-b3d1-d1599ee2c159  /mnt/my_raid1  ext4  defaults  0  2`
   `UUID=076e9219-94f8-458f-ae96-daead18cafcd  /mnt/my_raid5  ext4  defaults  0  2`
8. После `umount` и `mount -a` оба массива смонтированы по UUID; `findmnt --verify` — «Success, no errors or warnings detected»; `df -h`, `cat /proc/mdstat` и чтение `test.txt` с обоих массивов подтвердили работоспособность.
9. После фиксации результатов выполнен `scripts/cleanup.sh`: размонтированы точки, удалены записи из `/etc/fstab`, остановлены `/dev/md0` и `/dev/md1`, очищены superblock (`mdadm --zero-superblock`), отключены пять loop-устройств и удалены образы. Проверено: `/proc/mdstat` — «unused devices: none», loop-устройства свободны, записей в fstab нет.

## 5. Использованные команды с пояснениями

| Команда | Пояснение |
|---|---|
| `truncate -s 256M diskN.img; losetup -f --show` | Создание пяти loop-дисков по 256 МиБ. |
| `fdisk /dev/loopN` (`o,n,p,1,,,t,fd,w`) | Первичный раздел и тип `fd` Linux RAID autodetect. |
| `partx -u /dev/loopN` | Обновление таблицы разделов в ядре (появление `/dev/loopNp1`). |
| `mdadm --create /dev/md0 --level=1 --raid-devices=2 ...` | Создание зеркала RAID 1 из двух разделов. |
| `mdadm --create /dev/md1 --level=5 --raid-devices=3 ...` | Создание RAID 5 из трёх разделов. |
| `cat /proc/mdstat`, `mdadm --detail /dev/md0` | Проверка состояния, размера и активных устройств массивов. |
| `mkfs.ext4 -F /dev/md0`, `/dev/md1` | Форматирование массивов в ext4. |
| `mount /dev/md0 /mnt/my_raid1`, `mount /dev/md1 /mnt/my_raid5` | Монтирование массивов. |
| `blkid /dev/md0 /dev/md1` | Получение UUID файловых систем. |
| `echo 'UUID=... /mnt/my_raid1 ext4 defaults 0 2' \| sudo tee -a /etc/fstab` | Автомонтирование по UUID. |
| `umount ...; mount -a; findmnt --verify` | Проверка fstab без перезагрузки. |
| `mdadm --stop`, `mdadm --zero-superblock`, `losetup -d` | Очистка после выполнения работы. |

## 6. Скриншоты

![Рисунок 1. Разделы типа fd, создание RAID1 /dev/md0 и RAID5 /dev/md1, состояние /proc/mdstat](screenshots/01_fd_mdadm_create.png){width=16cm}

![Рисунок 2. mdadm --detail для /dev/md0 (RAID1) и /dev/md1 (RAID5): уровень, размер, clean, активные устройства](screenshots/02_mdadm_detail.png){width=16cm}

![Рисунок 3. mkfs.ext4 на массивах, df, blkid (UUID), записи в /etc/fstab](screenshots/03_mkfs_mount_fstab.png){width=16cm}

![Рисунок 4. mount -a, findmnt --verify, df, /proc/mdstat и чтение тестовых файлов с RAID1 и RAID5](screenshots/04_mount_verify.png){width=16cm}

## 7. Пояснения и ответы на вопросы

1. **Зачем тип раздела `fd`?** Он обозначает Linux RAID autodetect и исторически используется для автоматического определения компонентов массива; в современных системах метаданные хранятся в superblock mdadm, но тип `fd` соответствует методике и выбран для всех пяти разделов.
2. **RAID 1:** зеркалирование двух дисков, ёмкость массива равна одному диску (260096 КБ ≈ 254 МиБ; `df` показывает 233M после накладных расходов ext4). Отказоустойчив к выходу из строя одного диска.
3. **RAID 5:** три диска с блочным распределением и чётностью; полезная ёмкость ≈ (N−1)·256 МиБ = 506 МиБ (518144 КБ; `df` — 464M). Выдерживает отказ одного диска.
4. **Почему в /etc/fstab используется UUID?** Имена `/dev/mdX` могут меняться при перезагрузке/сборке, а UUID файловой системы стабильно идентифицирует массив.
5. **Проверка без перезагрузки:** `umount` + `mount -a` читают те же записи `/etc/fstab`, что и загрузка; `findmnt --verify` подтвердил корректность. Реальная перезагрузка не выполнялась, чтобы не прервать автоматизированный сеанс; после проверки записи и массивы удалены, чтобы не создавать ошибок при следующем старте.
6. **Почему `mdadm` спрашивал подтверждение?** При создании на пустых разделах mdadm предлагает внутренний bitmap и спрашивает подтверждение (`Continue creating array [y/N]`); в автоматизации подано `y`, созданы массивы с metadata 1.2 и внутренним bitmap.

## 8. Вывод

В работе освоено создание программных RAID-массивов средствами `mdadm`: на пяти разделах с типом `fd` созданы RAID 1 `/dev/md0` (2 устройства, 260096 КБ, `[2/2] [UU]`) и RAID 5 `/dev/md1` (3 устройства, 518144 КБ, chunk 512k, `[3/3] [UUU]`), оба в состоянии `clean`. Созданы файловые системы ext4 с UUID `cd37478d-…` и `076e9219-…`, массивы смонтированы в `/mnt/my_raid1` (233M) и `/mnt/my_raid5` (464M), записи добавлены в `/etc/fstab`, проверены `mount -a` и `findmnt --verify` (ошибок нет), тестовые файлы читаются с обоих массивов. После фиксации результатов массивы остановлены, суперблоки очищены, loop-устройства и образы удалены, fstab восстановлен. Ограничения среды (loop-диски вместо пяти виртуальных дисков UTM, отсутствие перезагрузки) зафиксированы и компенсированы эквивалентными проверками.
