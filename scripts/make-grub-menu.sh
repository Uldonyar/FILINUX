#!/bin/sh
# FILINUX: genera el menú de arranque GRUB (BIOS y UEFI) con selector de
# idioma y teclado.  Uso: make-grub-menu.sh <directorio-de-la-iso>
set -e
ISO=${1:?Falta el directorio de la ISO}
D="$ISO/boot/grub/filinux"
mkdir -p "$D"

KERNEL=/casper/vmlinuz
INITRD=/casper/initrd
OPTS="boot=casper"
# Opciones que dependen del idioma/teclado elegidos (se expanden en GRUB)
LIVEOPTS='locale=${fl_locale} keyboard-configuration/layoutcode=${fl_kbd} console-setup/layoutcode=${fl_kbd} filinux.tz=${fl_tz}'

STYLE='insmod all_video
insmod gfxterm
insmod png
insmod font
if loadfont /boot/grub/filinux/font.pf2 ; then
	set gfxmode=1024x768,auto
	set gfxpayload=keep
	terminal_output gfxterm
	background_image /boot/grub/filinux/background.png
fi
set color_normal=white/black
set menu_color_normal=light-cyan/black
set menu_color_highlight=black/light-cyan'

# ===================== Menú principal =====================
cat > "$ISO/boot/grub/grub.cfg" <<EOF
# FILINUX - menú de arranque

# Valores por defecto: español de España, teclado español
if [ -z "\${fl_locale}" ]; then
	set fl_locale="es_ES.UTF-8"
	set fl_lang="Español (España)"
	set fl_kbd="es"
	set fl_kbdname="Español"
	set fl_tz="Europe/Madrid"
fi
export fl_locale
export fl_lang
export fl_kbd
export fl_kbdname
export fl_tz

$STYLE

set default=0
set timeout=20
set timeout_style=menu

menuentry "Probar FILINUX    [\${fl_lang} | Teclado: \${fl_kbdname}]" --hotkey=p {
	linux $KERNEL $OPTS $LIVEOPTS quiet splash ---
	initrd $INITRD
}
menuentry "Instalar FILINUX  [\${fl_lang} | Teclado: \${fl_kbdname}]" --hotkey=i {
	linux $KERNEL $OPTS $LIVEOPTS quiet splash filinux.install ---
	initrd $INITRD
}
menuentry "Idioma / Language  >" --hotkey=l {
	configfile /boot/grub/filinux/lang.cfg
}
menuentry "Teclado / Keyboard  >" --hotkey=t {
	configfile /boot/grub/filinux/kbd.cfg
}
submenu "Opciones avanzadas  >" {
	$STYLE
	menuentry "Probar FILINUX en modo gráfico seguro (nomodeset)" {
		linux $KERNEL $OPTS $LIVEOPTS nomodeset ---
		initrd $INITRD
	}
	menuentry "Probar FILINUX cargado entero en la RAM (toram)" {
		linux $KERNEL $OPTS $LIVEOPTS toram quiet splash ---
		initrd $INITRD
	}
	menuentry "Instalar FILINUX en modo gráfico seguro (nomodeset)" {
		linux $KERNEL $OPTS $LIVEOPTS nomodeset filinux.install ---
		initrd $INITRD
	}
	if [ "\${grub_platform}" = "efi" ]; then
		menuentry "Configuración del firmware UEFI" {
			fwsetup
		}
	fi
	menuentry "Reiniciar" {
		reboot
	}
	menuentry "Apagar" {
		halt
	}
}
EOF

# ===================== Idiomas =====================
lang() { # locale "Nombre" teclado "NombreTeclado" zona
	cat <<EOF
menuentry "$2" {
	set fl_locale="$1"
	set fl_lang="$2"
	set fl_kbd="$3"
	set fl_kbdname="$4"
	set fl_tz="$5"
	export fl_locale
	export fl_lang
	export fl_kbd
	export fl_kbdname
	export fl_tz
	configfile /boot/grub/grub.cfg
}
EOF
}
{
	echo "# FILINUX - elegir idioma"
	echo "$STYLE"
	echo 'set default=0'
	echo 'set timeout=-1'
	echo 'menuentry "<  Volver / Back" { configfile /boot/grub/grub.cfg }'
	lang es_ES.UTF-8 "Español (España)"        es    "Español"            Europe/Madrid
	lang es_MX.UTF-8 "Español (Latinoamérica)" latam "Latinoamericano"    America/Mexico_City
	lang ca_ES.UTF-8 "Català"                  es    "Español"            Europe/Madrid
	lang gl_ES.UTF-8 "Galego"                  es    "Español"            Europe/Madrid
	lang eu_ES.UTF-8 "Euskara"                 es    "Español"            Europe/Madrid
	lang en_US.UTF-8 "English (US)"            us    "English (US)"       America/New_York
	lang en_GB.UTF-8 "English (UK)"            gb    "English (UK)"       Europe/London
	lang fr_FR.UTF-8 "Français"                fr    "Français"           Europe/Paris
	lang de_DE.UTF-8 "Deutsch"                 de    "Deutsch"            Europe/Berlin
	lang it_IT.UTF-8 "Italiano"                it    "Italiano"           Europe/Rome
	lang pt_PT.UTF-8 "Português (Portugal)"    pt    "Português"          Europe/Lisbon
	lang pt_BR.UTF-8 "Português (Brasil)"      br    "Português (Brasil)" America/Sao_Paulo
} > "$D/lang.cfg"

# ===================== Teclados =====================
kbd() { # codigo "Nombre"
	cat <<EOF
menuentry "$2" {
	set fl_kbd="$1"
	set fl_kbdname="$2"
	export fl_kbd
	export fl_kbdname
	configfile /boot/grub/grub.cfg
}
EOF
}
{
	echo "# FILINUX - elegir teclado"
	echo "$STYLE"
	echo 'set default=0'
	echo 'set timeout=-1'
	echo 'menuentry "<  Volver / Back" { configfile /boot/grub/grub.cfg }'
	kbd es    "Español"
	kbd latam "Latinoamericano"
	kbd us    "English (US)"
	kbd gb    "English (UK)"
	kbd fr    "Français"
	kbd de    "Deutsch"
	kbd it    "Italiano"
	kbd pt    "Português"
	kbd br    "Português (Brasil)"
} > "$D/kbd.cfg"

# GRUB firmado (UEFI) busca también su configuración aquí
mkdir -p "$ISO/EFI/BOOT"
cat > "$ISO/EFI/BOOT/grub.cfg" <<'EOF'
search --set=root --file /.disk/info
set prefix=($root)/boot/grub
configfile /boot/grub/grub.cfg
EOF
echo "Menú de arranque generado."
