# tidal-player-android — Bit-Perfect TIDAL Streaming for Android

[Español](#español) | [English](#english)

> **AVISO IMPORTANTE / DISCLAIMER:**
> Este repositorio **NO es el proyecto oficial de `tidal-player` ni un reproductor creado por mí**. Es un **instalador automatizado y puente Bit-Perfect ALSA para Android con root** diseñado para evitar la configuración manual. Todo el mérito del reproductor pertenece a sus creadores oficiales.
>
> This repository is **NOT the official `tidal-player` project nor a player created by me**. It is an **unofficial automated installer and ALSA Bit-Perfect bridge for rooted Android** built to save manual setup. All credit for the player belongs to its official creators.

## Créditos Oficiales / Official Credits

- **Proyecto original (`tidal-player`):** Creado y mantenido por **PEKKA1117** en [https://github.com/PEKKA1117/spotify-player-but-for-tidal](https://github.com/PEKKA1117/spotify-player-but-for-tidal) (basado en `spotify-player` de `aome510`).
- **Instalador Android y puente ALSA:** Empaquetado por [Amlouwu7](https://github.com/Amlouwu7) para automatizar el entorno Alpine Linux, detectar el DAC USB y enrutar el audio directo por hardware sin remuestreo.

---

## Español

### ¿Qué es `tidal-player-android` y qué problema resuelve?

Por defecto, Android procesa y remuestrea todo el audio mediante `audioserver` antes de enviarlo al puerto USB-C, impidiendo aprovechar la salida nativa sin alteraciones de un DAC externo al escuchar música en streaming.

**`tidal-player-android`** automatiza la instalación de **`tidal-player`** (un cliente ligero de TIDAL para terminal escrito en Rust) dentro de un contenedor aislado de Alpine Linux (`chroot`) en Android con root. Al ejecutarlo, entrega el control exclusivo del DAC USB a **ALSA** para reproducir streaming de TIDAL en calidad **Bit-Perfect** directamente desde Termux.

### Características principales

- **Streaming Bit-Perfect real:** Envía el flujo de audio de TIDAL directo al hardware del DAC USB vía ALSA sin pasar por el mezclador de Android.
- **Detección automática del DAC USB:** Identifica dinámicamente el índice de tarjeta del DAC (`/proc/asound/card*/usbid`) y genera `/etc/asound.conf` al iniciar, sin importar si Android lo asigna como `card 0` o `card 1`.
- **Instalación automatizada en un script:** Descarga el sistema base Alpine Linux, instala dependencias ALSA y descarga el binario oficial compilado para `aarch64` desde el repositorio de `PEKKA1117`.
- **Interfaz rápida en terminal:** Navegación por teclado de playlists, álbumes, artistas, búsqueda en vivo y soporte para carátulas en terminal.

### Requisitos previos

1. **Teléfono Android con Root** (KernelSU, Magisk o APatch).
2. **DAC USB externo** conectado al teléfono.
3. **Termux** (versión de F-Droid o GitHub).
4. **Cuenta activa de TIDAL**.

### Proceso de instalación (paso a paso)

1. **Abre Termux e instala `git`:**
   ~~~sh
   pkg update -y && pkg install -y git
   ~~~
2. **Clona este repositorio y ejecuta el instalador automático:**
   ~~~sh
   git clone https://github.com/Amlouwu7/tidal-player-android.git
   cd tidal-player-android
   chmod +x install.sh
   ./install.sh
   ~~~
   > *¿Qué hace `./install.sh`?* Crea el contenedor Alpine Linux en `/data/local/alpine-tidal`, descarga el ejecutable oficial de `tidal-player` desde GitHub, configura ALSA y crea el comando global `tidal` en Termux.

### Proceso de ejecución y uso

1. **Conecta tu DAC USB al teléfono y ejecuta en Termux:**
   ~~~sh
   tidal
   ~~~
2. **Inicia sesión en TIDAL (solo la primera vez):** Al abrirse el reproductor, sigue el enlace o código que aparece en pantalla para vincular tu cuenta desde el navegador.
3. **Salir y restaurar el audio del teléfono:** Presiona `q` (o `Ctrl + C`) para cerrar el reproductor; el script reactivará automáticamente `audioserver` para devolver el audio normal a Android.

### Controles básicos en `tidal-player`

| Tecla | Acción |
| :--- | :--- |
| `Enter` | Reproducir canción / Abrir elemento seleccionado |
| `Space` | Pausar / Reanudar reproducción |
| `/` | Buscar canciones, álbumes o artistas |
| `Tab` / `Shift + Tab` | Cambiar entre paneles (biblioteca, cola, búsqueda) |
| `n` / `p` | Siguiente canción / Canción anterior |
| `q` | Salir del reproductor |

---

## English

### What is `tidal-player-android`?

By default, Android routes all audio through `audioserver`, resampling and mixing streams before they reach your USB-C port—preventing external USB DACs from receiving an untouched Bit-Perfect signal during streaming.

**`tidal-player-android`** automates the setup of **`tidal-player`** (a lightweight Rust terminal client for TIDAL) inside an Alpine Linux chroot on rooted Android. When launched, it hands direct USB DAC access to **ALSA**, enabling true **Bit-Perfect TIDAL streaming** straight from Termux.

### Key Features

- **True Bit-Perfect Streaming:** Routes TIDAL audio streams straight to your USB DAC hardware via ALSA, bypassing Android's system mixer.
- **Automatic USB DAC Detection:** Dynamically detects your DAC's ALSA card index (`/proc/asound/card*/usbid`) and writes `/etc/asound.conf` on launch, regardless of whether Android assigns `card 0` or `card 1`.
- **One-Command Automated Setup:** Downloads the Alpine Linux rootfs, installs ALSA libraries, and fetches the official prebuilt `aarch64` binary from `PEKKA1117`'s releases.
- **Fast Terminal UI:** Keyboard-driven browsing for playlists, albums, artists, live search, and terminal cover art rendering.

### Prerequisites

1. **Rooted Android device** (KernelSU, Magisk, or APatch).
2. **External USB DAC** connected via USB-C/OTG.
3. **Termux** (F-Droid or GitHub build).
4. **Active TIDAL subscription**.

### Installation

1. **Open Termux and install `git`:**
   ~~~sh
   pkg update -y && pkg install -y git
   ~~~
2. **Clone this repository and run the automated installer:**
   ~~~sh
   git clone https://github.com/Amlouwu7/tidal-player-android.git
   cd tidal-player-android
   chmod +x install.sh
   ./install.sh
   ~~~
   > `./install.sh` builds the `/data/local/alpine-tidal` Alpine chroot, downloads the official `tidal-player` release binary, configures ALSA, and registers the global `tidal` command in Termux.

### Execution & Usage

1. **Plug in your USB DAC and launch the player in Termux:**
   ~~~sh
   tidal
   ~~~
2. **Log in to TIDAL (first run only):** Follow the device link/prompt displayed in the terminal to authorize your account in your browser.
3. **Exit and restore Android audio:** Press `q` (or `Ctrl + C`) to quit; the wrapper automatically restarts `audioserver` so normal phone audio resumes immediately.

### Basic Keyboard Controls

| Key | Action |
| :--- | :--- |
| `Enter` | Play track / Open selected item |
| `Space` | Pause / Resume playback |
| `/` | Search tracks, albums, or artists |
| `Tab` / `Shift + Tab` | Switch between views (library, queue, search) |
| `n` / `p` | Next track / Previous track |
| `q` | Quit player |

## Screenshots / Capturas

<p align="center">
  <img src="https://raw.githubusercontent.com/Amlouwu7/tidal-player-android/main/assets/tidal_1.png" width="31%" alt="tidal_1.png" /> <img src="https://raw.githubusercontent.com/Amlouwu7/tidal-player-android/main/assets/tidal_2.png" width="31%" alt="tidal_2.png" /> <img src="https://raw.githubusercontent.com/Amlouwu7/tidal-player-android/main/assets/tidal_3.png" width="31%" alt="tidal_3.png" />
</p>

<p align="center">
  <img src="https://raw.githubusercontent.com/Amlouwu7/tidal-player-android/main/assets/tidal_4.png" width="31%" alt="tidal_4.png" /> <img src="https://raw.githubusercontent.com/Amlouwu7/tidal-player-android/main/assets/tidal_5.png" width="31%" alt="tidal_5.png" />
</p>
