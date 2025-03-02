#!/bin/sh
# retro/build-intel-sdk1010.sh <i386|x86_64> <out-dylib> [install-name]
#
# Builds one Intel slice of the fleet's SDL 1.2 against the real
# MacOSX10.10.sdk, so the slice carries an honest LC_VERSION_MIN_MACOSX
# (sdk 10.10) for Developer ID notarisation, while its floor stays where the
# ports need it:
#   i386    minos 10.4  (32-bit-only Intel Macs, up to 10.6.8)
#   x86_64  minos 10.6
# Run from the top of this tree on a Lion build mini with Xcode 4.6.3
# (clang 4.2, ld64-136) and the SDK at ~/local/sdks/MacOSX10.10.sdk
# (override with SDK=). The PowerPC slice is retro/build-ppc-panther.sh.
#
# Why each step:
# - Xcode's own clang and ld64-136 first on PATH: Lion's /usr/bin/clang 1.7
#   and ld64-97 predate the 10.10 SDK.
# - clang 4.2 cannot parse the 10.10 Foundation headers
#   (NS_RETURNS_INNER_POINTER on @property). A private copy of
#   NSObjCRuntime.h with only that macro blanked is found first via -I. The
#   macro only matters under ARC; SDL 1.2 is not ARC, and the build fails if
#   an ARC runtime symbol shows up. The SDK itself is never edited.
# - No iconv: the 10.10 SDK's libiconv stub records compatibility version
#   7.0.0 and Tiger ships 5.0.0, so dyld on 10.4 would refuse the slice. SDL
#   falls back to its built-in SDL_iconv (UTF-8/16/32, UCS-2/4, ASCII,
#   Latin-1). Both slices drop it, so they match.
# - The 10.9+ SDK has no CGDirectPaletteRef: upstream 7933032a and 18bc4d1a
#   (on this branch) compile the 8-bit hardware palette code out for 10.9+
#   SDK builds only. The ports draw through OpenGL.
# - The version load command is checked, never written by hand: no
#   -sdk_version, no vtool.
set -e
ARCH=${1:?usage: $0 <i386|x86_64> <out-dylib> [install-name]}
OUT=${2:?usage: $0 <i386|x86_64> <out-dylib> [install-name]}
ID=${3:-@executable_path/SDL.framework/Versions/A/SDL}
SDK=${SDK:-$HOME/local/sdks/MacOSX10.10.sdk}
case "$ARCH" in
	i386)   MIN=10.4; HOST=i386-apple-darwin8 ;;
	x86_64) MIN=10.6; HOST=x86_64-apple-darwin10 ;;
	*) echo "$0: arch must be i386 or x86_64" >&2; exit 2 ;;
esac
[ -f configure ] && [ -f src/video/quartz/SDL_QuartzVideo.m ] || {
	echo "$0: run from the top of the SDL 1.2 tree" >&2; exit 2; }
[ -f "$SDK/usr/lib/libSystem.B.dylib" ] || [ -f "$SDK/usr/lib/libSystem.B.tbd" ] || {
	echo "$0: no SDK at $SDK" >&2; exit 2; }
case "$OUT" in /*) ;; *) OUT=$(pwd)/$OUT ;; esac

DEVELOPER_DIR=${DEVELOPER_DIR:-/Applications/Xcode.app/Contents/Developer}
PATH="$DEVELOPER_DIR/Toolchains/XcodeDefault.xctoolchain/usr/bin:$DEVELOPER_DIR/usr/bin:$PATH"
export DEVELOPER_DIR PATH
ld -v 2>&1 | grep -q 'ld64-136' || { echo "$0: ld is not Xcode 4.6's ld64-136" >&2; ld -v >&2; exit 1; }

W=$(mktemp -d /tmp/sdl12-intel.XXXXXX)
trap 'rm -rf "$W"' EXIT
mkdir -p "$W/ovl/Foundation"
sed 's/^\(#define NS_RETURNS_INNER_POINTER\).*/\1/' \
	"$SDK/System/Library/Frameworks/Foundation.framework/Headers/NSObjCRuntime.h" > "$W/ovl/Foundation/NSObjCRuntime.h"
# copy the tree: each slice configures from clean
tar cf - . | (mkdir "$W/src" && cd "$W/src" && tar xf -)
cd "$W/src"
F="-arch $ARCH -isysroot $SDK -mmacosx-version-min=$MIN"
ac_cv_lib_iconv_iconv_open=no ac_cv_lib_iconv_libiconv_open=no ac_cv_func_iconv=no ac_cv_header_iconv_h=no \
MACOSX_DEPLOYMENT_TARGET=$MIN \
CC="clang $F" CFLAGS="$F -O2 -I$W/ovl" LDFLAGS="$F" \
./configure --host=$HOST --build=x86_64-apple-darwin11 \
	--enable-shared --disable-static \
	--disable-video-x11 --disable-nasm --disable-cdrom > "$W/configure.log" 2>&1 || { tail -40 "$W/configure.log"; exit 1; }
MACOSX_DEPLOYMENT_TARGET=$MIN make -j2 > "$W/make.log" 2>&1 || { grep -E 'error' "$W/make.log" | head -40; tail -20 "$W/make.log"; exit 1; }
cp build/.libs/libSDL-1.2.0.dylib "$OUT"
install_name_tool -id "$ID" "$OUT"

# checks on the result
fail() { echo "$0: $*" >&2; rm -f "$OUT"; exit 1; }
[ "$(lipo -info "$OUT" | sed 's/.*: //' | tr -d ' ')" = "$ARCH" ] || fail "not a thin $ARCH dylib"
v=$(otool -l "$OUT" | awk '/LC_VERSION_MIN_MACOSX/{f=1} f&&/version/{m=$2} f&&/sdk/{print m, $2; exit}')
[ "$v" = "$MIN 10.10" ] || fail "version command is '$v', want '$MIN 10.10'"
otool -L "$OUT" | grep -q 'libSystem.B.dylib.*current version 1213.0.0' || fail "libSystem is not the 10.10 SDK's"
otool -L "$OUT" | grep -q libiconv && fail "links libiconv"
nm -u "$OUT" | grep -E '_objc_(retain|release|storeStrong|autoreleaseReturnValue|retainAutoreleasedReturnValue)$' && fail "ARC runtime symbols"
echo "SDL 1.2 $ARCH: minos $MIN sdk 10.10, $(clang --version | head -1), $(ld -v 2>&1 | head -1)"
otool -L "$OUT"
shasum -a 256 "$OUT"
