#!/bin/sh
# Refaz cidade/ a partir do mapa do mod. Apaga só o que ele mesmo gera.
set -e
cd "$(dirname "$0")/.."
godot() { ferramentas/godot/Godot_v4.8-stable_linux.x86_64 --headless --path . "$@"; }
passo() { godot --script ferramentas/converte_mapa.gd -- "$@"; }
rm -rf cidade/tex cidade/mat cidade/blocos cidade/colisao cidade/cidade.scn
passo texturas
godot --import
passo materiais
N=6
pids=
for k in $(seq 0 $((N - 1))); do passo blocos "$k" $N & pids="$pids $!"; done
passo colisao & pids="$pids $!"
for p in $pids; do wait "$p"; done
passo cena
godot --script ferramentas/testa_mapa.gd
