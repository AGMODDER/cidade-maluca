#!/bin/sh
# Gera saida/cidade-maluca.apk. Com "instala" no fim, também instala e abre no celular ligado por USB ou Wi-Fi.
set -e
cd "$(dirname "$0")/.."
# A chave de teste do Android basta: o jogo é só para uso em casa.
export GODOT_ANDROID_KEYSTORE_RELEASE_PATH="$HOME/.android/debug.keystore"
export GODOT_ANDROID_KEYSTORE_RELEASE_USER=androiddebugkey
export GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD=android
rm -f saida/cidade-maluca.apk
# refeito sempre, para o APK nunca levar desenho velho
rm -f objetos/malhas.res
timeout 60 ferramentas/godot/Godot_v4.8-stable_linux.x86_64 --path . --script ferramentas/guarda_malhas.gd
test -s objetos/malhas.res
ferramentas/godot/Godot_v4.8-stable_linux.x86_64 --headless --path . --export-release Android saida/cidade-maluca.apk
test -s saida/cidade-maluca.apk
if [ "$1" = instala ]; then
	adb="$HOME/Android/Sdk/platform-tools/adb"
	timeout 20 "$adb" wait-for-device
	"$adb" install --no-incremental -r saida/cidade-maluca.apk
	"$adb" shell monkey -p casa.cidademaluca -c android.intent.category.LAUNCHER 1
fi
