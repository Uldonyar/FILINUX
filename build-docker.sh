#!/bin/bash
# =====================================================================
#  FILINUX - compilar la ISO dentro de un contenedor Debian 13
#  Sirve en cualquier Linux con Docker (Ubuntu, Mint, Fedora, Arch…)
#  Uso:  ./build-docker.sh
# =====================================================================
set -euo pipefail
cd "$(dirname "$(readlink -f "$0")")"

command -v docker >/dev/null || { echo "ERROR: instala Docker primero."; exit 1; }

docker run --rm --privileged \
	-v "$PWD":/build -w /build \
	-e SUDO_UID="$(id -u)" -e SUDO_GID="$(id -g)" \
	debian:trixie bash ./build.sh

echo "Hecho. La ISO está en la carpeta out/"
