#!/bin/bash
# Copyright (C) 2026 0xweird0
# https://github.com/0xweird0/mesa-t830-fix
#
# build.sh glibc|musl
#
# Run it in Debian 13 (amd64) in the folder with mesa-26.3.3.tar.xz. /sysroot has the ARM
# libraries: of Debian 13 for glibc, of Alpine 3.25 for musl.
set -e
KIND=$1; V=26.3.3
H=$(cd "$(dirname "$0")" && pwd)
case $KIND in glibc) GLVND=enabled ;; musl) GLVND=disabled ;; *) echo "build.sh glibc|musl"; exit 2 ;; esac
export PATH=/opt/clc/bin:/usr/lib/llvm-19/bin:$PATH

if [ ! -d mesa-$V ]; then
	tar xf mesa-$V.tar.xz
	for p in "$H"/../patches/*.patch; do patch -d mesa-$V -p1 < "$p"; done
fi

# Mesa's own compilers, for the PC
[ -x /opt/clc/bin/mesa_clc ] || {
	meson setup native mesa-$V --prefix=/opt/clc --buildtype=release -Dplatforms= \
		-Dgallium-drivers= -Dvulkan-drivers= -Dglx=disabled -Degl=disabled -Dgbm=disabled \
		-Dopengl=false -Dgles1=disabled -Dgles2=disabled -Dllvm=enabled -Dshared-llvm=enabled \
		-Dmesa-clc=enabled -Dinstall-mesa-clc=true -Dprecomp-compiler=enabled \
		-Dinstall-precomp-compiler=true -Dtools=panfrost -Dpanfrost-rust=false -Dvideo-codecs= \
		-Dvalgrind=disabled -Dlibunwind=disabled
	ninja -C native install
}

meson setup $KIND mesa-$V --cross-file "$H/cross-$KIND.txt" --prefix=/usr/lib/mt830 --libdir=lib \
	--buildtype=release -Db_ndebug=true -Dstrip=true -Dplatforms=x11,wayland \
	-Dgallium-drivers=panfrost,softpipe -Dvulkan-drivers= -Dglx=dri -Dglvnd=$GLVND \
	-Degl=enabled -Dgbm=enabled -Dgles1=enabled -Dgles2=enabled -Dopengl=true -Dvideo-codecs= \
	-Dllvm=disabled -Dmesa-clc=system -Dprecomp-compiler=system -Dpanfrost-rust=false \
	-Dvalgrind=disabled -Dlibunwind=disabled -Dlmsensors=disabled -Dgallium-va=disabled
DESTDIR=$PWD/out-$KIND ninja -C $KIND install

O=out-$KIND/usr/lib/mt830; S=pack-$KIND; D=$S/usr/lib/mt830
rm -rf $S; mkdir -p $D/lib/gbm $D/share/drirc.d
cp -a $O/lib/*.so.* $O/lib/libgallium-*.so $D/lib/
cp -a $O/lib/gbm/. $D/lib/gbm/
cp $O/share/drirc.d/* $D/share/drirc.d/
cp "$H/setup.sh" mesa-$V/docs/license.rst $D/
echo "Mesa $V for the Mali-T830, build 2, $KIND" > $D/VERSION
find $S -type d -exec chmod 755 {} +
find $S -type f -exec chmod 644 {} +
chmod 755 $D/setup.sh; find $D/lib -name '*.so*' -type f -exec chmod 755 {} +
tar -C $S --owner=0 --group=0 --numeric-owner --sort=name --mtime='2026-12-27 00:00 UTC' \
	-cf - usr/lib/mt830 | xz -6 > mesa-t830-$KIND.tar.xz
