#!/bin/bash
# Сборка небольшого локального RPM-пакета (замена отсутствующему файлу преподавателя)
set -euo pipefail
export PATH="/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin"
BASE="$HOME/labs/lab-03-alt-packages/rpm"
rm -rf "$BASE"
mkdir -p "$BASE"/{BUILD,RPMS,SOURCES,SPECS,SRPMS}
cat > "$BASE/SPECS/lab5-demo.spec" <<'SPEC'
Name: lab5-demo
Version: 1.0
Release: alt1
Summary: Educational local package for ALT lab 5
License: GPL
Group: Development/Tools
BuildArch: noarch

%description
Small educational package used to practice local RPM install and query.

%install
mkdir -p %{buildroot}/usr/share/lab5-demo
printf 'Учебный локальный пакет lab5-demo\n' > %{buildroot}/usr/share/lab5-demo/hello.txt

%files
/usr/share/lab5-demo/hello.txt
SPEC
rpmbuild --define "_topdir $BASE" -bb "$BASE/SPECS/lab5-demo.spec" 2>&1 | tee "$HOME/labs/lab-03-alt-packages/logs/04_build_rpm.log"
find "$BASE/RPMS" -name '*.rpm'
