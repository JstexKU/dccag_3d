#!/usr/bin/env bash
# Run in the directory containing Atelier.blend.
set -eu
export DCCAG_POSES="$(mktemp)"
trap 'rm -f "$DCCAG_POSES"' EXIT
godot --headless --path game -s pose_contacts.gd
blender -b Atelier.blend --python-exit-code 1 -P anatomy.py -P verify_motion.py -P verify_forge.py --python-expr 'import os;os._exit(0)'
python3 bestiary_report.py
