#!/data/data/com.termux/files/usr/bin/sh
set -e
R="/data/local/alpine-tidal"

su -c "id" >/dev/null 2>&1 || { echo "[ERROR] Se requiere acceso Root."; exit 1; }

echo "[1/4] Instalando dependencias en Termux..."
for c in curl tar; do
    command -v "$c" >/dev/null 2>&1 || DEBIAN_FRONTEND=noninteractive pkg install -y -o Dpkg::Options::="--force-confold" "$c"
done

echo "[2/4] Configurando contenedor Alpine Linux..."
case "$(uname -m)" in
    aarch64) A_ARCH="aarch64" ;;
    armv7*|armv8l) A_ARCH="armv7" ;;
    *) echo "Arquitectura no soportada"; exit 1 ;;
esac

TMP="${TMPDIR:-$PREFIX/tmp}/alpine-rootfs.tar.gz"
if ! su -mm -c "[ -L '$R/bin/sh' ]"; then
    curl -fsSL "https://dl-cdn.alpinelinux.org/alpine/v3.21/releases/${A_ARCH}/alpine-minirootfs-3.21.3-${A_ARCH}.tar.gz" -o "$TMP"
fi

su -mm << EOF
if [ ! -L "$R/bin/sh" ]; then
    rm -rf "$R" && mkdir -p "$R"
    LD_LIBRARY_PATH="$PREFIX/lib" "$PREFIX/bin/tar" -xzf "$TMP" -C "$R"
    rm -f "$TMP"
    printf 'nameserver 1.1.1.1\nnameserver 8.8.8.8\n' > "$R/etc/resolv.conf"
fi
mkdir -p "$R/root/.config/tidal-player"
if [ -f "$R/root/.config/tidal-player/app.toml" ] && grep -qE 'ap_port|border_type' "$R/root/.config/tidal-player/app.toml"; then
    rm -f "$R/root/.config/tidal-player/app.toml"
fi
EOF

echo "[3/4] Compilando e instalando tidal-player..."
su -mm << EOF
trap 'umount -l "$R/dev" "$R/proc" "$R/sys" 2>/dev/null || true' EXIT INT TERM
mountpoint -q "$R/dev" || mount --rbind /dev "$R/dev"
mountpoint -q "$R/proc" || mount --bind /proc "$R/proc"
mountpoint -q "$R/sys" || mount --bind /sys "$R/sys"
chroot "$R" /usr/bin/env PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin /bin/sh << 'CH'
set -e
printf 'https://dl-cdn.alpinelinux.org/alpine/edge/main\nhttps://dl-cdn.alpinelinux.org/alpine/edge/community\n' > /etc/apk/repositories
apk update
apk add --no-cache curl tar alsa-lib alsa-utils openssl ca-certificates rust cargo cmake linux-headers alsa-lib-dev openssl-dev pkgconf build-base git
URL=$(curl -fsSL https://api.github.com/repos/PEKKA1117/spotify-player-but-for-tidal/releases/latest | grep -oE 'https://[^"]+aarch64[^"]*musl[^"]*\.tar\.gz' | head -n1 || true)
if [ -n "$URL" ]; then
    curl -fsSL "$URL" | tar -xz -C /usr/local/bin/
else
    cargo install --git https://github.com/PEKKA1117/spotify-player-but-for-tidal --root /usr/local tidal-player
    rm -rf /target-install /root/.cargo/registry /root/.cargo/git
fi
chmod +x /usr/local/bin/tidal-player
CH
EOF

echo "[4/4] Configurando lanzador 'tidal'..."
cat << 'LCH' > "$PREFIX/bin/tidal"
#!/data/data/com.termux/files/usr/bin/sh
su -mm << 'ROOT'
R=/data/local/alpine-tidal
DAC=""
for u in /proc/asound/card*/usbid; do
    [ -e "$u" ] && c="${u%/usbid}" && DAC="${c##*card}" && break
done
[ -z "$DAC" ] && [ -e /proc/asound/card1 ] && DAC=1

cleanup() {
    umount -l "$R/dev" "$R/proc" "$R/sys" 2>/dev/null || true
    if [ -n "$DAC" ]; then
        setprop ctl.restart audioserver 2>/dev/null || start audioserver 2>/dev/null || true
    fi
}
trap cleanup EXIT INT TERM

mountpoint -q "$R/dev" || mount --rbind /dev "$R/dev"
mountpoint -q "$R/proc" || mount --bind /proc "$R/proc"
mountpoint -q "$R/sys" || mount --bind /sys "$R/sys"

if [ -n "$DAC" ]; then
    stop audioserver 2>/dev/null || true
    printf 'pcm.!default {\n    type plug\n    slave.pcm "hw:%s,0"\n}\nctl.!default {\n    type hw\n    card %s\n}\n' "$DAC" "$DAC" > "$R/etc/asound.conf"
else
    printf 'pcm.!default {\n    type plug\n    slave.pcm "hw:0,1"\n}\nctl.!default {\n    type hw\n    card 0\n}\n' > "$R/etc/asound.conf"
fi

mkdir -p "$R/root/.config/tidal-player"
[ -f "$R/root/.config/tidal-player/.passphrase" ] || { head -c 32 /dev/urandom | base64 > "$R/root/.config/tidal-player/.passphrase" && chmod 600 "$R/root/.config/tidal-player/.passphrase"; }
chroot "$R" /usr/bin/env HOME=/root TIDAL_PLAYER_PASSPHRASE_FILE=/root/.config/tidal-player/.passphrase PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin /usr/local/bin/tidal-player
ROOT
LCH
chmod +x "$PREFIX/bin/tidal"

echo "Instalacion completada. Abriendo inicio de sesion..."
if [ -e /dev/tty ]; then
    exec "$PREFIX/bin/tidal" </dev/tty
fi
