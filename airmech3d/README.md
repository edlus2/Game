# AirMech 3D — v5 (Godot 4.6, GDScript, 3D)

RTS / Tower Offense 3D em tempo real, versão Godot do jogo do Edlu
(inspirado em AirMech / Clash Royale / domínio de bases). Tudo desenhado
por código: **nenhum arquivo binário** — o push é só texto e o jogo roda
completo sem copiar nada.

## Novidades da v5 (resto, local — ainda não enviado)

- **Tutorial "Como Jogar"**: botão no menu com regras, controles e um
  mini-tabuleiro desenhado por código; dicas curtas na primeira batalha
  (somem sozinhas após alguns segundos).
- **Estatísticas locais**: partidas, vitórias, derrotas, melhor onda,
  moedas totais, bases capturadas e recorde (melhor onda + sequência de
  vitórias), persistidas no config; tela no menu e resumo na tela de fim.
- **IA mais esperta**: foca a base mais fraca do jogador, volta para
  defender a própria base sob ataque e prioriza capturar neutras quando
  o jogador tem mais bases; reação escalada pela dificuldade.
- **Poderes especiais da nave** (Q/E/F + botões no HUD): Míssil
  Teleguiado (30 de energia, 60 de dano), Escudo (25, 5 s invulnerável)
  e Reparo de Emergência (20, +40 HP); sem energia ou em cooldown, o
  botão fica cinza e toca o som de erro. A IA usa no Normal e Difícil.
- **Chefe no Sobrevivência**: a onda 10 é o "Destruidor" (HP 800, nave
  grande roxa, barra de HP no topo, invoca 2 tropas a cada 20 s); no
  infinito, um novo chefe a cada 5 ondas (15, 20, ...).
- **Mapa 5 — Selva**: verde denso, rios, ruínas e árvores grandes;
  desbloqueia ao vencer o Vulcão; IA com spawn a cada 5 s e +40% HP.
- **Mais conteúdo**: nave Sentinela (1100, HP +80%, escudo passivo
  -10% de dano), tropa Drone de Combate (300, voa, muito rápido) e
  skin Selva (250). Total: 7 naves, 9 tropas, 8 skins, 5 mapas.

## Novidades da v5 (1º corte)

- **Feedback de acerto**: a cada dano real, um número flutuante sobe
  sobre a unidade atingida e some em ~0,8 s, junto de uma faísca de
  impacto. Cor do número: amarelo em unidades inimigas, vermelho nas
  do jogador, branco nas neutras. Sem mudança em dano/HP/morte.
- **Zoom do mech suavizado**: de ~25% (0,75) para ~13% (0,87), para o
  centro das duas bases ficar na tela em 1152x648 mesmo com o mech
  no meio do mapa (medido: com 0,85 o centro inimigo ficava ~8 px
  fora; 0,87 é o menor valor que mantém os dois centros dentro).

## Novidades da v4

- **Zoom da câmera no modo mech**: ao transformar, a câmera aproxima
  ~25% (transição de ~0,4 s) e afasta ao voltar para nave. Com o mech
  no meio do mapa, o centro da base inimiga fica na borda da tela (a
  plataforma segue visível e o minimapa mostra tudo).
- **Sons distintos**: compra (arpejo), equipar, erro (sem moedas),
  início de onda na Sobrevivência e desbloqueio de mapa — todos
  sintetizados por código, sem arquivos de áudio.
- **Missões diárias de moedas**: 3 por dia (vencer 1 batalha +50,
  capturar 2 neutras numa partida +75, sobreviver à onda 5 +100),
  com painel no menu e aviso na tela de fim; reset à meia-noite.
- **Mapa 4 — Vulcão**: rocha escura, rios de lava, brasas, relevo mais
  acidentado; desbloqueia ao vencer a Neve; IA mais forte (6 s, +30% HP).
- **Mais conteúdo na loja**: nave Fênix (900, regenera HP), tropa
  Lança-mísseis (550, dano 35 em área) e skin Vulcão (250). Total:
  6 naves, 8 tropas, 7 skins, 4 mapas.

## Novidades da v3

- **Batalha de lado**: a câmera agora mostra o mapa de lado — base do
  jogador à ESQUERDA, inimiga à DIREITA (mapa 160 x 60). A/D movem a
  nave em X; W/S ajustam a altitude de voo.
- **Transformação nave ↔ mech (ESPAÇO)**: a nave voa (rápida, ataca,
  NÃO captura base); o mech anda no chão (mais lento, atira e CAPTURA
  base ficando parado 5 s no raio). A IA inimiga também transforma
  para capturar bases neutras.
- **Sobrevivência (ondas)**: defenda a base da esquerda contra 10 ondas
  que vêm da direita (+20 moedas por onda, +100 ao vencer a 10ª; depois,
  modo infinito). 10 s de preparo entre as ondas.
- **Mais conteúdo na loja**: naves Vespa (180) e Colosso (700); soldados
  Canhão de Cerco (450) e Engenheiro (250, cura aliados 4 HP/s); skins
  Sombra e Oceano (200 cada). Total: 5 naves, 7 tropas, 6 skins.
- **Dificuldade da IA**: Fácil / Normal / Difícil na tela de modos
  (spawn, HP e dano da IA; vale para Campanha, Batalha Rápida e
  Sobrevivência). Batalha Rápida agora permite escolher qualquer mapa
  desbloqueado.

## Como jogar

- Abrir `project.godot` no Godot 4.6 e apertar Play (cena inicial: menu).
- Menu: Jogar, Hangar/Tropas, Loja, Como Jogar, Estatísticas,
  Configurações (volume + qualidade), Sair.
- Modos: Campanha (Planície, Deserto, Neve, Vulcão, Selva),
  Batalha Rápida (qualquer mapa desbloqueado), Sobrevivência (10 ondas
  + chefe Destruidor na onda 10, depois infinito).
- Hangar: escolha até 3 tropas para o deck (as possuídas, incluindo as
  compradas na loja). Mostra a nave e a skin equipadas.
- Batalha: nave com A/D (mover) e W/S (altitude), ESPAÇO transforma em
  mech (captura bases), cartas com 1/2/3 ou clique, poderes com Q/E/F
  (Míssil, Escudo, Reparo — custam energia), Esc/P pausa.
  Capture as bases neutras (derrote os guardas e fique parado com o
  mech no raio) e destrua a base vermelha para vencer e ganhar moedas.

## Estrutura

| Arquivo | Papel |
|---|---|
| `game_manager.gd` (autoload `Jogo`) | estado, energia, deck, cooldowns, moedas, progresso, dificuldade, sobrevivência, config |
| `sons.gd` (autoload `Sons`) | efeitos sintetizados por código |
| `dados.gd` | tropas, naves, skins, mapas e dificuldades |
| `terreno.gd` | altura analítica compartilhada + malha + colisão + temas |
| `base.gd` | base capturável/destrutível + barra de HP 3D |
| `tropa.gd` | tropa terrestre (NavigationAgent3D + Area3D; Engenheiro cura) |
| `nave.gd` | nave/mech comandante (jogador e IA) |
| `guarda.gd` | guarda neutro (patrulha + perseguição com limite) |
| `projetil.gd` / `efeitos.gd` | projéteis e partículas/explosões |
| `menu/modos/hangar/loja/batalha/fim` | telas (`.tscn` + `.gd`) |
| `hud.gd` | HUD: energia, bases, dificuldade, deck, transformar, minimapa, onda, pausa |
| `config_ui.gd` | painel de configurações reutilizável |
| `teste_airmech3d.gd` | teste automatizado v1 (cliques reais + prints) |
| `teste_airmech3d_v2.gd` | teste automatizado v2 (loja, mapas, desbloqueio) |
| `teste_airmech3d_v3.gd` | teste automatizado v3 (lado, mech, sobrevivência, loja, dificuldade) |
| `teste_airmech3d_v4.gd` | teste automatizado v4 (zoom do mech, sons, missões, Vulcão, Fênix) |
| `teste_airmech3d_v5.gd` | teste automatizado v5 (números de dano, impacto, zoom 0,87) |

## Teste

```sh
xvfb-run -a Godot_v4.6-stable_linux.x86_64 --path . \
  --script res://teste_airmech3d_v5.gd -- --res=1152x648
xvfb-run -a Godot_v4.6-stable_linux.x86_64 --path . \
  --script res://teste_airmech3d_v5.gd -- --res=1600x900
xvfb-run -a Godot_v4.6-stable_linux.x86_64 --path . \
  --script res://teste_airmech3d_v4.gd -- --res=1152x648
xvfb-run -a Godot_v4.6-stable_linux.x86_64 --path . \
  --script res://teste_airmech3d_v4.gd -- --res=1600x900
xvfb-run -a Godot_v4.6-stable_linux.x86_64 --path . \
  --script res://teste_airmech3d_v3.gd -- --res=1152x648
xvfb-run -a Godot_v4.6-stable_linux.x86_64 --path . \
  --script res://teste_airmech3d_v2.gd -- --res=1152x648
```

Prints em `~/workspace/airmech3d-prints/` (os da v4 têm sufixo `-v4`,
os da v5 sufixo `-v5`). Nota: neste ambiente headless as duas
resoluções renderizam no viewport do projeto (1152x648) — mesmo
comportamento dos testes v2–v4.

## Ideias para a v5

- IA inimiga com estratégia de foco em base específica e uso do deck.
- Mais naves/tropas/skins e mapas (ex.: pântano).
- Música de fundo e gravação de gameplay real.
- Ranking.
