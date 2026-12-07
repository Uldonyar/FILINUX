#!/bin/bash
# FILINUX: ajustes finales DENTRO del sistema (se ejecuta en el chroot)
set -euo pipefail
export DEBIAN_FRONTEND=noninteractive

echo ">> Generando idiomas…"
for l in es_ES es_MX ca_ES gl_ES eu_ES en_US en_GB fr_FR de_DE it_IT pt_PT pt_BR; do
	sed -i "s/^# *\(${l}\.UTF-8 UTF-8\)/\1/" /etc/locale.gen 2>/dev/null || true
	grep -q "^${l}\.UTF-8 UTF-8" /etc/locale.gen 2>/dev/null || echo "${l}.UTF-8 UTF-8" >> /etc/locale.gen
done
locale-gen
printf 'LANG="es_ES.UTF-8"\n' > /etc/default/locale

echo ">> Teclado y zona horaria por defecto…"
cat > /etc/default/keyboard <<'EOF'
XKBMODEL="pc105"
XKBLAYOUT="es"
XKBVARIANT=""
XKBOPTIONS=""
BACKSPACE="guess"
EOF
ln -sf /usr/share/zoneinfo/Europe/Madrid /etc/localtime
echo "Europe/Madrid" > /etc/timezone

echo ">> Nombre del equipo…"
echo filinux > /etc/hostname
cat > /etc/hosts <<'EOF'
127.0.0.1	localhost
127.0.1.1	filinux
::1	localhost ip6-localhost ip6-loopback
ff02::1	ip6-allnodes
ff02::2	ip6-allrouters
EOF
printf 'FILINUX 1.0 (Ubuntu 26.04 LTS) \\n \\l\n\n' > /etc/issue

echo ">> Permisos de las herramientas de FILINUX…"
chmod 0755 /usr/local/bin/filinux-* /usr/local/lib/filinux/filinux-apt-helper \
	/usr/local/lib/filinux/live-boot-setup /usr/local/lib/filinux/install-grub-package
chmod 0644 /usr/local/lib/filinux/common.sh
chmod 0600 /etc/netplan/01-network-manager-all.yaml

echo ">> Fondo, tema e icono de inicio…"
glib-compile-schemas /usr/share/glib-2.0/schemas
gtk-update-icon-cache -f -t /usr/share/icons/FILINUX || true
gtk-update-icon-cache -f -t /usr/share/icons/hicolor || true
update-desktop-database -q /usr/share/applications || true

echo ">> Servicios…"
systemctl enable filinux-live-boot.service
systemctl enable NetworkManager.service || true
systemctl enable cups.service avahi-daemon.service || true
# No hace falta en un escritorio y retrasa el arranque
systemctl mask systemd-networkd-wait-online.service || true

echo ">> Initramfs con soporte live (casper)…"
update-initramfs -u -k all

echo ">> Limpieza…"
apt-get clean
rm -rf /var/lib/apt/lists/* /tmp/* /var/tmp/*
find /var/log -type f -exec truncate -s 0 {} + 2>/dev/null || true
: > /etc/machine-id
rm -f /var/lib/dbus/machine-id
rm -f /root/.bash_history
echo ">> Ajustes del sistema terminados."
