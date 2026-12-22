#!/bin/bash
# Records the game playing itself and writes both store trailers to store/trailer.
# Usage: tool/make_trailer.sh <booted-simulator-udid>   (use a large iPhone)
set -euo pipefail
cd "$(dirname "$0")/.."
work=$(mktemp -d)
tool/record_trailer.sh "$1" "$work"
python3 tool/trailer_audio.py "$work/events.log" "$work/sound.wav"
swift tool/trailer_edit.swift "$work/raw.mov" "$work/sound.wav" store/trailer
rm -rf "$work"
