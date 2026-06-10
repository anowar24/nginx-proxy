#!/usr/bin/env bash

set -e

OLD_DOMAIN=""
NEW_DOMAIN=""
EMAIL=""
KEEP_OLD=false

while [[ $# -gt 0 ]]; do
case $1 in
--old-domain)
OLD_DOMAIN="$2"
shift 2
;;
--new-domain)
NEW_DOMAIN="$2"
shift 2
;;
--email)
EMAIL="$2"
shift 2
;;
--keep-old)
KEEP_OLD=true
shift
;;
*)
echo "Unknown option: $1"
exit 1
;;
esac
done

if [ -z "$OLD_DOMAIN" ]; then
echo "Missing --old-domain"
exit 1
fi

if [ -z "$NEW_DOMAIN" ]; then
echo "Missing --new-domain"
exit 1
fi

if [ -z "$EMAIL" ]; then
echo "Missing --email"
exit 1
fi

echo ""
echo "Requesting certificate..."
echo ""

docker compose run --rm certbot certonly 
--webroot 
-w /var/www/certbot 
-d "$OLD_DOMAIN" 
-d "$NEW_DOMAIN" 
--email "$EMAIL" 
--agree-tos 
--no-eff-email

NGINX_FILE="nginx/conf.d/${NEW_DOMAIN}.conf"

if [ "$KEEP_OLD" = true ]; then

cat > "$NGINX_FILE" <<EOF
server {
listen 80;

```
server_name $OLD_DOMAIN $NEW_DOMAIN;

location /.well-known/acme-challenge/ {
    root /var/www/certbot;
}

location / {
    return 301 https://\$host\$request_uri;
}
```

}

server {
listen 443 ssl http2;

```
server_name $OLD_DOMAIN $NEW_DOMAIN;

ssl_certificate /etc/letsencrypt/live/$OLD_DOMAIN/fullchain.pem;
ssl_certificate_key /etc/letsencrypt/live/$OLD_DOMAIN/privkey.pem;

location / {
    proxy_pass http://app:3000;
}
```

}
EOF

else

cat > "$NGINX_FILE" <<EOF
server {
listen 80;

```
server_name $OLD_DOMAIN;

return 301 https://$NEW_DOMAIN\$request_uri;
```

}

server {
listen 443 ssl http2;

```
server_name $OLD_DOMAIN;

ssl_certificate /etc/letsencrypt/live/$OLD_DOMAIN/fullchain.pem;
ssl_certificate_key /etc/letsencrypt/live/$OLD_DOMAIN/privkey.pem;

return 301 https://$NEW_DOMAIN\$request_uri;
```

}

server {
listen 80;

```
server_name $NEW_DOMAIN;

location /.well-known/acme-challenge/ {
    root /var/www/certbot;
}

location / {
    return 301 https://\$host\$request_uri;
}
```

}

server {
listen 443 ssl http2;

```
server_name $NEW_DOMAIN;

ssl_certificate /etc/letsencrypt/live/$OLD_DOMAIN/fullchain.pem;
ssl_certificate_key /etc/letsencrypt/live/$OLD_DOMAIN/privkey.pem;

location / {
    proxy_pass http://app:3000;
}
```

}
EOF

fi

docker exec nginx-proxy nginx -t
docker exec nginx-proxy nginx -s reload

echo ""
echo "Migration completed"
echo ""

if [ "$KEEP_OLD" = true ]; then
echo "Both domains are active:"
echo " - $OLD_DOMAIN"
echo " - $NEW_DOMAIN"
else
echo "$OLD_DOMAIN redirects to $NEW_DOMAIN"
fi
