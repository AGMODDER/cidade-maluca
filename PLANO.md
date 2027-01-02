# Cidade Maluca: drone, carro e moto num jogo só

Plano completo para construir o jogo num chat novo. Escrito em 01/01/2027.
**Estado: ver a seção 15.** O nome **Cidade Maluca** foi escolhido pelo usuário. A pasta continua `cidade-brinquedo`.

## 1. O que é
Jogo 3D para Android, no Galaxy S23, para um menino de 3 anos que ainda não lê. Uso só em casa, sem publicar.
Ele escolhe drone, carro ou moto e troca quando quiser, sempre na mesma cidade.
A graça é fazer algo e ver o que acontece: voar alto, bater, explodir, derrubar e testar de novo.

**Deu certo se:** ele começa a jogar sem explicação, repete coisas de propósito, mostra para alguém e pede para jogar de novo.

## 2. O que foi observado nele
- Gosta de voar alto, ver as coisas de cima, bater e explodir.
- Acha chato pegar moedas e comprar personagem.
- Acha parado quando o foguete acaba e o drone fica lento.
- Empurra o analógico para a frente e quase não usa o lado direito da tela para virar a câmera.
- Jogou por horas um jogo da Toca Boca de preparar comida e ver a reação do personagem. A "meta" era testar outra combinação.

## 3. Decisões do usuário
1. Um jogo só, com os três veículos. Ele troca o modo sem sair do jogo.
2. O mesmo mapa do mod: a cidade de São Francisco.
3. Sem moedas, estrelas para juntar, preços ou loja. Todos os heróis liberados.
4. O drone voa. Carro e moto têm controle de veículo de chão: aceleram, freiam, dão ré e fazem curva. Não andam de lado.
5. O analógico não segue o dedo.
6. Ele não pode precisar virar a câmera.
7. Bateu forte com o foguete ligado, explodiu e voltou logo, sem perder nada. Sem o foguete só quica, e o veículo desvia sozinho da parede: explodir toda hora atrapalhava (01/01/2027).
8. Corrida e tiro entram no jogo. O tiro sai só quando ele aperta o botão, e a mira é sozinha (mudado em 01/01/2027; antes saía sozinho o tempo todo).
9. O tiro muda com o herói: Homem-Aranha joga teia, Thor joga o martelo e o raio.
10. Adversários nem burros demais nem muito difíceis.
11. Botões sempre com ícone, nunca com texto. Nada com cara de Google (Material Design).
12. Nada de círculo ou bolha em volta do drone.
13. O jogo se chama **Cidade Maluca**.
14. 20 brincadeiras dentro da cidade, para descobrir de quais ele gosta.
15. Trocar de veículo é na hora, com um toque, até no ar, e o novo segue na mesma velocidade (01/01/2027).
16. Dentro de uma brincadeira de um veículo só não dá para trocar, porque seria injusto. Nas que usam vários veículos, pode (01/01/2027).
17. Sensação de velocidade no foguete e na queda: a lente abre, passam riscos de vento e há som. Sem tremor nem borrão (01/01/2027).

18. Cidade viva: carros, motos e drones andando sozinhos pela cidade (01/01/2027).
19. Quatro corridas: de drone, de carro, de moto e a híbrida, em que o jogo troca de veículo sozinho antes de cada obstáculo (01/01/2027).
21. Corrida só começa se ele aceitar: botão perto do arco ou escolha na lista. Passar pelo arco não começa (02/01/2027).
22. As brincadeiras ficam espalhadas pelo mapa: 5 perto do início, 5 no meio e 5 nas pontas (02/01/2027).
23. Quando ele ganha, aparece um troféu com o desenho da brincadeira (02/01/2027).
25. Piano, tinta e solta lá de cima saíram; entraram obra, caixas-surpresa e cama elástica. A moto continua com rivais (02/01/2027).
27. O gira-gira saiu e entrou o caminhão de lixo; novos: sorvete, bichinhos e guincho (02/01/2027).
26. Na corrida do drone, a altura é com o jogo; ele só vira (02/01/2027).
24. Sem fantasma de veículo mostrando o que fazer: confundia (02/01/2027).
20. Terminar até a última etapa e depois arrumar pelo que o menino mais gostar (01/01/2027).

### A confirmar com ele (não trava o começo)
| Decisão | Padrão sugerido |
|---|---|
| Qual capa (seção 9) | Opção 1, a explosão de confete |
| Cores | Alegres. A pesquisa diz que ele não quer cores fortes, mas isso não foi confirmado |
| Cidade vai dormir após 15 min | Ligado, com tempo ajustável. Só entra na etapa 8 |

## 4. Por que um jogo novo, e não o mod
O mod altera o FeelFPV, um jogo fechado e sem código-fonte. Carro e moto precisariam de física própria dentro dele.
O jogo novo será em **Godot 4** com GDScript, porque cenas e scripts são arquivos de texto.
O mod fica guardado em `/home/amintas/Projetos/Jogos/feelfpv`. **Não alterar nada lá; só copiar.**

## 5. O que levar do mod
Caminhos a partir de `/home/amintas/Projetos/Jogos/feelfpv/`.

| O quê | Arquivo | Observação |
|---|---|---|
| Cidade | `sf/out/sf.bin` (161 MB) e `sf/out/sf.json` | 409 blocos: chão, prédios, objetos e colisão |
| Como o mapa foi gerado | `sf/exporta.mjs` | Explica o formato |
| Como o mapa é lido | `mod/city.ts` | Funções `meshOf`, `buildMaterial` e `place` |
| Trânsito | `mod/trafego.ts` e `mod/trafego.test.ts` | Matemática pura; reescrever em GDScript |
| Ruas e modelos prontos | `extra` dentro do `sf.json` | 18 carros na lista da frota, avião e 123 argolas |
| Carros originais | `sf/cc0/veiculos/` | Licença CC0. Tem esportivo, Monster Truck e outros |
| Ícones dos heróis | `fx/out/loja.png` e `fx/loja.py` | Grade 8x5, 192 px cada |
| Fogo, fumaça e faísca | `fx/out/fx.png` e `fx/gera.py` | 2048 px |
| Sons de explosão, batida e foguete | `fx/out/snd.bin` e `snd.json` | float32, mono, 32 kHz; converter para WAV |
| Cores e poderes dos heróis | `mod/loja_regras.ts` e `GOLPES` em `mod/easyfly_math.ts` | Usar só as ideias e as cores |
| Vídeos dos poderes | `backup-2026-12-27-poderes/videos/` | Referência visual |
| Pesquisa | `pesquisa/` | Ver a seção 13 |

**Não levar:** modelo do drone, menus, música, sons de motor ou qualquer arquivo de `original/` e `work/`. São do FeelFPV. Fazer drone e sons novos, parecidos.
**Falta conseguir:** uma moto. O pacote de carros não tem. Procurar modelo CC0 ou fazer com formas simples, e anotar a licença.

### Formato do mapa
- `blocos[]`: `g` é o grupo (`base` chão, `perto` prédios, `props` objetos, `col` colisão); `x` e `z` são o centro; `nv` é o número de vértices.
- `p`: posição em bytes dos vértices (float32 x, y, z). `t`: UV (float32 u, v), ausente em `col`. `i`: índices (uint32); `ni`: quantidade.
- `sub[]`: `[material, primeiro índice, quantidade]`.
- `mats[]`: `px` é `[0 PNG ou 1 JPG, posição, tamanho]` dentro do `sf.bin`; `cor` multiplica a textura; `alfa` é recorte.
- `alt`: altura do que existe em cada célula de 8 m, com chave `"x,z"`.
- Medidas em metros. Início em x -472,7 e z 180,9. Rua em y 10,21. Prédio mais alto em y 249,9. Bordas: -1119, -787 até 1163, 1066.
- **Conversão de Unity para Godot:** inverter o z e usar `v = 1 - v`. A ordem dos vértices fica igual (conferido na etapa 1). Conferir olhando: placas de rua legíveis, nada do avesso.

### Peso do mapa
São cerca de 2,4 milhões de triângulos visíveis no total. No mod, a neblina escondia o que estava longe. Aqui ele quer ver do alto, então:
- converter uma vez só no computador, gerando arquivos do Godot com versões simplificadas para longe (LOD);
- mostrar objetos pequenos só por perto (o mod usa 230 m);
- carregar colisão só por perto (o mod usa 260 m);
- usar neblina leve só no horizonte.

**Como ficou (etapa 1):** a simplificação automática do Godot quase não ajudou, porque as paredes são recortadas em volta de cada janela.
Por isso `ferramentas/predio_longe.gd` cria uma versão dos prédios com parede lisa e vidro por cima, usada a mais de 200 m (`DETALHE` em `cidade/cidade.gd`).
Os prédios caem de 1,52 para 0,62 milhão de triângulos. O desenho 3D tem no máximo 1080 linhas. A colisão é dividida em quadrados de 40 m.
Névoa perto na rua, como no mod, foi testada e não aliviou. O ritmo do Android fica fixo (`swappy_mode=0`), senão um tropeço trava o jogo em 30 fps.

## 6. Veículos e controles
Um polegar dirige. Nada exige dois dedos ao mesmo tempo. Nada exige gesto na câmera.

### Igual nos três
- **Analógico fixo** embaixo à esquerda, com uns 3 cm. A área de toque é maior que o desenho. A base nunca anda.
- **Metade do arrasto já dá velocidade máxima.** Zona morta de 15%. Se o dedo sair do círculo, continua valendo.
- **Botões de trocar veículo** em cima à esquerda: os dois que ele não está usando. Um toque troca na hora.
- **Botão de trocar herói** ao lado dele. Abre os desenhos dos heróis.
- **Turbo** embaixo à direita: dura 3 s e recarrega em 1 s. Segurando o botão, ele não acaba. Só puxar para trás para o foguete; tocar de novo não faz nada (usuário, 02/01/2027).
- **Botão de tiro** (mira vermelha) acima do turbo: segurar atira e mira sozinho; soltou, parou. Sem alvo, o tiro vai reto.
- Botões medidos pela densidade da tela, entre 17% e 19% da altura: uns 2 cm no tablet e 1,2 cm no S23. Com 2 cm no S23 ficavam grandes demais (usuário, 01/01/2027).
- Câmera atrás e acima, suave, sem atravessar parede, sem tremor e sem borrão.

### Cada um (valores iniciais, ajustar jogando)
| | Drone | Carro | Moto |
|---|---|---|---|
| Velocidade | 110 km/h | 80 km/h | 95 km/h |
| Turbo | 160 km/h | 120 km/h | 140 km/h |
| Analógico para a frente | Anda | Acelera | Acelera |
| Para os lados | Vai para aquele lado da tela e segue reto | Igual | Igual, inclinando |
| Para trás | Ré a 60 km/h | Freia, depois ré | Freia, depois ré |
| Soltou | Para no ar | Para devagar | Para de pé |
| Botões próprios | Subir e descer | Buzina | Empinar |
| O jogo faz sozinho | Altura mínima | Desvira, nivela no salto, sai da parede | Equilíbrio, pouso sobre as rodas, sai da parede |

- Dedo para o lado: o veículo vira até aquele lado da tela, devagar, e segue reto. Antes girava enquanto o dedo ficasse ali e ele rodava 360 sem pegar o que estava ao lado (visto pelo usuário com ele jogando, 02/01/2027).
- Até 20 graus do topo vai reto; entre 20 e 55 faz curva contínua. A frente estava sensível demais e ele ia de um lado para o outro.
- Sem ímã e sem piloto automático: quem escolhe a hora da curva é ele (usuário, 02/01/2027).
- Altura máxima do drone: uns 300 m, acima do prédio mais alto. A câmera se afasta conforme ele sobe.
- Carro e moto com física de brinquedo feita por nós, não realista. Alta aderência, leve inclinação e quique.
- Nas bordas do mapa, o veículo freia e volta suave, sem parede.

### Trocar de veículo
Mudado em 01/01/2027 pelas decisões 15 e 16:
1. Dois botões, em cima à esquerda, com os outros dois veículos: no carro, aparecem drone e moto. Cada toque troca na hora, sem menu. Com um botão só, que mostrava o próximo, não dava para entender (usuário, 02/01/2027).
2. O novo fica no mesmo lugar, com a mesma direção, velocidade e foguete.
3. Trocou no alto: o carro mergulha até 220 km/h e pousa quicando, sem explodir. Trocou na rua: o drone sobe um pouco.
4. Numa disputa de um veículo só, os desenhos somem (`prende_troca` em `brincadeiras/brincadeira.gd`). As de hoje aceitam todos; a corrida vai usar.

## 7. Bater e explodir
- **Batida fraca:** quica e faz um som engraçado.
- **Batida forte com o foguete ligado (12 m/s ou mais):** explode na hora. Sem foguete, só quica. Peças voam e o que está perto reage: caixas caem, balões estouram, carros pulam.
- **Volta em 1 segundo**, perto de onde bateu, num lugar livre e virado para um caminho aberto. Protegido por 1 segundo, para não explodir de novo.
- **Explosões variadas:** fogo de brinquedo, confete, estrelas e peças coloridas. Não repetir a mesma duas vezes seguidas.
- Sem barra de vida, contador ou tela de fim. Sem pessoas nem bichos atingidos.

## 8. Brincadeiras
São 23 lugares da mesma cidade. Ele chega perto e começa a brincar, sem menu. Nenhuma tem derrota, pontos ou coisas para juntar.
Saiu do lugar, volta ao modo livre. Todas funcionam com mais de um veículo, e testar outro veículo ou herói muda a reação.

| # | Brincadeira | O que ele faz | O que acontece | Etapa |
|---|---|---|---|---|
| 1 | **Cidade do Bum** (base do jogo) | Bate em qualquer coisa | Cada objeto reage de um jeito | 3 |
| 2 | **Balões do céu** | Voa alto e estoura balões gigantes | Sai confete, água, fumaça colorida ou um som engraçado, sem ele saber qual | 3 |
| 3 | **Lava-rápido maluco** | Suja na lama, passa nas escovas e nas poças de tinta | Sai com espuma, gigante ou pequenininho; a tinta pinta o veículo inteiro e as rodas riscam a rua | 4 |
| 4 | **Futebol gigante** | Empurra uma bola enorme até o gol | O goleiro robô defende o chute em cima dele e depois fica tonto; no outro canto é gol. A rede balança e a bola volta diferente | 4 |
| 5 | **Boliche da cidade** | Derruba pinos gigantes na avenida | Os pinos voam e se montam de novo sozinhos | 4 |
| 6 | **Salto gigante** | Desce a rampa do alto de um prédio | Cai na piscina, nos balões ou nas caixas, cada um com sua reação | 5 |
| 7 | **Robô comilão** | Empurra ou joga coisas na boca de um robô gigante | Ele pede uma comida num balãozinho e faz festa se ganhar; as outras também valem, cada uma com sua careta | 6 |
| 8 | **Pega-robô** (tiro) | Aponta para robôs de brinquedo; o tiro sai sozinho | Explodem em confete; o robozão solta um robozinho a cada acerto | 6 |
| 9 | **Bombeiro maluco** | Aponta para fogueiras de brinquedo; a água sai sozinha | Sirene no veículo; o fogo vira vapor, flor ou espuma, e a cada 3 o gatinho pula do telhado e pega carona | 6 |
| 10 | **Cama elástica** | Entra na cama gigante no meio da rua | Pula cada vez mais alto, até 28 m, e sai voando | 7 |
| 11 | **Corrida** | Passa pelo arco de largada | 2 ou 3 rivais correm junto por uns 60 segundos e todos comemoram | 7 |
| 12 | **Chuva maluca** | Bate num botão gigante no telhado | Chove patinho, bola, pipoca ou gelatina, cada vez uma coisa | 3 |
| 13 | **Caixas-surpresa** | Encosta nos presentes | A tampa voa e sai um bicho que canta e dança; cada vez mora outro | 4 |
| 14 | **Obra** | Encosta nas cargas e leva até o guindaste | Sobe uma casa, um castelo ou um foguete, andar por andar | 4 |
| 15 | **Caminhão de lixo** | Encosta nos sacos e leva até o caminhão | Ele engole tudo, arrota e dança; a rua fica com flores | depois |
| 16 | **Túnel surpresa** | Entra num tubo | Sai em outro lugar: telhado, piscina, caixa de presente, no meio dos bichos ou na boca do comilão | 5 |
| 17 | **Bola de demolição** | Empurra uma bola pendurada | Um prédio de blocos desaba e se monta de novo, em 5 formatos | 6 |
| 18 | **Passageiro engraçado** | Passa perto de um boneco e ele sobe | Ri na velocidade, grita de alegria no salto e fica tonto na curva | 7 |
| 19 | **Trem de coisas** | Encosta em objetos e eles engatam atrás | Fila comprida que balança; na estação eles descem e dançam | 7 |
| 20 | **Foguete da Lua** | Entra numa plataforma de lançamento | Pousa na Lua e dirige lá: pulos altos e lentos, estrelas e ETs. Juntou as 8 estrelas, tem festa. Desce pela placa do paraquedas | 7 |
| 21 | **Sorvete** | Passa na barraca e perto das crianças | Ganha uma pilha de sorvetes, e cada um voa para quem espera | depois |
| 22 | **Bichinhos** | Encosta nos bichos perdidos e passa na casa de cada um | Sobem no veículo, a seta mostra a casa e eles pulam para dentro | depois |
| 23 | **Guincho** | Encosta no carro quebrado e leva à oficina | Vem preso no cabo, é consertado, buzina e vai embora | depois |

**Como descobrir do que ele gosta:** fazer cada uma primeiro em versão simples. Deixar ele brincar e anotar quais ele repete sozinho.
Caprichar nessas e tirar as que ele ignorar em dois ou três dias diferentes. Não mostrar todas de uma vez: no máximo 3 novas por vez.

**De onde vieram as ideias:** derrubar tudo e arrumar de novo é a base do Toca Cars. Guias de educação infantil descrevem que crianças pequenas
repetem muito jogar coisas do alto, girar, carregar de um lado para outro e entrar em esconderijos. Apps de veículos para essa idade usam lavar, apagar fogo,
obra e levar passageiros. As ligações com este jogo são ideias nossas; só o teste com ele diz se funcionam.

Detalhes:
- **Cidade do Bum**, primeiros 10 objetos: cone que gira, pilha de caixas, balão que estoura, latas que rolam, hidrante que esguicha,
  piscina com "tchibum", antena que balança, rampa de vento que joga para cima, fonte que molha e carros que pulam.
  Um grupo deles fica logo na frente do início. Voltam ao lugar quando ninguém está olhando.
- **Robô comilão** é a mais parecida com o jogo da Toca Boca que o prendeu por horas. Começar com umas 8 comidas: pizza, pimenta, bolo, pneu, melancia, peixe de brinquedo, bola e meia fedida. Assada ou molhada, a reação muda.
- **Foguete da Lua:** a câmera sobe suave, para não dar enjoo.
- **Chuva maluca e Trem de coisas:** limitar quantos objetos aparecem, para não travar.
- **Passageiro engraçado:** bonecos de brinquedo. Nunca são atropelados nem se machucam.
- **Pega-robô:** os alvos não derrubam o jogador.
- **Corrida:** drone passa por argolas, carro usa a avenida e moto tem mais rampas. Os rivais ficam perto, sem teletransporte.

### Heróis
Começar com **Homem-Aranha** (teia que gruda e puxa) e **Thor** (martelo que vai e volta, com raio desenhado).
Depois: Hulk (pancada que faz tudo pular), Capitão América (escudo que quica e volta), Homem de Ferro (disparos),
Batman (gancho), Flash (vento), Pantera Negra (onda) e ET (faz flutuar).
Cada herói pinta o veículo e muda a reação dos objetos. Como usam personagens protegidos, o jogo não pode ser publicado assim.

## 9. Capa
Título: **CIDADE MALUCA**. Mostrar as opções e fazer só depois que ele escolher:
1. **Explosão:** os três veículos saindo de uma explosão de confete.
2. **Três faixas:** três faixas, uma para cada veículo.
3. **Heróis:** drone do Homem-Aranha, carro do Hulk e moto do Batman.
4. **Lá do alto:** a cidade vista de cima, drone grande e os outros pequenos na rua.

Usar também como ícone do aplicativo e tela de abertura.

## 10. Não fazer mal
- No máximo 3 clarões por segundo, somando tudo. Nunca piscar a tela inteira. O raio do Thor é um traço, não um clarão.
- Câmera sem tremor. Sem borrão e sem zoom brusco.
- Sons com limite, sem susto. Explosão divertida, não assustadora.
- Sem internet, anúncios, compras, links, contas ou coleta de dados. O APK não deve pedir permissão de internet.
- Sem prêmio diário, contagem regressiva ou personagem triste para ele não sair.
- Fim suave: o céu escurece em 1 minuto, os veículos descansam e o jogo fecha com "boa noite".
- Menu de adulto: segurar 3 segundos em cima à direita. Tem volume, tempo e reiniciar a cidade. Pode ter texto.
- A OMS e a SBP falam em até 1 hora de tela por dia nessa idade, com adulto junto.

## 11. Etapas
Não passar para a próxima sem testar a atual. Até a etapa 2 dá para testar no computador; a partir dela, também no S23.

| Etapa | O que fazer | Pronta quando |
|---|---|---|
| 0. Preparar | Instalar Godot 4, modelos de exportação e JDK 17 | Um APK vazio abre no S23 |
| 1. Mapa | Converter a cidade para o Godot | A cidade aparece certa e roda no S23 com fps medido, na rua e a 300 m |
| 2. Drone | Analógico, câmera, subir, descer, turbo e colisão | Ele sai do chão, sobe e para só com botões e um polegar |
| 3. Bum | Explosão, volta rápida, os 10 objetos, balões do céu e chuva maluca | Bater é divertido e nada trava. **Mostrar ao menino** |
| 4. Carro | Física de chão, buzina, troca de veículo, lava-rápido, futebol, boliche, pista de tinta e piano | Dirige, desvira e nunca fica preso |
| 5. Moto | Equilíbrio, rampas, empinar, salto gigante, gira-gira e túnel surpresa | Não cai sozinha e pousa bem. **Mostrar ao menino** |
| 6. Heróis e tiro | Aranha e Thor, tiro automático, Pega-robô, robô comilão, bombeiro e bola de demolição | Cada herói atira diferente nos três veículos |
| 7. Corrida e lugares | Corrida, solta lá de cima, passageiro, trem de coisas e foguete da Lua; trânsito e avião | Dá para entrar e sair sem menu |
| 8. Acabamento | Outros heróis, capa, sons, menu de adulto e cidade dormindo | APK final no S23 |

**Meta: 60 fps no tablet dele, um Galaxy Tab S10 FE+ (SM-X620)**, decisão do usuário em 01/01/2027. É mais fraco que o S23, que continua como segundo aparelho. Medir com o aparelho frio e fora do carregador, porque quente ele baixa o desempenho sozinho.

### O que já existe no computador (conferido em 01/01/2027)
- Godot 4.8 em `ferramentas/godot/` (configuração e modelos de exportação ficam dentro dessa pasta) e JDK 17 em `ferramentas/jdk-17/`. Blender não encontrado.
- Android SDK em `~/Android/Sdk`, com platform-tools e build-tools 36.1.0 (o Godot 4.8 exige essa versão).
- Gerar o APK: `ferramentas/exporta.sh`. Gerar, instalar e abrir no celular: `ferramentas/exporta.sh instala`.
- Node 22 e 24 em `~/.local/lib/nodejs`.
- Sistema CachyOS. Instalação com senha é o usuário quem roda.

### Estrutura sugerida
```
cidade-brinquedo/
  PLANO.md  LICENCAS.md  project.godot
  ferramentas/   conversor do mapa e dos sons
  cidade/        mapa convertido, ruas e trânsito
  veiculos/      base comum, drone, carro e moto
  objetos/       base comum e um script por reação
  herois/        cores, ícones e tiros
  brincadeiras/  uma pasta por brincadeira da seção 8
  tela/          analógico, botões e menus
  sons/
```

### Testes automáticos
Só onde erro passa despercebido: conversão do mapa (número de triângulos e limites iguais aos do `sf.json`), analógico, lugar livre para voltar, limite de clarões e trânsito.

## 12. Riscos
1. **Ver a cidade inteira do alto pode pesar.** É o maior risco, por isso o mapa é a etapa 1. Se não der 60 fps: simplificar o que está longe, depois reduzir sombras, depois aumentar a neblina.
2. **Colisão detalhada pode prender carro e moto** em meio-fio e objetos. Se acontecer, criar colisão mais simples para o chão.
3. **A moto ainda não tem modelo.**
4. **Muita coisa de uma vez confunde.** Mostrar aos poucos e observar.

## 13. Sobre a pesquisa
Está em `/home/amintas/Projetos/Jogos/feelfpv/pesquisa/`. Ela traz um prompt final, mas **este plano vale mais que ele**. Diferenças:

| A pesquisa diz | Aqui fica |
|---|---|
| Bairro pequeno novo | Mesmo mapa do mod |
| Drone a 70 km/h | 110 km/h e turbo, porque ele já acha 72 lento |
| Altura de 80 m | Uns 300 m |
| "Pof" com fumaça cinza | Explosões maiores e variadas |
| Botão de poder; segurar troca | Tiro automático e botão separado para trocar |
| Só o drone na primeira versão | Um jogo só; os veículos entram por etapa |

## 14. Regras para o chat novo
1. Ler este arquivo inteiro antes de começar.
2. Responder em português, curto e direto, começando pelo que ele precisa fazer.
3. Trabalhar só em `/home/amintas/Projetos/Jogos/cidade-brinquedo`. No `feelfpv`, só ler e copiar.
4. Fazer uma etapa por vez. No fim, dizer o que funciona, como testar e o que ainda não foi testado.
5. Anotar a origem e a licença de tudo que entrar em `LICENCAS.md`. A cidade é da LG (MPL 2.0, com crédito também à Jaguar Land Rover).
6. Atualizar a seção 15 no fim de cada etapa.

## 14b. Ideias para depois
- **Coisas educativas no jogo** (pedido do usuário, 02/01/2027): só para depois, ainda sem decisão do que fazer. Conversar com ele antes de começar.
- **Gráficos melhores** (pedido do usuário, 02/01/2027): hoje parecem só figuras geométricas. Fazer depois de terminar os ajustes atuais, sem perder os 60 fps.

## 15. Andamento
- [x] 0. Preparar (01/01/2027): o cubo de teste abre e gira no S23, por Vulkan. Instalação por Wi-Fi funciona com `ferramentas/exporta.sh instala`. No emulador a tela fica preta; testar no S23.
- [x] 1. Mapa (01/01/2027): a cidade roda a 60 fps no tablet, pior quadro de 16,8 ms, na rua, a 300 m e voando a 160 km/h (placa de vídeo de 9 a 12 ms por quadro, aparelho morno). Refazer: `ferramentas/converte_mapa.sh`. Medir: `ferramentas/mede.sh`. Não medido: S23, jogo longo, batida de verdade na colisão. `principal.tscn` e `principal.gd` são um passeio provisório, a trocar na etapa 2.
- [x] 2. Drone (01/01/2027): `veiculos/` e `tela/controles.gd`. No tablet, com toques de verdade, sobe, anda, vira, usa o turbo e para, a 60 fps (pior quadro de 16,7 ms depois de abrir) da rua aos 309 m, com o aparelho quente. Testes: `ferramentas/testa_drone.gd` (computador, com janela) e `ferramentas/joga.sh` (aparelho). Não testado: com a criança.
- [x] 3. Bum (01/01/2027): `veiculos/veiculo.gd` (bater, explodir e voltar; carro e moto herdam dele), `efeitos/`, `objetos/`, `brincadeiras/` e `sons/`. O início agora olha para a avenida livre, com um objeto de cada na frente e o botão da chuva num telhado ao fundo. No tablet, batendo de propósito, 60 fps; quase sempre 16,7 ms, com alguns quadros de 18 a 32 ms. `principal.gd` mostra tudo escondido na abertura: sem isso a primeira explosão travava 130 ms. Testes: `ferramentas/testa_bum.gd` (computador, com janela) e `ferramentas/joga.sh` (aparelho). Não testado: volume e graça dos sons no ouvido, chuva maluca no tablet, S23, jogo longo e com a criança.
- [x] 4. Carro (01/01/2027): `veiculos/carro.gd`, troca na hora em `principal.gd`, velocidade em `veiculos/camera.gd`, e piano, lava-rápido, tinta, futebol e boliche em `brincadeiras/`, um em cada rua que sai do cruzamento do início. Analógico mais longe da borda de baixo e ré do drone de 30 para 60 km/h, a pedido. No tablet, dirigindo, trocando no ar e mergulhando de 230 m, 60 fps (pior quadro de 18 ms depois de abrir). Testes: `ferramentas/testa.sh` roda todos no computador; `ferramentas/joga.sh` no aparelho. Não testado: sons no ouvido, as 5 brincadeiras no tablet, S23, jogo longo e com a criança. Ainda sem som de motor.
- [x] 5. Moto (01/01/2027): `veiculos/moto.gd` (herda do carro; fica de pé sozinha, deita na curva, empina no chão e dá mortal no ar), rampas em `objetos/fabrica.gd`, e salto gigante, gira-gira e túnel-canhão em `brincadeiras/`. Os três veículos entram no gira-gira e no túnel; na torre, o disco leva carro e moto, e o drone voa. No tablet, as 8 brincadeiras de rua e a chuva, uma por uma, a 60 fps, sem nenhum quadro acima de 17,5 ms; na abertura ainda há um tranco de cerca de 150 ms. Testes: `ferramentas/testa.sh` (computador), `ferramentas/passeia.sh` (mede cada brincadeira no aparelho). Não testado: sons no ouvido, S23, jogo longo e **com a criança**. Ainda sem som de motor.
- [x] 6. Heróis e tiro (01/01/2027): `herois/` com os 9 heróis nos três veículos (o plano pedia 2), tiro automático, e pega-robô, robô comilão, bombeiro e bola de demolição em `brincadeiras/`. O jogo começa com o Homem-Aranha. No tablet, a 60 fps. Teste: `ferramentas/testa_heroi.gd`. Não testado: com a criança.
- [x] 7. Corrida e lugares (01/01/2027): cidade viva em `cidade/transito.gd` (11 carros, 4 motos, 6 drones e um avião; param para ele) e quatro corridas em `brincadeiras/corrida.gd` (drone, carro, moto e maluca, em que o obstáculo pede a troca). Mais passageiro, trem, solta lá de cima e foguete da Lua. Nos primeiros 40 s o trânsito não entra na rua do início, para não derrubar os objetos antes dele. No tablet, as 4 corridas chegam ao fim a 60 fps; a maluca teve 8 quadros lentos (pior de 61 ms) e a Lua 7 (até 22 ms). A de carro, em 3 medições, foi limpa em 2 e teve 168 quadros lentos (pior de 42 ms) em uma, com o tablet quente; causa não confirmada. Teste: `ferramentas/testa_lugares.gd`. Não testado: com a criança.
- [x] 8. Acabamento (01/01/2027): motor dos três veículos, menu de adulto e cidade dormindo em `tela/adulto.gd`, capa e ícone em `capa/` (refazer com `ferramentas/capa.gd`; as 4 opções ficam em `saida/capas/`). **Capa provisória: opção 1, falta ele escolher.** Todos os lugares são montados na abertura, atrás da capa: montar na chegada travava 140 ms. A exportação guarda os desenhos prontos em `objetos/malhas.res` (`ferramentas/guarda_malhas.gd`, chamado por `exporta.sh`), e a abertura no tablet caiu de 17 para 9 s. `ferramentas/testa.sh` roda os 10 testes em três levas (~5 min). `passeia.sh instala CorridaDrone` mede só o que for citado. Não testado: sons no ouvido, S23, jogo longo no tablet, a noite no tablet e com a criança. Depois daqui: arrumar pelo que o menino mais gostar.
- [x] Ajustes depois do primeiro uso no S23 (01/01/2027): botões menores no celular, capa larga que não corta (`ferramentas/capa.gd`, 1760x800), explosão só com foguete, desvio automático de parede (`_desvia` em `veiculos/veiculo.gd`) e botão de tiro. Testes: `ferramentas/testa.sh`, 10 de 10. Não testado: no S23 e com a criança.
- [x] Corridas dirigidas por ele (01/01/2027, pedido do usuário): o jogo não faz mais a curva sozinho; na maluca, a troca de veículo é automática a 50 m do obstáculo; uma seta verde grande no alto da tela mostra para onde ir (`_seta` e `falta()` em `brincadeiras/corrida.gd`). Continuam sozinhos só a altura do drone e o alinhamento da moto a 20 m da fresta. No teste, as 4 chegam ao fim virando só pela seta. Não testado: com a criança.
- [x] Trânsito que reage e guia das brincadeiras (01/01/2027, pedidos do usuário): os carros do trânsito pulam as rampas, sobem no vento e derrubam o que está solto até 170 m; 16 ruas e esquinas que cortavam algum enfeite saíram do caminho (`cidade/vias_ruins.json`, refeito por `ferramentas/limpa_ruas.gd` se o mapa ou um lugar mudar). `brincadeiras/guia.gd` mostra sem texto onde brincar: placa gigante girando em cima de cada lugar, desenho e seta verde para a próxima ainda não visitada (seguindo as ruas) e um fantasma do veículo que faz primeiro; onde é preciso atirar, o botão de tiro pulsa. Teste: `ferramentas/testa_guia.gd` (seguindo só a seta, chega a 6 brincadeiras). Não testado: com a criança.
- [x] Mapa e lista como no GTA 5 (01/01/2027, pedido do usuário): tocar no minimapa (`tela/mapa.gd`) abre a lista com os 19 desenhos; o escolhido vira rota roxa no mapa, setas amarelas na rua e seta verde. O jogo não escolhe mais o destino por ele. Corrida do drone sem subida automática: o botão de subir ou descer pisca. Em cima ficaram só dois botões e o mapa. Desenhos da lista: `ferramentas/icones_lugares.gd`. Seta verde do drone com altura: deitada em frente, para cima ou para baixo de verdade, e para o lado se o lugar está atrás; perto e alto demais, o botão de descer pisca. Com destino escolhido, passar por outro arco não começa corrida. Na tela, o que se mexe (bola do analógico, brilho, mapa) é peça pronta que só muda de lugar: redesenhar polígonos a cada quadro custava de 7 a 10 ms. Não testado: com a criança.
- [x] Seta verde deitada no carro e na moto (02/01/2027, pedido do usuário): em pé, ela parecia apontar para o céu. Agora aponta para a frente, pela rua (`aponta` em `brincadeiras/corrida.gd`). Teste: `ferramentas/testa_guia.gd`. Não testado: no aparelho e com a criança.
- [x] Botão de herói com cara de herói (02/01/2027, pedido do usuário): sem herói, ele mostrava um drone e se confundia com a troca de veículo. Agora mostra um rosto de máscara e capa, também na opção "sem herói" do menu (`_mascarado` em `tela/controles.gd`). Não testado: no aparelho e com a criança.
- [x] Dois botões de trocar veículo (02/01/2027, pedido do usuário): aparecem os dois que ele não está dirigindo, para ir direto ao que quer. Teste: `ferramentas/testa_carro.gd`. Não testado: no aparelho e com a criança.
- [x] Brincadeiras espalhadas e corridas mais claras (02/01/2027, pedidos do usuário): 10 brincadeiras e as corridas de moto e maluca mudaram de lugar (`RUAS` e `CORRIDAS` em `principal.gd`), todas em rua sem poste nem árvore no caminho; `cidade/vias_ruins.json` refeito. Corrida só com o botão de aceitar (`convida` em `corrida.gd`, `convite` em `controles.gd`). No carro e na moto, a seta fica dobrada uns 2 s antes da curva e há uma placa `>>>` na esquina; no drone também, e o próximo anel pulsa; dobrou, ela fica dobrada até ele terminar de virar (`curva` em `corrida.gd`); a seta nunca aponta para cima, quem diz isso é o botão de subir. Troféu em `tela/premio.gd`, com os contadores em `GANHA` (`guia.gd`); piano, lava-rápido e tinta não têm troféu. Fantasmas retirados. Trânsito e rivais derrubam as caixas, mesmo as já caídas (`Objeto.atropela`). Os carrinhos do trem soltam por um botão ou ao começar corrida. O menu dos heróis não cobre mais o botão de subir. Testes: todos os de `ferramentas/testa.sh`, e a ida até os 19 lugares só pela seta, no computador. Não testado: com a criança.
- [x] Foguete que para e marca que some (02/01/2027, pedidos do usuário): tocar de novo no foguete ou puxar para trás para ele (`_cuida_turbo` em `veiculos/veiculo.gd`). A marca do mapa sai logo que ele chega ao lugar; nas corridas, na largada ou se ele for embora sem correr (`_chegou` em `brincadeiras/guia.gd`). Testes: `testa_drone.gd` e `testa_guia.gd`. Não testado: com a criança.
- [x] Seta sem piscar e parede do drone (02/01/2027, pedidos do usuário): a rota é medida de onde o veículo está (`_adiante` em `guia.gd`), e curvas seguidas para o mesmo lado emendam (`curva` em `corrida.gd`). Na corrida maluca, o muro do drone virou parede de blocos que quebra, sem empurrar para trás. Teste: `testa.sh`. Não testado: com a criança.
- [x] Trocas e melhorias das brincadeiras (02/01/2027, pedido do usuário, depois de comparar com Toca Cars, Sago Mini e outros): novas em `obra.gd`, `surpresas.gd` e `cama_elastica.gd`; a tinta virou parte do lava-rápido. A Lua tem chão e gravidade própria (`leve` em `veiculos/veiculo.gd`), e a beirada vira o veículo para o meio. Bombeiro com sirene e gato, robozão no pega-robô, pedido do comilão, goleiro, pinos com cara, estação do trem, 5 formatos na demolição, 5 saídas no túnel e queda variada no salto. Corridas: uma ajuda leve só quando ele já vira para o lado certo; moto com mais rampas; drone com altura automática. Sons novos feitos por código. Testes: `ferramentas/testa.sh`. Não testado: com a criança e os sons no ouvido.
- [x] Lixo, sorvete, bichinhos e guincho (02/01/2027, pedido do usuário): `lixo.gd`, `sorvete.gd`, `bichinhos.gd` e `guincho.gd`; o "pegar e levar" é comum, em `carga.gd`, usado também pela obra. Lista do mapa com 22 desenhos, 8 por linha. Lua com objetivo: juntar as 8 estrelas (`_faz_festa` em `lua.gd`), e o som do foguete vai até a chegada. Passageiro ri só de vez em quando (`_riu`). Foguete para só puxando para trás. Testes: `testa_lugares.gd` com `PARTE=leva` e `PARTE=lua`, `testa_drone.gd`. Não testado: com a criança e os sons no ouvido.
- [x] Fujão (02/01/2027, pedido do usuário): `brincadeiras/fujao.gd`. Do nada, um bicho num carro, moto ou drone aparece à frente e foge pelas ruas do trânsito, sempre mais devagar que o jogador; alcançou, festa e troféu. Não aparece na corrida, na Lua, numa brincadeira nem com lugar marcado. Teste: `testa_lugares.gd` com `PARTE=fujao`.
- [x] Sons sem enjoar (02/01/2027, pedido do usuário): os `graca*` pareciam pum e tocavam em toda curva; agora são assobios e xilofone. O pum de verdade toca no máximo uma vez a cada 3 minutos (`RARO` em `sons/som.gd`).
- [x] Goleiro que defende e botão da corrida à esquerda do mapa (02/01/2027, pedidos do usuário): `_goleiro` em `brincadeiras/futebol.gd`, `vaga` em `tela/controles.gd`. Testes: `testa_carro.gd` com `PARTE=brinca` (quatro chutes) e `testa_drone.gd` (nenhum botão sobre outro).
- [ ] Visual novo (escolhido pelo usuário em 02/01/2027: opção 6 de `saida/estilos/asfalto.jpg`): aplicado no jogo todo; **falta medir nos aparelhos**. Plástico brilhante e cores vivas em `visual/`; veículos, bichos, pessoas, árvores, nuvens e carros do trânsito feitos no Blender (`ferramentas/modela.py`; refazer tudo com `ferramentas/visual.sh`); rua, calçada de tijolinho e grama pintadas por `ferramentas/pinta_cidade.gd` (com janela, uma vez, depois de `converte_mapa.sh`), que também põe as árvores no chão e tira 262 caixinhas que o mapa deixava no ar; **prédios, tetos e calçada de cimento ficam com a foto de verdade** (pedido do usuário: coloridos ficaram feios); botões e ícones 3D em `tela/`; capa e ícone refeitos, ainda na opção 1. Publicado no GitHub como 1.4. Testes: 25 de 25 em `testa.sh`. Não testado: 60 fps, calor e abertura no tablet e no S23, e com a criança. Versão de antes, para comparar: `saida/antes/cidade-maluca.apk`.
- [x] Motor que se ouve e toque que já leva (02/01/2027, pedidos do usuário, depois de jogar no S23): o motor do carro e o do drone eram só grave, que o celular não toca; `ferramentas/motores.py` refez os dois e os três ficaram 4 dB mais altos. Tocar num desenho da lista do mapa já põe o veículo na entrada da brincadeira (`leva` em `principal.gd`); a rota com setas era confusa e ficou sem botão (`vai` em `guia.gd`). Teste: `testa_guia.gd` com `PARTE=toque`, os 22 lugares. Não testado: o som no alto-falante do celular e com a criança.
- [x] Som do drone de verdade (02/01/2027, pedido do usuário: o anterior não parecia drone): gravação de um DJI Mini 3 pairando (`ferramentas/motores.py`), e o tom quase não cai com ele parado (`_corre` em `veiculos/camera.gd`). Não testado: ouvir no celular.
- [x] **Controle refeito depois de ver ele jogando** (02/01/2027, versão 1.7): dedo para o lado vai para aquele lado e segue reto, e a frente ficou menos sensível (seção 6). Os testes passaram; falta ele experimentar. Ele também não entendia o que fazer nos minigames: decidir com o usuário como mostrar.
