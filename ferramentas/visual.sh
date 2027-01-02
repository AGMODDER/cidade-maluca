#!/bin/sh
# Refaz modelos e desenhos dos botões depois de mexer em ferramentas/modela.py (~20 s).
set -e
cd "$(dirname "$0")/.."
G=ferramentas/godot/Godot_v4.8-stable_linux.x86_64
ferramentas/blender/blender -b --factory-startup --python-exit-code 1 -P ferramentas/modela.py -- "$PWD/ferramentas/modelos" | grep FEITO
$G --headless --path . --script ferramentas/converte_modelos.gd | grep MODELO
$G --path . --resolution 640x360 --script ferramentas/icones_lugares.gd
$G --headless --path . --import > /dev/null
