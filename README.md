# Joki by Nadzz

Website jasa joki game dengan katalog, pemesanan, dashboard pelanggan/worker/admin, tiket bantuan, pelacakan order, dan backend Express. UI, API, dan format data yang ada tetap dipakai agar data `data.json` lama tetap kompatibel.

## Fitur dan halaman

- Beranda, pricelist, pemesanan 3 langkah, login/daftar, profil worker, CS/tiket, syarat & privasi, dan lacak transaksi.
- Dashboard pelanggan, worker, dan admin di `/app.html`.
- API katalog, autentikasi dan refresh sesi, order, dispatch worker, pembayaran/webhook, laporan/ledger, payout, katalog admin, backup/restore, dan tiket.
- Katalog lokal memiliki layanan Genshin Impact, Mobile Legends, dan Honkai Star Rail. Harga dapat dikelola dari Panel Admin.

## Prasyarat

- Node.js 20 atau lebih baru untuk pengembangan lokal.
- Untuk VPS: Debian 12, Docker Engine + Compose plugin, Nginx, dan domain yang DNS-nya mengarah ke VPS.

## Harga & katalog
Harga di katalog adalah harga sesuai acuan pasar pada Oktober & November 2026.

## Menjalankan lokal (Windows)

```powershell
cd backend
npm ci
npm run dev
```

Buka `http://localhost:3000`. Data lokal tersimpan di `backend/data.json`; file itu diabaikan Git. Server pengembangan menyediakan simulasi pembayaran; simulasi dinonaktifkan di production.

## Upload ke GitHub

Jalankan di PowerShell dari folder repository:

```powershell
git status --short
git add -A
git diff --cached --stat
git diff --cached --name-only
git commit -m "Prepare Debian VPS deployment"
git pull --rebase origin main
git push origin main
```

Sebelum commit, pastikan `.env`, `backend/.env`, `backend/.env.js`, `backend/data.json`, backup JSON, dan folder `node_modules` tidak masuk ke daftar staged. `.gitignore` mengecualikan file lokal tersebut; tetap periksa `git status` dan staged file setiap kali.

Jika `git pull --rebase` berhenti karena konflik, buka file yang ditandai, selesaikan konfliknya, lalu jalankan `git add <file>` dan `git rebase --continue`. Branch lokal bisa tertinggal dari `origin/main`; jangan paksa push dengan `--force`.

**Penting:** nilai rahasia pernah ada di file contoh yang terlacak Git. Mengganti contoh di commit terbaru tidak menghapus nilai dari riwayat GitHub. Jangan gunakan nilai lama: rotasi `JWT_SECRET`, `ENC_KEY`, `GATEWAY_SECRET`, dan sandi admin pada seluruh lingkungan yang pernah memakainya. Jika repository public, anggap semua nilai lama telah terekspos.

## Deploy ke VPS Debian 12 dengan Docker + Nginx

Langkah ini memakai container Node dan Nginx di host. Port aplikasi hanya dibuka ke `127.0.0.1`; akses publik masuk melalui Nginx. Compose memasang data ke folder `data/` agar tetap ada setelah container diperbarui.

### 1. Siapkan Debian

Login SSH sebagai user yang punya akses `sudo`. Pasang Docker Engine dan Compose plugin mengikuti dokumentasi resmi Docker untuk Debian, lalu:

```bash
sudo apt update
sudo apt install -y git nginx
sudo systemctl enable --now docker nginx
```

Pastikan DNS record `A` domain (dan `AAAA` jika IPv6 dipakai) menunjuk ke IP VPS. Izinkan port 22, 80, dan 443 di firewall/security group; jangan buka port 3000 ke internet.

### 2. Clone dan siapkan rahasia

```bash
sudo mkdir -p /opt/nadzz-joki
sudo chown "$USER":"$USER" /opt/nadzz-joki
git clone https://github.com/Nanadzz/Joki-by-Nadzz.git /opt/nadzz-joki
cd /opt/nadzz-joki
cp backend/.env.example backend/.env
```

Buat tiga nilai rahasia unik dan isi `backend/.env` dengan editor:

```bash
openssl rand -hex 32
openssl rand -hex 32
openssl rand -hex 32
nano backend/.env
```

Gunakan hasil yang berbeda untuk `JWT_SECRET`, `ENC_KEY`, dan `GATEWAY_SECRET`. Ganti `ADMIN_EMAIL` dan `ADMIN_PASSWORD` dengan milikmu (sandi minimal 12 karakter). File `.env` tidak boleh di-commit. **Simpan `ENC_KEY` di tempat aman dan jangan diganti** selama data terenkripsi lama masih diperlukan; ganti key akan membuat kredensial game yang tersimpan tidak bisa dibuka.

> Salinan `backend/.env.example` hanyalah templat. Aplikasi production menolak placeholder atau secret pendek.

### 3. Bangun dan jalankan aplikasi

```bash
mkdir -p data
sudo chown -R 1000:1000 data
chmod 600 backend/.env
docker compose up -d --build
docker compose ps
docker compose logs --tail=100 nadzz-joki
curl --fail http://127.0.0.1:3000/api/health
```

Health check seharusnya mengembalikan JSON dengan `"ok": true`. `docker compose` menghidupkan ulang aplikasi setelah reboot. Untuk memperbarui versi setelah push ke GitHub:

```bash
cd /opt/nadzz-joki
git pull --ff-only
docker compose up -d --build
docker compose ps
```

Jika pernah mengubah `ENC_KEY`, jangan menimpa data lama sebelum memastikan ada backup dan kamu memahami dampaknya.

### 4. Pasang Nginx dan HTTPS

Ganti `example.com` dan `www.example.com` di konfigurasi dengan domain sendiri, lalu pasang:

```bash
sudo cp deploy/nginx.conf.example /etc/nginx/sites-available/nadzz-joki
sudo nano /etc/nginx/sites-available/nadzz-joki
sudo ln -s /etc/nginx/sites-available/nadzz-joki /etc/nginx/sites-enabled/nadzz-joki
sudo nginx -t
sudo systemctl reload nginx
```

Pasang sertifikat TLS dengan Certbot dari paket/repository resmi Certbot:

```bash
sudo apt install -y certbot python3-certbot-nginx
sudo certbot --nginx -d example.com -d www.example.com
sudo certbot renew --dry-run
```

Buka `https://example.com`, uji halaman dan login admin. Di Panel Admin ubah WhatsApp admin dan tinjau katalog/akun worker. Jangan gunakan kredensial lama dari data demo.

## Pembayaran production

Server production menonaktifkan pembayaran simulasi. Endpoint webhook tersedia dan memverifikasi signature HMAC memakai `GATEWAY_SECRET`, tetapi konfigurasi ini **bukan integrasi payment gateway siap pakai**: gateway, URL callback, payload/signature, dan proses rekonsiliasi harus disesuaikan dengan provider yang kamu pilih. Sebelum integrasi dibuat dan diuji, order production belum dapat dibayar otomatis dari halaman checkout.

## Backup dan operasi

- Simpan backup berkala dari Panel Admin → Cadangan, unduh ke lokasi privat, bukan ke GitHub/webroot.
- Backup berisi hash sandi serta kredensial akun game terenkripsi. Kunci `ENC_KEY` yang sesuai dibutuhkan untuk membuka kredensial tersebut.
- Periksa `docker compose logs -f nadzz-joki`, `docker compose ps`, dan `sudo journalctl -u nginx` saat mendiagnosis masalah.
- Uji restore backup sebelum mengandalkannya. Jangan membagikan file backup atau `.env`.

## Lisensi

This project is licensed under the MIT License and Nexaio Project.
