#!/usr/bin/env bash
#
# diskspace.sh - Analyse storage usage on a Linux system.
#
# Usage:
#   ./diskspace.sh [-p PATH] [-n COUNT] [-s SIZE_MB] [-d DEPTH] [-h]
#
# Options:
#   -p PATH     Directory to analyse (default: /)
#   -n COUNT    Number of top entries to show (default: 10)
#   -s SIZE_MB  Minimum size in MB for "large files" report (default: 100)
#   -d DEPTH    Directory depth for the usage breakdown (default: 1)
#   -h          Show this help
#
# Tip: run with sudo for complete results on system directories.

# DISCLAIMER: Provided "as is", without warranty of any kind. This script only
# reads and reports; the cleanup commands it prints are suggestions and are NOT
# run automatically. Review any command before running it. See ../DISCLAIMER.md.
#
# Created with AI assistance (Claude, by Anthropic). Review and test before use.

set -uo pipefail

TARGET="/"
TOP=10
MIN_MB=100
DEPTH=1

usage() {
    sed -n '2,16p' "$0" | sed 's/^# \{0,1\}//'
    exit 0
}

while getopts "p:n:s:d:h" opt; do
    case "$opt" in
        p) TARGET="$OPTARG" ;;
        n) TOP="$OPTARG" ;;
        s) MIN_MB="$OPTARG" ;;
        d) DEPTH="$OPTARG" ;;
        h) usage ;;
        *) usage ;;
    esac
done

if [[ ! -d "$TARGET" ]]; then
    echo "Error: '$TARGET' is not a directory." >&2
    exit 1
fi

if [[ $EUID -ne 0 ]]; then
    echo "Note: not running as root; some directories may be skipped."
    echo
fi

header() {
    printf '\n\033[1;36m== %s ==\033[0m\n' "$1"
}

# 1. Filesystem overview
header "Filesystem usage (df)"
df -hT -x tmpfs -x devtmpfs -x squashfs -x overlay 2>/dev/null

# 2. Inode usage (a full inode table also causes "no space left")
header "Inode usage"
df -i -x tmpfs -x devtmpfs -x squashfs -x overlay 2>/dev/null

# Warn about nearly full filesystems
header "Filesystems above 80% full"
df -P -x tmpfs -x devtmpfs -x squashfs -x overlay 2>/dev/null | awk 'NR>1 {
    gsub("%","",$5);
    if ($5+0 >= 80) printf "  WARNING: %s is %s%% full (mounted on %s)\n", $1, $5, $6;
    found=1
} END { if (!found) print "  (none checked)" }' | sort -u
df -P -x tmpfs -x devtmpfs -x squashfs -x overlay 2>/dev/null | awk 'NR>1 { gsub("%","",$5); if ($5+0 >= 80) f=1 } END { if (!f) print "  All filesystems are below 80%." }'

# 3. Directory breakdown (stay on one filesystem with -x)
header "Top $TOP directories in $TARGET (depth $DEPTH)"
du -xh --max-depth="$DEPTH" "$TARGET" 2>/dev/null | sort -rh | head -n "$((TOP + 1))"

# 4. Largest files
header "Top $TOP largest files (>= ${MIN_MB}MB) in $TARGET"
find "$TARGET" -xdev -type f -size +"${MIN_MB}"M -printf '%s\t%p\n' 2>/dev/null \
    | sort -rn | head -n "$TOP" \
    | awk -F'\t' '{
        s=$1; u="B";
        if (s>=1073741824) {s/=1073741824; u="G"}
        else if (s>=1048576) {s/=1048576; u="M"}
        else if (s>=1024) {s/=1024; u="K"}
        printf "  %8.1f%s  %s\n", s, u, $2
    }'

# 5. Common space hogs
header "Common space hogs"
check_dir() {
    local label="$1" path="$2"
    if [[ -e "$path" ]]; then
        local size
        size=$(du -sh "$path" 2>/dev/null | cut -f1)
        printf '  %-28s %8s   (%s)\n' "$label" "${size:-?}" "$path"
    fi
}
check_dir "System logs"            /var/log
check_dir "Journal logs"           /var/log/journal
check_dir "Package cache (apt)"    /var/cache/apt
check_dir "Package cache (dnf/yum)" /var/cache/dnf
check_dir "Temp files"             /tmp
check_dir "Var temp"               /var/tmp
check_dir "Docker data"            /var/lib/docker
check_dir "Snap packages"          /var/lib/snapd
check_dir "Flatpak"                /var/lib/flatpak
check_dir "Your cache"             "$HOME/.cache"
check_dir "Your trash"             "$HOME/.local/share/Trash"
check_dir "Your downloads"         "$HOME/Downloads"

# 6. Journal size, if available
if command -v journalctl >/dev/null 2>&1; then
    header "systemd journal disk usage"
    journalctl --disk-usage 2>/dev/null || echo "  (unavailable)"
fi

# 7. Docker, if available
if command -v docker >/dev/null 2>&1 && docker info >/dev/null 2>&1; then
    header "Docker disk usage"
    docker system df 2>/dev/null
fi

# 8. Deleted files still held open by processes (space not freed)
if command -v lsof >/dev/null 2>&1; then
    header "Deleted files still held open (top $TOP)"
    lsof -nP +L1 2>/dev/null | awk 'NR>1 {name=$10; for (i=11; i<=NF; i++) name=name" "$i; print $7"\t"$1"\t"$2"\t"name}' \
        | sort -rn | head -n "$TOP" \
        | awk -F'\t' '{printf "  %10.1f MB  %s (pid %s)  %s\n", $1/1048576, $2, $3, $4}'
fi

# 9. Cleanup hints
header "Suggested cleanup commands (review before running)"
cat <<'EOF'
  sudo apt clean && sudo apt autoremove          # Debian/Ubuntu
  sudo dnf clean all                             # Fedora/RHEL
  sudo journalctl --vacuum-size=200M             # shrink systemd journal
  docker system prune                            # remove unused Docker data
  rm -rf ~/.cache/*                              # clear user cache
EOF

echo
echo "Done."
