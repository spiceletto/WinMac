#!/bin/bash
# Plays as tools/macos/play-detached.sh does, with WINMAC_METAL_TEX_MIP_DROP=0: the fix for the coloured patches
# on characters' skin (the prisoner's arm in the cell).
# play-detached.sh sets MIP_DROP=1, which leaves out the finest mip level of large textures. The title builds a
# character's skin by copying skin parts into a 1024x1024 texture; with MIP_DROP=1 the skin shows coloured noise
# (docs/macos.md, WINMAC_METAL_TEX_MIP_DROP). The launcher's own default on Macs with 32 GB or less is 0.
# This wrapper leaves play-detached.sh and the other chats' runs unchanged.
# Usage: tools/macos/play-skinfix.sh [tag]
set -u
export WINMAC_METAL_TEX_MIP_DROP=0
exec "$(cd "$(dirname "$0")" && pwd)/play-detached.sh" "$@"
