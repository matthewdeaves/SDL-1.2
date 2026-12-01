# Retro branch (matthewdeaves/SDL-1.2)

This fork keeps the SDL 1.2 PowerPC build that the old-mac ports of
QuakeSpasm, Quake II and Quake III ship, for Mac OS X 10.3 and later. `main`
follows upstream and isn't used for builds. Issues live in the SDL2 sibling
fork, [matthewdeaves/SDL](https://github.com/matthewdeaves/SDL).

| Branch | Tag | What it is |
|---|---|---|
| `retro/panther-ppc` | `retro/panther-ppc-base` | SDL `release-1.2.15`, plus the tarball's generated build files and `retro/build-ppc-panther.sh`. Rebuilds the PowerPC slice the ports shipped before SDL#5, byte for byte (SDL#4). |
| | `retro/panther-ppc-sdl5-fix` | Base plus upstream `61074e09`: 1.2.15 refused non-32-bpp desktops ("Unsupported display mode"). Tested on a G3 at 10.3.9, at 16 and 32 bpp (SDL#5). |

The [release](https://github.com/matthewdeaves/SDL-1.2/releases) of
`retro/panther-ppc-sdl5-fix` carries the built ppc slice, `SHA256SUMS`, and
`setdepth-ppc`, the display-depth switcher used for the 16-bpp test.

| `retro/intel-sdk1010` | `retro/intel-sdk1010-base` | `retro/panther-ppc-sdl5-fix` plus upstream `7933032a` and `18bc4d1a` (the 8-bit palette code compiles out against a 10.9+ SDK), and `retro/build-intel-sdk1010.sh`. Builds the i386 (minos 10.4) and x86_64 (minos 10.6) slices against the real MacOSX10.10.sdk, so they carry an honest version load command for notarisation. No iconv (Tiger's libiconv is compat 5.0.0). |

The ports' i386 and x86_64 slices come from `retro/intel-sdk1010` from
QuakeSpasm 1.15.26, Quake II 2.16.2 and ioquake3 0.6.23 on. Earlier releases
shipped upstream QuakeSpasm's SDL-1.2 Intel build, which has no version load
command. arm64 is sdl12-compat `release-1.2.76` over SDL 2.32.4.

Build (on a 10.7 Intel Mac with the 10.3.9 SDK):
`sh retro/build-ppc-panther.sh <out.dylib> [install-name]`. Intel slices (on a
10.7 Intel Mac with Xcode 4.6.3 and `~/local/sdks/MacOSX10.10.sdk`):
`sh retro/build-intel-sdk1010.sh <i386|x86_64> <out.dylib> [install-name]`. Floor audit:
`scripts/weak-link-audit.sh <slice> 10.3 <MacOSX10.3.9.sdk>` from
matthewdeaves/SDL.

SDL 1.2 is LGPL 2.1 (`COPYING`); the ports load it as a separate dylib.
