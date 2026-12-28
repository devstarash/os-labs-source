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
