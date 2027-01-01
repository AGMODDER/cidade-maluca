#!/bin/sh
# Abre o jogo no aparelho já desbloqueado (com dois ligados, escolher por ANDROID_SERIAL), espera uma volta do passeio e mostra temperatura e linhas MEDIDA.
adb="$HOME/Android/Sdk/platform-tools/adb"
temp() { "$adb" shell dumpsys battery | grep -m1 ' temperature:'; "$adb" shell dumpsys thermalservice | grep -m1 'Thermal Status'; }
"$adb" shell am force-stop casa.cidademaluca
"$adb" logcat -c
temp
"$adb" shell monkey -p casa.cidademaluca -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1
sleep "${1:-62}"
"$adb" exec-out screencap -p > saida/tela.png
"$adb" logcat -d | grep -oE 'MEDIDA .*|SCRIPT ERROR.*'
"$adb" shell dumpsys meminfo casa.cidademaluca | grep -E 'TOTAL PSS|Graphics:'
temp
