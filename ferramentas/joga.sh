#!/bin/bash
# Joga sozinho no aparelho, com toques de verdade, por uns 50 s, e mostra as linhas MEDIDA. Fotos em saida/fotos/t*.png.
# As posições seguem tela/controles.gd. Aparelho em ANDROID_SERIAL se houver mais de um.
cd "$(dirname "$0")/.."
adb="$HOME/Android/Sdk/platform-tools/adb"
sh_() { timeout 40 "$adb" shell "$@"; }
ligado() { [ "$(timeout 5 "$adb" get-state 2>/dev/null)" = device ] || { echo "SEM CONEXÃO com o aparelho: teste incompleto"; exit 2; }; }
ligado
estado() { sh_ 'dumpsys battery | grep -m1 "^  temperature"; dumpsys thermalservice | grep -m1 "Thermal Status"'; }
read -r H W < <(sh_ wm size | grep -oE '[0-9]+x[0-9]+' | tail -1 | tr x ' ')
DPI=$(sh_ wm density | grep -oE '[0-9]+' | tail -1)
eval "$(python3 -c "
h,w,cm=$H,$W,$DPI/2.54
lim=lambda v,a,b:min(max(v,a),b)
r=lim(1.5*cm,h*.13,h*.17); l=lim(2.1*cm,h*.17,h*.19); b=l*.3; g=l*1.2
cx=w-b-g-b-l/2
print(f'B={b:.0f} L={l:.0f} X={b*2+r:.0f} Y={h-b*2.8-r:.0f} R={r:.0f} SX={cx:.0f} SY={h-b-l*1.5-b*.7:.0f} DY={h-b-l/2:.0f} TX={w-b-g/2:.0f} TY={h-b-g/2:.0f}')")"
foto() { timeout 20 "$adb" exec-out screencap -p > "saida/fotos/$1.png"; }
segura() { sh_ "input motionevent DOWN $1 $2; sleep $3; input motionevent UP $1 $2"; }
estado
sh_ am force-stop casa.cidademaluca
"$adb" logcat -c
sh_ monkey -p casa.cidademaluca -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1
sleep 8; foto t1_inicio
# carro derrubando tudo, drone até o alto com foguete, e mergulho de carro
# em cima ficam os dois veículos que não estão em uso, na ordem drone, carro, moto: V1 e V2
read -r V1 V2 VY < <(python3 -c "b=$B;l=$L;print(round(b*1.3+l*.4),round(b*1.9+l*1.2),round(b*.8+l*.4))")
sh_ input tap $V1 $VY; sleep 0.5
segura $X $((Y - R * 6 / 10)) 4; foto t2_carro
segura $((X + R / 3)) $((Y - R * 6 / 10)) 6
sh_ input tap $V1 $VY; sleep 0.3
segura $SX $SY 13
sh_ input tap $TX $TY; sleep 1.2; sh_ input tap $V1 $VY; sleep 1; foto t3_mergulho; sleep 5; foto t4_pousou
sh_ input tap $V2 $VY; sleep 0.5
segura $((X - R / 3)) $((Y - R * 6 / 10)) 8 & sleep 4; sh_ input tap $SX $DY; foto t5_moto; wait
ligado
sh_ pidof casa.cidademaluca >/dev/null && echo "aberto até o fim" || echo "CAIU"
timeout 20 "$adb" logcat -d | grep -oE 'MEDIDA .*|SCRIPT ERROR.*|FATAL EXC.*'
sh_ am force-stop casa.cidademaluca
estado
