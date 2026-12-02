# tidal-player-android — Bit-Perfect Android Installer

[English](#english) | [Español](#español)

> **DISCLAIMER / AVISO IMPORTANTE:**
> This repository is **NOT the official `tidal-player` project nor a player created by me**. It is an **unofficial quick installer and ALSA Bit-Perfect bridge for rooted Android** built to save manual setup. All credit for the player belongs to its official creators.
>
> Este repositorio **NO es el proyecto oficial de `tidal-player` ni un reproductor creado por mí**. Es únicamente un **instalador rápido y puente Bit-Perfect para Android con root**. Todo el mérito del reproductor pertenece a sus creadores oficiales.

## Official Credits / Créditos Oficiales

- **Original Project (`tidal-player`):** Created and maintained by **PEKKA1117** at [https://github.com/PEKKA1117/spotify-player-but-for-tidal](https://github.com/PEKKA1117/spotify-player-but-for-tidal) (based on `spotify-player` by `aome510`).
- **Android Installer & ALSA Bridge:** Packaged by [Amlouwu7](https://github.com/Amlouwu7) to automate the Alpine chroot, pause `audioserver`, and route audio directly to a USB DAC via ALSA (`hw:1,0`).

---

## English — Quick Setup

Requires **Rooted Android** (KernelSU/Magisk), **Termux**, and a **USB DAC** on ALSA (`hw:1,0`).

~~~sh
git clone https://github.com/Amlouwu7/tidal-player-android.git && cd tidal-player-android && chmod +x install.sh && ./install.sh
~~~

Run `tidal` in Termux to launch the official player in Bit-Perfect mode (`audioserver` is paused automatically and restored on exit).

---

## Español — Instalación Rápida

Requiere **Android con Root** (KernelSU/Magisk), **Termux** y un **DAC USB** en ALSA (`hw:1,0`).

~~~sh
git clone https://github.com/Amlouwu7/tidal-player-android.git && cd tidal-player-android && chmod +x install.sh && ./install.sh
~~~

Ejecuta `tidal` en Termux para iniciar el reproductor oficial en modo Bit-Perfect (`audioserver` se pausa al entrar y se restaura al salir).

## Screenshots / Capturas

| | | |
|:---:|:---:|:---:|
| ![tidal 1](assets/tidal_1.png) | ![tidal 2](assets/tidal_2.png) | ![tidal 3](assets/tidal_3.png) |
| ![tidal 4](assets/tidal_4.png) | ![tidal 5](assets/tidal_5.png) |  |
