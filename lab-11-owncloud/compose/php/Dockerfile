FROM php:7.4-fpm

# Debian 11 bullseye после окончания LTS: переключаем источники на архив
RUN sed -i -e 's|http://deb.debian.org/debian-security|http://archive.debian.org/debian-security|g' \
           -e 's|http://deb.debian.org/debian|http://archive.debian.org/debian|g' /etc/apt/sources.list \
    && echo 'Acquire::Check-Valid-Until "false";' > /etc/apt/apt.conf.d/99archive

RUN apt-get update && apt-get install -y --no-install-recommends \
    libcurl4-openssl-dev \
    libfreetype6-dev \
    libjpeg62-turbo-dev \
    libpng-dev \
    libonig-dev \
    libxml2-dev \
    libzip-dev \
    libicu-dev \
    libpq-dev \
    libbz2-dev \
    libxslt1-dev \
    unzip \
    && docker-php-ext-configure gd --with-freetype --with-jpeg \
    && docker-php-ext-install -j"$(nproc)" \
       gd intl mbstring pdo_mysql mysqli pdo_pgsql pgsql zip bz2 exif opcache bcmath xml \
    && rm -rf /var/lib/apt/lists/*

COPY owncloud.ini /usr/local/etc/php/conf.d/owncloud.ini

WORKDIR /var/www/owncloud
