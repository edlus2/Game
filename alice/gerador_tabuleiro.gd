extends RefCounted

## Gerador de tabuleiro em grade com ramificações (grafo, não corrente).
## As casas ficam numa grade e se ligam por uma árvore geradora
## aleatória (todas alcançáveis) mais ligações extras, então algumas
## casas têm mais de uma saída — como pediu o Edlu. A geração usa
## semente fixa, então o mesmo tabuleiro sai igual toda vez que o
## jogador entra nele (importante para voltar da luta/loja).
##
## Uso:
##   var grafo = GeradorTabuleiro.gerar(10, 5, Vector2(102, 96), Vector2(66, 92), 1000)
##   grafo["posicoes"]  -> {id: Vector2} centro de cada casa
##   grafo["conexoes"]  -> {id: {"dir": vizinho, "esq": ..., "cima": ..., "baixo": ...}}
##   grafo["arestas"]   -> [[a, b], ...] pares de casas ligadas (para desenhar o caminho)
##   GeradorTabuleiro.distancias(conexoes, origem) -> {id: passos} (BFS)

const PROBABILIDADE_RAMO := 0.22


static func gerar(cols: int, linhas: int, celula: Vector2, origem: Vector2, semente: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = semente
	var total := cols * linhas

	# Posição (centro) de cada casa na grade.
	var posicoes := {}
	for linha in range(linhas):
		for col in range(cols):
			var id := linha * cols + col + 1
			posicoes[id] = origem + Vector2(col * celula.x, linha * celula.y)

	# Vizinhos de grade de cada célula.
	var vizinhos := {}
	for linha in range(linhas):
		for col in range(cols):
			var id := linha * cols + col + 1
			var lista: Array = []
			if col + 1 < cols:
				lista.append(id + 1)
			if col - 1 >= 0:
				lista.append(id - 1)
			if linha + 1 < linhas:
				lista.append(id + cols)
			if linha - 1 >= 0:
				lista.append(id - cols)
			vizinhos[id] = lista

	# Árvore geradora aleatória (Prim): começa numa célula sorteada e
	# vai ligando células novas até todas estarem no tabuleiro.
	var na_arvore := {}
	var arestas: Array = []
	var inicio := rng.randi_range(1, total)
	na_arvore[inicio] = true
	var fronteira: Array = []
	for v in vizinhos[inicio]:
		fronteira.append([inicio, v])
	while na_arvore.size() < total:
		if fronteira.is_empty():
			break
		var indice := rng.randi_range(0, fronteira.size() - 1)
		var aresta: Array = fronteira[indice]
		fronteira.remove_at(indice)
		var novo: int = aresta[1]
		if na_arvore.has(novo):
			continue
		arestas.append(aresta)
		na_arvore[novo] = true
		for v in vizinhos[novo]:
			if not na_arvore.has(v):
				fronteira.append([novo, v])

	# Ligações extras (ramos): algumas casas ganham mais de uma saída.
	var ligadas := {}
	for a in arestas:
		ligadas[_chave_aresta(a[0], a[1])] = true
	for id in range(1, total + 1):
		for v in vizinhos[id]:
			var chave := _chave_aresta(id, v)
			if ligadas.has(chave):
				continue
			if rng.randf() < PROBABILIDADE_RAMO:
				arestas.append([id, v])
				ligadas[chave] = true

	# Conexões direcionais (setas do teclado) a partir das arestas.
	var conexoes := {}
	for id in range(1, total + 1):
		conexoes[id] = {}
	for a in arestas:
		var id_a: int = a[0]
		var id_b: int = a[1]
		var dir := _direcao(id_a, id_b, cols)
		conexoes[id_a][dir] = id_b
		conexoes[id_b][_oposta(dir)] = id_a

	return {
		"num_casas": total,
		"posicoes": posicoes,
		"conexoes": conexoes,
		"arestas": arestas,
	}


# Distância em passos de cada casa até a origem (busca em largura).
static func distancias(conexoes: Dictionary, origem: int) -> Dictionary:
	var dist := {origem: 0}
	var fila: Array = [origem]
	while not fila.is_empty():
		var atual: int = fila.pop_front()
		for dir in conexoes[atual]:
			var viz: int = conexoes[atual][dir]
			if not dist.has(viz):
				dist[viz] = dist[atual] + 1
				fila.append(viz)
	return dist


static func _chave_aresta(a: int, b: int) -> String:
	return str(mini(a, b)) + "-" + str(maxi(a, b))


static func _direcao(de: int, para: int, cols: int) -> String:
	var d := para - de
	if d == 1:
		return "dir"
	if d == -1:
		return "esq"
	if d == cols:
		return "baixo"
	return "cima"


static func _oposta(dir: String) -> String:
	match dir:
		"dir":
			return "esq"
		"esq":
			return "dir"
		"baixo":
			return "cima"
	return "baixo"
