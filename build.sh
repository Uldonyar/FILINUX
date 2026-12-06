#!/bin/bash
# =====================================================================
#  FILINUX - compilar la ISO
#  Requisitos: Debian 12/13 (o usar ./build-docker.sh en cualquier Linux)
#  Uso:  sudo ./build.sh
#  Resultado: out/FILINUX-<versión>-amd64.iso
# =====================================================================
set -euo pipefail
cd "$(dirname "$(readlink -f "$0")")"

VERSION="1.0"
ISO_NAME="FILINUX-${VERSION}-amd64.iso"

if [ "$(id -u)" -ne 0 ]; then
	echo ">> Hace falta root; relanzando con sudo…"
	exec sudo "$0" "$@"
fi

. /etc/os-release
if [ "${ID:-}" != "debian" ]; then
	echo "ERROR: este script necesita Debian (tu sistema es: ${PRETTY_NAME:-desconocido})."
	echo "       En Ubuntu, Mint, Fedora, etc. usa:  ./build-docker.sh"
	exit 1
fi

echo ">> Instalando herramientas de compilación…"
apt-get update
DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
	live-build debootstrap squashfs-tools xorriso mtools dosfstools \
	grub-pc-bin grub-efi-amd64-bin grub-common apt-utils dctrl-tools \
	ca-certificates wget cpio rsync

chmod +x auto/* config/hooks/normal/* \
	config/includes.chroot/usr/local/bin/* \
	config/includes.chroot/usr/local/lib/filinux/filinux-apt-helper

echo ">> Limpiando compilaciones anteriores…"
lb clean --purge >/dev/null 2>&1 || true
./auto/clean >/dev/null 2>&1 || true

echo ">> Configurando…"
lb config

echo ">> Compilando (tarda entre 20 y 60 minutos según tu conexión)…"
lb build

ISO=$(ls -1 ./*.iso 2>/dev/null | head -n1 || true)
if [ -z "$ISO" ]; then
	echo "ERROR: no se ha generado la ISO. Revisa build.log"
	exit 1
fi

mkdir -p out
mv -f "$ISO" "out/${ISO_NAME}"
( cd out && sha256sum "${ISO_NAME}" > "${ISO_NAME}.sha256" )

# Devolver la propiedad al usuario que lanzó sudo
if [ -n "${SUDO_UID:-}" ]; then chown -R "${SUDO_UID}:${SUDO_GID}" out build.log 2>/dev/null || true; fi

echo
echo "=============================================================="
echo " ISO lista:  out/${ISO_NAME}"
ls -lh "out/${ISO_NAME}"
echo "=============================================================="
