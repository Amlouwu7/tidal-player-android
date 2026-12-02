#!/data/data/com.termux/files/usr/bin/sh
set -e
DIR="$(cd "$(dirname "$0")" && pwd)"
R="/data/local/alpine-tidal"

echo "[1/4] Instalando dependencias en Termux..."
for c in wget tar; do command -v $c >/dev/null 2>&1 || DEBIAN_FRONTEND=noninteractive pkg install -y -o Dpkg::Options::="--force-confold" $c; done

echo "[2/4] Configurando contenedor Alpine Linux y ALSA Bit-Perfect..."
su -mm -c "
mkdir -p '$R/root/.config/tidal-player'
if [ ! -f '$R/bin/sh' ]; then
    ARCH=\$(uname -m)
    case \"\$ARCH\" in
        aarch64) A_ARCH='aarch64' ;;
        armv7*|armv8l) A_ARCH='armv7' ;;
        *) echo 'Arquitectura no soportada: '\$ARCH; exit 1 ;;
    esac
    cd '$R'
    wget -qO rootfs.tar.gz \"https://dl-cdn.alpinelinux.org/alpine/v3.20/releases/\${A_ARCH}/alpine-minirootfs-3.20.3-\${A_ARCH}.tar.gz\"
    tar -xzf rootfs.tar.gz && rm -f rootfs.tar.gz
    printf 'nameserver 1.1.1.1\nnameserver 8.8.8.8\n' > '$R/etc/resolv.conf'
fi
cp '$DIR/alpine/asound.conf' '$R/etc/asound.conf'
[ ! -f '$R/root/.config/tidal-player/app.toml' ] && cp '$DIR/alpine/app.toml' '$R/root/.config/tidal-player/app.toml'
"

echo "[3/4] Descargando tidal-player oficial desde PEKKA1117/spotify-player-but-for-tidal..."
su -mm -c "
mount --bind /dev '$R/dev' 2>/dev/null || true
mount --bind /proc '$R/proc' 2>/dev/null || true
mount --bind /sys '$R/sys' 2>/dev/null || true
chroot '$R' /usr/bin/env PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin /bin/sh -c '
apk update && apk add --no-cache curl tar alsa-lib alsa-utils openssl ca-certificates
URL=\$(curl -fsSL https://api.github.com/repos/PEKKA1117/spotify-player-but-for-tidal/releases/latest | grep -oE \"https://[^\"]+aarch64[^\"]*musl[^\"]*\.tar\.gz\" | head -n1)
if [ -n \"\$URL\" ]; then
    curl -fsSL \"\$URL\" | tar -xz -C /usr/local/bin/
else
    apk add --no-cache rust cargo alsa-lib-dev openssl-dev pkgconf build-base git
    cargo install --git https://github.com/PEKKA1117/spotify-player-but-for-tidal --root /usr/local
fi
chmod +x /usr/local/bin/tidal-player
'
"

echo "[4/4] Creando lanzador 'tidal' en Termux..."
cat << 'LCH' > "$PREFIX/bin/tidal"
#!/data/data/com.termux/files/usr/bin/sh
R="/data/local/alpine-tidal"
DAC=""; for u in /proc/asound/card*/usbid; do [ -e "$u" ] && c="${u%/usbid}" && DAC="${c##*card}" && break; done; [ -z "$DAC" ] && DAC=1
su -mm -c "
stop audioserver 2>/dev/null || true
mount --bind /dev '$R/dev' 2>/dev/null || true
mount --bind /proc '$R/proc' 2>/dev/null || true
mount --bind /sys '$R/sys' 2>/dev/null || true
printf 'pcm.!default {\n    type hw\n    card %s\n    device 0\n}\nctl.!default {\n    type hw\n    card %s\n}\n' '$DAC' '$DAC' > '$R/etc/asound.conf'
chroot '$R' /usr/bin/env HOME=/root PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin /usr/local/bin/tidal-player
start audioserver 2>/dev/null || true
"
LCH
chmod +x "$PREFIX/bin/tidal"
echo "Instalacion completada. Ejecuta 'tidal' para iniciar."
