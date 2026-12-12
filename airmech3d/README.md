# AirMech 3D — v23 (Godot 4.6, GDScript, 3D)

RTS / Tower Offense 3D em tempo real, versão Godot do jogo do Edlu
(inspirado em AirMech / Clash Royale / domínio de bases). Tudo desenhado
por código: **nenhum arquivo binário** — o push é só texto e o jogo roda
completo sem copiar nada.

## Novidades da v23 (local — ainda não enviado)

**Redução de modos** pedida pelo Edlu depois de testar jogando:
o jogo passa a ter **somente 3 modos**, grandes e claros na tela
de modos. Conteúdo todo preservado (9 mapas, 13 naves, 19
tropas, 17 skins, 7 chefes, loja, melhorias, moedas, patente) e
progresso salvo compatível.

1. **LIVRE** — batalha direta contra a IA em qualquer um dos 9
   mapas (todos liberados aqui), na dificuldade escolhida.
   Vitória paga moedas + bônus do mapa e da dificuldade.
2. **LABIRINTO** — os 9 mapas viram fases em sequência num
   caminho que serpenteia na tela: fase vencida com ✓, fase
   atual destacada, fases trancadas com cadeado. Vencer libera a
   próxima; a história (Comandante Azul × General Vermelha) abre
   antes de cada fase e o final ao vencer a última. Repetir uma
   fase já vencida paga menos (60 em vez de 100). Quem já tinha
   mapas liberados na campanha encontra as fases liberadas.
3. **ONDA** — ondas de inimigos cada vez mais fortes no mapa
   escolhido, defendendo a base (neutras capturáveis para
   energia extra), **chefe a cada 5 ondas** no ciclo dos 7
   chefes (o primeiro na onda 5) e **recorde salvo**. Paga
   +20 moedas por onda vencida e +50 por chefe derrotado.

Os outros modos (versus, cooperativo, torneio, torneio versus,
captura a bandeira, rei da colina, sobrevivência e defesa como
modos separados, boss rush, missões da história, batalha
rápida/campanha como itens separados, treino e editor) **saíram
da seleção**: nenhum caminho da interface leva a eles. O código
deles fica dormente no projeto (sem apagar nada), então nada do
progresso se perde. Loja, hangar, progresso e recordes,
conquistas, estatísticas, opções e como jogar continuam.

- **Conquistas**: as ligadas a modos removidos (Campeão do
  Torneio, Caçador Lendário, Guardião, Rei do Torneio 2P,
  Historiador) só aparecem para quem já as desbloqueou — sem
  meta inalcançável na lista nem nas "quase prontas". As demais
  foram remapeadas para os 3 modos (chefes e ondas no Onda,
  Explorador liberando as 9 fases, Guardião da Cidade vencendo
  a Cidade em Ruínas no Livre/Labirinto). A skin Campeão agora
  pede chegar à onda 10 no Onda.
- **Missões diárias e desafio semanal** continuam, com objetivos
  nos 3 modos (vencer no Livre/Labirinto, capturar neutras em
  qualquer modo, chegar à onda 5 / derrotar o Destruidor no
  Onda).
- **Progresso e recordes** mostram os 3 modos: vitórias no
  Livre, fases vencidas no Labirinto e recorde do Onda.
- Renascimento com contagem de 5s (v22), alertas,
  acessibilidade e salvamento seguro valem nos 3 modos.
- Menu com subtítulo e rodapé da v23; tela de fim com título da
  fase, botão PRÓXIMA FASE e recorde do Onda.

## Novidades da v22

Quarta passada de **melhoria do que já existe** (Edlu: "Bora
fazer todos"), sem conteúdo novo e sem versão web: mesmos 9
mapas, 13 naves, 19 tropas, 17 skins, 7 chefes e modos.
Progresso salvo preservado e compatível. Inclui as duas
correções pedidas pelo Edlu jogando de verdade:

### Correções prioritárias
- **"A nave está andando de costa"**: os modelos 3D têm o bico
  para -Z, mas a fórmula de giro era para modelo com bico em
  +Z — a nave voava de costas. Corrigido na nave/mech (P1, P2
  e IA), nas tropas, nos guardas e nas torretas, nos dois
  sentidos. Tropas e torretas já nascem viradas para o inimigo.
- **"Quando morro tenho que retornar"**: antes, só a Captura a
  Bandeira renascia o jogador; nos outros modos a nave sumia e
  a partida travava. Agora, **toda morte mostra a contagem de
  5 segundos na tela** ("VOCÊ CAIU! RENASCENDO EM 5...1", com
  bipe a cada segundo) e o jogador **volta na própria base com
  vida cheia** e 2s de escudo — P1 e P2, em todos os modos. O
  comandante inimigo da IA também volta após 5s (matá-lo dá
  respiro, não encerra a ameaça). Chefes não renascem por esse
  sistema. A câmera acompanha a base enquanto você espera.

### 1. Sensação de impacto
- Tomar dano na nave do jogador **pisca as bordas da tela**,
  dá um **baque grave** e treme um pouco a câmera (com respiro
  entre baques; respeita reduzir clarões/tremida da v21).
- Impacto, número de dano e recuo **crescem com o peso do
  tiro**; explosão ganha clarão inicial; tiro pesado acende
  luz no cano e deixa rastro; **explosão grande** (chefe, base,
  tropa pesada) tem estrondo próprio e mais grave.

### 2. História mais rica
- Diálogos da campanha expandidos (4 falas por mapa), final e
  capítulos com falas a mais — Comandante Azul e General
  Vermelha com mais presença, mesma estrutura (9 mapas, 10
  capítulos, final no Mapa 9).
- Tela de história com **máquina de escrever** (clique completa
  a fala, outro avança), placa com o nome de quem fala,
  contador "Fala 2 de 4", retrato de quem fala em destaque e
  boca animada enquanto digita.

### 3. Editor mais fácil
- **Arraste para pintar** decorações, **botão direito apaga**,
  teclas **1-5/E** trocam a ferramenta, **Ctrl+Z** (ou botão
  DESFAZER) desfaz, **ESPALHAR** semeia 12 da decoração pelo
  mapa, **prévia fantasma** segue o mouse e a linha de resumo
  mostra tema/neutras/IA/colina do mapa. Mesmos 3 slots.

### 4. Missões e desafios
- Recompensas revisadas e coerentes com o equilíbrio da v19:
  diárias 60/90/90, semanais 250–350 e capítulos pagando por
  dificuldade (primeira vitória 130→220, repetir 45→90).
- Menu com **barras de progresso** nas missões diárias e no
  desafio semanal, descrição do desafio visível e avisos de
  renovação ("renovam amanhã" / "troca na segunda").

### 5. Treino mais completo
- Invocar **tropa aliada**, invocar **qualquer um dos 7
  chefes** (antes só o Destruidor), **trocar de nave na hora**
  (roda pelas 13, sem mexer na equipada), **curar a nave**,
  chave **Invulnerável** e **limpar invocados** sem resetar o
  mapa. Energia infinita e poderes sem espera continuam.

## Novidades da v21

Terceira passada de **melhoria do que já existe** (Edlu: "Faça
tudo"), sem conteúdo novo e sem versão web: mesmos 9 mapas, 13
naves, 19 tropas, 17 skins, 7 chefes e modos. Progresso salvo
preservado e compatível.

### 1. Alertas e leitura da batalha
- **Base sob ataque**: aviso vermelho pulsante no topo, som
  discreto de alerta, anel pulsante com "!" no mini-mapa e
  **seta na borda da tela** apontando a base ameaçada fora da
  vista (com distância). Setas também para o **chefe** vivo e
  para a **bandeira** inimiga.
- **Barra do chefe maior**, com HP em números e porcentagem.
- Placar de bases com **▲/▼ e cor** mostrando quem está vencendo.

### 2. Loja e hangar mais claros
- Botão **⇄** em cada cartão de nave/tropa: marque 2 itens e
  compare **lado a lado**, verde no que é melhor, vermelho no
  que é pior (vale na loja e no hangar).
- Cartão da nave mostra a **diferença vs a equipada** (vida,
  dano, velocidade em %); tropa mostra **força estimada** vs a
  média do deck atual.
- **Ordenação** (padrão, preço menor/maior, força) e **filtro**
  (todos, possuídos, não possuídos) na loja.

### 3. Progresso e recordes
- Nova tela **PROGRESSO E RECORDES** no menu: patente e XP com
  barra, totais, recordes de cada modo (Sobrevivência, Defesa
  1P/2P, Boss Rush, torneios) e as **5 conquistas mais perto
  de completar**, com progresso. Estatísticas e Conquistas
  continuam existindo.

### 4. Acessibilidade e conforto (OPÇÕES)
- **Reduzir tremida** da câmera e **reduzir clarões** (explosão,
  impacto, relâmpago).
- **Texto maior** na interface (tema global + títulos).
- **Alto contraste**: energia em cores puras, barras de HP com
  moldura branca e cores por faixa, placar/alerta mais fortes.
- Padrões desligados: quem não mexer não percebe mudança.

### 5. Salvamento seguro
- **Backups datados rotativos** em `user://backups/` (mantém os
  5 mais novos), além da cópia `.bak` da v19.
- **Exportar save** para `airmech3d_save.txt` (texto com soma de
  verificação) e **importar** com validação e confirmação em
  dois cliques — arquivo inválido é recusado sem tocar no
  progresso, e importar guarda backup do atual antes.
- **Recuperação automática**: se o save principal corromper,
  tenta o `.bak` e depois o backup datado mais novo.

## Novidades da v20 (local — ainda não enviado)

Segunda passada de **melhoria do que já existe** (Edlu: "Faça
todos"), sem conteúdo novo: mesmos 9 mapas, 13 naves, 19 tropas,
17 skins, 7 chefes e modos. Progresso salvo preservado.

### 1. Gráficos da batalha
- **Nuvens** derivando ao fundo do céu, com cor por mapa (fumaça
  escura no Vulcão, brancas na Ilha); qualidade Baixa desliga.
- Explosão com **onda de choque** (anel expandindo) e **detritos**
  com gravidade; impacto com clarão curto; **anel de energia** na
  transformação nave/mech.
- Chão com detalhe fino, encosta íngreme em tom de pedra e
  cintilância na Neve/Orbital; água com segunda camada de
  ondulação e espuma nas cristas. Sol do céu mais definido,
  cores um pouco mais vivas e brilho (glow) reforçado na Alta.

### 2. Sons e música
- Efeitos com **harmônicos, envelope suave e ruído filtrado**
  (sem clique nem chiado), variação leve de altura nos tiros e
  explosões e **10 vozes** simultâneas (eram 6).
- Músicas em **estéreo** com melodia + harmonia + baixo alternado
  + bateria sintetizada (bumbo/chimbal) e vibrato leve.
- Ambientes em estéreo e mais ricos: **pássaros na Planície** e
  **lava borbulhando no Vulcão** (novos), gotas na chuva,
  gaivotas no mar, buzina na cidade, bipes na estação, assobio
  no vento. Volumes das opções continuam mandando.

### 3. Controles e câmera
- Nave/mech com **aceleração e freio suaves** (velocidade máxima
  igual), virada ajudada e altitude (W/S) sem tranco.
- Câmera **antecipa o movimento** (olha para onde você vai),
  centro suavizado exponencialmente e altura acompanhando a
  altitude da nave. Teclas e remap intactos; 2P idem.

### 4. Tutorial e ajuda
- **COMO JOGAR reescrito**: passo a passo da primeira partida,
  todos os modos explicados, chefes por onda, dicas de
  estratégia e números atuais.
- Dicas contextuais nas **3 primeiras batalhas** (com dica do
  modo: bandeira/defesa/sobrevivência/boss rush), desligáveis em
  **OPÇÕES → Dicas nas primeiras batalhas**.

### 5. Caça a bugs (achados e corrigidos)
- **35 erros "Lambda capture was freed" por sessão**: guardas das
  bases neutras, rastros de fogo/veneno dos chefes, números de
  dano e o sinal de qualidade usavam lambdas/timers que
  sobreviviam à troca de cena — agora usam métodos nomeados e
  tweens presos ao nó.
- **Erro de `look_at` fora da árvore** ao abrir a loja (vitrine)
  e no menu — trocado por `look_at_from_position`.
- **Qualidade Média não existia nas OPÇÕES** (o padrão aparecia
  como "Alta" e mexer pulava para Alta/Baixa) — agora
  Alta/Média/Baixa.
- Timers da tela de fim disparavam mesmo após sair da batalha —
  viraram tweens presos à cena.
- Warnings da malha de navegação (agent_height/climb) e prints
  de depuração removidos; texto "Sobrevivência — 10 ondas"
  virou "10 ondas + infinito".
- Runners antigos: v19 passa 67/67; o v18 falha só em
  expectativas da própria v18 (rodapé, selo NOVO aposentado na
  v19, saída em 2 cliques da v19) — não são bugs do jogo.

## Novidades da v19

Passada de **melhoria do que já existe**, a pedido do Edlu
("melhorar ou implementar as coisas que já tem no momento, não
quero criar algo novo por enquanto"). **Nada de conteúdo novo**:
mesmos 9 mapas, 13 naves, 19 tropas, 17 skins, 7 chefes e modos.
Progresso salvo preservado (formato compatível).

### 1. Equilíbrio (principais mudanças de números)

| Item | Antes | Agora |
| --- | --- | --- |
| Nave Mamute | 1800 moedas, HP +60%, dano +80% | **1600, HP +80%, dano +130%** (era dominada pelo Colosso) |
| Nave Colosso / Vespa / Libélula | 700 / 180 / 900 | 850 / 250 / 1050 |
| Fênix / Sentinela / Relâmpago / Fortaleza | regen 2, escudo 10%, cadência ×0,60, dano +30% | regen 2,5, escudo 15%, ×0,65, dano +45% |
| Atirador / Fogueteiro / Cerco / Lança-mísseis | dano 18/30/45/35 | dano 16/26/40/32 (cerco custa 65) |
| Muralha Móvel | 400 HP, custo 40, recarga 5 s | 330 HP, custo 45, recarga 6 s |
| Médico / Engenheiro | cura 8 (custo 30) / cura 4 | cura 7 (custo 35) / cura 5 |
| Bombardeiro / Caça / Drone | 50 HP dano 50 / 20 HP / 15 HP | 45 HP dano 44 / 24 HP / 18 HP |
| Antiaérea / Tanque Pesado / Lança-chamas / Robô | dano 25 / vel. 2,5 / dano 8 / 120 HP | dano 28 / vel. 2,8 / dano 7 / 110 HP |
| Atirador de Elite | 650 moedas | 600 moedas |
| Poderes | míssil 60, escudo cd 20 s, reparo +40 cd 25 s | míssil 65, escudo cd 18 s, reparo +55 cd 22 s |
| Chefes | Rainha 600 HP, Titã dano 40, Leviatã 900, Ômega escudo 200, Serpente 1100 | 700 HP, dano 36, 950, escudo 175, 1150 |
| Mapas 7/8/9 (IA) | spawn 4,0/3,5/3,0 s, HP ×1,75/×2,0/×2,25 | 4,25/3,75/3,25 s, HP ×1,65/×1,85/×2,05 |
| Melhorias permanentes | até 800/800/750 | até 950/950/820 (curva mais longa) |
| Recompensas | Boss Rush +1400 total, repetir missão +30, XP derrota 30, torreta 60 HP/dano 12 | +1200 total, +50, XP 40, torreta 55 HP/dano 11 |
| Energia | regen 1,2 + 0,6/base extra | regen 1,5 + 0,5/base extra |
| Vitória em mapa avançado/Difícil | sem bônus | +10 moedas por mapa (Mapa 9: +80), Difícil +40, Fácil −20; Difícil +30 XP |

### 2. IA mais inteligente

- A nave inimiga **defende a própria base** sob ataque, **recua
  para reparar** com pouca vida (volta só depois de recuperar —
  sem vai-e-vem), usa **míssil/escudo/reparo com critério**
  (reparo no recuo, escudo sob fogo, míssil em alvo valioso) e
  **captura bases** pontuando distância, neutralidade e fraqueza.
- Foco em **alvos de maior valor** (médico, artilharia, cerco,
  bombardeiro) e em quem está quase morto — na nave e nas tropas.
- **Composição situacional** da IA: mapa avançado libera tipos
  melhores, base sob ataque pede blindado, jogador voando pede
  antiaérea; **torretas** vão para a base ameaçada (não só a
  principal). Teto de tropas por dificuldade; Fácil continua
  sem poderes nem torretas.
- Tropas **não empilham**: faixa de formação própria, separação
  dos aliados, perseguição de alvo visível, tropa de tiro longo
  mantém distância e médico/engenheiro acompanham o aliado ferido.
- Ondas avançadas ganham variedade (drone, lança-granadas, robô,
  médico, tanque pesado, elite), quantidade com teto de 34 e
  chefe do ciclo infinito volta ~7% mais forte por volta.

### 3. Desempenho e fluidez

- Barra de HP das unidades só redesenha quando o preenchimento
  muda de pixel (antes: upload de textura por unidade a cada
  quadro — o maior peso da batalha cheia).
- "Base sob ataque" com cache de 0,25 s; HUD 10×/s e mini-mapa
  5×/s; limpeza de listas espaçada; visual de tropas/naves da IA
  a cada 2 quadros na qualidade Baixa.
- Partículas/clima um pouco mais leves em todas as qualidades,
  sombra com alcance menor (Alta 135, Média ortogonal 95) e
  números de dano simultâneos com teto por qualidade.

### 4. Qualidade de vida

- Loja **abre na última aba**; tela de modos **destaca o último
  modo jogado** com ★; sair de partida em andamento pede
  **confirmação em dois cliques**; tela de fim aceita
  **ENTER = jogar de novo** e **ESC = menu**.
- Loja mostra **"Faltam X moedas"**; cartas/poderes/torreta do
  HUD têm dica com custo e efeito ao passar o mouse.
- Salvamento com **cópia de segurança** (`.bak`): se o arquivo
  principal corromper, o jogo recupera o anterior.

### 5. Polimento dos modos

- Tela de fim mostra a **conta detalhada** das moedas e do XP
  (vitória, bases, bônus de mapa/dificuldade, ondas, chefes) —
  e o versus não esconde mais as moedas ganhas.
- Dificuldade efetiva (torneio/mapa personalizado) agora vale
  também para poderes, captura e torretas da IA.
- Selo "NOVO" aposentado (nada é novo na v19) e tutorial com os
  números atuais.

## Novidades da v18

Passada visual completa de interface, a pedido do Edlu ("melhorar o
layout, os botões, colocar uma cara de alto nível, mais
profissional"). **Sem mudar regras, preços, números ou modos** —
progresso preservado.

- **Sistema de design único** (`estilo_visual.gd`): paleta oficial,
  tipografia com hierarquia (título de tela dourado espaçado,
  cabeçalhos de seção com linhas, subtítulos cinza-azulados) e
  tema global cobrindo botões, painéis, textos, sliders de volume,
  barras de rolagem, menus suspensos e separadores.
- **Botões profissionais**: textura 9-slice gerada por código com
  degradê vertical, borda fina, brilho de vidro e sombra suave
  (dourada no hover); estados normal/hover/pressionado/desabilitado
  bem distintos e variantes por função — primário verde/dourado
  (JOGAR, COMPRAR, CONTINUAR), secundário neutro, dourado
  (EQUIPAR/equipado/selecionado), perigo vermelho discreto
  (SAIR, APAGAR, LIMPAR, RESTAURAR) e "pronto" ciano no HUD.
  Todo botão tem leve escala animada no hover/aperto e som discreto
  ao passar o mouse.
- **Painéis e cartões**: gradiente escuro, cantos arredondados,
  sombra, borda dourada fina com linha interna; cartão selecionado
  na vitrine da loja ganha borda dourada viva. Selos em pílula nos
  cartões: NOVO, POSSUÍDO/COMPRADA, EQUIPADO, CONQUISTA, NO DECK e
  nível das melhorias.
- **Menu principal recomposto**: título maior e espaçado com linha
  decorativa, JOGAR primário maior, botões entrando em cascata,
  cartão de perfil no canto (retrato da nave, moedas, patente e
  barra de XP) e rodapé de versão discreto.
- **HUD de batalha**: barra de energia arredondada com brilho que
  atravessa, cartas/poderes com borda ciano quando prontos e
  overlay de recarga que encolhe com o cooldown, placares em
  pílula escura legível sobre qualquer mapa, mini-mapa com fundo
  em degradê e pausa com entrada suave (fade + escala).
- **Transições**: fade rápido ao trocar de tela e na abertura do
  jogo; painel de configurações da pausa também entra com fade.

## Novidades da v17

Mapa novo, tropas, bandeira 2P e skins animadas. Progresso
preservado; preços das tropas/skins novas são chute inicial.

- **Mapa 9 — Ilha Tropical**: areia clara com manchas de grama,
  mar azul ao redor com ondas animadas e espuma na praia,
  palmeiras, farol com luz girando, barcos encalhados e conchas,
  tudo por código; clima de brisa com gaivotas voando, música
  própria leve e praiana ("Brisa da Ilha") e ambiente de ondas
  do mar. Desbloqueia ao vencer a Cidade em Ruínas; IA com spawn
  a cada 3 s e +125% de HP (a mais forte da campanha). A General
  Vermelha foge para a ilha e o final da campanha passa para o
  Mapa 9 ("as nove terras estão livres"). "Explorador" agora pede
  os 9 mapas (quem já tinha mantém). O editor de mapa ganha o
  tema Ilha. Totais: 9 mapas.
- **Novas tropas** (total 19 tropas): **Atirador de Elite** (650
  moedas: HP 40, dano 35, alcance 16, vel 4, cooldown 3 s, custo
  $45 de energia; tiro certeiro de longe com rifle longo, mira
  brilhante e som próprio) e **Muralha Móvel** (500 moedas:
  HP 400, sem ataque, vel 2, cooldown 5 s, custo $40; parede
  blindada gigante que avança na frente do grupo absorvendo o
  dano — tropas inimigas miram nela primeiro — com clangor
  metálico ao apanhar). Terrestres, no Hangar após a compra,
  deck máximo continua 3.
- **Captura a Bandeira 2P**: dois botões novos nos modos —
  "BANDEIRA — 2 JOGADORES" (cooperativo: P1+P2 defendem a base
  esquerda juntos e capturam a bandeira da IA) e "BANDEIRA
  VERSUS 2P" (P1 esquerda × P2 direita, cada um com sua bandeira,
  primeiro a 3 pontos). Controles 2P de sempre (P1 WASD+ESPAÇO,
  P2 setas+ENTER), HUD com placar para os dois e tela de fim
  mostrando os dois jogadores. As regras da bandeira (só o mech
  pega, 30% mais lento carregando, caída/devolvida, renascimento
  em 3 s) valem nos três formatos; "Jogar novamente" repete o
  mesmo formato.
- **Novas skins animadas** (total 17 skins: 14 compráveis + 3 por
  conquista): **Fogo** (500 moedas: laranja/vermelho pulsante com
  chamas subindo pela nave), **Gelo** (500 moedas: azul claro com
  cristais brilhando nas asas) e **Arco-Íris** (800 moedas: cores
  girando pelo espectro). Efeitos por código, visíveis na batalha,
  na vitrine 3D da loja e no retrato do HUD.

## Novidades da v16

Chefes, naves, modo novo, editor avançado e sons. Progresso
preservado; preços das naves novas são chute inicial.

- **Novos chefes** (total 7): **Serpente de Lava** (HP 1100, onda
  35 da Sobrevivência) — serpente segmentada laranja/vermelha que
  ondula e deixa rastro de fogo no chão por onde passa (dura 5 s,
  queima 8 HP/s quem pisar; só unidades terrestres do jogador);
  **Rainha do Gelo** (HP 1300, onda 40) — azul cristalina com
  coroa de gelo, a cada 8 s solta uma onda de gelo que congela
  por 2 s as unidades do jogador num raio de 12 m (não andam nem
  atiram, com bloco de gelo visível). Depois da onda 40 o ciclo
  alterna os 7 chefes a cada 5 ondas; na Defesa da Base os chefes
  a cada 5 ondas também ciclam os 7.
- **Boss Rush com 7 chefes**: +100 moedas por chefe e +700 extras
  ao vencer todos (total +1400). "Caçador de Chefes Lendário" e
  "Exterminador de Chefes" agora pedem os 7 (quem já tinha
  mantém).
- **Novas naves** (total 13 naves, 17 tropas): **Condor** (1100
  moedas: dano +30%, HP +20%, velocidade −10%, equilibrada e
  forte, pontas de asa levantadas e cauda em leque) e **Arraia**
  (1400 moedas: HP +40%, velocidade −20%, tiro em área de 3,5 m
  ao redor do alvo, achatada com cauda longa). Aparecem na loja
  com vitrine 3D e no Hangar (clicar equipa). "Colecionador
  Supremo" agora pede as 13 naves (quem já tinha mantém).
- **Modo Captura a Bandeira** (botão nos modos): cada base
  principal tem uma bandeira; só o mech pega a bandeira inimiga
  passando por cima, pode transformar e voar com ela (30% mais
  lento carregando) e entrega na própria base para marcar ponto;
  primeiro a 3 pontos vence (+150 moedas; derrota +25). Se o
  carregador morrer, a bandeira cai no chão: o dono devolve
  tocando nela e o inimigo pode pegar de novo. A IA tenta
  capturar a sua bandeira, devolver a dela, interceptar quem
  carrega e defender. HUD com placar e seta/distância para a
  bandeira inimiga. Tropas e bases neutras como na batalha
  normal; as bases principais são pontos de entrega (não caem)
  e as naves renascem na própria base 3 s após morrer.
- **Editor de mapa avançado**: além de tema, neutras, dificuldade
  e colina, dá para clicar no mapa do editor e colocar
  decorações — árvore, pedra, prédio, lago e poste (até 80, só
  visuais, sem colisão) — com APAGAR (clica na decoração) e
  LIMPAR TUDO. As decorações aparecem na batalha do mapa
  personalizado. Salva em 3 slots (SALVAR 1/2/3 e CARREGAR
  1/2/3); o save antigo de 1 slot vira o slot 1.
- **Sons novos** (tudo sintetizado por código, sem arquivos):
  efeitos próprios por unidade (tiro pesado do tanque, explosão
  da granada no impacto, golpe do robô, cura do médico,
  congelamento da Rainha do Gelo, fogo da Serpente, pegar/entregar
  bandeira), poderes mais marcantes (míssil, escudo e reparo),
  música nova para Torneio ("Arena do Torneio"), Defesa da Base
  ("Muralha Final") e Captura a Bandeira ("Corrida da Bandeira"),
  e ambiente em loop suave por mapa: chuva no Pântano/Selva,
  vento no Deserto/Neve, cidade distante na Cidade em Ruínas e
  zumbido da estação na Estação Orbital. Volume de música/efeitos
  das opções continua valendo; o ambiente segue o de efeitos.

## Novidades da v15

Câmera, clima, vitrine e conteúdo novo. Progresso preservado;
preços das tropas novas são chute inicial.

- **Câmera cinematográfica** (só visual): abertura da batalha com
  voo rápido sobre o mapa (~2 s na Alta, ~1,5 s na Média, desligado
  na Baixa), pulável com qualquer tecla ou clique; zoom dramático
  curto quando um chefe cai; câmera lenta breve no golpe final que
  destrói a base inimiga ou vence o Boss Rush (0,3× por 1,5 s na
  Alta; reduzida na Média/Baixa). Nunca trava o jogo ao pular.
- **Clima mais forte** (só visual): chuva forte com respingos no
  chão no Pântano e na Selva; neve com flocos maiores e acúmulo
  branco nas decorações; tempestade de areia com névoa alaranjada e
  partículas horizontais no Deserto; relâmpagos ocasionais com
  clarão e trovão sintetizado no Pântano; brasas subindo no Vulcão;
  poeira urbana na Cidade. Não muda visão, alcance nem IA;
  qualidade Baixa reduz/desliga.
- **Vitrine 3D na loja**: painel com o modelo 3D da nave girando
  devagar (SubViewport por código). Botão "VER NA VITRINE" em cada
  nave/skin; skin selecionada aparece aplicada na nave equipada
  (inclusive skins de conquista trancadas). Comprar/equipar também
  atualiza a vitrine. Abas e rolagem continuam funcionando em
  1152x648.
- **Mapa 8 — Cidade em Ruínas**: ruas de asfalto com faixas,
  prédios quebrados, postes, escombros e carros queimados por
  código; poeira e música própria tensa ("Sirenes da Cidade").
  Desbloqueia ao vencer a Estação Orbital; IA com spawn a cada
  3,5 s e +100% de HP (a mais forte). A General Vermelha se refugia
  na cidade e o final da campanha passa para o Mapa 8 ("as oito
  terras estão livres"). "Explorador" agora pede os 8 mapas (quem
  já tinha mantém).
- **Novas tropas**: Robô de Assalto (700 moedas: HP 120, dano 18
  corpo a corpo, alcance 2, vel 6, cooldown 4 s, custo $50) e
  Lança-granadas (550 moedas: HP 55, dano 15 em área de 4 m,
  alcance 9, vel 4, cooldown 3 s, custo $45). Terrestres, no Hangar
  após a compra, deck máximo continua 3. Totais: 11 naves,
  17 tropas, 8 mapas.
- **Missões da História, capítulos 6–10**: Cap. 6 "Maré Alta"
  (Selva: capture 3 bases neutras — o capítulo tem 3 neutras
  próprias), Cap. 7 "Noite sem Fim" (Pântano: sobreviva 4 min),
  Cap. 8 "Duelo Orbital" (Estação Orbital: destrua 25 tropas),
  Cap. 9 "O Cerco" (Cidade: derrote a Rainha da Colmeia) e
  Cap. 10 "A Última Batalha" (Cidade: capture todas as neutras
  antes de destruir a base inimiga). Desbloqueio sequencial,
  +150 na primeira vitória / +30 ao repetir, diálogo antes/depois
  e objetivo no HUD.
- **Defesa da Base 2P cooperativo**: botão "DEFESA DA BASE —
  2 JOGADORES" nos modos; P1 e P2 defendem juntos (controles 2P de
  sempre), energia e moedas compartilhadas, recorde 2P separado no
  config e tela de fim mostrando os dois jogadores.
- **Conquistas novas** (+50 moedas cada; total 22): Defensor
  Lendário (chegar à onda 15 na Defesa, 1P ou 2P), Historiador
  (completar os 10 capítulos), Colecionador Supremo (ter as
  11 naves, retroativa) e Guardião da Cidade (vencer o Mapa 8).
- **Telas**: modos em duas colunas (mapas × modos especiais) e
  missões em duas colunas de 5 capítulos, cabendo em 1152x648;
  editor com os 8 temas; página do portfólio atualizada para a v15
  (envio separado, após aprovação).

## Novidades da v14

Segunda passada **puramente visual**, sem mudar nenhuma regra,
preço, HP, dano, cooldown, recompensa ou desbloqueio. Progresso
preservado.

- **Animações das unidades**: nave inclina ao virar/acelerar/frear
  e balança em voo parado; mech anda mexendo pernas e braços, com
  quique do corpo; infantaria marcha com passo, veículos balançam
  o corpo e a torre, voadores balançam em voo (rotor/hélice/
  turbina já giravam); chefes pulsam/respiram e o Leviatã mexe os
  tentáculos em dois eixos; transformação nave ↔ mech mostra os
  dois visuais com painéis se abrindo/fechando (mesmo tempo de
  sempre, sem travar o controle além do que já existia).
- **Água e terreno**: lagos e rios brilhantes com ondulação
  animada por shader na Planície, Selva e Pântano (poças maiores),
  lago congelado brilhante com fissuras na Neve e margens de
  areia/pedra/neve ao redor; textura procedural desenhada no chão
  de cada mapa (manchas e grão por código, sem imagem externa);
  estradas com faixas laterais e linha central tracejada. Tudo só
  visual: sem colisão nova e sem mudar onde as unidades andam nem
  o caminho das tropas (a água fica fora da malha de navegação).
- **HUD mais bonito**: barra de energia em degradê com brilho que
  pulsa quando cheia, retrato desenhado da nave equipada com a
  skin atual (Neon/Camuflagem/Galáxia animadas também no retrato),
  botões do deck com miniatura desenhada de cada tropa, barra de
  HP do chefe em degradê com ícone de caveira e avisos de
  conquista/patente em painel dourado que desliza para entrar e
  sair acima dos poderes, sem cobrir os botões do deck.
- **Telas de fim caprichadas**: vitória com confete caindo,
  troféu desenhado com brilho girando e estatísticas entrando uma
  a uma com barras animadas; derrota com fundo escurecendo devagar
  e título dramático; empate do torneio versus com visual próprio
  (azul × vermelho e balança equilibrada). Textos, números e
  botões iguais e clicáveis.
- **Ciclo dia e noite**: na batalha a luz muda devagar — manhã,
  tarde, entardecer com sol laranja, noite com céu escuro,
  estrelas, luzes das bases/postes acesas e faróis das unidades,
  depois amanhece; ciclo completo de ~4 minutos, só visual (não
  muda visão, alcance nem IA). Na Estação Orbital o ciclo é de luz
  da estação (claro → penumbra → luzes de emergência avermelhadas).
  Qualidade Baixa usa ciclo simplificado (só uma oscilação discreta
  da energia do sol, sem céu noturno/estrelas/faróis fortes).

## Novidades da v13

Passada **puramente visual** (layout/gráficos), sem mudar nenhuma
regra, preço, HP, dano ou número de gameplay. Progresso preservado.

- **Cenário e iluminação**: sombras dinâmicas de verdade
  (DirectionalLight3D; qualidade Baixa desliga), sol com cor/ângulo
  por mapa (manhã na Planície, entardecer no Deserto, luz fria na
  Neve, brasa no Vulcão, verde no Pântano/Selva e branco-azulado na
  Estação Orbital), céu procedural em degradê, névoa de distância
  suave por mapa (Pântano sem clarear demais), brilho (glow) e
  ajuste de cor na qualidade Alta, o dobro de decorações na Alta
  (52, com rotação/escala variadas e objetos novos: arbustos,
  flores, cogumelos do pântano, caixas da estação) e postes de luz
  ao longo das estradas.
- **Naves e tropas detalhadas**: nave com nariz, cockpit de vidro,
  pontas de asa, leme, canhões laterais, carcaças de motor com
  chama e luzes de navegação piscando (vermelha/verde/branca);
  mech com ombreiras, mochila propulsora, visor brilhante e núcleo
  no peito; infantaria com capacete do time, visor, mochila,
  ombreiras e botas; veículos com esteiras, rodas, placas, faróis
  e antena; Drone com pás girando, Bombardeiro com hélices girando
  e Caça com turbina/chama de jato; guardas com escudo e pluma;
  torretas com anel de luz, placas e antena; chefes com placas,
  pods e coroa de antenas (mesmo tamanho/HP). Cor do time bem
  visível em tudo.
- **Efeitos de batalha**: explosões em camadas (fogo + fumaça +
  faíscas + clarão de luz), rastro de fogo atrás da nave em voo
  (mais forte ao acelerar), tremida de tela curta quando um chefe
  cai, uma base é destruída ou a base do jogador toma dano pesado,
  clarão no cano e recuo visual ao atirar, fumaça em unidades com
  HP baixo e projéteis alongados com halo. Qualidade Baixa usa
  menos partículas, sem sombras e menos decorações.
- **Telas e menus**: fundo animado no menu (nuvens e estrelas se
  movendo + silhueta de montanhas, por código), botões com brilho
  ao passar o mouse e ícones desenhados por código (jogar, loja,
  conquistas, opções e demais ações), painéis com moldura dupla
  dourada, título com brilho pulsante, fundos em degradê com
  silhueta nas telas 2D e mini-mapa com grade/estradas/anel nas
  bases. Textos e navegação iguais; a tela de modos continua
  cabendo em 1152x648 com todos os botões clicáveis.
- **Bases mais bonitas**: plataforma em camadas com anel de luz da
  cor do time, torre central com janelas luminosas e núcleo de
  energia, antena com luz piscando, bandeira tremulando, painéis
  laterais, postes de luz e holofotes; base neutra cinza com luz
  branca; captura muda luzes/bandeira na hora e mostra feixe de
  captura; base destruída explode, apaga e entorta. Barra de HP e
  raio de captura iguais.

## Novidades da v12

- **Mapa 7 - Estação Orbital**: novo tema de campanha — chão de
  metal escuro com luzes de pista, torres de antena e painéis
  solares por código, céu estrelado com planeta com anel ao fundo,
  clima de chuva de meteoros e música própria (eletrônica lenta,
  "Órbita"). Desbloqueia ao vencer o Mapa 6 - Pântano; IA com
  spawn a cada 4 s e +75% de HP (a mais forte da campanha). A
  história ganha a fala da General fugindo para a estação orbital
  e o final da campanha passa a ser ao vencer o Mapa 7 ("as sete
  terras — e o céu — estão livres"). Totais: 7 mapas. A conquista
  "Explorador" agora pede os 7 mapas (quem já tinha mantém).
- **Novas naves**: Libélula (900 moedas: vel +70%, HP −40%, dano
  −20%, ataque rapidíssimo — metralhadora voadora) e Mamute (1800
  moedas: dano +80%, HP +60%, vel −50%, ataque lento e
  devastador). Os nomes "Vespa"/"Colosso" já existiam na loja
  desde a v2, então as novas ganharam nomes próprios. Totais: 11
  naves, 15 tropas. Preços são chute inicial — a testar jogando.
- **Modo Defesa da Base**: defender só a base da esquerda contra
  ondas cada vez mais fortes vindas da direita (sem base inimiga
  para atacar). Cada onda vencida paga +20 moedas; a cada 5 ondas
  vem um chefe (ciclo dos 5). O jogo acaba quando a base cai; a
  tela de fim mostra ondas sobrevividas, moedas ganhas e o
  recorde local (salvo no config). As bases neutras existem e
  podem ser capturadas para gerar energia extra.
- **Missões da História**: 5 capítulos jogáveis com objetivo
  próprio e diálogo curto antes/depois (Comandante Azul × General
  Vermelha): Cap. 1 "Primeiro Contato" (Planície: capture 2 bases
  neutras), Cap. 2 "Cerco no Deserto" (Deserto: destrua 15 tropas
  inimigas), Cap. 3 "Frio e Fogo" (Neve: sobreviva 3 minutos),
  Cap. 4 "A Fúria do Vulcão" (Vulcão: derrote o Destruidor) e
  Cap. 5 "O Último Bastião" (Pântano: capture todas as neutras
  antes de destruir a base inimiga). Capítulos desbloqueiam em
  sequência; primeira vitória +150 moedas, repetir +30. O HUD
  mostra o objetivo e o progresso; falhar mostra o motivo e
  permite tentar de novo.
- **Página do portfólio atualizada** (repo portfolio_pessoal,
  envio separado): números da v12 (11 naves / 15 tropas / 7 mapas
  / 18 conquistas), Defesa da Base e Missões da História nos
  modos, Libélula e Mamute nas naves, Mapa 7 nos mapas, os 5
  chefes e selo V12 no hero.

## Novidades da v11


- **Novos chefes**: Leviatã do Pântano (HP 900, onda 25 do
  Sobrevivência: a cada 6 s solta uma nuvem de veneno que causa
  5 de dano/s por 4 s em quem estiver no raio de 10 m; visual
  verde-pântano com tentáculos que balançam) e Núcleo Ômega
  (HP 1500, onda 30: escudo regenerativo que absorve 200 de dano
  e volta inteiro após 8 s sem tomar dano; invoca 2 soldados a
  cada 10 s; visual de esfera de energia roxa com bolha de escudo).
  Depois da onda 30, o ciclo alterna os 5 chefes a cada 5 ondas.
  Totais: 5 chefes.
- **Boss Rush com 5 chefes**: Destruidor → Rainha da Colmeia →
  Titã de Aço → Leviatã do Pântano → Núcleo Ômega, +100 moedas por
  chefe e +500 extras ao vencer todos (antes eram +300 por 3). A
  conquista "Caçador de Chefes Lendário" passa a pedir os 5 chefes
  (quem já tinha mantém).
- **Novas tropas**: Antiaérea (600 moedas: HP 60, dano 25 só contra
  unidades voadoras — nave no ar e tropas que voam; ignora alvos
  terrestres e bases; alcance 12, vel 4, cd 3 s, custo $40) e
  Médico de Combate (500 moedas: HP 50, sem ataque, cura 8 HP/s
  das tropas e naves aliadas num raio de 6 m; vel 5, cd 2 s, custo
  $30). As duas são terrestres e aparecem no Hangar após a compra
  (deck máximo continua 3). Totais: 9 naves, 15 tropas. Preços são
  chute inicial — a testar jogando.
- **Novas skins animadas** (compráveis, efeito por código na nave):
  Neon (400 moedas: brilho pulsante ciano ↔ magenta), Camuflagem
  (300 moedas: tons de verde alternando devagar) e Galáxia (600
  moedas: roxo escuro com estrelas cintilantes). Totais: 14 skins
  (11 compráveis + 3 por conquista).
- **Conquistas novas** (+50 moedas cada; total: 18): Colecionador
  (ter 5 naves — retroativa para quem já tem; a antiga de 3 naves
  virou "Colecionador Iniciante"), Guardião (vencer a
  Sobrevivência 2P cooperativo), Rei do Torneio 2P (vencer o
  torneio versus) e Exterminador de Chefes (derrotar os 5 chefes
  diferentes em qualquer modo).
- **Torneio versus 2P**: novo modo na tela de modos — melhor de 3
  partidas versus no mesmo PC (P1 à esquerda, P2 à direita).
  Intervalo entre as partidas com o placar ("P1 1 × 0 P2 — partida
  2 de até 3"), CONTINUAR e DESISTIR. Quem vencer 2 partidas é
  campeão: tela de fim com o campeão e o placar final, +200 moedas
  para a conta (compartilhada) e a conquista "Rei do Torneio 2P".
  Empate (as duas bases destruídas juntas) não conta ponto e a
  partida se repete. Sessão só: desistir ou fechar encerra sem
  prêmio.

## Novidades da v10

- **Mapa 6 - Pântano**: novo tema de campanha — verde escuro, névoa
  baixa, poças d'água com brilho, árvores retorcidas e ruínas
  afundadas; clima de chuva fina e tema musical próprio, lento e
  misterioso ("Névoa do Pântano"). Desbloqueia ao vencer o Mapa 5 -
  Selva; IA com spawn a cada 4,5 s e +50% de HP (o mais forte da
  campanha). A história ganha uma fala antes do Pântano (a General se
  esconde no pântano) e o final da campanha passa a ser ao vencer o
  Mapa 6 ("as seis terras estão livres"). Totais: 6 mapas.
- **Modo Boss Rush**: só chefes, um atrás do outro — Destruidor,
  Rainha da Colmeia e Titã de Aço — na arena da Planície, sem bases
  neutras. Entre as lutas, 10 s de preparo e a nave recupera +50% do
  HP máx. Cada chefe dá +100 moedas; vencer os 3 paga +300 extras e
  a conquista nova "Caçador de Chefes Lendário" (+50 moedas; total de
  conquistas: 14). A derrota em qualquer chefe encerra mostrando até
  onde chegou.
- **Novas naves**: Relâmpago (1200 moedas: vel +90%, HP −30%, dano
  +10%, ataque rápido) e Fortaleza (1500 moedas: HP +150%, dano +30%,
  vel −60%, muito lenta e resistente). As duas aparecem no Hangar após
  a compra. Totais: 9 naves, 13 tropas, 11 skins, 6 mapas. Preços são
  chute inicial — a testar jogando.
- **Sobrevivência 2P cooperativo**: o Sobrevivência ganha a opção de
  2 jogadores no mesmo PC — P1 (WASD+ESPAÇO+1/2/3+Q/E/F) e P2
  (setas+ENTER+7/8/9+vírgula/ponto/barra) defendem juntos a base da
  esquerda contra as ondas; energia e moedas compartilhadas; cada um
  com sua nave e HP próprio; a câmera afasta para caber os dois.
  Vitória na onda 10 como no 1P, com a tela de fim mostrando os dois
  e quem deu mais dano. O Sobrevivência 1P não muda.

## Novidades da v9

- **Modo torneio / liga**: uma sequência de 5 batalhas contra a IA com
  dificuldade crescente (rodada 1 Fácil no Mapa 1 - Planície, rodada 2
  Normal no Mapa 2 - Deserto, rodada 3 Normal no Mapa 3 - Neve, rodada
  4 Difícil no Mapa 4 - Vulcão, rodada 5 Difícil no Mapa 5 - Selva),
  com a nave e as melhorias do jogador valendo em todas. Entre as
  rodadas, a tela de intervalo mostra o placar (rodada atual, vitórias)
  e o próximo adversário/mapa, com botões CONTINUAR e DESISTIR. Perder
  uma rodada encerra o torneio (a tela de fim mostra até onde chegou).
  Vencer as 5 paga +500 moedas e a conquista nova "Campeão do Torneio"
  (+50 moedas; total de conquistas: 13). O torneio é numa sessão só:
  desistir ou fechar o jogo encerra sem prêmio.
- **Novas tropas terrestres**: Tanque Pesado (500 moedas: HP 180, dano
  20, alcance 4, vel 2,5, cd 6 s — muito resistente, lento) e
  Lança-chamas (400 moedas: HP 45, dano 8 por 0,5 s em área de 3 m à
  frente, alcance 5, vel 5, cd 1 s — ótimo contra grupos de tropas
  fracas). As duas andam no chão e aparecem no Hangar após a compra
  (o deck continua com no máximo 3). Totais: 7 naves, 13 tropas,
  11 skins, 5 mapas. Preços são chute inicial — a testar jogando.
- **Skins desbloqueáveis por conquista**: 3 skins novas que NÃO são
  compradas — desbloqueiam ao completar conquistas e aparecem na aba
  SKINS da loja marcadas como "Desbloqueada por conquista": "Caçador"
  (preto/dourado, ao derrotar o Destruidor), "Lenda Viva"
  (branco/prateado, ao chegar à patente Lenda) e "Campeão" (azul royal
  com dourado, ao vencer o Torneio). A skin aparece trancada na loja
  com o requisito escrito até a conquista ser cumprida; depois, é só
  equipar (sem custo). Quem já cumpriu a conquista antes da v9 ganha
  a skin na hora ao abrir a loja.
- **Editor de mapa**: monte um mapa personalizado escolhendo tema
  (Planície, Deserto, Neve, Vulcão, Selva), número de bases neutras
  (0, 2 ou 4), dificuldade da IA (Fácil/Normal/Difícil) e se tem Rei
  da Colina (sim/não — a colina central entra no lugar das neutras
  do meio quando ativada). O botão JOGAR abre a batalha nesse mapa
  contra a IA; SALVAR guarda 1 slot (persistido no config) e
  CARREGAR traz o mapa salvo de volta. Vitórias no mapa personalizado
  contam para as estatísticas e pagam moedas como uma Batalha Rápida,
  mas não desbloqueiam mapas da campanha nem contam para a história.

## Novidades da v8

- **Modo Rei da Colina**: uma base central neutra fortificada (HP 200)
  no meio do mapa. Quem capturar e segurar por 60 s acumulados vence,
  sem precisar destruir a base inimiga. A barra no topo mostra o tempo
  dos dois lados ("COLINA • AZUL 32s × VERMELHO 18s"); se o outro lado
  recapturar, o tempo dele passa a contar e o do primeiro congela (não
  zera). Vale para 1P contra a IA e para o versus 2P. Vitória +100 moedas.
- **Patente e nível do jogador**: XP por partida, persistido no config
  (vitória +100, derrota +30, onda sobrevivida +10, base neutra
  capturada +15, chefe derrotado +150). Patentes: Recruta (0), Soldado
  (300), Cabo (700), Sargento (1300), Capitão (2200), Major (3500),
  Coronel (5500), Comandante (8500), Lenda (13000). Ao subir de patente,
  +100 moedas e aviso dourado. A patente aparece no menu (abaixo das
  moedas) e na tela de fim com a barra de XP.
- **Modo treino / sandbox**: mapa aberto da Planície, sem inimigo e sem
  derrota: energia infinita, tropas e poderes sem cooldown, botões para
  invocar tropas inimigas de teste (um de cada tipo, incluindo o
  Destruidor) e para resetar o mapa, com dicas de controles na tela.
  Sair volta ao menu sem contar estatísticas nem dar moedas/XP.
- **Novos chefes no Sobrevivência**: "Rainha da Colmeia" na onda 15
  (HP 600, rápida, invoca 3 drones a cada 15 s, visual roxo) e "Titã de
  Aço" na onda 20 (HP 1200, muito lento, dano 40, resistente a míssil —
  o míssil dá metade do dano nele, visual grande cinza/laranja). Depois
  da 20, os chefes repetem a cada 5 ondas (Destruidor 25, Rainha 30,
  Titã 35...). Cada chefe tem barra de HP com nome no topo e som de
  chefe ao aparecer. Derrotar a Rainha e o Titã desbloqueia 2 conquistas
  novas ("Caçador da Rainha" e "Destruidor de Titãs", +50 moedas cada;
  total de conquistas: 12).
- **Mini-mapa clicável**: clicar no mini-mapa move a câmera para aquele
  ponto na hora (transição rápida de ~0,3 s). O clique não dispara
  tropas nem poderes — só move a câmera. Funciona em todos os modos.
- **Correções**: a conquista de derrotar chefe nem sempre desbloqueava
  (o chefe liberado virava `null` antes da onda fechar — agora a onda
  de chefe conta ao fechar); projéteis de uma unidade que morre no
  meio do voo não geram mais erro de tipo (a fonte é validada antes
  do dano); a tela de modos não estourava mais a janela em 1152x648
  com todos os mapas desbloqueados (botões mais compactos).

## Novidades da v7

- **Versus 2 jogadores local**: P1 à esquerda (WASD + ESPAÇO + 1/2/3 +
  Q/E/F), P2 à direita (setas + ENTER + 7/8/9 + vírgula/ponto/barra);
  neutras sem guardas, câmera dinâmica, fim com o vencedor.
- **Campanha com história**: diálogos com Comandante Azul e General
  Vermelha antes de cada mapa e final ao vencer o Mapa 5.
- **Desafios semanais**: rotação por semana, com progresso e recompensa.
- **Opções**: remap de 11 teclas do P1, volume da música e dos efeitos,
  qualidade.
- **Mais conteúdo**: tropas voadoras Bombardeiro (600) e Caça (450).
  Total: 7 naves, 11 tropas, 8 skins, 5 mapas.

## Novidades da v6

- **10 conquistas** (+50 moedas cada, +100 a Magnata) com aviso na tela.
- **Melhorias permanentes da nave**: Blindagem, Canhões e Reator, 5 níveis.
- **Torretas**: 40 de energia, máx. 2 por base.
- **2P cooperativo**: P1 e P2 juntos contra a IA.
- **Clima e música por mapa**.

## Novidades da v5 (resto)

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
  + chefe Destruidor na onda 10, depois infinito com Rainha na 15 e
  Titã na 20), Rei da Colina (1P ou versus 2P) e Treino (sandbox).
  Na tela de modos dá para escolher a dificuldade da IA.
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
| `estilo_visual.gd` | tema v13: moldura dourada dupla, fundos em degradê e ícones por código |
| `fundo_menu.gd` | fundo animado do menu v13: nuvens, estrelas e silhueta por código |
| `teste_airmech3d.gd` | teste automatizado v1 (cliques reais + prints) |
| `teste_airmech3d_v2.gd` | teste automatizado v2 (loja, mapas, desbloqueio) |
| `teste_airmech3d_v3.gd` | teste automatizado v3 (lado, mech, sobrevivência, loja, dificuldade) |
| `teste_airmech3d_v4.gd` | teste automatizado v4 (zoom do mech, sons, missões, Vulcão, Fênix) |
| `teste_airmech3d_v5.gd` | teste automatizado v5 (números de dano, impacto, zoom 0,87) |
| `teste_airmech3d_v6.gd` | teste automatizado v6 (conquistas, melhorias, torretas, co-op, clima/música) |
| `teste_airmech3d_v7.gd` | teste automatizado v7 (versus, história, desafios semanais, opções, Bombardeiro/Caça) + regressão v6/v5 |
| `teste_airmech3d_v8.gd` | teste automatizado v8 (Rei da Colina, patente, treino, Rainha/Titã, mini-mapa clicável) + regressão v7/v6 |
| `teste_airmech3d_v12.gd` | teste automatizado v12 (Mapa 7 Estação Orbital, Libélula/Mamute, Defesa da Base, Missões da História) + regressão v11/v10 |
| `teste_airmech3d_v13.gd` | teste automatizado v13 (visual: sombras/céu/névoa por mapa e qualidade, modelos detalhados, efeitos, menu/modos/loja, bases e captura) + regressão |
| `torneio.gd` / `torneio.tscn` | tela de intervalo do torneio (placar, próximo adversário, CONTINUAR/DESISTIR) |
| `editor.gd` / `editor.tscn` | editor de mapa personalizado (tema, neutras, dificuldade, colina, salvar/carregar) |

## Teste

```sh
xvfb-run -a Godot_v4.6-stable_linux.x86_64 --path . --resolution 1152x648 \
  --script res://teste_airmech3d_v13.gd -- --res=1152x648
xvfb-run -a Godot_v4.6-stable_linux.x86_64 --path . --resolution 1600x900 \
  --script res://teste_airmech3d_v13.gd -- --res=1600x900
xvfb-run -a Godot_v4.6-stable_linux.x86_64 --path . --resolution 1152x648 \
  --script res://teste_airmech3d_v8.gd -- --res=1152x648
```

Prints em `~/workspace/airmech3d-prints/` (os da v13 têm sufixo `-v13`).
Nota: o nome da foto usa o tamanho real da imagem renderizada — em
1600x900 o arquivo sai como `...-1600x900-v13.png` (o visible rect do
root fica no tamanho-base do projeto, 1152x648).

## Ideias para a v14

- Ranking (placar local de vitórias/ondas).
- Mais mapas e chefes.
- Música de fundo e gravação de gameplay real.
