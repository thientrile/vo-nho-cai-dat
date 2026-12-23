#!/data/data/com.termux/files/usr/bin/sh
# Cài Cô Vợ Nhỏ trong Termux. Chạy lại lúc nào cũng được: đăng nhập và trí nhớ của em nằm chỗ khác nên còn nguyên.
set -eu
umask 077

main() {
repo=thientrile/co-vo-nho
case "${PREFIX:-}" in *com.termux*) ;; *) echo "Chạy lệnh này trong Termux trên Android." >&2; exit 1 ;; esac
[ "$(uname -m)" = aarch64 ] || [ "$(uname -m)" = x86_64 ] || { echo "Cần máy 64 bit." >&2; exit 1; }
for tool in proot-distro gh; do
    command -v "$tool" >/dev/null || pkg install -y "$tool"
done
gh auth status >/dev/null 2>&1 || gh auth login --hostname github.com --git-protocol https --web
gh repo view "$repo" --json name >/dev/null 2>&1 || { echo "Tài khoản GitHub này không có quyền xem $repo." >&2; exit 1; }
proot-distro login debian -- true 2>/dev/null || proot-distro install debian:trixie --name debian
tmp="$(mktemp -d "$PREFIX/tmp/vo-nho.XXXXXX")"  # Debian thấy $PREFIX ở đúng đường dẫn này
trap 'rm -rf "$tmp"' EXIT
gh release download -R "$repo" -p co-vo-nho.tar.gz -D "$tmp"
gh auth token > "$tmp/token"
cat > "$tmp/debian.sh" <<'D'
set -eu
export DEBIAN_FRONTEND=noninteractive
apt-get update
apt-get install -y gh python3-venv npm ca-certificates procps
gh auth login --with-token < "$1/token"  # để menu tự tải bản mới
mkdir -p "$HOME/vo-nho-app"
tar -xzf "$1/co-vo-nho.tar.gz" -C "$HOME/vo-nho-app"
sh "$HOME/vo-nho-app/vo-nho/install-linux.sh"
D
proot-distro login debian -- sh "$tmp/debian.sh" "$tmp"
cat > "$PREFIX/bin/vonho" <<V
#!$PREFIX/bin/sh
termux-wake-lock
exec proot-distro login debian -- sh -c 'exec sh "\$HOME/vo-nho-app/vo-nho/start.sh"'
V
chmod 700 "$PREFIX/bin/vonho"
printf '\nXong. Từ giờ mở em bằng lệnh: vonho\n'
}

main < /dev/tty  # sh đọc file này từ curl: các lệnh trong main phải đọc bàn phím, không đọc file
