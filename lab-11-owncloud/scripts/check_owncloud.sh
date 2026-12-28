#!/bin/bash
# Проверка развёрнутого ownCloud: контейнеры, HTTP, rewrite-правила, WebDAV, nginx -t.
set -u
echo '== docker compose ps =='
docker compose ps
echo '== HTTP / =='
curl -sS -D - http://127.0.0.1:8080/ -o /dev/null | head -n 5
echo '== redirect to login =='
curl -sS -L -o /dev/null -w 'login page http=%{http_code} size=%{size_download}\n' http://127.0.0.1:8080/
echo '== well-known =='
curl -sS -I http://127.0.0.1:8080/.well-known/caldav | grep -E 'HTTP/|Location:'
curl -sS -I http://127.0.0.1:8080/.well-known/carddav | grep -E 'HTTP/|Location:'
echo '== WebDAV PROPFIND as admin =='
curl -sS -u 'admin:AdminPass123!' -X PROPFIND -H 'Depth: 1' \
  http://127.0.0.1:8080/remote.php/dav/files/admin/ -o /dev/null -w 'PROPFIND http=%{http_code}\n'
echo '== nginx -t =='
docker exec oc-nginx nginx -t
