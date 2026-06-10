# Nginx Reverse Proxy

Shared reverse proxy network for all Docker Compose projects.

---

# Requirements

- Docker
- Docker Compose
- Public DNS record pointing to server

Example:

api.example.com -> SERVER_IP

---

# Start HTTP Only

Start Nginx:
```
docker compose -f docker-compose.withoutssl.yml up -d
```
Verify:
```
docker ps
```
Verify network:
```
docker network ls
```
You should see:

reverse-proxy

---

# Connect Application Repositories

Example application compose:
```
services:
  app:
    image: my-app

    expose:
      - "3000"

    networks:
      - reverse-proxy

networks:
  reverse-proxy:
    external: true
```
Restart app:
```
docker compose -f docker-compose.withoutssl.yml up -d
```
---

# Test DNS

On your local machine:
```
nslookup api.example.com
```
or
```
dig api.example.com
```
Must resolve to server IP.

---

# Test Nginx
```
curl http://api.example.com
```
Expected:

200 OK

---

# Stop HTTP Version
```
docker compose down
```
---

# Start SSL Version
```
docker compose up -d
```
---

# Request SSL Certificate

Replace domain and email.
```
docker compose run --rm certbot certonly \
--webroot \
-w /var/www/certbot \
-d api.example.com \
--email admin@example.com \
--agree-tos \
--no-eff-email
```
Certificates will appear in:
```
./letsencrypt/live/api.example.com/
```
---

# Reload Nginx
```
docker exec nginx-proxy nginx -t

docker exec nginx-proxy nginx -s reload
```
---

# Test HTTPS
```
curl -I https://api.example.com
```
Expected:

HTTP/2 200

---

# Renew Certificates
```
docker compose run --rm certbot renew
```
Reload nginx:
```
docker exec nginx-proxy nginx -s reload
```
---

# Logs

Container logs:
```
docker logs nginx-proxy
```
Follow logs:
```
docker logs -f nginx-proxy
```
Certbot logs:
```
docker compose logs certbot
```
All compose logs:
```
docker compose logs
```
Follow all:
```
docker compose logs -f
```
---

# Debugging

Check containers:
```
docker ps
```
Check network:
```
docker network inspect reverse-proxy
```
Check nginx config:
```
docker exec nginx-proxy nginx -t
```
Check loaded config:
```
docker exec nginx-proxy nginx -T
```
Check DNS inside nginx:
```
docker exec nginx-proxy ping app
```
Check application:
```
docker exec nginx-proxy wget -qO- http://app:3000
```
Check listening ports:
```
docker exec nginx-proxy netstat -tulpn
```
Check SSL files:
```
docker exec nginx-proxy ls -la /etc/letsencrypt/live/
```
Check certificate:
```
openssl s_client -connect api.example.com:443
```
---

# Reload After Config Changes
```
docker exec nginx-proxy nginx -t
docker exec nginx-proxy nginx -s reload
```
---

# Full Restart
```
docker compose down
docker compose up -d
```
---

# Remove Everything
```
docker compose down
docker network rm reverse-proxy
```

# Full Setup Command
```
./setup.sh \
  --ssl \
  --domain api.example.com \
  --upstream app:3000 \
  --email admin@example.com
```

# Migrate to New Domain
Full migration with new domain and SSL:
```
  ./migrate-add-domain.sh \
  --old-domain api.example.com \
  --new-domain api2.example.com \
  --email admin@example.com
```

Keep old domain and add new domain with SSL:
```
  ./migrate-add-domain.sh \
  --old-domain api.example.com \
  --new-domain api2.example.com \
  --email admin@example.com \
  --keep-old
```