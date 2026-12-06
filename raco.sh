#!/usr/bin/env bash
# ==============================================================================
#  Raco - Safe Deep Cleaner & Storage Scanner for Windows 7 / 10 / 11
#  Si Rakun Pembersih Storage Windows 7, 10 & 11
#
#  Aman untuk semua Windows (Windows 7, 10, dan 11):
#  - Selalu melakukan SCAN terlebih dahulu sebelum menghapus apa pun.
#  - TIDAK PERNAH menyentuh file pribadi (Pictures, Documents, Videos, Music,
#    Desktop, Downloads, OneDrive) maupun folder Project/Source Code.
#  - Mendukung mode --dry-run, whitelist.conf, dan pemilihan kategori.
# ==============================================================================

set -u
shopt -s nullglob dotglob

VERSION="1.0.0"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
WHITELIST_FILE="${SCRIPT_DIR}/whitelist.conf"
LOG_FILE="${SCRIPT_DIR}/raco.log"

# ------------------------------------------------------------------------------
# Colors & UI Symbols (ANSI)
# ------------------------------------------------------------------------------
if [[ -t 1 ]]; then
    C_RESET='\033[0m'
    C_BOLD='\033[1m'
    C_DIM='\033[2m'
    C_RED='\033[0;31m'
    C_GREEN='\033[0;32m'
    C_YELLOW='\033[0;33m'
    C_BLUE='\033[0;34m'
    C_MAGENTA='\033[0;35m'
    C_CYAN='\033[0;36m'
    C_WHITE='\033[1;37m'
else
    C_RESET='' C_BOLD='' C_DIM='' C_RED='' C_GREEN='' C_YELLOW=''
    C_BLUE='' C_MAGENTA='' C_CYAN='' C_WHITE=''
fi

ICON_OK="${C_GREEN}✔${C_RESET}"
ICON_WARN="${C_YELLOW}⚠${C_RESET}"
ICON_ERR="${C_RED}✖${C_RESET}"
ICON_INFO="${C_CYAN}ℹ${C_RESET}"
ICON_SCAN="${C_MAGENTA}◉${C_RESET}"

# ------------------------------------------------------------------------------
# Runtime Flags
# ------------------------------------------------------------------------------
DRY_RUN=0
AUTO_YES=0
INCLUDE_RECYCLE_BIN=0
IS_ADMIN=0

# ------------------------------------------------------------------------------
# Environment Path Normalization (Git Bash / MSYS2 / WSL)
# ------------------------------------------------------------------------------
to_posix_path() {
    local p="$1"
    if command -v cygpath >/dev/null 2>&1; then
        cygpath -u "$p" 2>/dev/null
    elif command -v wslpath >/dev/null 2>&1; then
        wslpath -u "$p" 2>/dev/null
    else
        echo "$p" | sed -E 's|^([A-Za-z]):|/\L\1|; s|\\|/|g'
    fi
}

init_win_env() {
    # Support both Git Bash/MSYS2 and WSL (query cmd.exe when Windows env vars are absent)
    local raw_windir="${WINDIR:-}"
    local raw_localapp="${LOCALAPPDATA:-}"
    local raw_appdata="${APPDATA:-}"
    local raw_progdata="${PROGRAMDATA:-}"
    local raw_temp="${TEMP:-}"
    local raw_userprof="${USERPROFILE:-}"

    if [[ -z "$raw_userprof" ]] && command -v cmd.exe >/dev/null 2>&1; then
        raw_windir="$(cmd.exe /c "echo %WINDIR%" 2>/dev/null | tr -d '\r')"
        raw_localapp="$(cmd.exe /c "echo %LOCALAPPDATA%" 2>/dev/null | tr -d '\r')"
        raw_appdata="$(cmd.exe /c "echo %APPDATA%" 2>/dev/null | tr -d '\r')"
        raw_progdata="$(cmd.exe /c "echo %PROGRAMDATA%" 2>/dev/null | tr -d '\r')"
        raw_temp="$(cmd.exe /c "echo %TEMP%" 2>/dev/null | tr -d '\r')"
        raw_userprof="$(cmd.exe /c "echo %USERPROFILE%" 2>/dev/null | tr -d '\r')"
    fi

    if [[ -n "$raw_windir" ]]; then
        WIN_DIR="$(to_posix_path "$raw_windir")"
    elif [[ -d "/mnt/c/Windows" ]]; then
        WIN_DIR="/mnt/c/Windows"
    else
        WIN_DIR="/c/Windows"
    fi

    if [[ -n "$raw_userprof" ]]; then
        USER_HOME="$(to_posix_path "$raw_userprof")"
    else
        USER_HOME="$HOME"
    fi

    if [[ -n "$raw_localapp" ]]; then
        LOCAL_APP="$(to_posix_path "$raw_localapp")"
    else
        LOCAL_APP="${USER_HOME}/AppData/Local"
    fi

    if [[ -n "$raw_appdata" ]]; then
        ROAMING_APP="$(to_posix_path "$raw_appdata")"
    else
        ROAMING_APP="${USER_HOME}/AppData/Roaming"
    fi

    if [[ -n "$raw_progdata" ]]; then
        PROG_DATA="$(to_posix_path "$raw_progdata")"
    elif [[ -d "/mnt/c/ProgramData" ]]; then
        PROG_DATA="/mnt/c/ProgramData"
    else
        PROG_DATA="/c/ProgramData"
    fi

    if [[ -n "$raw_temp" ]]; then
        USER_TEMP="$(to_posix_path "$raw_temp")"
    else
        USER_TEMP="${LOCAL_APP}/Temp"
    fi
}

check_admin() {
    if command -v net.exe >/dev/null 2>&1; then
        if net.exe session >/dev/null 2>&1; then
            IS_ADMIN=1
            return 0
        fi
    elif command -v net >/dev/null 2>&1; then
        if net session >/dev/null 2>&1; then
            IS_ADMIN=1
            return 0
        fi
    fi
    IS_ADMIN=0
    return 1
}

# ------------------------------------------------------------------------------
# Safety Guard & Whitelist
# ------------------------------------------------------------------------------
WHITELIST_PATTERNS=()

load_whitelist() {
    WHITELIST_PATTERNS=()
    [[ ! -f "$WHITELIST_FILE" ]] && return
    while IFS= read -r line || [[ -n "$line" ]]; do
        line="${line%%#*}"
        line="$(echo "$line" | sed -E 's/^[[:space:]]+|[[:space:]]+$//g')"
        [[ -z "$line" ]] && continue
        WHITELIST_PATTERNS+=("$line")
    done < "$WHITELIST_FILE"
}

is_whitelisted() {
    local target="$1"
    local target_lower="${target,,}"
    for pat in "${WHITELIST_PATTERNS[@]}"; do
        local pat_lower="${pat,,}"
        if [[ "$target_lower" == *"$pat_lower"* ]]; then
            return 0
        fi
    done
    return 1
}

# Hard-coded safety guard: NEVER allow deletion of personal folders or system roots
is_protected_path() {
    local p="$1"
    local clean="${p%/}"
    local lower="${clean,,}"

    # Empty or root paths (Git Bash /c, WSL /mnt/c, or C:)
    if [[ -z "$lower" || "$lower" == "/" || "$lower" == "/mnt" || "$lower" =~ ^/(mnt/)?[a-z]$ || "$lower" =~ ^[a-z]:$ ]]; then
        return 0
    fi

    # Critical system roots
    case "$lower" in
        "/c/windows"|"/c/windows/system32"|"/c/program files"|"/c/program files (x86)"|"/c/users"|"/c/programdata"| \
        "/mnt/c/windows"|"/mnt/c/windows/system32"|"/mnt/c/program files"|"/mnt/c/program files (x86)"|"/mnt/c/users"|"/mnt/c/programdata")
            return 0
            ;;
    esac

    # Personal user directories (NEVER touch images, docs, projects, etc.)
    local user_lower="${USER_HOME,,}"
    case "$lower" in
        "$user_lower"|"$user_lower/desktop"*|"$user_lower/documents"*|"$user_lower/pictures"*|"$user_lower/videos"*|"$user_lower/music"*|"$user_lower/downloads"*|"$user_lower/onedrive"*|"$user_lower/contacts"*|"$user_lower/favorites"*|"$user_lower/saved games"*)
            return 0
            ;;
    esac

    # User whitelist
    if is_whitelisted "$clean"; then
        return 0
    fi

    return 1
}

# ------------------------------------------------------------------------------
# Formatting Helpers
# ------------------------------------------------------------------------------
format_bytes() {
    local bytes="${1:-0}"
    awk -v b="$bytes" 'BEGIN {
        if (b >= 1073741824) printf "%.2f GB", b/1073741824;
        else if (b >= 1048576) printf "%.2f MB", b/1048576;
        else if (b >= 1024) printf "%.1f KB", b/1024;
        else printf "%d B", b;
    }'
}

get_dir_size_bytes() {
    local target="$1"
    [[ ! -e "$target" ]] && echo 0 && return
    local out
    out=$(du -sb "$target" 2>/dev/null | awk '{print $1}')
    if [[ "$out" =~ ^[0-9]+$ ]]; then
        echo "$out"
    else
        out=$(du -sk "$target" 2>/dev/null | awk '{print $1}')
        if [[ "$out" =~ ^[0-9]+$ ]]; then
            echo $(( out * 1024 ))
        else
            echo 0
        fi
    fi
}

get_file_count() {
    local target="$1"
    [[ ! -e "$target" ]] && echo 0 && return
    if [[ -f "$target" ]]; then
        echo 1
        return
    fi
    local cnt
    cnt=$(find "$target" -maxdepth 6 -type f 2>/dev/null | wc -l)
    echo "${cnt// /}"
}

print_banner() {
    echo ""
    echo -e "${C_CYAN}${C_BOLD}   ____                      ${C_RESET}"
    echo -e "${C_CYAN}${C_BOLD}  |  _ \\ __ _  ___ ___       ${C_RESET}  ${C_DIM}v${VERSION} (Windows 7 / 10 / 11)${C_RESET}"
    echo -e "${C_CYAN}${C_BOLD}  | |_) / _\` |/ __/ _ \\      ${C_RESET}  ${C_DIM}Si Rakun Pembersih Storage${C_RESET}"
    echo -e "${C_CYAN}${C_BOLD}  |  _ < (_| | (_| (_) |     ${C_RESET}"
    echo -e "${C_CYAN}${C_BOLD}  |_| \\_\\__,_|\\___\\___/      ${C_RESET}"
    echo -e "${C_DIM}  ─────────────────────────────────────────────────────────────${C_RESET}"
    if [[ "$IS_ADMIN" -eq 1 ]]; then
        echo -e "  Status: ${C_GREEN}${C_BOLD}Administrator${C_RESET} ${C_DIM}(Full System & User Scan)${C_RESET}"
    else
        echo -e "  Status: ${C_YELLOW}${C_BOLD}Standard User${C_RESET} ${C_DIM}(Ketik 'raco --admin' untuk scan sistem penuh)${C_RESET}"
    fi
    if [[ "$DRY_RUN" -eq 1 ]]; then
        echo -e "  Mode  : ${C_MAGENTA}${C_BOLD}DRY-RUN / SCAN ONLY${C_RESET} ${C_DIM}(Tidak ada file yang dihapus)${C_RESET}"
    fi
    echo -e "  Guard : ${C_GREEN}Pictures, Documents, Videos, Downloads & Projects DILINDUNGI${C_RESET}"
    echo ""
}

# ------------------------------------------------------------------------------
# Category Definitions (Safe Windows 11 Junk & Caches ONLY)
# ------------------------------------------------------------------------------
CAT_IDS=()
CAT_NAMES=()
CAT_NEEDS_ADMIN=()
CAT_DESC=()
CAT_PATHS=()
CAT_SIZES=()
CAT_COUNTS=()
CAT_SELECTED=()

add_category() {
    CAT_IDS+=("$1")
    CAT_NAMES+=("$2")
    CAT_NEEDS_ADMIN+=("$3")
    CAT_DESC+=("$4")
    CAT_PATHS+=("$5")
    CAT_SIZES+=(0)
    CAT_COUNTS+=(0)
    CAT_SELECTED+=(1)
}

init_categories() {
    CAT_IDS=() CAT_NAMES=() CAT_NEEDS_ADMIN=() CAT_DESC=()
    CAT_PATHS=() CAT_SIZES=() CAT_COUNTS=() CAT_SELECTED=()

    # 1. User Temp Files
    add_category "user_temp" \
        "User Temporary Files" \
        0 \
        "File sementara aplikasi & installer di %TEMP%" \
        "${USER_TEMP}|${LOCAL_APP}/Temp"

    # 2. Windows System Temp
    add_category "win_temp" \
        "Windows System Temp" \
        1 \
        "File sementara sistem di C:\\Windows\\Temp" \
        "${WIN_DIR}/Temp"

    # 3. Windows Prefetch
    add_category "prefetch" \
        "Windows Prefetch Cache" \
        1 \
        "Cache peluncuran aplikasi lama (dibangun ulang otomatis oleh Windows)" \
        "${WIN_DIR}/Prefetch"

    # 4. Windows Update Download Cache
    add_category "win_update" \
        "Windows Update Cache" \
        1 \
        "Sisa file unduhan Windows Update (SoftwareDistribution\\Download)" \
        "${WIN_DIR}/SoftwareDistribution/Download"

    # 5. Delivery Optimization Cache
    add_category "delivery_opt" \
        "Delivery Optimization Cache" \
        1 \
        "Cache P2P pembaruan Windows 11" \
        "${WIN_DIR}/SoftwareDistribution/DeliveryOptimization/Cache|${WIN_DIR}/ServiceProfiles/NetworkService/AppData/Local/Microsoft/Windows/DeliveryOptimization/Cache"

    # 6. Crash Dumps & Error Reports
    add_category "crash_reports" \
        "Error Reports & Crash Dumps" \
        0 \
        "Laporan crash Windows (WER) & dump memori lama" \
        "${LOCAL_APP}/CrashDumps|${PROG_DATA}/Microsoft/Windows/WER/ReportArchive|${PROG_DATA}/Microsoft/Windows/WER/ReportQueue|${PROG_DATA}/Microsoft/Windows/WER/Temp|${WIN_DIR}/Minidump"

    # 7. GPU & DirectX Shader Cache
    add_category "shader_cache" \
        "DirectX & GPU Shader Cache" \
        0 \
        "Cache shader DirectX, NVIDIA, AMD, dan Intel" \
        "${LOCAL_APP}/D3DSCache|${LOCAL_APP}/NVIDIA/DXCache|${LOCAL_APP}/NVIDIA/GLCache|${LOCAL_APP}/AMD/DxCache|${LOCAL_APP}/Intel/ShaderCache|${ROAMING_APP}/NVIDIA/ComputeCache"

    # 8. Browser Caches (ONLY Cache, NEVER Bookmarks/Passwords/History/Cookies)
    add_category "browser_cache" \
        "Browser Caches (Chrome/Edge/Brave/FF)" \
        0 \
        "Hanya cache web (Bookmark, Password, History & Cookies AMAN)" \
        "${LOCAL_APP}/Google/Chrome/User Data/*/Cache/Cache_Data|${LOCAL_APP}/Google/Chrome/User Data/*/Code Cache|${LOCAL_APP}/Google/Chrome/User Data/*/GPUCache|${LOCAL_APP}/Microsoft/Edge/User Data/*/Cache/Cache_Data|${LOCAL_APP}/Microsoft/Edge/User Data/*/Code Cache|${LOCAL_APP}/Microsoft/Edge/User Data/*/GPUCache|${LOCAL_APP}/BraveSoftware/Brave-Browser/User Data/*/Cache/Cache_Data|${LOCAL_APP}/BraveSoftware/Brave-Browser/User Data/*/Code Cache|${LOCAL_APP}/Mozilla/Firefox/Profiles/*/cache2|${LOCAL_APP}/Opera Software/Opera Stable/Cache/Cache_Data"

    # 9. Windows Explorer Thumbnail Cache
    add_category "thumb_cache" \
        "Windows Thumbnail Cache" \
        0 \
        "Cache pratinjau gambar Explorer (thumbcache_*.db)" \
        "${LOCAL_APP}/Microsoft/Windows/Explorer/thumbcache_*.db"

    # 10. Developer Global Caches (NEVER touches user project folders)
    add_category "dev_cache" \
        "Developer Global Caches (npm/pip/NuGet)" \
        0 \
        "Cache paket global saja (TIDAK menyentuh folder project Anda)" \
        "${LOCAL_APP}/npm-cache/_cacache|${ROAMING_APP}/npm-cache/_cacache|${LOCAL_APP}/pip/cache|${LOCAL_APP}/NuGet/v3-cache|${LOCAL_APP}/Yarn/Cache|${LOCAL_APP}/go-build"

    # 11. Windows System Logs
    add_category "win_logs" \
        "Windows System Logs (CBS/DISM)" \
        1 \
        "File log besar sistem Windows yang menumpuk" \
        "${WIN_DIR}/Logs/CBS/*.log|${WIN_DIR}/Logs/CBS/*.cab|${WIN_DIR}/Logs/DISM/*.log"

    # 12. Desktop App Caches (VS Code, Discord, Teams, Spotify)
    add_category "app_cache" \
        "App Caches (VSCode/Discord/Teams/Spotify)" \
        0 \
        "Cache aplikasi desktop (login & setting tetap aman)" \
        "${ROAMING_APP}/Code/Cache/Cache_Data|${ROAMING_APP}/Code/CachedData|${ROAMING_APP}/Code/GPUCache|${ROAMING_APP}/discord/Cache/Cache_Data|${ROAMING_APP}/discord/Code Cache|${ROAMING_APP}/discord/GPUCache|${LOCAL_APP}/Spotify/Data|${LOCAL_APP}/Packages/MSTeams_8wekyb3d8bbwe/LocalCache/Microsoft/MSTeams/EBWebView/Default/Cache/Cache_Data"
}

# Expand pipe-separated patterns into unique existing non-protected paths
# Handles paths containing spaces safely (e.g. "User Data", "Opera Software")
expand_category_paths() {
    local raw="$1"
    local IFS='|'
    local seen=()
    local result=()
    local pattern m

    for pattern in $raw; do
        [[ -z "$pattern" ]] && continue
        while IFS= read -r m; do
            [[ -z "$m" || ! -e "$m" ]] && continue
            if is_protected_path "$m"; then
                continue
            fi
            local dup=0
            local s
            for s in "${seen[@]}"; do
                if [[ "${s,,}" == "${m,,}" ]]; then
                    dup=1
                    break
                fi
            done
            if [[ "$dup" -eq 0 ]]; then
                seen+=("$m")
                result+=("$m")
            fi
        done < <(compgen -G "$pattern" 2>/dev/null || true)
    done

    if [[ "${#result[@]}" -gt 0 ]]; then
        printf '%s\n' "${result[@]}"
    fi
}

# ------------------------------------------------------------------------------
# Scanning Engine
# ------------------------------------------------------------------------------
TOTAL_SCAN_BYTES=0
TOTAL_SCAN_FILES=0

run_scan() {
    TOTAL_SCAN_BYTES=0
    TOTAL_SCAN_FILES=0

    echo -e "  ${ICON_SCAN} ${C_BOLD}Raco sedang memindai sampah & cache di Windows Anda...${C_RESET}"
    echo ""

    local total_cats="${#CAT_IDS[@]}"
    local i
    for (( i=0; i<total_cats; i++ )); do
        local name="${CAT_NAMES[$i]}"
        local needs_admin="${CAT_NEEDS_ADMIN[$i]}"
        local raw_paths="${CAT_PATHS[$i]}"

        printf "  ${C_CYAN}[%2d/%2d]${C_RESET} Scanning %-42s" "$((i+1))" "$total_cats" "${name}..."

        if [[ "$needs_admin" -eq 1 && "$IS_ADMIN" -eq 0 ]]; then
            CAT_SIZES[$i]=0
            CAT_COUNTS[$i]=0
            CAT_SELECTED[$i]=0
            printf " ${C_YELLOW}butuh Admin${C_RESET}\n"
            continue
        fi

        local cat_bytes=0
        local cat_files=0
        local path_item

        while IFS= read -r path_item; do
            [[ -z "$path_item" ]] && continue
            local sz cnt
            sz="$(get_dir_size_bytes "$path_item")"
            cnt="$(get_file_count "$path_item")"
            cat_bytes=$(( cat_bytes + sz ))
            cat_files=$(( cat_files + cnt ))
        done < <(expand_category_paths "$raw_paths")

        CAT_SIZES[$i]="$cat_bytes"
        CAT_COUNTS[$i]="$cat_files"

        if [[ "$cat_bytes" -gt 0 ]]; then
            CAT_SELECTED[$i]=1
            TOTAL_SCAN_BYTES=$(( TOTAL_SCAN_BYTES + cat_bytes ))
            TOTAL_SCAN_FILES=$(( TOTAL_SCAN_FILES + cat_files ))
            printf " ${C_GREEN}%10s${C_RESET} ${C_DIM}(%d file)${C_RESET}\n" "$(format_bytes "$cat_bytes")" "$cat_files"
        else
            CAT_SELECTED[$i]=0
            printf " ${C_DIM}%10s${C_RESET}\n" "Bersih"
        fi
    done

    echo ""
    print_scan_summary
}

print_scan_summary() {
    echo -e "${C_DIM}  ─────────────────────────────────────────────────────────────${C_RESET}"
    echo -e "  ${C_BOLD}${C_WHITE}HASIL SCANNING SAMPAH & CACHE${C_RESET}"
    echo -e "${C_DIM}  ─────────────────────────────────────────────────────────────${C_RESET}"
    printf "  ${C_DIM}%-3s %-40s %10s %9s${C_RESET}\n" "No" "Kategori" "Ukuran" "File"
    echo -e "${C_DIM}  ─────────────────────────────────────────────────────────────${C_RESET}"

    local total_cats="${#CAT_IDS[@]}"
    local i found_any=0
    for (( i=0; i<total_cats; i++ )); do
        local sz="${CAT_SIZES[$i]}"
        local cnt="${CAT_COUNTS[$i]}"
        local name="${CAT_NAMES[$i]}"
        local mark="${C_DIM}·${C_RESET}"
        if [[ "$sz" -gt 0 ]]; then
            found_any=1
            if [[ "${CAT_SELECTED[$i]}" -eq 1 ]]; then
                mark="${C_GREEN}✔${C_RESET}"
            else
                mark="${C_YELLOW}○${C_RESET}"
            fi
            printf "  %b %2d. %-37s ${C_YELLOW}%10s${C_RESET} %8d\n" \
                "$mark" "$((i+1))" "${name:0:37}" "$(format_bytes "$sz")" "$cnt"
        fi
    done

    if [[ "$found_any" -eq 0 ]]; then
        echo -e "  ${ICON_OK} Storage Anda sudah bersih! Tidak ditemukan sampah signifikan."
    fi

    echo -e "${C_DIM}  ─────────────────────────────────────────────────────────────${C_RESET}"
    echo -e "  Total dapat dibersihkan : ${C_GREEN}${C_BOLD}$(format_bytes "$TOTAL_SCAN_BYTES")${C_RESET} (${TOTAL_SCAN_FILES} file)"
    echo -e "${C_DIM}  ─────────────────────────────────────────────────────────────${C_RESET}"
    echo ""
}

# ------------------------------------------------------------------------------
# Cleaning Engine
# ------------------------------------------------------------------------------
safe_clean_path() {
    local target="$1"

    # Double-check safety guard right before deletion
    if is_protected_path "$target"; then
        echo -e "    ${ICON_WARN} Dilewati (Dilindungi): $target"
        return 1
    fi

    if [[ ! -e "$target" ]]; then
        return 0
    fi

    if [[ "$DRY_RUN" -eq 1 ]]; then
        echo -e "    ${C_DIM}[DRY-RUN] Akan membersihkan: $target${C_RESET}"
        return 0
    fi

    if [[ -f "$target" ]]; then
        rm -f "$target" 2>/dev/null || true
    elif [[ -d "$target" ]]; then
        find "$target" -mindepth 1 -maxdepth 1 -print0 2>/dev/null | while IFS= read -r -d '' child; do
            if is_protected_path "$child"; then
                continue
            fi
            rm -rf "$child" 2>/dev/null || true
        done
    fi
}

execute_cleanup() {
    if [[ "$TOTAL_SCAN_BYTES" -eq 0 ]]; then
        echo -e "  ${ICON_OK} Tidak ada sampah yang perlu dibersihkan."
        return 0
    fi

    if [[ "$DRY_RUN" -eq 1 ]]; then
        echo -e "  ${ICON_INFO} Mode ${C_BOLD}--dry-run${C_RESET} aktif. Tidak ada file yang dihapus."
        echo -e "  ${C_DIM}Jalankan 'raco clean' untuk membersihkan sampah di atas.${C_RESET}"
        return 0
    fi

    local total_freed=0
    local total_cats="${#CAT_IDS[@]}"
    local stopped_wuauserv=0
    local i

    echo ""
    echo -e "  ${C_CYAN}${C_BOLD}Raco mulai membersihkan secara aman...${C_RESET}"
    echo ""

    for (( i=0; i<total_cats; i++ )); do
        if [[ "${CAT_IDS[$i]}" == "win_update" && "${CAT_SELECTED[$i]}" -eq 1 && "${CAT_SIZES[$i]}" -gt 0 && "$IS_ADMIN" -eq 1 ]]; then
            echo -e "  ${C_DIM}Menghentikan sementara layanan Windows Update (wuauserv)...${C_RESET}"
            net.exe stop wuauserv >/dev/null 2>&1 && stopped_wuauserv=1 || true
        fi
    done

    for (( i=0; i<total_cats; i++ )); do
        [[ "${CAT_SELECTED[$i]}" -ne 1 ]] && continue
        [[ "${CAT_SIZES[$i]}" -eq 0 ]] && continue

        local name="${CAT_NAMES[$i]}"
        local before_sz="${CAT_SIZES[$i]}"
        local raw_paths="${CAT_PATHS[$i]}"

        printf "  ${C_CYAN}▸${C_RESET} Membersihkan %-40s" "${name}..."

        local after_sz=0
        local path_item
        while IFS= read -r path_item; do
            [[ -z "$path_item" ]] && continue
            safe_clean_path "$path_item"
            local rem
            rem="$(get_dir_size_bytes "$path_item")"
            after_sz=$(( after_sz + rem ))
        done < <(expand_category_paths "$raw_paths")

        local freed=$(( before_sz - after_sz ))
        [[ "$freed" -lt 0 ]] && freed=0
        total_freed=$(( total_freed + freed ))

        if [[ "$after_sz" -gt 0 ]]; then
            printf " ${C_GREEN}✔ -%s${C_RESET} ${C_DIM}(sisa %s sedang dipakai sistem)${C_RESET}\n" \
                "$(format_bytes "$freed")" "$(format_bytes "$after_sz")"
        else
            printf " ${C_GREEN}✔ -%s${C_RESET}\n" "$(format_bytes "$freed")"
        fi
    done

    if [[ "$stopped_wuauserv" -eq 1 ]]; then
        echo -e "  ${C_DIM}Menjalankan kembali layanan Windows Update (wuauserv)...${C_RESET}"
        net.exe start wuauserv >/dev/null 2>&1 || true
    fi

    if [[ "$INCLUDE_RECYCLE_BIN" -eq 1 ]]; then
        printf "  ${C_CYAN}▸${C_RESET} Mengosongkan %-40s" "Recycle Bin..."
        if command -v powershell.exe >/dev/null 2>&1; then
            powershell.exe -NoProfile -Command "Clear-RecycleBin -Force -ErrorAction SilentlyContinue" >/dev/null 2>&1 || true
            printf " ${C_GREEN}✔ Selesai${C_RESET}\n"
        else
            printf " ${C_YELLOW}Dilewati${C_RESET}\n"
        fi
    fi

    {
        echo "[$(date '+%Y-%m-%d %H:%M:%S')] Cleaned: $(format_bytes "$total_freed") (Admin=$IS_ADMIN)"
    } >> "$LOG_FILE" 2>/dev/null || true

    echo ""
    echo -e "${C_DIM}  ─────────────────────────────────────────────────────────────${C_RESET}"
    echo -e "  ${ICON_OK} ${C_GREEN}${C_BOLD}Pembersihan selesai!${C_RESET}"
    echo -e "  Total ruang yang berhasil dibebaskan: ${C_GREEN}${C_BOLD}$(format_bytes "$total_freed")${C_RESET}"
    echo -e "  ${C_DIM}Catatan: File yang sedang digunakan aplikasi aktif dilewati otomatis.${C_RESET}"
    echo -e "${C_DIM}  ─────────────────────────────────────────────────────────────${C_RESET}"
    echo ""
}

# ------------------------------------------------------------------------------
# Interactive Selection & Confirmation
# ------------------------------------------------------------------------------
select_categories_interactive() {
    echo -e "  ${C_BOLD}Masukkan nomor kategori yang ingin DIHAPUS (pisahkan spasi),${C_RESET}"
    echo -e "  ${C_DIM}contoh: 1 2 8 10  (atau ketik 'all' untuk semua)${C_RESET}"
    printf "  Pilihan Anda > "
    read -r picks

    if [[ "${picks,,}" == "all" ]]; then
        return 0
    fi

    local total_cats="${#CAT_IDS[@]}"
    local i
    for (( i=0; i<total_cats; i++ )); do
        CAT_SELECTED[$i]=0
    done

    for num in $picks; do
        if [[ "$num" =~ ^[0-9]+$ ]]; then
            local idx=$(( num - 1 ))
            if [[ "$idx" -ge 0 && "$idx" -lt "$total_cats" && "${CAT_SIZES[$idx]}" -gt 0 ]]; then
                CAT_SELECTED[$idx]=1
            fi
        fi
    done

    local sel_bytes=0 sel_files=0
    for (( i=0; i<total_cats; i++ )); do
        if [[ "${CAT_SELECTED[$i]}" -eq 1 ]]; then
            sel_bytes=$(( sel_bytes + CAT_SIZES[$i] ))
            sel_files=$(( sel_files + CAT_COUNTS[$i] ))
        fi
    done
    TOTAL_SCAN_BYTES="$sel_bytes"
    TOTAL_SCAN_FILES="$sel_files"
    print_scan_summary
}

confirm_and_clean() {
    if [[ "$TOTAL_SCAN_BYTES" -eq 0 ]]; then
        return 0
    fi

    if [[ "$DRY_RUN" -eq 1 ]]; then
        execute_cleanup
        return 0
    fi

    if [[ "$AUTO_YES" -eq 1 ]]; then
        execute_cleanup
        return 0
    fi

    echo -e "  ${C_BOLD}Pilih tindakan:${C_RESET}"
    echo -e "   ${C_GREEN}[A]${C_RESET} Bersihkan semua sampah yang ditemukan ($(format_bytes "$TOTAL_SCAN_BYTES"))"
    echo -e "   ${C_CYAN}[S]${C_RESET} Pilih kategori tertentu saja"
    echo -e "   ${C_YELLOW}[R]${C_RESET} Bersihkan semua + kosongkan Recycle Bin"
    echo -e "   ${C_RED}[Q]${C_RESET} Batal (keluar tanpa menghapus apa pun)"
    echo ""
    printf "  Pilihan [A/S/R/Q] > "
    read -r choice

    case "${choice^^}" in
        A|Y)
            execute_cleanup
            ;;
        S)
            select_categories_interactive
            if [[ "$TOTAL_SCAN_BYTES" -gt 0 ]]; then
                printf "  Lanjutkan bersihkan kategori terpilih? [y/N] > "
                read -r ok
                if [[ "${ok^^}" == "Y" ]]; then
                    execute_cleanup
                else
                    echo -e "  ${ICON_INFO} Dibatalkan."
                fi
            else
                echo -e "  ${ICON_INFO} Tidak ada kategori yang dipilih."
            fi
            ;;
        R)
            INCLUDE_RECYCLE_BIN=1
            execute_cleanup
            ;;
        *)
            echo -e "  ${ICON_INFO} Dibatalkan. Tidak ada file yang dihapus."
            ;;
    esac
}

# ------------------------------------------------------------------------------
# Extra Commands: status & optimize
# ------------------------------------------------------------------------------
cmd_status() {
    print_banner
    echo -e "  ${C_BOLD}${C_WHITE}STATUS STORAGE WINDOWS${C_RESET}"
    echo -e "${C_DIM}  ─────────────────────────────────────────────────────────────${C_RESET}"
    if command -v powershell.exe >/dev/null 2>&1; then
        powershell.exe -NoProfile -Command "Get-PSDrive -PSProvider FileSystem | Where-Object { \$_.Used -ne \$null } | ForEach-Object { \$free = [math]::Round(\$_.Free/1GB,2); \$used = [math]::Round(\$_.Used/1GB,2); \$tot = [math]::Round((\$_.Used+\$_.Free)/1GB,2); Write-Host ('  Drive ' + \$_.Name + ':\   Terpakai: ' + \$used + ' GB  |  Tersedia: ' + \$free + ' GB  |  Total: ' + \$tot + ' GB') }" 2>/dev/null || true
    elif command -v df >/dev/null 2>&1; then
        df -h /mnt/c /c 2>/dev/null | awk 'NR==1 || !seen[$1]++ {printf "  %-18s %8s %8s %8s %6s\n", $1, $2, $3, $4, $5}'
    fi
    echo -e "${C_DIM}  ─────────────────────────────────────────────────────────────${C_RESET}"
    echo ""
}

cmd_optimize() {
    print_banner
    echo -e "  ${C_BOLD}${C_WHITE}OPTIMASI RINGAN WINDOWS${C_RESET}"
    echo -e "${C_DIM}  ─────────────────────────────────────────────────────────────${C_RESET}"

    echo -e "  ${C_CYAN}▸${C_RESET} Flushing DNS Cache..."
    if command -v ipconfig.exe >/dev/null 2>&1; then
        ipconfig.exe /flushdns >/dev/null 2>&1 && echo -e "    ${ICON_OK} DNS Cache dibersihkan." || echo -e "    ${ICON_WARN} Gagal flush DNS."
    fi

    if [[ "$IS_ADMIN" -eq 1 ]]; then
        echo -e "  ${C_CYAN}▸${C_RESET} Membersihkan komponen Windows Update lama (DISM StartComponentCleanup)..."
        if [[ "$DRY_RUN" -eq 1 ]]; then
            echo -e "    ${C_DIM}[DRY-RUN] Akan menjalankan: dism /Online /Cleanup-Image /StartComponentCleanup${C_RESET}"
        else
            if command -v dism.exe >/dev/null 2>&1; then
                dism.exe /Online /Cleanup-Image /StartComponentCleanup 2>/dev/null && echo -e "    ${ICON_OK} DISM Component Cleanup selesai." || echo -e "    ${ICON_WARN} DISM dilewati."
            fi
        fi
    else
        echo -e "  ${ICON_WARN} DISM Component Cleanup membutuhkan Run as Administrator."
    fi
    echo ""
}

print_help() {
    print_banner
    echo -e "  ${C_BOLD}Penggunaan:${C_RESET}"
    echo -e "    raco [perintah] [opsi]"
    echo ""
    echo -e "  ${C_BOLD}Perintah:${C_RESET}"
    echo -e "    ${C_CYAN}(kosong)${C_RESET}     Menu interaktif (Scan -> Konfirmasi -> Clean)"
    echo -e "    ${C_CYAN}scan${C_RESET}         Hanya scan & tampilkan laporan sampah (tanpa hapus)"
    echo -e "    ${C_CYAN}clean${C_RESET}        Scan sampah lalu tawarkan pembersihan aman"
    echo -e "    ${C_CYAN}status${C_RESET}       Cek kapasitas storage drive Windows"
    echo -e "    ${C_CYAN}optimize${C_RESET}     Flush DNS & DISM cleanup (butuh Admin)"
    echo -e "    ${C_CYAN}help${C_RESET}         Tampilkan bantuan ini"
    echo ""
    echo -e "  ${C_BOLD}Opsi:${C_RESET}"
    echo -e "    ${C_YELLOW}--dry-run${C_RESET}    Simulasi saja, tidak menghapus file apa pun"
    echo -e "    ${C_YELLOW}--admin${C_RESET}      Buka ulang langsung sebagai Administrator"
    echo -e "    ${C_YELLOW}-y, --yes${C_RESET}    Langsung bersihkan setelah scan tanpa konfirmasi"
    echo ""
    echo -e "  ${C_BOLD}Whitelist:${C_RESET}"
    echo -e "    Tambahkan path yang ingin dikecualikan ke ${C_DIM}whitelist.conf${C_RESET}"
    echo ""
}

# ------------------------------------------------------------------------------
# Interactive Main Menu
# ------------------------------------------------------------------------------
interactive_menu() {
    while true; do
        print_banner
        echo -e "  ${C_BOLD}Menu Utama Raco:${C_RESET}"
        echo -e "   ${C_CYAN}[1]${C_RESET} ${C_BOLD}Scan & Clean${C_RESET}      ${C_DIM}- Scan sampah menumpuk lalu bersihkan dengan aman${C_RESET}"
        echo -e "   ${C_CYAN}[2]${C_RESET} ${C_BOLD}Scan Only${C_RESET}         ${C_DIM}- Hanya cek ukuran sampah (Dry-Run, tanpa hapus)${C_RESET}"
        echo -e "   ${C_CYAN}[3]${C_RESET} ${C_BOLD}Storage Status${C_RESET}    ${C_DIM}- Lihat kapasitas disk Windows Anda${C_RESET}"
        echo -e "   ${C_CYAN}[4]${C_RESET} ${C_BOLD}Optimize${C_RESET}          ${C_DIM}- Flush DNS & DISM Component Cleanup${C_RESET}"
        echo -e "   ${C_CYAN}[0]${C_RESET} Keluar"
        echo ""
        printf "  Pilih menu [1/2/3/4/0] > "
        read -r menu_choice

        case "$menu_choice" in
            1)
                DRY_RUN=0
                init_categories
                run_scan
                confirm_and_clean
                printf "  Tekan Enter untuk kembali ke menu..."
                read -r _
                ;;
            2)
                DRY_RUN=1
                init_categories
                run_scan
                printf "  Tekan Enter untuk kembali ke menu..."
                read -r _
                ;;
            3)
                cmd_status
                printf "  Tekan Enter untuk kembali ke menu..."
                read -r _
                ;;
            4)
                DRY_RUN=0
                cmd_optimize
                printf "  Tekan Enter untuk kembali ke menu..."
                read -r _
                ;;
            0|q|Q)
                echo -e "  ${ICON_OK} Sampai jumpa!"
                exit 0
                ;;
            *)
                echo -e "  ${ICON_WARN} Pilihan tidak valid."
                ;;
        esac
    done
}

# ------------------------------------------------------------------------------
# Entry Point
# ------------------------------------------------------------------------------
main() {
    init_win_env
    check_admin || true
    load_whitelist

    local cmd=""
    for arg in "$@"; do
        case "$arg" in
            --dry-run)
                DRY_RUN=1
                ;;
            -y|--yes)
                AUTO_YES=1
                ;;
            -h|--help|help)
                cmd="help"
                ;;
            scan|clean|status|optimize)
                cmd="$arg"
                ;;
        esac
    done

    case "$cmd" in
        help)
            print_help
            ;;
        status)
            cmd_status
            ;;
        optimize)
            cmd_optimize
            ;;
        scan)
            DRY_RUN=1
            print_banner
            init_categories
            run_scan
            ;;
        clean)
            print_banner
            init_categories
            run_scan
            confirm_and_clean
            ;;
        "")
            if [[ "$DRY_RUN" -eq 1 || "$AUTO_YES" -eq 1 ]]; then
                print_banner
                init_categories
                run_scan
                confirm_and_clean
            else
                interactive_menu
            fi
            ;;
    esac
}

main "$@"
