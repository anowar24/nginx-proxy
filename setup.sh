#!/usr/bin/env bash

set -e

SSL_ENABLED=false
DOMAIN=""
EMAIL=""

usage() {
echo ""
echo "Usage:"
echo "  ./setup.sh"
echo "  ./setup.sh --ssl --domain api.example.com --email [admin@example.com](mailto:admin@example.com)"
echo ""
exit 1
}

while [[ $# -gt 0 ]]; do
case $1 in
--ssl)
SSL_ENABLED=true
shift
;;
--domain)
DOMAIN="$2"
shift 2
;;
--email)
EMAIL="$2"
shift 2
;;
*)
usage
;;
esac
done

echo ""
echo "======================================"
echo " Docker Nginx Reverse Proxy Installer "
echo "======================================"
echo ""

mkdir -p nginx/conf.d
mkdir -p letsencrypt
mkdir -p certbot/www

if ! docker network inspect reverse-proxy >/dev/null 2>&1; then
echo "Creating network reverse-proxy ..."
docker network create reverse-proxy
else
echo "Network reverse-proxy already exists"
fi

if [ "$SSL_ENABLED" = false ]; then

```
echo ""
echo "Starting HTTP-only Nginx..."
echo ""

docker compose -f docker-compose.withoutssl.yml up -d

echo ""
echo "Setup Complete"
echo ""
echo "Verify:"
echo "docker ps"
echo "docker logs -f nginx-proxy"
echo ""

exit 0
```

fi

if [ -z "$DOMAIN" ]; then
echo "ERROR: --domain required when using --ssl"
exit 1
fi

if [ -z "$EMAIL" ]; then
echo "ERROR: --email required when using --ssl"
exit 1
fi

echo ""
echo "Starting SSL stack..."
echo ""

docker compose up -d

echo ""
echo "Waiting for nginx..."
echo ""

sleep 5

echo ""
echo "Requesting certificate..."
echo ""

docker compose run --rm certbot certonly 
--webroot 
-w /var/www/certbot 
-d "$DOMAIN" 
--email "$EMAIL" 
--agree-tos 
--no-eff-email

echo ""
echo "Certificate obtained."
echo ""

docker exec nginx-proxy nginx -t

docker exec nginx-proxy nginx -s reload

echo ""
echo "======================================"
echo " SSL Installation Complete"
echo "======================================"
echo ""
echo "Domain: https://$DOMAIN"
echo ""
echo "Useful Commands:"
echo ""
echo "docker logs -f nginx-proxy"
echo "docker compose logs -f"
echo "docker exec nginx-proxy nginx -T"
echo "docker network inspect reverse-proxy"
echo ""
