#!/bin/sh
# Builds her textures and model from nothing. Needs bpy, numpy, scipy and Pillow.
set -e
cd "$(dirname "$0")"
mkdir -p renders out
python3 src/textures.py
python3 src/export.py
cp out/joan.glb ../../../godot/models/
