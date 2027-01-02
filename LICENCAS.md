# Origem e licença do que entra no jogo

| O quê | Origem | Licença | Onde |
|---|---|---|---|
| Godot 4.8 (motor e modelos de exportação) | godotengine.org | MIT | dentro do APK |
| Cidade de São Francisco (malhas, texturas e colisão) | lgsvl/SanFrancisco, © 2020 LG Electronics, Inc. e © 2016 Jaguar Land Rover; convertida do mod por `ferramentas/converte_mapa.sh` | MPL 2.0 | `cidade/` |
| Fogo e fumaça (`efeitos/`) | kanaworksai-hue/effekseer-vfx-skill (github.com), © 2026 東京AI映像合同会社, recoloridas no mod | MIT | `efeitos/fogo.png`, `efeitos/fumaca.png` |
| Carros do trânsito (`objetos/carros/`) | próprios, feitos no Blender por `ferramentas/modela.py` (até 02/01/2027 eram os de Raphael Gonçalves, CC0) | próprio | `objetos/carros/` |
| Sons `boom1`, `foguete1` | próprio, feito por código em `feelfpv/fx/gera.py` | próprio | `sons/` |
| Sons `miau*`, `au1`, `muu1`, `quac1`, `sirene1`, `grito*` | próprio, feito por código (ondas somadas) | próprio | `sons/` |
| Sons `mola*`, `antena1`, `caixa*`, `lata*`, `plop2`, `botao1`, `carro1`, `nota1` | "100 CC0 SFX", de rubberduck, opengameart.org/content/100-cc0-sfx | CC0 | `sons/` |
| Sons `agua1`, `agua2` | "40 CC0 water / splash / slime SFX", de rubberduck, opengameart.org/content/40-cc0-water-splash-slime-sfx | CC0 | `sons/` |
| Som `agua3` | "6 short water splashes", de ezwa, opengameart.org/content/6-short-water-splashes | CC0 | `sons/` |
| Som `pop1` | "Balloon sounds", de AntumDeluge, opengameart.org/content/balloon-sounds | CC0 | `sons/` |
| Som `pop2` | "Pop sounds", de cogitollc, opengameart.org/content/pop-sounds | CC0 | `sons/` |
| Sons `graca*`, `plop1`, `oinc1` | próprio, feito por código (assobios, xilofone, bolha e porco) | próprio | `sons/` |
| Som `buzina1` | "Bicycle horn", de AntumDeluge, opengameart.org/content/bicycle-horn | CC0 | `sons/` |
| Som `risada1` | "Group giggling", de Nocturnal_Vanguard, opengameart.org/content/group-giggling | CC0 | `sons/` |
| Som `pum1` | "Gastric distress", de LFA, opengameart.org/content/gastric-distress | CC0 | `sons/` |
| Som `palmas1` | "Applause in a large hall or church", de eXpl0it3r, opengameart.org/content/applause-in-a-large-hall-or-church | CC0 | `sons/` |
| Motor do carro (`motor_carro`, refeito por `ferramentas/motores.py`) | "Racing car engine sound loops", de domasx2, opengameart.org/content/racing-car-engine-sound-loops | CC0 | `sons/` |
| Motor da moto (`motor_moto`) | "Motor sound effect", de EZduzziteh, opengameart.org/content/motor-sound-effect | CC0 | `sons/` |
| Hélices do drone (`motor_drone`, refeito por `ferramentas/motores.py`) | "Sound effect: large fan loop", de Kresiek The Furry, opengameart.org/content/sound-effect-large-fan-loop | CC0 | `sons/` |
| Grilos da noite (`grilos`) | "Crickets ambient noise (loopable)", de Wolfgang_, opengameart.org/content/crickets-ambient-noise-loopable | CC0 | `sons/` |
| Fonte do título da capa | Lilita One, de Juan Montoreano, github.com/google/fonts | OFL 1.1 (texto em `capa/LilitaOne-OFL.txt`) | só na imagem da capa |
| Desenhos dos heróis | `fx/out/loja.png` do mod, feitos por `fx/loja.py` | próprio, mas os personagens são da Marvel e da DC: **não publicar** | `herois/icones.png` |
| Modelos de carro, moto, drone, gato, cachorro, vaca, porco, pato, sapo, boneco, árvore e nuvem | próprios, feitos no Blender por `ferramentas/modela.py` | próprio | `objetos/modelos/` |
| Cores da rua, do tijolinho e da grama, árvores e nuvens (`visual/`, `cidade/mat/`, `cidade/enfeites.scn`) | próprias, sobre as texturas da cidade, por `ferramentas/pinta_cidade.gd` | próprio; as texturas seguem MPL 2.0 | `visual/`, `cidade/` |
| Rampas, torre do salto, gira-gira, túnel, objetos, balões, botões e brinquedos da chuva | próprios, desenhados por código | próprio | `veiculos/`, `objetos/`, `brincadeiras/`, `tela/` |

Licença MIT das imagens de fogo e fumaça: manter este crédito se o jogo for passado adiante.

Só ferramenta, não entra no jogo: JDK 17 Temurin (GPLv2 com exceção de classpath), em `ferramentas/jdk-17`; Blender 5.3.1, de blender.org (GPL), em `ferramentas/blender`.
