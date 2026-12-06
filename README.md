<p align="center">
  <img src="assets/raco-banner.jpg" alt="Raco - Safe Deep Cleaner for Windows 7, 10, and 11" width="760" />
</p>

<h1 align="center">Raco</h1>

<p align="center">
  <strong>Raco for Windows — Safe deep cleaner &amp; storage scanner built for Windows 7, Windows 10, and Windows 11.</strong>
</p>

<p align="center">
  <a href="README.md"><strong>English</strong></a> &nbsp;|&nbsp; <a href="README.id.md">Bahasa Indonesia</a>
</p>

<p align="center">
  <img src="https://img.shields.io/badge/Windows-7%20%7C%2010%20%7C%2011-0078D6?style=flat-square&logo=windows&logoColor=white" alt="Windows 7 10 11" />
  <img src="https://img.shields.io/badge/Shell-Bash%20%2F%20CMD-4EAA25?style=flat-square&logo=gnubash&logoColor=white" alt="Bash / CMD" />
  <img src="https://img.shields.io/badge/Version-1.0.0-06B6D4?style=flat-square" alt="Version 1.0.0" />
  <img src="https://img.shields.io/badge/License-MIT-blue?style=flat-square" alt="MIT License" />
</p>

---

**Raco** (named after the *raccoon*, nature's tidiest little washer) is a lightweight, open-source CLI cleaner designed exclusively for **all versions of Windows — Windows 7, Windows 10, and Windows 11**.

It scans accumulated system junk, temporary files, and app caches first, shows you exactly how much space can be reclaimed, and cleans safely only after your confirmation — **never touching your personal files or project folders**.

---

## Features

- **Scan-First Always** — Scans every category first and prints a clear size & file-count report before deleting anything.
- **Built-in Safety Guard** — Permanently blocks personal folders (`Pictures`, `Documents`, `Videos`, `Music`, `Desktop`, `Downloads`, `OneDrive`), user project directories, and browser bookmarks/passwords/cookies.
- **Dry-Run Mode (`raco scan` / `--dry-run`)** — Inspect junk buildup with zero risk.
- **Selective Cleanup & Whitelist** — Clean everything, pick specific categories only, or protect custom paths in `whitelist.conf`.
- **Beginner & Developer Friendly** — Double-click the **Raco Cleaner** Desktop shortcut (auto Run as Administrator) or run `raco` from anywhere in CMD.
- **Zero Bloat** — No background daemons, no ads, no telemetry.

---

## Preview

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

## Quick Start

### Requirements
- **OS:** Windows 7, Windows 10, or Windows 11
- **Shell:** [Git for Windows (Git Bash)](https://git-scm.com/download/win), MSYS2, or WSL (`bash.exe`)

### Option 1: One-Line Install (PowerShell)
```powershell
irm https://raw.githubusercontent.com/LukmanHadi07/raco/master/install.ps1 | iex
```

### Option 2: Local Install (Clone / Download)
```cmd
git clone https://github.com/LukmanHadi07/raco.git
cd raco
install.bat
```

The installer automatically:
1. Installs Raco into `%LOCALAPPDATA%\Raco`
2. Adds the `raco` command to your Windows User `PATH`
3. Creates a **Raco Cleaner** Desktop shortcut (auto-elevates to Administrator)

---

## Usage

### Easy Mode (No Terminal Required)
Double-click **Raco Cleaner** on your Desktop → click **Yes** on the Administrator prompt → choose **`[1] Scan & Clean`** or **`[2] Scan Only`**.

### CLI Commands (From Any Folder in CMD)
Open a **new CMD window** and run:

| Command | Description |
|---|---|
| `raco` | Open the interactive menu |
| `raco scan` | Scan & report junk size only (dry-run, deletes nothing) |
| `raco clean` | Scan first, show summary, then clean after confirmation |
| `raco status` | Display Windows drive storage usage |
| `raco optimize` | Flush DNS cache & run DISM Component Cleanup (Admin) |
| `raco --admin` | Launch immediately as Administrator |
| `raco help` | Show help and options |

---

## What Raco Scans

| # | Category | Admin | Target |
|---:|---|:---:|---|
| 1 | User Temporary Files | No | `%TEMP%` & `%LOCALAPPDATA%\Temp` |
| 2 | Windows System Temp | Yes | `C:\Windows\Temp` |
| 3 | Windows Prefetch Cache | Yes | `C:\Windows\Prefetch` |
| 4 | Windows Update Cache | Yes | `C:\Windows\SoftwareDistribution\Download` |
| 5 | Delivery Optimization Cache | Yes | Windows Update P2P cache |
| 6 | Error Reports & Crash Dumps | No | Windows Error Reporting (WER) & CrashDumps |
| 7 | DirectX & GPU Shader Cache | No | DirectX, NVIDIA, AMD, and Intel shader caches |
| 8 | Browser Caches | No | Cache only for Chrome, Edge, Brave, Firefox, Opera |
| 9 | Windows Thumbnail Cache | No | Explorer `thumbcache_*.db` |
| 10 | Developer Global Caches | No | Global caches only (`npm`, `pip`, `NuGet`, `Yarn`, `go-build`) |
| 11 | Windows System Logs | Yes | Large `CBS` & `DISM` log files |
| 12 | Desktop App Caches | No | Cache for VS Code, Discord, Teams, Spotify |

---

## Safety & Whitelist

Raco enforces a hard-coded safety guard (`is_protected_path`) right before every delete operation:
- **Never touches:** `Pictures`, `Documents`, `Videos`, `Music`, `Desktop`, `Downloads`, `OneDrive`, `Contacts`, `Favorites`, `Saved Games`, or any user project folder.
- **Never deletes:** Browser bookmarks, saved passwords, history, extensions, or cookies.
- **Never removes:** Core Windows directories (`System32`, `Program Files`, etc.).
- **In-use files:** Files currently locked by running apps are safely skipped.

To exclude additional paths, edit `whitelist.conf` (located in `%LOCALAPPDATA%\Raco\whitelist.conf` after installation):
```conf
# Example exclusions (one keyword per line)
NVIDIA
npm-cache
```

---

## FAQ

**Q: Why does Raco ask for Administrator permission?**  
System folders like `C:\Windows\Temp`, `Prefetch`, and `Windows Update Cache` require Administrator rights on Windows 7/10/11. Without Admin rights, Raco still safely cleans user-level caches.

**Q: `raco` is not recognized after running `install.bat`?**  
Close your old CMD window and open a **new CMD window** so Windows reloads your updated `PATH`.

**Q: Will Raco delete my photos, downloads, or coding projects?**  
No. Raco only scans explicit Windows/application cache locations and blocks personal directories at the code level.

---

## Uninstall

Double-click `uninstall.bat` (or run `%LOCALAPPDATA%\Raco\uninstall.bat`) to cleanly remove Raco from `%LOCALAPPDATA%\Raco`, your User `PATH`, and your Desktop shortcut.

## License

Licensed under the [MIT License](LICENSE).
