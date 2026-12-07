#!/bin/bash
# =====================================================================
#  FILINUX - construir la ISO (base Ubuntu 26.04 LTS)
#  Necesita: Ubuntu o Debian (o usar ./build-docker.sh), root e Internet.
#  Uso:   sudo ./build.sh          (construcción completa)
#         sudo ./build.sh clean    (borrar restos de construcciones)
#  Resultado: out/FILINUX-<versión>-amd64.iso
# =====================================================================
set -euo pipefail
cd "$(dirname "$(readlink -f "$0")")"
TOP=$PWD

VERSION="1.0"
SUITE="${SUITE:-resolute}"                         # Ubuntu 26.04 LTS
MIRROR="${MIRROR:-http://archive.ubuntu.com/ubuntu}"
SQUASH_COMP="${SQUASH_COMP:-xz}"                   # xz (pequeña) o zstd (rápida)
WORK="${WORK:-$TOP/work}"
CHROOT="$WORK/chroot"
ISO="$WORK/iso"
OUT="$TOP/out"
ISO_NAME="FILINUX-${VERSION}-amd64.iso"

if [ "$(id -u)" -ne 0 ]; then
	echo ">> Hace falta root; relanzando con sudo…"
	exec sudo -E "$0" "$@"
fi

# ---------------------------------------------------------------------
umount_chroot() {
	for m in run dev/pts dev sys proc; do
		if mountpoint -q "$CHROOT/$m" 2>/dev/null; then umount -lf "$CHROOT/$m" || true; fi
	done
}
trap umount_chroot EXIT

if [ "${1:-}" = "clean" ]; then
	umount_chroot
	rm -rf "$WORK"
	echo "Limpio."
	exit 0
fi

exec > >(tee "$TOP/build.log") 2>&1
step() { echo; echo "=================== $* ==================="; }
in_chroot() { chroot "$CHROOT" /usr/bin/env -i HOME=/root TERM=xterm \
	PATH=/usr/sbin:/usr/bin:/sbin:/bin DEBIAN_FRONTEND=noninteractive LC_ALL=C.UTF-8 "$@"; }

# ---------------------------------------------------------------------
step "1/7 Herramientas de construcción"
if command -v apt-get >/dev/null; then
	apt-get update
	DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
		debootstrap squashfs-tools xorriso mtools dosfstools curl ca-certificates gpg
fi
# Enseñar a debootstrap la versión de Ubuntu si no la conoce todavía
if [ ! -e "/usr/share/debootstrap/scripts/$SUITE" ]; then
	ln -s gutsy "/usr/share/debootstrap/scripts/$SUITE"
fi

# ---------------------------------------------------------------------
step "2/7 Sistema base Ubuntu ($SUITE)"
umount_chroot
rm -rf "$WORK"
mkdir -p "$CHROOT" "$ISO" "$OUT"
debootstrap --arch=amd64 --variant=minbase \
	--components=main,restricted,universe,multiverse \
	"$SUITE" "$CHROOT" "$MIRROR"

mount --bind /dev "$CHROOT/dev"
mount -t devpts devpts "$CHROOT/dev/pts"
mount -t proc proc "$CHROOT/proc"
mount -t sysfs sysfs "$CHROOT/sys"
mount -t tmpfs tmpfs "$CHROOT/run"

rm -f "$CHROOT/etc/apt/sources.list"
mkdir -p "$CHROOT/etc/apt/sources.list.d"
cat > "$CHROOT/etc/apt/sources.list.d/ubuntu.sources" <<EOF
Types: deb
URIs: http://archive.ubuntu.com/ubuntu/
Suites: $SUITE $SUITE-updates $SUITE-backports
Components: main restricted universe multiverse
Signed-By: /usr/share/keyrings/ubuntu-archive-keyring.gpg

Types: deb
URIs: http://security.ubuntu.com/ubuntu/
Suites: $SUITE-security
Components: main restricted universe multiverse
Signed-By: /usr/share/keyrings/ubuntu-archive-keyring.gpg
EOF
# Durante la construcción: sin arrancar servicios y con DNS del anfitrión
printf '#!/bin/sh\nexit 101\n' > "$CHROOT/usr/sbin/policy-rc.d"
chmod +x "$CHROOT/usr/sbin/policy-rc.d"
rm -f "$CHROOT/etc/resolv.conf"
cp -L /etc/resolv.conf "$CHROOT/etc/resolv.conf"
# Sin snaps
mkdir -p "$CHROOT/etc/apt/preferences.d"
cp overlay/etc/apt/preferences.d/no-snap.pref "$CHROOT/etc/apt/preferences.d/"

# ---------------------------------------------------------------------
step "3/7 Instalando paquetes"
mapfile -t PKGS < <(grep -vE '^\s*(#|$)' packages.list)
in_chroot apt-get update
in_chroot apt-get -y full-upgrade
in_chroot apt-get install -y --no-install-recommends "${PKGS[@]}"

# Firefox (versión .deb oficial de Mozilla; en Ubuntu el paquete normal es un snap)
if curl -fsSL --max-time 30 https://packages.mozilla.org/apt/repo-signing-key.gpg \
	-o "$CHROOT/tmp/mozilla.asc"; then
	install -d -m 0755 "$CHROOT/etc/apt/keyrings"
	mv "$CHROOT/tmp/mozilla.asc" "$CHROOT/etc/apt/keyrings/packages.mozilla.org.asc"
	cat > "$CHROOT/etc/apt/sources.list.d/mozilla.sources" <<'EOF'
Types: deb
URIs: https://packages.mozilla.org/apt
Suites: mozilla
Components: main
Signed-By: /etc/apt/keyrings/packages.mozilla.org.asc
EOF
	cat > "$CHROOT/etc/apt/preferences.d/mozilla.pref" <<'EOF'
Package: *
Pin: origin packages.mozilla.org
Pin-Priority: 1000
EOF
	if in_chroot apt-get update && in_chroot apt-get install -y --no-install-recommends firefox; then
		FIREFOX=yes
	else
		echo "AVISO: no se pudo instalar Firefox desde Mozilla; la ISO irá SIN Firefox."
		FIREFOX=no
		rm -f "$CHROOT/etc/apt/sources.list.d/mozilla.sources" "$CHROOT/etc/apt/preferences.d/mozilla.pref"
	fi
	# Traducciones de Firefox (si alguna no existe, se sigue sin ella)
	for l in es-es es-mx ca gl eu en-gb fr de it pt-pt pt-br; do
		[ "$FIREFOX" = yes ] || break
		in_chroot apt-get install -y --no-install-recommends "firefox-l10n-$l" || echo "AVISO: sin firefox-l10n-$l"
	done
else
	echo "AVISO: no se puede acceder a packages.mozilla.org; la ISO irá SIN Firefox."
	FIREFOX=no
fi

# Paquetes de GRUB que el instalador pondrá según el equipo (UEFI o BIOS)
mkdir -p "$ISO/pool/filinux"
in_chroot sh -c 'mkdir -p /tmp/pool && cd /tmp/pool && apt-get download grub-pc grub-efi-amd64'
mv "$CHROOT"/tmp/pool/*.deb "$ISO/pool/filinux/"

# ---------------------------------------------------------------------
step "4/7 Marca y configuración de FILINUX"
cp -a overlay/. "$CHROOT/"
cp scripts/chroot-setup.sh "$CHROOT/tmp/chroot-setup.sh"
in_chroot bash /tmp/chroot-setup.sh
rm -f "$CHROOT/tmp/chroot-setup.sh" "$CHROOT/usr/sbin/policy-rc.d"
rm -f "$CHROOT/etc/resolv.conf"
ln -s ../run/systemd/resolve/stub-resolv.conf "$CHROOT/etc/resolv.conf"
in_chroot dpkg-query -W --showformat='${Package} ${Version}\n' > "$WORK/filesystem.manifest"
umount_chroot

# ---------------------------------------------------------------------
step "5/7 Sistema comprimido (squashfs, $SQUASH_COMP)"
mkdir -p "$ISO/casper" "$ISO/.disk"
KVER=$(ls "$CHROOT"/boot/vmlinuz-* | sed 's#.*/vmlinuz-##' | sort -V | tail -n1)
cp "$CHROOT/boot/vmlinuz-$KVER" "$ISO/casper/vmlinuz"
cp "$CHROOT/boot/initrd.img-$KVER" "$ISO/casper/initrd"
cp "$WORK/filesystem.manifest" "$ISO/casper/filesystem.manifest"
du -sx --block-size=1 "$CHROOT" | cut -f1 > "$ISO/casper/filesystem.size"
if [ "$SQUASH_COMP" = "zstd" ]; then COMP=(-comp zstd -Xcompression-level 15); else COMP=(-comp xz -Xbcj x86); fi
mksquashfs "$CHROOT" "$ISO/casper/filesystem.squashfs" -noappend -b 1M "${COMP[@]}"

echo "FILINUX ${VERSION} \"Ubuntu 26.04 LTS\" - Release amd64 ($(date +%Y%m%d))" > "$ISO/.disk/info"
touch "$ISO/.disk/base_installable"
echo "full_cd/single" > "$ISO/.disk/cd_type"

# ---------------------------------------------------------------------
step "6/7 Arranque BIOS + UEFI (Secure Boot)"
G="$ISO/boot/grub"
mkdir -p "$G/i386-pc" "$G/x86_64-efi" "$G/filinux"
cp -a iso/boot/grub/filinux/. "$G/filinux/"
cp "$CHROOT/usr/share/grub/unicode.pf2" "$G/filinux/font.pf2"
# BIOS
cp "$CHROOT"/usr/lib/grub/i386-pc/*.mod "$CHROOT"/usr/lib/grub/i386-pc/*.lst "$G/i386-pc/"
chroot "$CHROOT" grub-mkimage -O i386-pc-eltorito -o /tmp/eltorito.img -p /boot/grub \
	biosdisk iso9660 part_msdos part_gpt normal configfile search search_fs_file
mv "$CHROOT/tmp/eltorito.img" "$G/i386-pc/eltorito.img"
cp "$CHROOT/usr/lib/grub/i386-pc/boot_hybrid.img" "$WORK/boot_hybrid.img"
# UEFI (shim y GRUB firmados por Microsoft/Canonical -> Secure Boot)
cp "$CHROOT"/usr/lib/grub/x86_64-efi/*.mod "$CHROOT"/usr/lib/grub/x86_64-efi/*.lst "$G/x86_64-efi/"
SHIM=""
for f in shimx64.efi.signed.latest shimx64.efi.dualsigned shimx64.efi.signed.previous; do
	if [ -f "$CHROOT/usr/lib/shim/$f" ] && [ ! -L "$CHROOT/usr/lib/shim/$f" ]; then SHIM="$CHROOT/usr/lib/shim/$f"; break; fi
done
[ -n "$SHIM" ] || { echo "ERROR: no encuentro shim firmado"; exit 1; }
MM=$(ls "$CHROOT"/usr/lib/shim/mmx64.efi 2>/dev/null | head -n1)
GRUBEFI="$CHROOT/usr/lib/grub/x86_64-efi-signed/gcdx64.efi.signed"
mkdir -p "$ISO/EFI/BOOT"
cp "$SHIM" "$ISO/EFI/BOOT/BOOTX64.EFI"
cp "$GRUBEFI" "$ISO/EFI/BOOT/grubx64.efi"
[ -n "$MM" ] && cp "$MM" "$ISO/EFI/BOOT/mmx64.efi"
bash scripts/make-grub-menu.sh "$ISO"
rm -f "$WORK/efiboot.img"
mkfs.vfat -C -n FILINUX_EFI "$WORK/efiboot.img" 10240 >/dev/null
mmd -i "$WORK/efiboot.img" ::/EFI ::/EFI/BOOT
mcopy -i "$WORK/efiboot.img" "$ISO"/EFI/BOOT/* ::/EFI/BOOT/

# ---------------------------------------------------------------------
step "7/7 Creando la ISO"
( cd "$ISO" && find . -type f ! -name md5sum.txt ! -path './boot/grub/*' -print0 | xargs -0 md5sum > md5sum.txt )
rm -f "$OUT/$ISO_NAME"
xorriso -as mkisofs -r -V "FILINUX_${VERSION//./_}" -o "$OUT/$ISO_NAME" \
	-J -joliet-long -l -iso-level 3 \
	--grub2-mbr "$WORK/boot_hybrid.img" -partition_offset 16 --mbr-force-bootable \
	-append_partition 2 0xef "$WORK/efiboot.img" -appended_part_as_gpt \
	-c /boot.catalog \
	-b /boot/grub/i386-pc/eltorito.img -no-emul-boot -boot-load-size 4 -boot-info-table --grub2-boot-info \
	-eltorito-alt-boot -e '--interval:appended_partition_2:all::' -no-emul-boot \
	"$ISO"
( cd "$OUT" && sha256sum "$ISO_NAME" > "$ISO_NAME.sha256" )
if [ -n "${SUDO_UID:-}" ]; then chown -R "$SUDO_UID:${SUDO_GID:-$SUDO_UID}" "$OUT" "$TOP/build.log" || true; fi

echo
echo "=============================================================="
echo " ISO lista:  out/$ISO_NAME"
ls -lh "$OUT/$ISO_NAME"
[ "$FIREFOX" = yes ] || echo " AVISO: esta ISO no incluye Firefox (sin acceso a Mozilla)."
echo "=============================================================="
