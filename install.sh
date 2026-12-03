#!/data/data/com.termux/files/usr/bin/sh
set -e
R="/data/local/alpine-tidal"
su -c "id" >/dev/null 2>&1 || { echo "[ERROR] Se requiere Root."; exit 1; }

echo "[1/4] Dependencias en Termux..."
for c in curl tar termux-api jq; do
  dpkg -s "$c" >/dev/null 2>&1 || pkg install -y "$c"
done
mkdir -p "$HOME/.termux"
grep -q '^allow-external-apps' "$HOME/.termux/termux.properties" 2>/dev/null || echo 'allow-external-apps = true' >> "$HOME/.termux/termux.properties"
termux-reload-settings 2>/dev/null || true

echo "[2/4] Contenedor Alpine Linux..."
case "$(uname -m)" in aarch64) A_ARCH="aarch64";; armv7*|armv8l) A_ARCH="armv7";; *) exit 1;; esac
TMP="${TMPDIR:-$PREFIX/tmp}/alpine.tar.gz"
su -mm -c "[ -L '$R/bin/sh' ]" || curl -fsSL "https://dl-cdn.alpinelinux.org/alpine/v3.21/releases/${A_ARCH}/alpine-minirootfs-3.21.3-${A_ARCH}.tar.gz" -o "$TMP"
su -mm << ROOT
[ -L "$R/bin/sh" ] || { rm -rf "$R" && mkdir -p "$R" && LD_LIBRARY_PATH="$PREFIX/lib" "$PREFIX/bin/tar" -xzf "$TMP" -C "$R" && rm -f "$TMP" && printf 'nameserver 1.1.1.1\nnameserver 8.8.8.8\n' > "$R/etc/resolv.conf"; }
mkdir -p "$R/root/.config/tidal-player"
ROOT

echo "[3/4] Instalando tidal-player, alsa-utils y dac-vol..."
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

echo "[4/4] Configurando lanzadores y notificaciones..."
su -mm << 'ROOT2'
cat << 'DACVOL' > /data/local/alpine-tidal/usr/local/bin/dac-vol
#!/bin/sh
export PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
DAC=""
for u in /proc/asound/card*/usbid; do [ -e "$u" ] && c="${u%/usbid}" && c="${c##*card}" && [ -e "/dev/snd/controlC$c" ] && DAC="$c" && break; done
[ -z "$DAC" ] && [ -e /dev/snd/controlC1 ] && DAC=1; [ -z "$DAC" ] && DAC=0
CTL=$(amixer -c "$DAC" scontrols 2>/dev/null | sed -n "s/.*'\([^']*\)'.*/\1/p" | grep -E "Headset|PCM|Master|Headphone|Speaker" | head -n1)
[ -z "$CTL" ] && CTL=$(amixer -c "$DAC" scontrols 2>/dev/null | sed -n "s/.*'\([^']*\)'.*/\1/p" | head -n1)
[ -n "$1" ] && amixer -c "$DAC" sset "$CTL" playback "$1" >/dev/null 2>&1
amixer -c "$DAC" sget "$CTL" 2>/dev/null | grep -E "Front Left:|Playback " | grep -oE "\[[0-9]+%\]|\[(on|off)\]" | tr "\n" " "

DACVOL
chmod +x /data/local/alpine-tidal/usr/local/bin/dac-vol
ROOT2
cat << 'WRAP_1' > "$PREFIX/bin/tidal"
#!/data/data/com.termux/files/usr/bin/sh
if command -v am >/dev/null 2>&1 && ! su -c "pgrep -f '/usr/bin/alsamixer'" >/dev/null 2>&1; then
  am startservice --user 0 -n com.termux/com.termux.app.RunCommandService -a com.termux.RUN_COMMAND --es com.termux.RUN_COMMAND_PATH "/data/data/com.termux/files/usr/bin/alsamixer" --ez com.termux.RUN_COMMAND_BACKGROUND false >/dev/null 2>&1 || true
fi
"$PREFIX/bin/tidal-notify-watcher" "$$" </dev/null >/dev/null 2>&1 &
su -mm -c '
R=/data/local/alpine-tidal; DAC=""; BPID=""
for u in /proc/asound/card*/usbid; do [ -e "$u" ] && c="${u%/usbid}" && c="${c##*card}" && [ -e "/dev/snd/controlC$c" ] && DAC="$c" && break; done
[ -z "$DAC" ] && [ -e /dev/snd/controlC1 ] && DAC=1
cleanup() { [ -n "$BPID" ] && kill "$BPID" 2>/dev/null || true; for m in dev/snd dev/pts dev proc sys; do umount "$R/$m" 2>/dev/null || true; done; }
trap cleanup EXIT INT TERM
mkdir -p "$R/dev" "$R/proc" "$R/sys"
mountpoint -q "$R/dev" || mount -t tmpfs -o mode=755 tmpfs "$R/dev"
mkdir -p "$R/dev/pts" "$R/dev/snd" "$R/dev/shm"
mountpoint -q "$R/dev/pts" || mount -o bind /dev/pts "$R/dev/pts"
mountpoint -q "$R/dev/snd" || mount -o bind /dev/snd "$R/dev/snd"
for d in "null 3" "zero 5" "random 8" "urandom 9"; do set -- $d; [ -e "$R/dev/$1" ] || mknod -m 666 "$R/dev/$1" c 1 $2; done
[ -e "$R/dev/tty" ] || mknod -m 666 "$R/dev/tty" c 5 0; [ -e "$R/dev/ptmx" ] || ln -sf pts/ptmx "$R/dev/ptmx"; [ -e "$R/dev/fd" ] || ln -sf /proc/self/fd "$R/dev/fd"
mountpoint -q "$R/proc" || mount -o bind /proc "$R/proc"; mountpoint -q "$R/sys" || mount -o bind /sys "$R/sys"
if [ -n "$DAC" ]; then
  printf "pcm.!default {\n type plug\n slave.pcm \"hw:%s,0\"\n}\nctl.!default {\n type hw\n card %s\n}\n" "$DAC" "$DAC" > "$R/etc/asound.conf"
else
  printf "pcm.!default {\n type plug\n slave.pcm \"hw:0,1\"\n}\nctl.!default {\n type hw\n card 0\n}\n" > "$R/etc/asound.conf"
fi
mkdir -p "$R/root/.config/tidal-player"
[ -f "$R/root/.config/tidal-player/.passphrase" ] || { rm -rf "$R/root/.cache/tidal-player" "$R/root/.local/share/tidal-player" "$R/root/.local/state/tidal-player"; head -c 32 /dev/urandom | base64 > "$R/root/.config/tidal-player/.passphrase" && chmod 600 "$R/root/.config/tidal-player/.passphrase"; }
/data/data/com.termux/files/usr/bin/tidal-bridge </dev/null >/dev/null 2>&1 &
BPID=$!
chroot "$R" /usr/bin/env TERM=xterm HOME=/root TIDAL_PLAYER_PASSPHRASE_FILE=/root/.config/tidal-player/.passphrase PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin /usr/local/bin/tidal-player
'
termux-notification-remove tidal-ctrl tidal-vol 2>/dev/null || true

WRAP_1
chmod +x "$PREFIX/bin/tidal"
cat << 'WRAP_2' > "$PREFIX/bin/alsamixer"
#!/data/data/com.termux/files/usr/bin/sh
su -mm -c '
R=/data/local/alpine-tidal; DAC=""
for u in /proc/asound/card*/usbid; do [ -e "$u" ] && c="${u%/usbid}" && c="${c##*card}" && [ -e "/dev/snd/controlC$c" ] && DAC="$c" && break; done
[ -z "$DAC" ] && [ -e /dev/snd/controlC1 ] && DAC=1
trap '\''for m in dev/snd dev/pts dev proc sys; do umount "$R/$m" 2>/dev/null || true; done'\'' EXIT INT TERM
mkdir -p "$R/dev" "$R/proc" "$R/sys"
mountpoint -q "$R/dev" || mount -t tmpfs -o mode=755 tmpfs "$R/dev"
mkdir -p "$R/dev/pts" "$R/dev/snd"
mountpoint -q "$R/dev/pts" || mount -o bind /dev/pts "$R/dev/pts"
mountpoint -q "$R/dev/snd" || mount -o bind /dev/snd "$R/dev/snd"
[ -e "$R/dev/null" ] || mknod -m 666 "$R/dev/null" c 1 3
[ -e "$R/dev/tty" ] || mknod -m 666 "$R/dev/tty" c 5 0
mountpoint -q "$R/proc" || mount -o bind /proc "$R/proc"
mountpoint -q "$R/sys" || mount -o bind /sys "$R/sys"
chroot "$R" /usr/bin/env TERM=xterm TERMINFO=/usr/share/terminfo HOME=/root PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin /usr/bin/alsamixer -c "${DAC:-0}"
'


WRAP_2
chmod +x "$PREFIX/bin/alsamixer"
cat << 'WRAP_3' > "$PREFIX/bin/tidal-ctl"
#!/data/data/com.termux/files/usr/bin/sh
mkdir -p "$PREFIX/tmp"
printf '%s %s\n' "$1" "$2" > "$PREFIX/tmp/tidal.cmd.tmp" && mv -f "$PREFIX/tmp/tidal.cmd.tmp" "$PREFIX/tmp/tidal.cmd"

WRAP_3
chmod +x "$PREFIX/bin/tidal-ctl"
cat << 'WRAP_4' > "$PREFIX/bin/tidal-bridge"
#!/system/bin/sh
export PATH=/system/bin:/system/xbin
R="/data/local/alpine-tidal"
T="/data/data/com.termux/files/usr/tmp"
PB="$R/root/.local/state/tidal-player/playback.json"
mkdir -p "$T"
while true; do
  if [ -f "$T/tidal.cmd" ]; then
    CMD=$(cat "$T/tidal.cmd" 2>/dev/null); rm -f "$T/tidal.cmd"; set -- $CMD
    case "$1" in
      next)   chroot "$R" /usr/bin/env HOME=/root PATH=/usr/local/bin:/usr/bin:/bin /usr/local/bin/tidal-player playback next >/dev/null 2>&1 ;;
      prev)   chroot "$R" /usr/bin/env HOME=/root PATH=/usr/local/bin:/usr/bin:/bin /usr/local/bin/tidal-player playback previous >/dev/null 2>&1 ;;
      toggle) chroot "$R" /usr/bin/env HOME=/root PATH=/usr/local/bin:/usr/bin:/bin /usr/local/bin/tidal-player playback play-pause >/dev/null 2>&1 ;;
      vol)    chroot "$R" /usr/local/bin/dac-vol "$2" > "$T/tidal.vol.tmp" 2>/dev/null && chmod 644 "$T/tidal.vol.tmp" && mv -f "$T/tidal.vol.tmp" "$T/tidal.vol" ;;
    esac
  fi
  [ -f "$PB" ] && cat "$PB" > "$T/tidal.pb.tmp" 2>/dev/null && chmod 644 "$T/tidal.pb.tmp" && mv -f "$T/tidal.pb.tmp" "$T/tidal.pb"
  : > "$T/tidal.hw.tmp"
  for f in /proc/asound/card*/pcm0p/sub0/hw_params; do [ -r "$f" ] && cat "$f" >> "$T/tidal.hw.tmp" 2>/dev/null || true; done
  chmod 644 "$T/tidal.hw.tmp" && mv -f "$T/tidal.hw.tmp" "$T/tidal.hw"
  [ ! -s "$T/tidal.vol" ] && chroot "$R" /usr/local/bin/dac-vol > "$T/tidal.vol.tmp" 2>/dev/null && chmod 644 "$T/tidal.vol.tmp" && mv -f "$T/tidal.vol.tmp" "$T/tidal.vol"
  sleep 0.4
done

WRAP_4
chmod +x "$PREFIX/bin/tidal-bridge"
cat << 'WRAP_5' > "$PREFIX/bin/tidal-notify-watcher"
#!/data/data/com.termux/files/usr/bin/sh
PPID_T="$1"; T="$PREFIX/tmp"; COV="$T/tidal_cover.jpg"
LAST=""; LAST_COV=""; LAST_VOL=""; QUAL="FLAC Bit-Perfect"
trap 'termux-notification-remove tidal-ctrl tidal-vol 2>/dev/null || true; rm -f "$T"/tidal.*; exit 0' EXIT INT TERM
while [ -z "$PPID_T" ] || kill -0 "$PPID_T" 2>/dev/null; do
  VOL=$(cat "$T/tidal.vol" 2>/dev/null)
  [ -z "$VOL" ] && VOL="DAC activo"
  if [ "$VOL" != "$LAST_VOL" ]; then
    LAST_VOL="$VOL"
    termux-notification --id tidal-vol --ongoing --alert-once --priority low -t "Volumen FreeDSP: $VOL" -c "Control hardware ALSA" \
      --button1 "🔉 -5%" --button1-action "$PREFIX/bin/tidal-ctl vol 5%-" \
      --button2 "🔊 +5%" --button2-action "$PREFIX/bin/tidal-ctl vol 5%+" \
      --button3 "🔇 Mute" --button3-action "$PREFIX/bin/tidal-ctl vol toggle"
  fi
  if [ -s "$T/tidal.pb" ]; then
    META=$(jq -r '.current as $c | (.entries[]? | select(.id == $c) | .track) as $t | select($t != null) | [($t.title + (if $t.version then " (" + $t.version + ")" else "" end)), ([$t.artists[]?.name] | join(", ")), ($t.album.cover // "")] | @tsv' "$T/tidal.pb" 2>/dev/null || true)
    if [ -n "$META" ]; then
      TT=$(printf '%s' "$META" | cut -f1); AR=$(printf '%s' "$META" | cut -f2); CV=$(printf '%s' "$META" | cut -f3)
      if [ -n "$CV" ] && [ "$CV" != "$LAST_COV" ]; then
        CP=$(printf '%s' "$CV" | tr '-' '/')
        curl -fsSL "https://resources.tidal.com/images/${CP}/320x320.jpg" -o "${COV}.tmp" 2>/dev/null && mv -f "${COV}.tmp" "$COV" && LAST_COV="$CV" || true
      fi
      HW=$(grep -A4 '^access:' "$T/tidal.hw" 2>/dev/null | head -n 5 || true)
      if printf '%s' "$HW" | grep -q '^rate:'; then
        ST="▶"; BT="⏸ Pausar"
        FMT=$(printf '%s' "$HW" | awk '/^format:/{print $2}')
        RT=$(printf '%s' "$HW" | awk '/^rate:/{printf "%.1f", $2/1000}' | sed 's/\.0$//')
        case "$FMT" in S16*) BD="16-bit";; S24*) BD="24-bit";; S32*|FLOAT*) BD="32-bit";; *) BD="$FMT";; esac
        [ -n "$BD" ] && [ -n "$RT" ] && QUAL="$BD / $RT kHz"
      else
        ST="⏸"; BT="▶ Reanudar"
      fi
      KEY="$ST|$TT|$AR|$QUAL|$LAST_COV"
      if [ "$KEY" != "$LAST" ]; then
        LAST="$KEY"; IMG=""; [ -s "$COV" ] && IMG="--image-path $COV"
        termux-notification --id tidal-ctrl --ongoing --alert-once --priority high $IMG -t "$ST $TT" -c "$AR • $QUAL" \
          --button1 "⏮ Anterior" --button1-action "$PREFIX/bin/tidal-ctl prev" \
          --button2 "$BT" --button2-action "$PREFIX/bin/tidal-ctl toggle" \
          --button3 "⏭ Siguiente" --button3-action "$PREFIX/bin/tidal-ctl next"
      fi
    fi
  fi
  sleep 0.5
done

WRAP_5
chmod +x "$PREFIX/bin/tidal-notify-watcher"
echo "Instalacion completada."
[ -e /dev/tty ] && exec "$PREFIX/bin/tidal" </dev/tty
