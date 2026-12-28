# Лабораторная работа 7. Работа с логическими томами LVM

**ФИО:** студент (автоматизированное выполнение)  
**Группа:** —  
**Дата:** 27.12.2026  
**ОС:** ALT Linux Workstation 11.2 (Prometheus), aarch64

## 1. Название лабораторной работы

Работа с логическими томами LVM (физические тома, группа томов `my_vg`, логический том `my_lv`, расширение тома и файловой системы).

## 2. Цель работы

Получить практические навыки по работе с логическими томами в ОС «Альт»: создание PV, VG, LV, форматирование, монтирование и автоматическое монтирование через `/etc/fstab`, расширение логического тома и файловой системы.

## 3. Задание

1. Восстановить состояние системы из снимка.
2. Добавить два виртуальных жёстких диска, установить LVM (`apt-get update`, `apt-get install lvm2`).
3. Создать разделы на обоих дисках через `fdisk` с типом **8e (Linux LVM)**.
4. Создать физические тома `pvcreate /dev/sdb1 /dev/sdc1`, проверить `pvdisplay`.
5. Создать группу томов `vgcreate my_vg /dev/sdb1 /dev/sdc1`, проверить `vgdisplay`.
6. Создать логический том `lvcreate -n my_lv -L 1G my_vg`, проверить `lvdisplay`, `pvs`, `vgs`, `lvs`.
7. Отформатировать `mkfs.ext4 /dev/my_vg/my_lv`, создать `/mnt/my_lv`, смонтировать, проверить `df -h`.
8. Прописать монтирование в `/etc/fstab`, перезагрузить и убедиться (в работе — `mount -a`/`findmnt --verify`).
9. Выполнить `lvextend -L +500M /dev/my_vg/my_lv`, `resize2fs /dev/my_vg/my_lv`, проверить `df -h`.

## 4. Подробный ход выполнения

**Ограничения среды.** Внутри UTM недоступно добавление двух виртуальных дисков и снапшот средствами гипервизора; LVM-пакет уже установлен (`lvm2-2.03.30-alt1`, проверено `rpm -q lvm2`). Вместо `/dev/sdb`/`/dev/sdc` использованы два loop-диска `/dev/loop0` и `/dev/loop1` с файлами-образами по 1200 МиБ (`work/disk1.img`, `work/disk2.img`), что полностью сохраняет технологию LVM. Перезагрузка не выполнялась; автоматическое монтирование проверено через `umount` + `mount -a` и `findmnt --verify`. Перед изменением `/etc/fstab` сделана копия `/root/backup-fstab-lab7`.

Реальные команды и выводы сохранены в `logs/01_lvm_session.log` (`scripts/lab7_lvm.sh`):

1. `sudo fdisk -l` показал два диска по 1,17 GiB. На каждом выполнено `printf 'o\nn\np\n1\n\n\nt\n8e\nw\n' | sudo fdisk /dev/loopN`. В выводе fdisk: «Тип раздела 'Linux' изменен на **'Linux LVM'**». Итоговый `fdisk -l`: `/dev/loop0p1` и `/dev/loop1p1` — 1,2G, тип **8e Linux LVM**.
2. `sudo pvcreate /dev/loop0p1 /dev/loop1p1` — «Physical volume ... successfully created» для обоих. `pvdisplay` показал два новых PV по 1,17 GiB.
3. `sudo vgcreate my_vg /dev/loop0p1 /dev/loop1p1` — «Volume group "my_vg" successfully created». `vgdisplay my_vg`: VG Size **<2,34 GiB**, PE Size **4,00 MiB**, Total PE **598**, Alloc 0.
4. `sudo lvcreate -n my_lv -L 1G my_vg` — «Logical volume "my_lv" created». `lvdisplay`: LV Path `/dev/my_vg/my_lv`, LV Name `my_lv`, VG `my_vg`, LV Size **1,00 GiB**, Current LE **256**. `pvs`/`vgs`/`lvs`: PV `/dev/loop0p1` и `/dev/loop1p1` в VG `my_vg`, VSize <2,34g, VFree <1,34g, LV my_lv 1,00g.
5. `sudo mkfs.ext4 -F /dev/my_vg/my_lv` — создана ext4 (UUID `7aaa3a20-1e98-43c4-922d-8f53e7a3b990`, 262144 блока по 4k). `sudo mkdir -p /mnt/my_lv; sudo mount /dev/my_vg/my_lv /mnt/my_lv` — `df -h` показал `/dev/mapper/my_vg-my_lv 974M 284K 906M 1% /mnt/my_lv`.
6. В `/etc/fstab` добавлена строка `/dev/my_vg/my_lv  /mnt/my_lv  ext4  defaults  0  2`. После `umount` и `mount -a` `findmnt /mnt/my_lv` показал `/dev/mapper/my_vg-my_lv ext4 rw,relatime`, `findmnt --verify` — «Success, no errors or warnings detected».
7. `sudo lvextend -L +500M /dev/my_vg/my_lv`: размер изменён с **1,00 GiB (256 extents)** на **<1,49 GiB (381 extents)**. `sudo resize2fs /dev/my_vg/my_lv` (онлайн, на смонтированной ФС): файловая система увеличена до **390144 блоков (4k)**. `df -h /mnt/my_lv` показал **1,5G** (доступно 1,4G), `lvs` — LSize **<1,49g**, файл `test.txt` на томе читается.
8. После фиксации результатов выполнен `scripts/cleanup.sh`: `umount /mnt/my_lv`, удаление строки из `/etc/fstab`, `lvremove -f /dev/my_vg/my_lv`, `vgremove -f my_vg`, `pvremove` для обоих PV, `losetup -d` для loop0/loop1, удаление образов. Проверено: loop-устройства и VG/PV отсутствуют, запись в fstab удалена.

## 5. Использованные команды с пояснениями

| Команда | Пояснение |
|---|---|
| `truncate -s 1200M diskN.img; losetup -f --show` | Создание двух loop-дисков по 1,2 ГБ. |
| `fdisk /dev/loopN` (`o,n,p,1,,,t,8e,w`) | Создание раздела и установка типа 8e Linux LVM. |
| `pvcreate /dev/loop0p1 /dev/loop1p1` | Инициализация физических томов LVM. |
| `pvdisplay`, `pvs` | Просмотр физических томов. |
| `vgcreate my_vg /dev/loop0p1 /dev/loop1p1` | Создание группы томов `my_vg` из двух PV. |
| `vgdisplay my_vg`, `vgs` | Просмотр группы томов (размер, PE, свободно). |
| `lvcreate -n my_lv -L 1G my_vg` | Создание логического тома 1 GiB. |
| `lvdisplay /dev/my_vg/my_lv`, `lvs` | Просмотр логического тома. |
| `mkfs.ext4 -F /dev/my_vg/my_lv` | Форматирование тома в ext4. |
| `mount /dev/my_vg/my_lv /mnt/my_lv`, `df -h` | Монтирование и проверка размера. |
| `echo '/dev/my_vg/my_lv /mnt/my_lv ext4 defaults 0 2' \| sudo tee -a /etc/fstab` | Автомонтирование при загрузке. |
| `umount; mount -a; findmnt /mnt/my_lv; findmnt --verify` | Проверка fstab без перезагрузки. |
| `lvextend -L +500M /dev/my_vg/my_lv` | Расширение LV на 500 МиБ. |
| `resize2fs /dev/my_vg/my_lv` | Онлайн-расширение файловой системы на весь LV. |

## 6. Скриншоты

![Рисунок 1. Разделы с типом 8e Linux LVM, pvcreate/pvdisplay, vgcreate my_vg / vgdisplay](screenshots/01_fdisk_pv_vg.png){width=16cm}

![Рисунок 2. lvcreate my_lv 1G, lvdisplay, pvs/vgs/lvs](screenshots/02_lvcreate.png){width=16cm}

![Рисунок 3. mkfs.ext4, монтирование /mnt/my_lv, df, запись в fstab, mount -a, findmnt --verify](screenshots/03_mkfs_mount_fstab.png){width=16cm}

![Рисунок 4. lvextend +500M, resize2fs и df -h: размер тома увеличился с 974M до 1,5G](screenshots/04_lvextend_resize2fs.png){width=16cm}

## 7. Пояснения и ответы на вопросы

1. **Зачем тип раздела 8e?** Он маркирует раздел как Linux LVM; LVM использует раздел как физический том (метаданные PV создаются `pvcreate`).
2. **Почему LVM гибче классических разделов?** Логический том можно расширять/перераспределять между дисками группы томов без переразметки; `lvextend` + `resize2fs` увеличили том и ФС онлайн до 1,5G.
3. **PE и LE:** физический экстент (PE) по умолчанию 4 МиБ; 1 GiB = 256 LE, после +500M стало 381 LE (≈1,49 GiB). Свободный остаток VG (<1,34 GiB) позволяет дальнейшее расширение.
4. **Почему проверка выполнена через `mount -a`, а не перезагрузка?** Перезагрузка прервала бы автоматизированную сессию; `mount -a` и `findmnt --verify` проверяют ту же запись fstab, что используется при загрузке. После работы запись удалена, чтобы не было ошибки при следующем старте без loop-устройств.
5. **Что показало расширение?** LV изменился с 1,00 GiB (256 extents) на <1,49 GiB (381 extents), ФС — до 390144 блоков по 4k, `df -h` — с 974M до 1,5G; данные (test.txt) сохранились.

## 8. Вывод

В работе освоены все этапы работы с LVM: разметка двух дисков с типом 8e Linux LVM, создание PV, группы томов `my_vg` (<2,34 GiB, PE 4 МиБ, 598 PE), логического тома `my_lv` 1 GiB, форматирование ext4, монтирование в `/mnt/my_lv`, запись в `/etc/fstab` и проверка через `mount -a`/`findmnt --verify`. Выполнено расширение `lvextend -L +500M` и `resize2fs`: том вырос до <1,49 GiB, файловая система — до 390144 блоков, `df -h` показал 1,5G, файл на томе сохранился. После фиксации результатов LVM-объекты, loop-устройства и запись fstab корректно удалены; система возвращена в исходное состояние. Ограничения среды (замена двух дисков loop-устройствами, отсутствие перезагрузки) компенсированы эквивалентными проверками и зафиксированы.
