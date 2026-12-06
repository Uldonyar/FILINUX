# FILINUX 1.0 — powered by Debian

Distribución *live* instalable basada en **Debian 13 "trixie"** (amd64) con escritorio **MATE**.

## Qué incluye

- **Arranque live** con menú propio (BIOS y UEFI) con fondo FILINUX:
  - *Probar FILINUX* / *Instalar FILINUX*
  - **Idioma / Language**: español (España y Latinoamérica), català, galego, euskara, English (US/UK), français, deutsch, italiano, português (PT/BR). Cada idioma propone su teclado y su zona horaria.
  - **Teclado / Keyboard**: se puede cambiar por separado del idioma.
  - Opciones avanzadas: modo gráfico seguro (`nomodeset`), cargar en RAM (`toram`), firmware UEFI, reiniciar y apagar.
- **Instalador gráfico Calamares** con la marca FILINUX (icono en el escritorio del live, o entrada *Instalar FILINUX* del menú de arranque, que lo abre solo).
- **Solo lo básico**: MATE (núcleo, Caja, terminal, Pluma, visor de imágenes y PDF, calculadora, compresor), Firefox ESR, NetworkManager, sonido PipeWire.
- **Fondo de escritorio** y **icono de inicio** (menú *Aplicaciones*) de FILINUX. Tema oscuro BlackMATE.
- **Firmware privativo incluido de serie**: Wi-Fi y Bluetooth (Intel, Realtek, MediaTek, Atheros/Qualcomm, Broadcom, Marvell, TI), gráficos Intel y AMD, sonido de portátiles (SOF) y microcódigo Intel/AMD. Repositorios `contrib non-free non-free-firmware` activados, también en el sistema instalado.
- **Impresión**: CUPS con el gestor gráfico de impresoras (*Sistema → Administración → Impresión*), detección de impresoras de red y USB sin driver (IPP Everywhere / AirPrint) y drivers para HP, Epson, Brother, Samsung y Gutenprint.
- Herramientas opcionales en el menú:
  - **Sistema → Administración → Controladores privativos**: sobre todo para el driver NVIDIA (elige la versión con `nvidia-detect`); también Broadcom `wl` y detección automática de firmware que falte (`isenkram`).
  - **Juegos → Instalar MAME y FUSE**: MAME, FUSE (ZX Spectrum) y, opcionalmente, las ROMs originales del Spectrum.
  - Ambas necesitan Internet.

Usuario del live: `filinux` (entra solo; la contraseña, si la pide, es `live`).

## Cómo obtener la ISO

### Opción A — GitHub (sin instalar nada)
1. Crea un repositorio en GitHub y sube el contenido de esta carpeta (incluida la carpeta oculta `.github`).
2. Pestaña **Actions → Compilar ISO de FILINUX → Run workflow**.
3. En unos 30–60 min, la ISO aparece en esa ejecución, en **Artifacts** (`FILINUX-ISO`).
   Si creas una etiqueta `v1.0`, además se publica en **Releases**.

### Opción B — En tu PC con Debian 12/13
```bash
sudo ./build.sh
```

### Opción C — En cualquier Linux con Docker (Ubuntu, Mint, Fedora…)
```bash
./build-docker.sh
```
Necesitas unos 15 GB libres. La ISO queda en `out/FILINUX-1.0-amd64.iso` (con su `.sha256`).

## Grabar en un USB
Con **balenaEtcher**, **Ventoy** o **Rufus** (modo DD), o en Linux:
```bash
sudo dd if=out/FILINUX-1.0-amd64.iso of=/dev/sdX bs=4M status=progress oflag=sync
```

## Personalizar

| Qué | Dónde |
|---|---|
| Paquetes del sistema | `config/package-lists/filinux.list.chroot` |
| Fondo de escritorio | `config/includes.chroot/usr/share/backgrounds/filinux/filinux-wallpaper.jpg` |
| Icono de inicio | `config/includes.chroot/usr/share/icons/FILINUX/scalable/places/start-here.svg` |
| Fondo del menú de arranque | `config/includes.binary/boot/grub/filinux/background.png` (1024×768) |
| Menú de arranque, idiomas y teclados | `config/hooks/normal/9000-filinux-bootmenu.hook.binary` |
| Tema, fondo e iconos por defecto | `config/includes.chroot/usr/share/glib-2.0/schemas/90_filinux.gschema.override` |
| Instalador (textos, colores, imágenes) | `config/includes.chroot/etc/calamares/branding/filinux/` |
| Opciones de live-build | `auto/config` |
| Versión y nombre de la ISO | `build.sh` (`VERSION=`) |

## Notas
- Arranca en BIOS y en UEFI. Si tu equipo tiene **Secure Boot** y no arranca, desactívalo en la BIOS/UEFI.
- Lo que instales desde el live (drivers, emuladores) se pierde al reiniciar; se usa para probar. En el sistema instalado es permanente.
- Debian, el logotipo y "Debian" son marcas del proyecto Debian; FILINUX es una distribución derivada no oficial.
