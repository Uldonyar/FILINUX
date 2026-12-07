# FILINUX 1.0 — basada en Ubuntu 26.04 LTS

Distribución *live* instalable basada en **Ubuntu 26.04 LTS** (amd64, soporte hasta 2031) con escritorio **MATE**.

## Qué incluye

- **Menú de arranque propio** (BIOS y UEFI, compatible con **Secure Boot**) con fondo FILINUX:
  - *Probar FILINUX* / *Instalar FILINUX*
  - **Idioma / Language**: español (España y Latinoamérica), català, galego, euskara, English (US/UK), français, deutsch, italiano, português (PT/BR). Cada idioma propone su teclado y su zona horaria.
  - **Teclado / Keyboard**: se puede cambiar por separado del idioma.
  - Opciones avanzadas: modo gráfico seguro (`nomodeset`), cargar en RAM (`toram`), firmware UEFI, reiniciar y apagar.
- **Instalador gráfico Calamares** con la marca FILINUX (icono *Instalar FILINUX* en el escritorio del live).
- **Escritorio MATE con lo básico**: Caja, terminal, Pluma, visor de imágenes y PDF, calculadora, compresor, Firefox (versión .deb oficial de Mozilla, sin snaps), NetworkManager y sonido PipeWire.
- **Fondo de escritorio** e **icono de inicio** de FILINUX. Tema oscuro BlackMATE.
- **Firmware privativo de serie**: Wi-Fi, Bluetooth, gráficos y sonido (`linux-firmware`) y microcódigo Intel/AMD.
- **Impresión**: CUPS con el gestor gráfico de impresoras (*Sistema → Administración → Impresión*), impresoras de red y USB sin driver (IPP Everywhere / AirPrint) y drivers HP, Epson, Brother, Samsung y Gutenprint.
- **Sin snaps**.
- Herramientas en el menú:
  - **Sistema → Administración → Controladores adicionales**: usa `ubuntu-drivers` para detectar y ofrecer el driver NVIDIA, Broadcom, etc.
  - **Juegos → Instalar MAME y FUSE**: MAME, FUSE (ZX Spectrum) y las ROMs originales del Spectrum.

En el live el usuario es `filinux` (entra solo, sin contraseña).

## Cómo obtener la ISO

### Opción A — GitHub (sin instalar nada)
1. Sube el contenido de esta carpeta a un repositorio de GitHub (incluida la carpeta oculta `.github`).
2. Pestaña **Actions → Compilar ISO de FILINUX → Run workflow**.
3. Al terminar (unos 30–45 min), descarga la ISO en **Artifacts** (`FILINUX-ISO`).

### Opción B — En tu PC con Ubuntu o Debian
```bash
sudo ./build.sh
```

### Opción C — En cualquier Linux con Docker
```bash
./build-docker.sh
```
Necesitas unos 20 GB libres. La ISO queda en `out/FILINUX-1.0-amd64.iso` (con su `.sha256`).

## Personalizar

| Qué | Dónde |
|---|---|
| Paquetes del sistema | `packages.list` |
| Fondo de escritorio | `overlay/usr/share/backgrounds/filinux/filinux-wallpaper.jpg` |
| Icono de inicio | `overlay/usr/share/icons/FILINUX/scalable/places/start-here.svg` |
| Fondo del menú de arranque | `iso/boot/grub/filinux/background.png` (1024×768) |
| Menú de arranque, idiomas y teclados | `scripts/make-grub-menu.sh` |
| Ajustes finales del sistema | `scripts/chroot-setup.sh` |
| Tema, fondo e iconos por defecto | `overlay/usr/share/glib-2.0/schemas/90_filinux.gschema.override` |
| Instalador (textos, colores, pasos) | `overlay/etc/calamares/` |
| Versión de Ubuntu, nombre de la ISO | `build.sh` (`SUITE=`, `VERSION=`) |

Todo lo que pongas en `overlay/` se copia tal cual al sistema.

## Notas
- Ubuntu es una marca de Canonical Ltd.; FILINUX es una distribución derivada no oficial.
