#!/bin/bash
# Todos os testes do jogo, em três levas, com janela (~5 min). Fotos em saida/fotos/, logs em saida/teste_*.log.
cd "$(dirname "$0")/.."
G=ferramentas/godot/Godot_v4.8-stable_linux.x86_64
mkdir -p saida/fotos; find saida/fotos -name "*.png" ! -name "p[0-9]*" -delete; rm -f saida/teste_*.log
roda() { TESTE=1 PARTE=$3 timeout 112 $G --path . --disable-vsync --fixed-fps 60 --resolution 1600x900 --script ferramentas/testa_$1.gd -- "$PWD/saida/fotos" > saida/teste_$2.log 2>&1; }
leva1() { roda noite noite & roda lugares corridas corridas & roda heroi tiro tiro & roda drone drone & roda carro brinca brinca & wait; }
leva2() { roda lugares viva viva & roda heroi lugar lugar & roda moto moto & roda bum bum & wait; }
# 10 janelas juntas não cabem na placa de vídeo
leva1; leva2; roda carro dirige dirige
ruim=0
for l in saida/teste_*.log; do
  if grep -q 'DRONE OK' $l && ! grep -qE 'ERROR|ERRO ' $l; then echo "passou $l"; else ruim=1; echo "FALHOU $l"; grep -E 'ERRO|res://.*:[0-9]+' $l | sort | uniq -c | sort -rn | head -12; fi
done
exit $ruim
