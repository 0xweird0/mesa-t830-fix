#!/bin/sh
# Copyright (C) 2026 0xweird0
# https://github.com/0xweird0/mesa-t830-fix
#
# sh setup.sh on    all programs use this Mesa
# sh setup.sh off   back to the Mesa of the distro
# sh setup.sh       which one is used now?
D=/usr/lib/mt830
OLD=/opt/mesa-t830	# folder of the first release
GLIBC=/etc/ld.so.conf.d/00-mesa-t830.conf
MUSL=/etc/ld-musl-aarch64.path
MARK=$D/.path-before
PATH=/usr/sbin:/usr/bin:/sbin:/bin

musl() { [ -e /lib/ld-musl-aarch64.so.1 ] && [ ! -e /etc/ld.so.conf ]; }
is_on() { if musl; then grep -q "^$D/lib" $MUSL 2>/dev/null; else grep -qx "$D/lib" $GLIBC 2>/dev/null; fi; }
root() { [ "$(id -u)" = 0 ] || { echo "Run it as root: sudo sh $0 $1" >&2; exit 1; }; }

off() {
	if musl; then
		is_on || return 0
		if [ -s $MARK ]; then cat $MARK > $MUSL; else rm -f $MUSL; fi
		rm -f $MARK
	else
		rm -f $GLIBC
		ldconfig
	fi
}

on() {
	missing=$(for f in $D/lib/*.so.* $D/lib/libgallium-*.so; do
		LD_LIBRARY_PATH=$D/lib ldd "$f" 2>&1 | grep -iE 'not found|error (loading|relocating)'
	done | sort -u)
	if [ -n "$missing" ]; then
		printf '%s\nThis Mesa does not fit here. Nothing was changed.\n' "$missing" >&2
		exit 1
	fi
	is_on && return
	if musl && grep -q "^$OLD/lib:" $MUSL 2>/dev/null; then
		cat $OLD/.path-before > $MARK 2>/dev/null
		sed -i "s,^$OLD/lib:,$D/lib:," $MUSL
	elif musl; then
		cat $MUSL > $MARK 2>/dev/null
		old=$(tr '\n' ':' < $MARK); old=${old%:}
		echo "$D/lib:${old:-/lib:/usr/local/lib:/usr/lib}" > $MUSL
	else
		mkdir -p /etc/ld.so.conf.d
		echo $D/lib > $GLIBC
		ldconfig
	fi
}

case $1 in
on)	root on; on; echo "On. Restart the tablet." ;;
off)	root off; off; echo "Off. Restart the tablet." ;;
'')	if is_on; then echo "On: $(cat $D/VERSION)"; else echo "Off: the Mesa of the distro"; fi ;;
*)	echo "setup.sh on | off"; exit 2 ;;
esac
