#!/bin/sh
# Stills at simulation times: LUNCOSIM=... tools/shoot.sh SCENE OUT_DIR t1,t2,... [WxH] [more luncosim options]
set -e
cd "$(dirname "$0")/.."; scene=$1 out=$2 at=$3 size=${4:-1280x720}; shift 3; [ $# -gt 0 ] && shift
rm -f "$out"/frame_*.png "$out"/signals.csv
LUNCOSIM_EPHEMERAL_SETTINGS=1 "${LUNCOSIM:-luncosim}" --scene "sim/scenes/$scene.usda" --offscreen --record-offline "$out" --record-fps 30 --record-size "$size" --record-at "$at" "$@"
