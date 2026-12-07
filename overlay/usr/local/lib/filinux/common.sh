# Funciones comunes de las herramientas gráficas de FILINUX (bash)
HELPER=/usr/local/lib/filinux/filinux-apt-helper

is_live() { grep -qw 'boot=casper' /proc/cmdline; }

need_internet() {
	if ! getent hosts archive.ubuntu.com >/dev/null 2>&1; then
		zenity --error --title="$TITLE" --width=420 \
			--text="No hay conexión a Internet.\n\nConéctate a una red (icono de red del panel) y vuelve a intentarlo."
		exit 1
	fi
}

live_warning() {
	if is_live; then
		zenity --question --title="$TITLE" --width=460 --ok-label="Continuar" --cancel-label="Cancelar" \
			--text="Estás en el sistema <b>LIVE</b>.\n\nLo que instales ahora se guarda en la memoria RAM y se perderá al reiniciar. Sirve para probar; para que sea permanente, instala FILINUX y repite este paso después." \
			|| exit 0
	fi
}

# run_helper <modo> <opciones...>
run_helper() {
	local log rc
	log=$(mktemp /tmp/filinux-XXXXXX.log)
	pkexec "$HELPER" "$@" 2>&1 | tee "$log" | grep --line-buffered '^#' | \
		zenity --progress --pulsate --auto-close --no-cancel --width=480 \
			--title="$TITLE" --text="Preparando…"
	rc=${PIPESTATUS[0]}
	if [ "$rc" -eq 0 ]; then
		return 0
	elif [ "$rc" -eq 126 ] || [ "$rc" -eq 127 ]; then
		zenity --warning --title="$TITLE" --width=380 --text="Operación cancelada (no se concedieron permisos)."
		return 1
	else
		zenity --text-info --title="$TITLE - Error" --width=720 --height=460 --filename="$log"
		return 1
	fi
}
