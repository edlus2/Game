# SOMBRIO

RPG de fantasia sombria em pixel art desenhado por código, feito em Godot 4.6.
Jogo ORIGINAL, inspirado no estilo do NOSTRA — sem copiar nomes, lugares,
textos ou assets dele.

## História

A névoa tomou a Cripta das Brasas Frias e o Senhor das Brumas aguarda no
fundo dela. Você é Kael, o Vigia. Atravesse a Vila do Vale Cinzento, a
Floresta do Sussurro e a cripta, e derrote-o.

## Como jogar

- **Mover:** WASD ou setas do teclado
- **Luz-guia:** a luzinha dourada flutua na direção do objetivo atual
- **Luta:** encoste num inimigo para lutar (por turnos, em vista lateral)
- **Na luta:** ATACAR, GOLPE RÚNICO (5 MP), DEFENDER, POÇÃO
- **PARRY:** quando o inimigo for atacar, aparece o aviso — aperte ESPAÇO
  (ou o botão PARRY) no momento certo para anular o golpe e contra-atacar

## Conteúdo da v1

- Menu (Iniciar, Como Jogar, Sair) + botão de som
- 3 áreas: vilarejo, floresta e cripta (masmorra curta)
- 4 inimigos comuns (Lobo Sombrio, Morto-vivo, Aranha da Bruma,
  Cultista Cinzento) + chefe final (Senhor das Brumas)
- Nível/XP, moedas e poções como loot
- Telas de vitória (com estatísticas) e de derrota
- Sons e música sintetizados por código (sem arquivos de áudio)

## v2 visual (só visual, sem mudar as regras)

- `pixelart.gd`: sprites em pixel art desenhados por código (mapas de
  pixels em arrays) — Kael, Anciã Mira, os 4 inimigos e o chefe, pinheiros,
  casas, poço, tochas, lápides, cogumelos e o escudo de defesa.
- Chão com textura por ladrilho, caminho de lajes, flores, cogumelos,
  tronco caído, ossos e moitas de grama — cada área com cara própria.
- Luz e atmosfera: raios de luz com poeira, lua crescente com crateras,
  estrelas que piscam, castelo no horizonte do menu, névoa deslizando,
  Kael em pixel art no menu e na vitória.
- Luta: arena temática (floresta ou cripta) com vaga-lumes, cogumelos,
  lápides, velas e círculo de runas do chefe; poses de ataque, defesa
  (escudo) e parry (anel dourado) com arco do golpe visível.

## v3 — mapa-múndi (só navegação nova, sem mudar as regras)

- `mapa_mundi.gd/.tscn`: tela Mapa-Múndi com a imagem pintada
  `img/mapa_mundi.png` (1920×1280, LIMPA: sem texto, rótulo, título ou
  UI embutidos — título, missão, nomes dos lugares e marcadores são
  todos desenhados pelo código por cima). Sem o PNG, o jogo mostra um mapa
  desenhado por código (fallback) — o jogo nunca depende só do PNG.
- O mapa-múndi é só o mapa geral: cada ponto é uma cidade/vilarejo com
  MAPA SEPARADO. Clicar num ponto entra naquela área (exploração que já
  existia). A Cripta só abre depois de visitar a Floresta.
- Acesso: botão MAPA-MÚNDI no menu e botão MAPA no HUD da exploração;
  dentro de cada área dá para voltar ao mapa-múndi. Marcadores "VOCÊ
  ESTÁ AQUI" e "★ MISSÃO" no mapa, com missão e nível de ameaça no topo.
- **Arquivo para o Edlu copiar:** `workspace/sombrio-imagens/mapa_mundi.png`
  → destino no repo: `sombrio/img/mapa_mundi.png` (veja o README dessa
  pasta). Sem ele, o mapa aparece desenhado por código.
- **Botões no estilo do mapa:** placas de pergaminho com borda dourada,
  pinos/medalhas dourados e botões largos de pergaminho, com estados
  separados em PNG (normal, hover com brilho/borda mais forte,
  pressionado e bloqueado em pedra escura). O código troca a imagem
  conforme o estado e cai para o estilo por código se os PNGs faltarem.
  **Arquivos para o Edlu copiar:** `workspace/sombrio-imagens/botoes-mapa.zip`
  → extrair e colocar a pasta `botoes/` em `sombrio/img/botoes/` no repo
  (9 PNGs, veja o README dentro do ZIP).

## v3 — arena do chefe (só visual, sem mudar as regras)

- A luta do CHEFE (Senhor das Brumas, na Cripta) usa como fundo a
  imagem pintada `img/arena_chefe.jpeg` (2048×1152, LIMPA: sem texto,
  UI ou personagens — Kael, chefe, HUD, barra de HP, turno, log e
  botões são todos desenhados pelo código por cima). As lutas comuns
  continuam com a arena desenhada por código.
- **Ordem de carga:** o código tenta primeiro `res://img/arena_chefe.jpeg`
  (é como o arquivo está no repo — o WhatsApp converteu o PNG em JPEG
  ao enviar), depois `res://img/arena_chefe.png`, e se nenhum existir
  cai para a arena de cripta desenhada por código (fallback) — o jogo
  nunca depende só da imagem. Um véu escuro no topo garante o contraste
  do nome/HP do chefe sobre os raios de luz da imagem.
- **Arquivo que o Edlu já enviou:** `sombrio/img/arena_chefe.jpeg` no
  repo (154 KB). A cópia local original em PNG está em
  `workspace/sombrio-imagens/arena_chefe.png` (2,5 MB).

## v3 — sprite novo do chefe (só visual, sem mudar as regras)

- A luta do CHEFE usa o sprite pintado `img/senhor_das_brumas.png`
  (1120×2240, PNG com fundo transparente, gerado e recortado): coroa
  de chifres dourados, olho de brasa, manto de névoa escuro com peito
  carmesim e garras. Ele aparece grande à direita, sobre a arena
  pintada, com o círculo de runas sob os pés. O sprite já vem de
  frente para a esquerda (em direção ao Kael) e avança no ataque.
- **Ordem de carga:** o código tenta primeiro
  `res://img/senhor_das_brumas.png`, depois `.jpeg`, e se nenhum
  existir cai para o sprite em pixel art desenhado por código
  (fallback) — o jogo nunca depende só do PNG.
- **Arquivo para o Edlu copiar:** `workspace/sombrio-imagens/chefe.zip`
  → extrair o PNG e colocar em `sombrio/img/senhor_das_brumas.png`
  no repo (o ZIP já vem com um README explicando).

## v3 — sprite novo do Kael (só visual, sem mudar as regras)

- A LUTA usa o sprite pintado `img/kael.png` (1031×2204, PNG com
  fundo transparente, gerado e recortado): cavaleiro encapuzado,
  armadura escura com manto azul, espada erguida e escudo, virado
  para a direita (em direção ao inimigo). Ele aparece grande à
  esquerda, no mesmo tamanho do chefe (200×428), sobre a arena
  (pintada no chefe, desenhada nas lutas comuns). Os efeitos de pose
  continuam pelo código: arco do golpe ao atacar e anel dourado no
  parry (a defesa não desenha nada extra — o escudo já está visível
  no próprio sprite). O sprite de exploração no mapa (vista de cima,
  pequeno) continua em pixel art por código.
- **Ordem de carga:** o código tenta primeiro
  `res://img/kael.png`, depois `.jpeg`, e se nenhum existir cai para
  o sprite em pixel art desenhado por código (fallback) — o jogo
  nunca depende só do PNG.
- **Arquivo para o Edlu copiar:** `workspace/sombrio-imagens/kael.zip`
  → extrair o PNG e colocar em `sombrio/img/kael.png` no repo (o ZIP
  já vem com um README explicando).

## v3 — sprites novos dos 4 inimigos comuns (só visual, sem mudar as regras)

- As LUTAS COMUNS usam os sprites pintados `img/lobo_sombrio.png`,
  `img/morto_vivo.png`, `img/aranha_da_bruma.png` e
  `img/cultista_cinzento.png` (PNG com fundo transparente, gerados e
  recortados, sem texto): Lobo Sombrio cinza de olho vermelho, Morto-vivo
  de rosto de ossos e manto rasgado, Aranha da Bruma de 8 patas com névoa
  e Cultista Cinzento de capuz com orbe azul. Cada um aparece grande à
  direita, no mesmo tamanho do Kael (altos 200×428; largos 320 de
  largura), sobre a arena desenhada por código. A luta do chefe não muda.
- **Ordem de carga por inimigo:** o código tenta primeiro
  `res://img/<nome>.png`, depois `.jpeg`, e se nenhum existir cai para
  o sprite em pixel art desenhado por código (fallback) — o jogo nunca
  depende só dos PNGs.
- **Arquivos para o Edlu copiar:** `workspace/sombrio-imagens/inimigos.zip`
  → extrair os 4 PNGs e colocar em `sombrio/img/` no repo (o ZIP já vem
  com um README explicando cada destino).

## Rodar

Abra a pasta no Godot 4.6 e aperte Play, ou rode a cena `menu.tscn`.
Tudo é desenhado por código: não há arquivos binários obrigatórios.
