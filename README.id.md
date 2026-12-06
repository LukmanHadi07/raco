<p align="center">
  <img src="assets/raco-banner.jpg" alt="Raco - Safe Deep Cleaner untuk Windows 7, 10, dan 11" width="760" />
</p>

<h1 align="center">Raco</h1>

<p align="center">
  <strong>Raco for Windows — Software cleaner &amp; storage scanner aman khusus seluruh jenis Windows (Windows 7, Windows 10, dan Windows 11).</strong>
</p>

<p align="center">
  <a href="README.md">English</a> &nbsp;|&nbsp; <a href="README.id.md"><strong>Bahasa Indonesia</strong></a>
</p>

<p align="center">
  <img src="https://img.shields.io/badge/Windows-7%20%7C%2010%20%7C%2011-0078D6?style=flat-square&logo=windows&logoColor=white" alt="Windows 7 10 11" />
  <img src="https://img.shields.io/badge/Shell-Bash%20%2F%20CMD-4EAA25?style=flat-square&logo=gnubash&logoColor=white" alt="Bash / CMD" />
  <img src="https://img.shields.io/badge/Versi-1.0.0-06B6D4?style=flat-square" alt="Versi 1.0.0" />
  <img src="https://img.shields.io/badge/Lisensi-MIT-blue?style=flat-square" alt="Lisensi MIT" />
</p>

---

**Raco** (dari *Raccoon* / Rakun, hewan yang terkenal suka mencuci dan bersih-bersih) adalah software cleaner CLI open-source yang ringan, cepat, dan aman **khusus untuk seluruh jenis Windows — Windows 7, Windows 10, dan Windows 11**.

Raco selalu melakukan proses **scanning terlebih dahulu** terhadap cache dan file sampah yang menumpuk di storage Anda, menampilkan total ukuran yang bisa dihemat, lalu membersihkannya hanya setelah Anda mengonfirmasi — **tanpa pernah menyentuh file penting seperti gambar, dokumen, maupun folder project Anda**.

---

## Fitur Utama

- **Selalu Scan Dulu (Scan-First)** — Memindai semua kategori sampah dan menampilkan rincian ukuran (MB/GB) serta jumlah file sebelum menghapus apa pun.
- **Perlindungan File Penting (Safety Guard)** — Memblokir permanen folder pribadi (`Pictures`, `Documents`, `Videos`, `Music`, `Desktop`, `Downloads`, `OneDrive`), folder project/kode, serta bookmark/password/cookies browser.
- **Mode Dry-Run (`raco scan` / `--dry-run`)** — Cek tumpukan sampah dengan aman tanpa menghapus satu file pun.
- **Pilih Kategori & Whitelist** — Bisa bersihkan semua, pilih kategori tertentu saja, atau kecualikan path tertentu lewat `whitelist.conf`.
- **Ramah untuk Awam & Developer** — Cukup klik 2x ikon **Raco Cleaner** di Desktop (otomatis Run as Administrator), atau ketik `raco` dari folder mana saja di CMD.
- **Ringan & Tanpa Bloatware** — Tanpa iklan, tanpa background service yang memberatkan PC, dan tanpa telemetri.

---

## Tampilan Terminal

```text
   ____
  |  _ \ __ _  ___ ___         v1.0.0 (Windows 7 / 10 / 11)
  | |_) / _` |/ __/ _ \        Si Rakun Pembersih Storage
  |  _ < (_| | (_| (_) |
  |_| \_\__,_|\___\___/
  ─────────────────────────────────────────────────────────────
  Status: Administrator (Full System & User Scan)
  Guard : Pictures, Documents, Videos, Downloads & Projects DILINDUNGI

  ◉ Raco sedang memindai sampah & cache di Windows Anda...

  [ 1/12] Scanning User Temporary Files...                       412.50 MB (834 file)
  [ 2/12] Scanning Windows System Temp...                         89.20 MB (142 file)
  [ 4/12] Scanning Windows Update Cache...                         1.24 GB (61 file)
  [ 8/12] Scanning Browser Caches (Chrome/Edge/Brave/FF)...      628.10 MB (4120 file)
  [10/12] Scanning Developer Global Caches (npm/pip/NuGet)...    345.00 MB (912 file)

  ─────────────────────────────────────────────────────────────
  Total dapat dibersihkan : 2.71 GB (6069 file)
  ─────────────────────────────────────────────────────────────
```

---

## Mulai Cepat (Quick Start)

### Persyaratan
- **OS:** Windows 7, Windows 10, atau Windows 11
- **Shell:** [Git for Windows (Git Bash)](https://git-scm.com/download/win), MSYS2, atau WSL (`bash.exe`)

### Opsi 1: Install 1 Baris lewat PowerShell (dari GitHub)
```powershell
irm https://raw.githubusercontent.com/LukmanHadi07/raco/master/install.ps1 | iex
```

### Opsi 2: Install Lokal (Clone / Download Repo)
```cmd
git clone https://github.com/LukmanHadi07/raco.git
cd raco
install.bat
```

Installer akan otomatis:
1. Memasang Raco ke `%LOCALAPPDATA%\Raco`
2. Mendaftarkan perintah singkat `raco` ke `PATH` Windows
3. Membuat shortcut **Raco Cleaner** di Desktop (otomatis Run as Administrator)

---

## Cara Pakai

### Untuk Pengguna Awam (Tanpa Ketik Perintah)
Klik 2x ikon **Raco Cleaner** di Desktop Anda → klik **Yes** pada popup Administrator → pilih menu **`[1] Scan & Clean`** atau **`[2] Scan Only`**.

### Lewat CMD (Dari Folder Mana Saja)
Tutup CMD lama lalu buka **CMD baru**, langsung ketik:

| Perintah | Fungsi |
|---|---|
| `raco` | Membuka menu interaktif |
| `raco scan` | Hanya scan & lihat laporan ukuran sampah (aman, tanpa hapus) |
| `raco clean` | Scan dulu → tampilkan laporan → bersihkan setelah konfirmasi |
| `raco status` | Cek kapasitas & sisa storage drive Windows |
| `raco optimize` | Flush DNS & DISM Component Cleanup (butuh Admin) |
| `raco --admin` | Jalankan langsung sebagai Administrator |
| `raco help` | Menampilkan bantuan & daftar opsi |

---

## Daftar Kategori yang Di-scan

| No | Kategori | Admin | Lokasi / Target |
|---:|---|:---:|---|
| 1 | User Temporary Files | Tidak | `%TEMP%` & `%LOCALAPPDATA%\Temp` |
| 2 | Windows System Temp | Ya | `C:\Windows\Temp` |
| 3 | Windows Prefetch Cache | Ya | `C:\Windows\Prefetch` |
| 4 | Windows Update Cache | Ya | `C:\Windows\SoftwareDistribution\Download` |
| 5 | Delivery Optimization Cache | Ya | Cache P2P Windows Update |
| 6 | Error Reports & Crash Dumps | Tidak | Windows Error Reporting (WER) & CrashDumps |
| 7 | DirectX & GPU Shader Cache | Tidak | DirectX, NVIDIA, AMD, dan Intel shader cache |
| 8 | Browser Caches | Tidak | Hanya cache Chrome, Edge, Brave, Firefox, Opera |
| 9 | Windows Thumbnail Cache | Tidak | Explorer `thumbcache_*.db` |
| 10 | Developer Global Caches | Tidak | Cache global saja (`npm`, `pip`, `NuGet`, `Yarn`, `go-build`) |
| 11 | Windows System Logs | Ya | File log besar `CBS` & `DISM` |
| 12 | Desktop App Caches | Tidak | Cache VS Code, Discord, Teams, Spotify |

---

## Keamanan & Whitelist

Raco menerapkan lapisan pengaman (`is_protected_path`) tepat sebelum setiap penghapusan:
- **Tidak pernah menyentuh:** `Pictures`, `Documents`, `Videos`, `Music`, `Desktop`, `Downloads`, `OneDrive`, `Contacts`, `Favorites`, `Saved Games`, dan seluruh folder project Anda.
- **Tidak pernah menghapus:** Bookmark, password tersimpan, history, ekstensi, maupun cookies browser.
- **Tidak pernah merusak sistem:** Folder inti Windows (`System32`, `Program Files`, dll.) diblokir permanen.
- **File aktif aman:** File yang sedang dipakai aplikasi akan dilewati otomatis.

Untuk mengecualikan cache tertentu, edit `whitelist.conf` (di `%LOCALAPPDATA%\Raco\whitelist.conf` setelah instalasi):
```conf
# Contoh pengecualian (satu kata kunci per baris)
NVIDIA
npm-cache
```

---

## Pertanyaan Umum (FAQ)

**T: Kenapa Raco meminta izin Administrator?**  
Folder sistem seperti `C:\Windows\Temp`, `Prefetch`, dan `Windows Update Cache` pada Windows 7/10/11 membutuhkan hak Administrator. Tanpa izin Admin, Raco tetap aman membersihkan cache level user.

**T: Perintah `raco` tidak dikenali setelah menjalankan `install.bat`?**  
Tutup jendela CMD lama Anda dan buka **jendela CMD baru** agar Windows memuat ulang `PATH` terbaru.

**T: Apakah foto, dokumen, atau folder coding/project saya aman?**  
Ya, 100% aman. Raco hanya memindai folder cache/sampah resmi Windows & aplikasi, serta memblokir folder pribadi secara permanen di dalam kode.

---

## Cara Uninstall

Klik 2x `uninstall.bat` (atau jalankan `%LOCALAPPDATA%\Raco\uninstall.bat`) untuk menghapus Raco beserta PATH dan shortcut Desktop secara bersih.

## Lisensi

Dirilis di bawah [Lisensi MIT](LICENSE).
