#!/bin/sh
# Build the R800 audio HAL, audio.primary.r800.so.
#
#   build/mk_audio_hal.sh <tinyalsa-source-dir> [output.so]
#
# The deployed HAL is 32-bit ARM (the vendor's audio server is 32-bit), so the
# NDK's armv7a target is used. tinyalsa is linked in statically; point the
# script at a tinyalsa checkout (https://github.com/tinyalsa/tinyalsa).
#
# To install: copy the .so to /data/r800dev/hwc/audio.primary.r800.so on p17
# (payload/start.sh bind-mounts it over the vendor HAL) and reboot.
set -e
TINYALSA=${1:?usage: $0 <tinyalsa-source-dir> [output.so]}
OUT=${2:-audio.primary.r800.so}
CC=${CC:-armv7a-linux-androideabi30-clang}
HERE=$(cd "$(dirname "$0")/.." && pwd)

$CC -shared -fPIC -O2 \
    -I "$HERE/src/hal/include" -I "$TINYALSA/include" \
    -o "$OUT" \
    "$HERE/src/hal/audio_r800.c" \
    "$TINYALSA/src/pcm.c" "$TINYALSA/src/pcm_hw.c" "$TINYALSA/src/pcm_plugin.c" \
    "$TINYALSA/src/mixer.c" "$TINYALSA/src/mixer_hw.c" "$TINYALSA/src/mixer_plugin.c" \
    "$TINYALSA/src/snd_card_plugin.c" "$TINYALSA/src/limits.c" \
    -llog -ldl -lm
echo "built $OUT"
