# Bolajon TV — serverga yuklash (qadamma-qadam)

Server: `ubuntu@63.189.197.251` · Papka: `/opt/kidstv` · Domen: `mobile-tv.jamshiddin.uz`
Nginx: **alohida (tizim nginx'i)**, `PROXY_MODE=host` · Konfig: `/etc/nginx/sites-available/kidstv.conf`

```
Internet ──► tizim nginx (443, SSL) ──┬─► /api/*  → Docker: kidstv-api (127.0.0.1:3020)
                                      └─► /       → /opt/kidstv/admin/dist (admin + privacy.html)
Docker: kidstv-api, kidstv-postgres, kidstv-redis  (/opt/kidstv/backend)
```

> `/opt/kidstv` git repozitoriy EMAS — kod Mac'dan `rsync` bilan yuboriladi.
> `.env`, baza, SSL sertifikatlar yuborilmaydi va o'chmaydi.

---

## Har safar yangilash (asosiy usul — Mac terminalida bitta buyruq)

```bash
cd ~/Desktop/My_projects/Mobile_tv_kids
SSH_KEY=~/Desktop/My_projects/keys/Keys.pem bash deploy/upload.sh ubuntu@63.189.197.251
```

Bu buyruq avtomatik:
1. Kodni serverdagi `/opt/kidstv` ga yuboradi (`mobile/`, `node_modules`, `dist`, `.env` dan tashqari).
2. Serverda `sudo bash deploy/update.sh` ni ishga tushiradi:
   - admin panelni build qiladi → `admin/dist` (nginx shu papkani beradi);
   - API Docker image'ni qayta build qiladi va ishga tushiradi (Prisma migratsiyalar avtomatik);
   - `nginx -t` bilan tekshirib, nginx'ni `reload` qiladi;
   - `/api/v1/health` javob berguncha kutadi → `✔`.

---

## Tekshirish (Mac terminalida)

```bash
curl -s https://mobile-tv.jamshiddin.uz/api/v1/health
curl -s https://mobile-tv.jamshiddin.uz/privacy.html | grep -c "Maxfiylik"      # 1+ bo'lishi kerak
curl -s -o /dev/null -w "%{http_code}\n" -X POST \
  https://mobile-tv.jamshiddin.uz/api/v1/admin/schedule/auto-fill              # 401 = endpoint bor (login kerak)
```

## Jadvalni to'ldirish (brauzerda)

1. `https://mobile-tv.jamshiddin.uz` → admin login.
2. **Jadval** → kanalni tanlang → **✨ Avto-to'ldirish** → **7 kunni to'ldirish**.
3. Uchala kanal uchun takrorlang (Multfilm Klassika, Ta'limiy, Inglizcha).

---

## Nginx bilan ishlash (serverda, kerak bo'lganda)

```bash
ssh -i ~/Desktop/My_projects/keys/Keys.pem ubuntu@63.189.197.251

sudo nginx -t                                   # konfig to'g'rimi
sudo systemctl reload nginx                     # o'zgarishni qo'llash
sudo nano /etc/nginx/sites-available/kidstv.conf  # konfigni tahrirlash
sudo tail -50 /var/log/nginx/error.log          # xatolar
sudo certbot renew --dry-run                    # SSL yangilanishini tekshirish
```

## Docker / API (serverda)

```bash
cd /opt/kidstv/backend
sudo docker compose -f docker-compose.yml -f docker-compose.prod.yml -f docker-compose.hostnginx.yml ps
sudo docker logs --tail 100 kidstv-api-1        # API loglari
sudo docker restart kidstv-api-1                # faqat qayta ishga tushirish (kod yangilanmaydi!)
```

## Muammo bo'lsa

| Belgi | Sabab / yechim |
|---|---|
| `Permission denied (publickey)` | `SSH_KEY=` yo'li noto'g'ri yoki `chmod 600 Keys.pem` |
| `502 Bad Gateway` | API ishlamayapti → `sudo docker logs kidstv-api-1` |
| Admin eski ko'rinishda | Brauzerda Cmd+Shift+R (kesh) |
| `nginx -t` xato | `kidstv.conf` dagi oxirgi o'zgarishni qaytaring |
