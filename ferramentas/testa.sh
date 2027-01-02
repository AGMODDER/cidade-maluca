#!/bin/bash
# Todos os testes do jogo, em sete levas, com janela (~8 min). Fotos em saida/fotos/, logs em saida/teste_*.log.
cd "$(dirname "$0")/.."
G=ferramentas/godot/Godot_v4.8-stable_linux.x86_64
mkdir -p saida/fotos; find saida/fotos -name "*.png" ! -name "p[0-9]*" -delete; rm -f saida/teste_*.log
roda() { TESTE=1 PARTE=$3 timeout 170 $G --path . --disable-vsync --fixed-fps 60 --resolution 1600x900 --script ferramentas/testa_$1.gd -- "$PWD/saida/fotos" > saida/teste_$2.log 2>&1; }
leva1() { for c in Drone Carro Moto Maluca; do SO=Corrida$c roda lugares corrida$c corridas & done; wait; }
leva6() { roda carro lado_carro lado_carro & roda carro lado_moto lado_moto & roda carro lado_drone lado_drone & roda lugares lua lua & roda heroi tiro tiro & roda drone drone & wait; }
leva2() { roda noite noite & roda carro brinca brinca & roda lugares viva viva & roda heroi lugar lugar & wait; }
leva3() { roda moto moto & roda bum bum & roda carro dirige dirige & roda guia transito transito & wait; }
leva4() { SO=1 roda guia seta1 seta & SO=2 roda guia seta2 seta & SO=3 roda guia seta3 seta & roda guia placas placas & wait; }
leva7() { roda guia toque toque & for v in carro moto drone; do SO=$v roda lugares fujao_$v fujao & done; wait; }
leva5() { roda lugares leva leva & SO=pares roda carro preso1 preso & SO=impares roda carro preso2 preso & wait; }
# todas as janelas juntas não cabem na placa de vídeo
leva1; leva2; leva3; leva4; leva5; leva6; leva7
ruim=0
for l in saida/teste_*.log; do
  if grep -q 'DRONE OK' $l && ! grep -qE 'ERROR|ERRO ' $l; then echo "passou $l"; else ruim=1; echo "FALHOU $l"; grep -E 'ERRO|res://.*:[0-9]+' $l | sort | uniq -c | sort -rn | head -12; fi
done
exit $ruim
