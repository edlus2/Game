# ARENA — AirMech Arena 2D (versão 1)

Jogo novo no Godot 4.6, 2D, visão de cima, inspirado no AirMech Arena do
Xbox 360 (a versão mais básica e antiga). Tudo desenhado por código
(formas e cores) — nenhum arquivo de imagem ou áudio.

## Como jogar

**Objetivo:** destrua a fortaleza laranja do inimigo antes que ele destrua
a sua (azul).

**Controles:**

| Tecla | Ação |
|---|---|
| WASD ou setas | Mover |
| ESPAÇO | Transformar Nave / Mech |
| F | Pegar / soltar unidade |

**Regras:**

- **MODO NAVE:** voa rápido, passa por cima de tudo, carrega 1 unidade,
  mas não captura postos nem atira.
- **MODO MECH:** anda no chão, mais lento, captura postos e atira sozinho
  no inimigo mais próximo.
- **Captura:** fique parado 5 segundos sobre um posto (neutro ou inimigo)
  em modo Mech para capturá-lo. Se o inimigo disputar o posto, o progresso
  dele regride primeiro.
- **Produção:** posto capturado produz 1 tanque a cada 8 s (até 3 por
  posto); a fortaleza produz 1 a cada 10 s (até 4). Tanques andam sozinhos
  até o inimigo mais próximo e atiram.
- **F:** perto da própria fortaleza (ou de um posto próprio), pega o tanque
  mais próximo; F de novo solta a unidade em qualquer lugar.
- **Fortalezas** têm 300 de HP e uma torre que atira de volta (inclusive
  em nave). Destruir a fortaleza inimiga = vitória; perder a sua = derrota.
- O AirMech destruído renasce na própria fortaleza depois de 3 s.
- A IA inimiga (laranja) captura o posto neutro mais próximo e depois
  ataca suas unidades e sua fortaleza.

## Arquivos

- `project.godot` — projeto Godot 4.6 (viewport 1280x720, stretch
  canvas_items/expand, cena principal `menu.tscn`)
- `menu.tscn` / `menu.gd` — menu inicial (INICIAR JOGO, COMO JOGAR, SAIR)
- `arena.tscn` / `arena.gd` — cena do jogo: mapa, HUD e telas de fim de jogo
- `airmech.gd` — AirMech do jogador e do inimigo (modos, captura, tiro, IA)
- `base.gd` — fortaleza e posto (captura, produção de tanques, torre)
- `tanque.gd` — tanque que luta sozinho
- `projetil.gd` — projétil
- `entrada.gd` — configuração das ações de entrada (WASD/setas, ESPAÇO, F)
- `teste_arena.gd` — teste automatizado (menu, jogo, captura, tanques,
  combate, vitória, derrota) com prints em `~/workspace/`
- `icon.svg` — ícone do projeto

## Como rodar

Abrir a pasta `arena/` no Godot 4.6 e apertar F5 (a cena principal é o menu),
ou pela linha de comando:

```
Godot_v4.6-stable_linux.x86_64 --path arena
```

## Testes

Teste automatizado (`teste_arena.gd`), rodado headless e com Xvfb em
1280x720 — **21 acertos, 0 falhas**:

- menu carrega com os 3 botões; cena Arena carrega com 2 fortalezas,
  3 postos e 2 AirMechs; jogador começa em modo nave
- movimento (seta direita) e transformação com ESPAÇO (nave → mech)
- captura do posto norte em 5 s parado em modo mech
- produção de tanques dos dois lados (2 x 2 aos 18 s)
- tiros disparados em combate (47 tiros)
- vitória ao destruir a fortaleza inimiga; derrota ao perder a sua;
  JOGAR DE NOVO recarrega a cena
- F pegar/soltar unidade verificado à parte (teste em `/tmp/teste_f.gd`)

Prints em `~/workspace/`: `arena-menu-1280.png`, `arena-jogo-nave.png`,
`arena-jogo-mech.png`, `arena-captura.png`, `arena-tanques.png`,
`arena-combate.png`, `arena-vitoria.png`, `arena-derrota.png`,
`arena-como-jogar.png`.

## Para uma próxima versão

- Som (efeitos de tiro, captura, explosão, música) — sem arquivos de áudio na v1
- Mais mapas (ex.: o Arquipélago das Ilhas do protótipo)
- Mais unidades (além do tanque) e mais tipos de AirMech
- Loja/modo de progressão, 2 jogadores, dificuldade da IA
- Teste jogando de verdade no computador (até aqui só testes automatizados)
