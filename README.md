# РГР з дисципліни «Операційні системи» — WordPress у Docker Compose

**Виконав:** Рудий Л. Д., студент групи ПП-25, ІКНІ, кафедра САП, НУ «Львівська політехніка»  
**Репозиторій:** https://github.com/Lumy583/rgr-os-wordpress

## Про проєкт

Розгортання багатоконтейнерної веб-аплікації WordPress (`mysql:8.0` + `wordpress:7.2-php8.3-fpm-alpine` + `nginx:1.27-alpine`) із використанням Docker Compose, самопідписним SSL-сертифікатом OpenSSL із розширенням SAN, автоматичним перенаправленням HTTP → HTTPS (301), автоматизацією оновлення сертифікатів та порівняльним аналізом роботи на **Ubuntu 24.04 LTS** і **Windows 11 (Docker Desktop WSL2)**, включно з об'єднанням двох ВМ (`ubuntu-rgr-rudyi` та `win10-rgr-rudyi`) у мережу `rgr-net` (`192.168.56.0/24`).

## Структура репозиторію

```text
rgr-os-wordpress/
├── README.md
├── .gitignore
├── ubuntu/
│   ├── Vagrantfile
│   ├── docker-compose.yml
│   ├── .env.example
│   ├── .gitignore
│   ├── .dockerignore
│   ├── renew-cert.sh
│   └── nginx-conf/
│       └── nginx.conf
├── windows/
│   ├── docker-compose.yml
│   ├── .env.example
│   ├── .gitignore
│   ├── .dockerignore
│   ├── renew-cert.ps1
│   └── nginx-conf/
│       └── nginx.conf
└── docs/
    ├── architecture-and-network.md
    └── screenshots/
```

> **Безпека:** файл `.env` і приватні ключі/сертифікати (`*.key`, `*.crt`) виключені через `.gitignore` та `.dockerignore` і не зберігаються в репозиторії. Перед запуском створіть `.env` на основі `.env.example`.

## Швидкий старт

### 1. Ubuntu 24.04 LTS

```bash
# Додати локальний домен у /etc/hosts
echo "127.0.0.1 rudyi.local www.rudyi.local" | sudo tee -a /etc/hosts

cd ubuntu
cp .env.example .env
# Заповніть власні паролі в .env і згенеруйте SSL-сертифікат:
openssl genrsa -out nginx-conf/rudyi.key 2048
chmod 600 nginx-conf/rudyi.key
openssl req -new -x509 -key nginx-conf/rudyi.key -out nginx-conf/rudyi.crt -days 365 \
  -subj "/C=UA/ST=Lviv/L=Lviv/O=LPNU/OU=CAD/CN=rudyi.local" \
  -addext "subjectAltName=DNS:rudyi.local,DNS:www.rudyi.local,IP:127.0.0.1"

docker compose up -d
docker compose ps
docker compose exec webserver-rudyi nginx -t
```

### 2. Windows 11 (Docker Desktop + WSL2)

```powershell
# Додати запис у C:\Windows\System32\drivers\etc\hosts (від Адміністратора):
# 127.0.0.1 rudyi.local www.rudyi.local

cd windows
Copy-Item .env.example .env
# Заповніть власні паролі в .env і згенеруйте SSL-сертифікат (OpenSSL):
openssl genrsa -out nginx-conf\rudyi.key 2048
openssl req -new -x509 -key nginx-conf\rudyi.key -out nginx-conf\rudyi.crt -days 365 `
  -subj "//C=UA/ST=Lviv/L=Lviv/O=LPNU/OU=CAD/CN=rudyi.local" `
  -addext "subjectAltName=DNS:rudyi.local,DNS:www.rudyi.local,IP:127.0.0.1"

docker compose up -d
docker compose ps
docker compose exec webserver-rudyi nginx -t
```

## Схема мережі та результати

![Схема мережі](docs/screenshots/network-diagram.png)

| Критерій | Windows 11 (Docker Desktop WSL2) | Ubuntu 24.04.3 LTS (VirtualBox VM) |
| --- | --- | --- |
| Рушій Docker | Docker Desktop 4.102.0 (Engine 29.10.1, WSL2 Kernel 6.18.58.1) | Docker Engine 29.10.2 (нативно з apt Docker) |
| Docker Compose | v5.8.1 (`docker compose`) | v5.8.1 (`docker compose`) |
| Вкладена віртуалізація | У VirtualBox (NEM) недоступна (`nested HW virt: no`), стек запущено на хості Win 11 | Не потрібна |
| Зберігання томів | `docker_data.vhdx` (`C:\Users\...\Docker\wsl\disk\docker_data.vhdx`) | `/var/lib/docker/volumes/wordpress-rudyi_*` |
| Переноси рядків `nginx.conf` | `ASCII text, with CRLF line terminators` | `ASCII text` (LF) |
| Права на `rudyi.key` | NTFS ACL (`icacls`: inherited Users RX) | POSIX `chmod 600` (`-rw-------`) |
| Холодний старт (pull + healthcheck) | `53.511 с` | `1 хв 02.756 с` |
| Теплий рестарт (кеш образів) | `12.144 с` | `12.171 с` |
| 100× читання bind-mount у контейнері | `0.393 с` (NTFS → WSL2) | `0.287 с` (нативна ext4) |
| Автооновлення сертифікатів | `renew-cert.ps1` + Task Scheduler (`RgrCertRenewRudyi`) | `renew-cert.sh` + `cron` (`crontab -l`) |

### Скріншоти

- **Ubuntu — сторінка «Про мене» (`https://rudyi.local/pro-mene/`):**  
  ![Ubuntu WordPress Page](docs/screenshots/ubuntu-04-wp-page.png)
- **Windows — сторінка «Про мене» (`https://rudyi.local/pro-mene/`):**  
  ![Windows WordPress Page](docs/screenshots/win-05-wp-page.png)
- **Міжмережева перевірка `rgr-net` (Windows VM → Ubuntu VM):**  
  ![Inter-VM Proof](docs/screenshots/win-02-network-proof.png)
