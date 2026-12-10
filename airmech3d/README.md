# AirMech 3D — v2 (Godot 4.6, GDScript, 3D)

RTS / Tower Offense 3D em tempo real, versão Godot do jogo do Edlu
(inspirado em AirMech / Clash Royale / domínio de bases). Tudo desenhado
por código: **nenhum arquivo binário** — o push é só texto e o jogo roda
completo sem copiar nada.

## Novidades da v2

- **Moedas persistentes**: vitória +100, derrota +25, +15 por base neutra
  capturada. Bônus de lançamento da v2: +150 moedas na primeira abertura.
- **Loja** (botão LOJA no menu): 3 abas — Naves (Falcão, Trovão, Titã),
  Soldados (Atirador, Fogueteiro) e Skins (Padrão, Dourada, Carmesim,
  Esmeralda). Comprar desbloqueia; Equipar escolhe o que vai à batalha.
- **3 mapas de campanha**: Planície, Deserto (dunas, cactos, pedras) e
  Neve (pinheiros com neve, cristais de gelo), com desbloqueio
  sequencial e IA mais forte a cada mapa.

## Como jogar

- Abrir `project.godot` no Godot 4.6 e apertar Play (cena inicial: menu).
- Menu: Jogar, Hangar/Tropas, Loja, Configurações (volume + qualidade), Sair.
- Modos: Campanha (Mapa 1 — Planície, Mapa 2 — Deserto, Mapa 3 — Neve),
  Batalha Rápida, Sobrevivência (em breve, desativado).
- Hangar: escolha até 3 tropas para o deck (as possuídas, incluindo as
  compradas na loja). Mostra a nave e a skin equipadas.
- Batalha: nave com WASD/setas, cartas com 1/2/3 ou clique, Esc/P pausa.
  Capture as bases neutras (derrote os guardas e fique no raio) e
  destrua a base vermelha para vencer e ganhar moedas.

## Estrutura

| Arquivo | Papel |
|---|---|
| `game_manager.gd` (autoload `Jogo`) | estado, energia, deck, cooldowns, moedas, progresso, config |
| `sons.gd` (autoload `Sons`) | efeitos sintetizados por código |
| `dados.gd` | tropas, naves, skins e mapas |
| `terreno.gd` | altura analítica compartilhada + malha + colisão + temas |
| `base.gd` | base capturável/destrutível + barra de HP 3D |
| `tropa.gd` | tropa terrestre (NavigationAgent3D + Area3D) |
| `nave.gd` | nave comandante (jogador e IA) |
| `guarda.gd` | guarda neutro (patrulha + perseguição com limite) |
| `projetil.gd` / `efeitos.gd` | projéteis e partículas/explosões |
| `menu/modos/hangar/loja/batalha/fim` | telas (`.tscn` + `.gd`) |
| `hud.gd` | HUD: energia, bases, deck, minimapa, pausa |
| `config_ui.gd` | painel de configurações reutilizável |
| `teste_airmech3d.gd` | teste automatizado v1 (cliques reais + prints) |
| `teste_airmech3d_v2.gd` | teste automatizado v2 (loja, mapas, desbloqueio) |

## Teste

```sh
xvfb-run -a Godot_v4.6-stable_linux.x86_64 --path . \
  --script res://teste_airmech3d.gd -- --res=1152x648
xvfb-run -a Godot_v4.6-stable_linux.x86_64 --path . \
  --script res://teste_airmech3d_v2.gd -- --res=1152x648
xvfb-run -a Godot_v4.6-stable_linux.x86_64 --path . \
  --script res://teste_airmech3d_v2.gd -- --res=1600x900
```

Prints em `~/workspace/airmech3d-prints/` (os da v2 têm sufixo `-v2`).

## O que falta para a v3

- Modo Sobrevivência (ondas).
- Spawn de tropas nas bases capturadas (hoje: base própria mais próxima
  do inimigo).
- IA inimiga básica (spawn em ciclo, patrulha da nave) — sem dificuldade
  configurável nem estratégia de foco em base específica.
- Transformação nave/mech, mais tipos de tropa e de nave, progressão
  com níveis.
- Música de fundo e gravação de gameplay real (o trailer atual é
  animado a partir da arte do jogo).
