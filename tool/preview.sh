#!/bin/sh
# Turns the frames from tool/preview_test.dart into doc/*.webp. Needs img2webp (part of libwebp).
set -e
cd "$(dirname "$0")/.."
for folder in build/preview/*; do
  img2webp -loop 0 -d 40 -lossy -q 70 -m 4 "$folder"/*.png -o "doc/$(basename "$folder").webp" >/dev/null 2>&1
done
