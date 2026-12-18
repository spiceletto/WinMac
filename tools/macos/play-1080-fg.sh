#!/bin/bash
# Test wrapper for the 16 GB M5: 1920x1080, frame generation on, Retina on, no mip drop.
# It turns on the 16 GB preset (Metal memory governor, shader spill), sets the kept-mip
# store to 0, and shrinks the buffer heap pool. It does not change the other chat's files.
#
# Measured runs:
#   memfix2 (Retina on, kept mips 128): peak 11.92 GiB, median 19.2 fps, 388 hitches, worst 586 ms.
#   memfix4 (Retina off, kept mips 0):  10.8-11.0 GiB for most of the run, then 11.66 GiB in a
#     new area; peak 11.80 GiB, median 19.9 fps, 109 hitches, worst 592 ms, 0 GPU errors.
#   memfix5 (wrapper defaults: Retina on, kept mips 0): 11.2-11.7 GiB steady, peak 11.85 GiB;
#     median 19.8 fps, 62 hitches, worst 2.15 s, and 1 GPU page-fault command-buffer error
#     during a 209 ms residency request. Not clean.
#   memfix6 (same, WINMAC_METAL_GOVERNOR_GB=11.0): peak 12.12 GiB, median 19.0 fps, 257 hitches,
#     worst 742 ms, 0 GPU errors. Worse; do not use it.
#   memfix7 (wrapper defaults, second run): 10.9-11.1 GiB steady, then 11.78 GiB in a heavy
#     area; peak 11.88 GiB, median 18.95 fps, 252 hitches, worst 380 ms, 0 GPU errors.
#   TEX_HEAP_MB=8 (memfix1) was worse: 284 heaps, 2.22-2.26 GiB total; 16 is used.
#   30 min world runs (hsua0/1/2, 18 Dec 2026): footprint 12.5-13.2 GiB = Metal device 7.7-8.2 GiB
#     (of the 11.84 GiB working set) + 4.5-5.0 GiB difference. Device flat over a run; footprint jumps
#     with world loads in the first 2-3 min, then follows scenes (no steady leak). In the difference:
#     pager arena up to 2.3 GB of streamed title memory, base 1.2-1.5 GiB; the rest is estimated title
#     heap and written lazy-commit pages. Unused lazy steps have no Metal buffer (not in device use).
#   Trim tried and dropped (18 Dec test): WINMAC_STREAM_BUDGET=2048 saved about 1 GiB but its budget stayed
#     full, refused stream requests all run, and keypad numbers and textures looked low quality and shifted.
#     The title's own 3977 had no refusals and no fps loss was seen; see docs/macos.md for the runs.
#     WINMAC_METAL_FOOTPRINT=1 logs footprint task figures and VM regions by tag every 30 s.
#
# Tradeoffs you can override, for example:
#   WINMAC_METAL_RETINA=0  tools/macos/play-1080-fg.sh memfix  (softer window, lower memory)
#   WINMAC_KEPT_MIPS_MB=128 tools/macos/play-1080-fg.sh memfix (keep mip levels, +128 MiB)
#   WINMAC_METAL_TEX_VIEW_LEVELS=1 is experimental; memfix3 saved little and risks garbled motion.
# Usage: tools/macos/play-1080-fg.sh [tag] [WINMAC_X=value ...]
set -u
if pgrep -f 'winmac.exe run --execute' >/dev/null 2>&1; then
    echo "play-1080-fg.sh: another winmac game run is active; wait for it to end." >&2
    exit 1
fi
tag="${1:-memfix}"
shift 2>/dev/null || true
repo="$(cd "$(dirname "$0")/../.." && pwd)"
: "${WINMAC_GAME_EXE:=/Users/hans/Desktop/~:Games:GTAVI-Xbox/GTA6.Xbox.v1.0.2.1-CYBERLEEK/game_scarlett_master.exe}"
export WINMAC_GAME_EXE
export WINMAC_SET="${WINMAC_SET:-16gb}"
export WINMAC_METAL_GOVERNOR="${WINMAC_METAL_GOVERNOR:-1}"
export WINMAC_METAL_BUF_HEAP_MB="${WINMAC_METAL_BUF_HEAP_MB:-32}"
export WINMAC_METAL_TEX_HEAP_MB="${WINMAC_METAL_TEX_HEAP_MB:-16}"
export WINMAC_METAL_KEEP_HEAPS="${WINMAC_METAL_KEEP_HEAPS:-0,0,0}"
export WINMAC_KEPT_MIPS_MB="${WINMAC_KEPT_MIPS_MB:-0}"
# Footprint breakdown every 30 s with the memory line: task figures and VM regions by tag (diagnostic).
export WINMAC_METAL_FOOTPRINT="${WINMAC_METAL_FOOTPRINT:-1}"
export WINMAC_METAL_TEX_VIEW_LEVELS="${WINMAC_METAL_TEX_VIEW_LEVELS:-0}"
export WINMAC_METAL_ALIAS_LAZY="${WINMAC_METAL_ALIAS_LAZY:-0}"
export WINMAC_METAL_MEMLOG="${WINMAC_METAL_MEMLOG:-1}"
export WINMAC_METAL_HITCH_MS="${WINMAC_METAL_HITCH_MS:-100}"
export WINMAC_METAL_TEX_MIP_DROP="${WINMAC_METAL_TEX_MIP_DROP:-0}"
export WINMAC_METALFX_FG="${WINMAC_METALFX_FG:-1}"
# Frame-generation hitch skip: kept on. The third 30-minute run (upload assist on, this off,
# 2026-12-18) had much heavier scenes (99 of 318 world windows at 50 ms GPU or more after the first
# 4 minutes, against 9 of 284) and could not separate its effect: in the 50-55 ms GPU band, with it
# on 9 windows had no frame over 200 ms, with it off 70 windows had 6, max 1097 ms. On a hitch over
# 1.35x the average frame time and 50 ms it skips the frame-generation pacing hold, and on a severe
# hitch over 2x and 80 ms the generated frame. Normal frames stay on the same path.
export WINMAC_METALFX_FG_HITCH_SKIP="${WINMAC_METALFX_FG_HITCH_SKIP:-1}"
export WINMAC_FIDELITYFX_METALFX="${WINMAC_FIDELITYFX_METALFX:-temporal}"
export WINMAC_OUTPUT="${WINMAC_OUTPUT:-1920x1080}"
export WINMAC_METAL_RETINA="${WINMAC_METAL_RETINA:-1}"
export WINMAC_CROWD_DENSITY="${WINMAC_CROWD_DENSITY:-0.5}"
export WINMAC_TRAFFIC_DENSITY="${WINMAC_TRAFFIC_DENSITY:-0.5}"
export WINMAC_UPSCALER_MODE="${WINMAC_UPSCALER_MODE:-balanced}"
# Three helper threads share dirty texture preparation: measured median upload CPU time 3.0 -> 1.6 ms a
# frame in the 30-minute world A/B (2026-12-18; both switches on vs both off; play differed between runs).
# A third run with only these helpers on (heavier scenes) measured 2.8 ms. Real fps unchanged. Set 0 to
# turn the helpers off.
export WINMAC_UPLOAD_ASSIST="${WINMAC_UPLOAD_ASSIST:-1}"
# Estimated ambient light leaves out the cells at a point's own place (its own surface): the player's
# bright clothes and skin no longer light him from the surrounding cells. No memory, no extra pass;
# a few extra arithmetic operations per cell in the gather (cost not measured). Set 0 for the old light.
export WINMAC_AMBIENT_NO_SELF="${WINMAC_AMBIENT_NO_SELF:-1}"
export RAYS="${RAYS:-0}"
exec "$repo/tools/macos/play-logged.sh" "$tag" "$@"
