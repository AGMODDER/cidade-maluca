#!/bin/bash
# Mede cada brincadeira no aparelho, sozinho. Uma foto a cada 5 s em saida/fotos/p*.png.
#   passeia.sh instala [CorridaDrone Lua ...]   exporta e instala a versão de medir (~30 s), tudo ou só os nomes dados
#   passeia.sh           mede (~5 min). Depois, ferramentas/exporta.sh instala devolve a versão normal.
cd "$(dirname "$0")/.."
adb="$HOME/Android/Sdk/platform-tools/adb"
if [ "$1" = instala ]; then
  trap 'rm -f passeio.txt' EXIT
  echo "${@:2}" > passeio.txt
  ferramentas/exporta.sh > saida/exp.log 2>&1
  unzip -l saida/cidade-maluca.apk | grep -q passeio.txt || { echo "o sinal não entrou no APK"; exit 1; }
  $adb install --no-incremental -r saida/cidade-maluca.apk | tail -1; exit
fi
$adb shell am force-stop casa.cidademaluca; $adb logcat -c
$adb shell monkey -p casa.cidademaluca -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1
sleep 11
for i in $(seq 1 60); do
  $adb exec-out screencap -p > saida/fotos/p$(printf %02d $i).png; sleep 4.5
  $adb logcat -d | grep -q 'fim do passeio' && break
done
$adb logcat -d | grep -oE 'MEDIDA [A-Zf].*|SCRIPT ERROR.*|FATAL EXC.*'
$adb shell am force-stop casa.cidademaluca
