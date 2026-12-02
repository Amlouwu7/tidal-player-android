# tidal-player-android — Instalador Bit-Perfect para Android

> **AVISO IMPORTANTE / DISCLAIMER:**
> Este repositorio **NO es el proyecto oficial de `tidal-player` ni un reproductor creado por mí**. Es únicamente un **instalador rápido y puente de configuración para Android** diseñado para evitar el montaje manual desde cero. Todo el código y mérito del reproductor pertenecen a sus creadores oficiales.

## Créditos Oficiales

- **Proyecto original (`tidal-player`):** Creado y mantenido por **PEKKA1117** en [https://github.com/PEKKA1117/spotify-player-but-for-tidal](https://github.com/PEKKA1117/spotify-player-but-for-tidal) (basado en `spotify-player` de `aome510`).
- **Instalador y puente Bit-Perfect para Android:** Empaquetado por [Amlouwu7](https://github.com/Amlouwu7) para automatizar el entorno Alpine, detener temporalmente `audioserver` y enrutar el audio directo al DAC USB por ALSA.

## Qué configura este instalador

1. **Contenedor Alpine Linux ligero** en `/data/local/alpine-tidal`.
2. **Descarga oficial:** Obtiene `tidal-player` directamente desde los lanzamientos oficiales de `PEKKA1117/spotify-player-but-for-tidal`.
3. **Salida Bit-Perfect (`hw:1,0`):** Configura ALSA directo al DAC USB sin remuestreo y pausa `audioserver` mientras usas el reproductor, restaurándolo al salir.

## Requisitos

- **Android con Root** (KernelSU o Magisk) y un **DAC USB** detectado en ALSA (`hw:1,0`).
- **Termux** instalado.

## Instalación y Uso

~~~sh
git clone https://github.com/Amlouwu7/tidal-player-android.git
cd tidal-player-android
chmod +x install.sh
./install.sh
~~~

Ejecuta `tidal` en Termux para iniciar el reproductor oficial en modo Bit-Perfect.
