#!/data/data/com.termux/files/usr/bin/sh
set -e
R="/data/local/alpine-tidal"
su -c "id" >/dev/null 2>&1 || { echo "[ERROR] Se requiere Root."; exit 1; }

echo "[1/4] Dependencias en Termux..."
for c in curl tar; do
  command -v "$c" >/dev/null 2>&1 || pkg install -y "$c"
done

echo "[2/4] Contenedor Alpine Linux..."
case "$(uname -m)" in
  aarch64) A_ARCH="aarch64" ;;
  armv7*|armv8l) A_ARCH="armv7" ;;
  *) exit 1 ;;
esac
TMP="${TMPDIR:-$PREFIX/tmp}/alpine-rootfs.tar.gz"
su -mm -c "[ -L '$R/bin/sh' ]" || curl -fsSL "https://dl-cdn.alpinelinux.org/alpine/v3.21/releases/${A_ARCH}/alpine-minirootfs-3.21.3-${A_ARCH}.tar.gz" -o "$TMP"
su -mm << ROOT
if [ ! -L "$R/bin/sh" ]; then
  rm -rf "$R" && mkdir -p "$R"
  LD_LIBRARY_PATH="$PREFIX/lib" "$PREFIX/bin/tar" -xzf "$TMP" -C "$R" && rm -f "$TMP"
  printf 'nameserver 1.1.1.1\nnameserver 8.8.8.8\n' > "$R/etc/resolv.conf"
fi
mkdir -p "$R/root/.config/tidal-player"
ROOT

echo "[3/4] Instalando tidal-player y alsa-utils..."
su -mm << ROOT
trap 'for m in dev/pts dev proc sys; do umount "$R/\$m" 2>/dev/null || true; done' EXIT INT TERM
mkdir -p "$R/dev" "$R/proc" "$R/sys"
mountpoint -q "$R/dev" || mount -t tmpfs -o mode=755 tmpfs "$R/dev"
mkdir -p "$R/dev/pts" "$R/dev/shm"
mountpoint -q "$R/dev/pts" || mount -o bind /dev/pts "$R/dev/pts"
for d in "null 3" "zero 5" "random 8" "urandom 9"; do set -- \$d; [ -e "$R/dev/\$1" ] || mknod -m 666 "$R/dev/\$1" c 1 \$2; done
[ -e "$R/dev/tty" ] || mknod -m 666 "$R/dev/tty" c 5 0
[ -e "$R/dev/fd" ] || ln -sf /proc/self/fd "$R/dev/fd"
mountpoint -q "$R/proc" || mount -o bind /proc "$R/proc"
mountpoint -q "$R/sys" || mount -o bind /sys "$R/sys"
chroot "$R" /usr/bin/env PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin /bin/sh << 'CH'
set -e
printf 'https://dl-cdn.alpinelinux.org/alpine/edge/main\nhttps://dl-cdn.alpinelinux.org/alpine/edge/community\n' > /etc/apk/repositories
apk update && apk add --no-cache curl tar alsa-lib alsa-utils openssl ca-certificates
if [ ! -x /usr/local/bin/tidal-player ]; then
  apk add --no-cache rust cargo cmake linux-headers alsa-lib-dev openssl-dev pkgconf build-base git
  URL=$(curl -fsSL https://api.github.com/repos/PEKKA1117/spotify-player-but-for-tidal/releases/latest | grep -oE 'https://[^"]+aarch64[^"]*musl[^"]*\.tar\.gz' | head -n1 || true)
  [ -n "$URL" ] && curl -fsSL "$URL" | tar -xz -C /usr/local/bin/ || { cargo install --git https://github.com/PEKKA1117/spotify-player-but-for-tidal --root /usr/local tidal-player && rm -rf /target-install /root/.cargo/registry /root/.cargo/git; }
  chmod +x /usr/local/bin/tidal-player
fi
CH
ROOT

echo "[4/4] Configurando 'tidal' y 'alsamixer'..."
cat << 'LCH' > "$PREFIX/bin/tidal"
#!/data/data/com.termux/files/usr/bin/sh
command -v am >/dev/null 2>&1 && am startservice --user 0 -n com.termux/com.termux.app.RunCommandService -a com.termux.RUN_COMMAND --es com.termux.RUN_COMMAND_PATH "/data/data/com.termux/files/usr/bin/alsamixer" --ez com.termux.RUN_COMMAND_BACKGROUND false >/dev/null 2>&1 || true
su -mm -c '
R=/data/local/alpine-tidal; DAC=""
for u in /proc/asound/card*/usbid; do [ -e "$u" ] && c="${u%/usbid}" && c="${c##*card}" && [ -e "/dev/snd/controlC$c" ] && DAC="$c" && break; done
[ -z "$DAC" ] && [ -e /dev/snd/controlC1 ] && DAC=1
cleanup() { for m in dev/snd dev/pts dev proc sys; do umount "$R/$m" 2>/dev/null || true; done; [ -n "$DAC" ] && { setprop ctl.restart audioserver 2>/dev/null || start audioserver 2>/dev/null || true; }; }
trap cleanup EXIT INT TERM
mkdir -p "$R/dev" "$R/proc" "$R/sys"
mountpoint -q "$R/dev" || mount -t tmpfs -o mode=755 tmpfs "$R/dev"
trap 'for m in dev/snd dev/pts dev proc sys; do umount "$R/$m" 2>/dev/null || true; done' EXIT INT TERM
mkdir -p "$R/dev/pts" "$R/dev/snd" "$R/dev/shm"
mountpoint -q "$R/dev/pts" || mount -o bind /dev/pts "$R/dev/pts"
mountpoint -q "$R/dev/snd" || mount -o bind /dev/snd "$R/dev/snd"
for d in "null 3" "zero 5" "random 8" "urandom 9"; do set -- $d; [ -e "$R/dev/$1" ] || mknod -m 666 "$R/dev/$1" c 1 $2; done
[ -e "$R/dev/tty" ] || mknod -m 666 "$R/dev/tty" c 5 0
[ -e "$R/dev/ptmx" ] || ln -sf pts/ptmx "$R/dev/ptmx"
[ -e "$R/dev/fd" ] || ln -sf /proc/self/fd "$R/dev/fd"
mountpoint -q "$R/proc" || mount -o bind /proc "$R/proc"
mountpoint -q "$R/sys" || mount -o bind /sys "$R/sys"
if [ -n "$DAC" ]; then
  stop audioserver 2>/dev/null || true
  printf "pcm.!default {\n type plug\n slave.pcm \"hw:%s,0\"\n}\nctl.!default {\n type hw\n card %s\n}\n" "$DAC" "$DAC" > "$R/etc/asound.conf"
else
  printf "pcm.!default {\n type plug\n slave.pcm \"hw:0,1\"\n}\nctl.!default {\n type hw\n card 0\n}\n" > "$R/etc/asound.conf"
fi
mkdir -p "$R/root/.config/tidal-player"
[ -f "$R/root/.config/tidal-player/.passphrase" ] || { rm -rf "$R/root/.cache/tidal-player" "$R/root/.local/share/tidal-player" "$R/root/.local/state/tidal-player" "$R/root/.config/tidal-player"/credentials* "$R/root/.config/tidal-player"/session*; head -c 32 /dev/urandom | base64 > "$R/root/.config/tidal-player/.passphrase" && chmod 600 "$R/root/.config/tidal-player/.passphrase"; }
chroot "$R" /usr/bin/env TERM=xterm HOME=/root TIDAL_PLAYER_PASSPHRASE_FILE=/root/.config/tidal-player/.passphrase PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin /usr/local/bin/tidal-player
'
LCH
chmod +x "$PREFIX/bin/tidal"
cat << 'MIX' > "$PREFIX/bin/alsamixer"
#!/data/data/com.termux/files/usr/bin/sh
su -mm -c '
R=/data/local/alpine-tidal; DAC=""
for u in /proc/asound/card*/usbid; do [ -e "$u" ] && c="${u%/usbid}" && c="${c##*card}" && [ -e "/dev/snd/controlC$c" ] && DAC="$c" && break; done
[ -z "$DAC" ] && [ -e /dev/snd/controlC1 ] && DAC=1
mkdir -p "$R/dev" "$R/proc" "$R/sys"
mountpoint -q "$R/dev" || mount -t tmpfs -o mode=755 tmpfs "$R/dev"
trap 'for m in dev/snd dev/pts dev proc sys; do umount "$R/$m" 2>/dev/null || true; done' EXIT INT TERM
mkdir -p "$R/dev/pts" "$R/dev/snd"
mountpoint -q "$R/dev/pts" || mount -o bind /dev/pts "$R/dev/pts"
mountpoint -q "$R/dev/snd" || mount -o bind /dev/snd "$R/dev/snd"
[ -e "$R/dev/null" ] || mknod -m 666 "$R/dev/null" c 1 3
[ -e "$R/dev/tty" ] || mknod -m 666 "$R/dev/tty" c 5 0
mountpoint -q "$R/proc" || mount -o bind /proc "$R/proc"
mountpoint -q "$R/sys" || mount -o bind /sys "$R/sys"
chroot "$R" /usr/bin/env TERM=xterm TERMINFO=/usr/share/terminfo HOME=/root PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin /usr/bin/alsamixer -c "${DAC:-0}"
'
MIX
chmod +x "$PREFIX/bin/alsamixer"
echo "Instalacion completada."
[ -e /dev/tty ] && exec "$PREFIX/bin/tidal" </dev/tty
