# AirMech 3D — v1 (Godot 4.6, GDScript, 3D)

RTS / Tower Offense 3D em tempo real, versão Godot do jogo do Edlu
(inspirado em AirMech / Clash Royale / domínio de bases). Tudo desenhado
por código: **nenhum arquivo binário** — o push é só texto e o jogo roda
completo sem copiar nada.

## Como jogar

- Abrir `project.godot` no Godot 4.6 e apertar Play (cena inicial: menu).
- Menu: Jogar, Hangar/Tropas, Configurações (volume + qualidade), Sair.
- Modos: Campanha (Mapa 1 — Planície), Batalha Rápida, Sobrevivência
  (em breve, desativado).
- Hangar: escolha até 3 tropas para o deck (Soldado, Tanque Leve,
  Artilharia).
- Batalha: nave com WASD/setas, cartas com 1/2/3 ou clique, Esc/P pausa.
  Capture as bases neutras (derrote os guardas e fique no raio) e
  destrua a base vermelha para vencer.

## Estrutura

| Arquivo | Papel |
|---|---|
| `game_manager.gd` (autoload `Jogo`) | estado, energia, deck, cooldowns, config |
| `sons.gd` (autoload `Sons`) | efeitos sintetizados por código |
| `dados.gd` | definições das 3 tropas |
| `terreno.gd` | altura analítica compartilhada + malha + colisão |
| `base.gd` | base capturável/destrutível + barra de HP 3D |
| `tropa.gd` | tropa terrestre (NavigationAgent3D + Area3D) |
| `nave.gd` | nave comandante (jogador e IA) |
| `guarda.gd` | guarda neutro (patrulha + perseguição com limite) |
| `projetil.gd` / `efeitos.gd` | projéteis e partículas/explosões |
| `menu/modos/hangar/batalha/fim` | telas (`.tscn` + `.gd`) |
| `hud.gd` | HUD: energia, bases, deck, minimapa, pausa |
| `config_ui.gd` | painel de configurações reutilizável |
| `teste_airmech3d.gd` | teste automatizado (cliques reais + prints) |

## Teste

```sh
xvfb-run -a Godot_v4.6-stable_linux.x86_64 --path . \
  --script res://teste_airmech3d.gd -- --res=1152x648
xvfb-run -a Godot_v4.6-stable_linux.x86_64 --path . \
  --script res://teste_airmech3d.gd -- --res=1600x900
```

Prints em `~/workspace/airmech3d-prints/`.

## O que falta para a v2

- Mapa 2 (Deserto) e modo Sobrevivência (ondas).
- Spawn de tropas nas bases capturadas (hoje: base própria mais próxima
  do inimigo).
- IA inimiga básica (spawn em ciclo, patrulha da nave) — sem dificuldade
  configurável nem estratégia de foco em base específica.
- Transformação nave/mech, mais tipos de tropa, loja/progressão.
- Música de fundo e gravação de gameplay real (o trailer atual é
  animado a partir da arte do jogo).
