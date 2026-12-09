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

## Rodar

Abra a pasta no Godot 4.6 e aperte Play, ou rode a cena `menu.tscn`.
Tudo é desenhado por código: não há arquivos binários obrigatórios.
