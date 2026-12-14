# Архітектура контейнерів та схема мережі (РГР з ОС)

## 1. Контейнерний стек WordPress (`app-network`)

На обох ОС використовується єдина багатоконтейнерна архітектура з трьома ізольованими сервісами у bridge-мережі `app-network`:

- **`db-rudyi`** (`mysql:8.0`) — реляційна СКБД MySQL 8.0 із іменованим томом `dbdata` (`/var/lib/mysql`) та перевіркою готовності `healthcheck` (`mysqladmin ping`).
- **`wordpress-rudyi`** (`wordpress:7.2-php8.3-fpm-alpine`) — сервер застосунку WordPress 7.2 на базі PHP 8.3 FPM Alpine із іменованим томом `wordpress` (`/var/www/html`) та умовою запуску `depends_on: db-rudyi: condition: service_healthy`.
- **`webserver-rudyi`** (`nginx:1.27-alpine`) — вебсервер і TLS-термінатор Nginx 1.27 Alpine, який приймає HTTP (порт 80 → 301 переадресація на HTTPS) та HTTPS (порт 443, TLSv1.2/TLSv1.3) і передає `.php`-запити до `wordpress-rudyi:9000` за протоколом FastCGI.

## 2. Мережева топологія двох ВМ (`rgr-net`)

- **`ubuntu-rgr-rudyi`** (Ubuntu 24.04.3 LTS, 4 ГБ RAM, 1 vCPU):
  - `eth0` (NAT): `10.0.2.15/24`
  - `eth1` (VirtualBox Internal Network `rgr-net`): `192.168.56.10/24`
- **`win10-rgr-rudyi`** (Windows 10 Pro Build 19045, 4 ГБ RAM, 1 vCPU):
  - `Ethernet` (NAT): `10.0.2.15/24`
  - `Ethernet 2` (VirtualBox Internal Network `rgr-net`): `192.168.56.11/24`

Перевірка взаємодії між ВМ у `rgr-net` (при одночасному запуску):
- `ping` в обидві сторони — 0% втрат пакетів;
- `Test-NetConnection 192.168.56.10 -Port 443` — `TcpTestSucceeded : True`;
- `curl.exe -kI https://192.168.56.10/pro-mene/` — `HTTP/1.1 200 OK`.

## 3. Спостережені відмінності Windows vs Ubuntu

1. **Віртуалізація Docker:** на Ubuntu Docker Engine працює нативно у ядрі Linux; на Windows 11 Docker Desktop використовує легковагову ВМ WSL2 (`docker_data.vhdx`, ядро `6.18.58.1-microsoft-standard-WSL2`).
2. **Вкладена віртуалізація:** на хості Windows 11 Home під системним гіпервізором (WHP/NEM) VirtualBox не підтримує `nested HW virtualization` (`Processor supports nested HW virtualization: no`, `VBox.log: Attempting fall back to NEM`), через що Docker Desktop у гостьовій Windows 10 ВМ запустити неможливо. Windows-стек WordPress розгорнуто на хості Windows 11 з явною документацією цього обмеження.
3. **Файлові системи та права доступу:** у Linux `rudyi.key` захищено через `chmod 600` (`-rw-------`), а `nginx.conf` має переноси `LF`; на Windows `nginx.conf` має переноси `CRLF` (Nginx у контейнері приймає обидва варіанти), а `rudyi.key` отримує успадковані NTFS ACL (`icacls`) замість POSIX-прав.
4. **Зберігання томів і швидкодія:** на Ubuntu томи зберігаються напряму в `/var/lib/docker/volumes/`, 100-разове читання bind-mount у контейнері тривало `0.287 с`; на Windows томи містяться у віртуальному диску `docker_data.vhdx`, а 100-разове читання з NTFS через WSL2 Plan9/9p тривало `0.393 с`.
5. **Автооновлення SSL:** на Ubuntu використано `renew-cert.sh` + `cron` (`crontab -l`); на Windows — `renew-cert.ps1` + Планувальник завдань (`RgrCertRenewRudyi`).
