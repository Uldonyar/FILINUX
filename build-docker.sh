#!/bin/bash
# FILINUX - construir la ISO dentro de un contenedor Ubuntu (cualquier Linux con Docker)
set -euo pipefail
cd "$(dirname "$(readlink -f "$0")")"
command -v docker >/dev/null || { echo "ERROR: instala Docker primero."; exit 1; }
docker run --rm --privileged -v "$PWD":/build -w /build \
	-e SUDO_UID="$(id -u)" -e SUDO_GID="$(id -g)" \
	ubuntu:24.04 bash ./build.sh
echo "Hecho. La ISO está en la carpeta out/"
