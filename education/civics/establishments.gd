extends RefCounted

const Objective = preload("res://education/learning_objective.gd")
const EVIDENCE := "decisao_justificada"
const ACTIVITIES := {
	"house": ["Organização urbana", "Uma moradia abriga 4 pessoas e precisa de acesso à água, à escola e ao trabalho.",
		"Que proposta reduz os deslocamentos diários da família?",
		["Isolar as casas junto ao muro", "Misturar moradia e serviços na rede de ruas", "Concentrar os serviços no último lote"], 1,
		"Serviços próximos e vias conectadas encurtam os percursos a pé."],
	"mansion": ["Arquitetura", "O pátio tem fachadas internas e permite abrir vãos em lados opostos da mesma sala.",
		"Como usar os vãos para melhorar a ventilação?",
		["Abrir vãos em faces opostas", "Tampar todas as janelas do pátio", "Aumentar a altura dos armários"], 0,
		"O ar pode atravessar a sala quando há diferença de pressão entre aberturas opostas."],
	"castle": ["História", "Um registro de fundação é de 120. Uma crônica redigida em 210 atribui a fundação a outra pessoa.",
		"Qual procedimento ajuda a investigar a divergência?",
		["Usar só a crônica mais recente", "Calcular a média das datas", "Comparar autoria, data e intenção das fontes"], 2,
		"Autoria, data e finalidade ajudam a identificar a posição de cada testemunho e a confrontá-lo com outras fontes."],
	"tower": ["Geografia", "Em um mapa de escala 1:2.000, a torre e o portão estão a 4 cm um do outro.",
		"Qual é a distância real em linha reta?",
		["20 m", "80 m", "800 m"], 1, "Quatro centímetros vezes 2.000 dão 8.000 centímetros, ou 80 metros."],
	"market": ["Matemática", "Dois produtores vendem o mesmo grão. Um cobra 12 por 3 kg e o outro 18 por 6 kg.",
		"Qual é a melhor compra por quilo?",
		["6 kg por 18", "3 kg por 12", "Os preços por quilo são iguais"], 0,
		"O primeiro preço unitário é 4 por kg. O segundo é 3 por kg."],
	"school": ["Matemática", "A maquete tem uma rua de 9 cm representando 45 m.",
		"Quanto representa outro trecho de 6 cm na mesma maquete?",
		["15 m", "20 m", "30 m"], 2, "Cada centímetro representa 5 m. Seis centímetros representam 30 m."],
	"academy": ["Organização urbana", "Em um exercício de evacuação, duas rotas curtas terminam no mesmo portão estreito.",
		"O que aumenta a capacidade de saída?",
		["Fechar a rota secundária", "Abrir uma segunda saída independente", "Fazer todos correrem no mesmo corredor"], 1,
		"Uma saída independente distribui o fluxo e reduz a dependência de um único gargalo."],
	"library": ["História", "Os mapas de 80 e 130 mostram canais diferentes. O campo de legendas do segundo mapa está ausente.",
		"Qual informação adicional ajuda a interpretar a mudança?",
		["Uma planta contemporânea com legenda", "A cor preferida do bibliotecário", "O peso da estante"], 0,
		"Uma fonte do mesmo período com legenda ajuda a distinguir convenções gráficas de mudanças no território."],
	"museum": ["História", "O chão de uma casa inteira está abaixo de um aterro intacto que sustenta a rua atual.",
		"Qual estrutura é anterior nessa seção?",
		["A rua atual", "As duas são da mesma época", "O chão da casa"], 2,
		"Em uma sequência intacta, o chão de baixo existia antes do aterro depositado sobre ele."],
	"laboratory": ["Sustentabilidade", "Há duas amostras de terra do mesmo volume e duas porções iguais de água. Uma amostra tem cobertura vegetal.",
		"Qual comparação testa o efeito da cobertura?",
		["Mudar também o volume de água", "Manter as condições iguais e medir o escoamento", "Trocar as amostras por vasos de tamanhos diferentes"], 1,
		"Controlar as demais variáveis ajuda a atribuir a diferença observada à cobertura."],
	"workshop": ["Matemática", "Uma roda dentada de 12 dentes aciona outra de 36. As rodas estão engrenadas diretamente.",
		"Quantas voltas a primeira dá para a segunda completar uma?",
		["Três voltas", "Uma volta", "Meia volta"], 0,
		"Para passar pelos 36 dentes da roda maior, a menor precisa dar três voltas de 12 dentes."],
	"smithy": ["Arquitetura", "Um corrimão recebe esforço lateral. Um dos encaixes move-se mesmo com o metal intacto.",
		"Que componente deve ser examinado primeiro?",
		["A tinta da parede", "O letreiro da oficina", "A fixação do corrimão ao suporte"], 2,
		"A fixação transmite o esforço ao suporte. O movimento no encaixe aponta para essa ligação."],
	"inn": ["Organização urbana", "A hospedaria tem uma sala de refeições, um quarto e uma entrada pública.",
		"Como evitar que visitantes atravessem a área de dormir?",
		["Conectar entrada e refeições por um corredor comum", "Usar o quarto como passagem principal", "Isolar a sala atrás de todos os quartos"], 0,
		"Um corredor comum permite alcançar os serviços sem invadir a área privativa."],
	"stable": ["Sustentabilidade", "A água de chuva passa pelo pátio do estábulo antes de alcançar o canal.",
		"Que prática reduz o transporte de resíduos para o canal?",
		["Abrir uma vala direta do pátio", "Recolher resíduos e separar a drenagem limpa", "Lavar o pátio na hora da chuva forte"], 1,
		"Remover resíduos e separar a água limpa reduz a quantidade de material que chega ao canal."],
	"port": ["Geografia", "A embarcação exige 2 m de água. A tabela indica 1,7 m às 8h, 2,5 m às 12h e 1,9 m às 16h.",
		"Qual horário atende à profundidade mínima indicada?",
		["8h", "16h", "12h"], 2, "Somente às 12h a previsão excede 2 m. Travessias reais também consideram margens e condições locais."],
	"mill": ["Matemática", "Um moinho mói 9 kg a cada 15 minutos com vazão constante.",
		"Quanto consegue moer em 45 minutos nessas condições?",
		["18 kg", "27 kg", "36 kg"], 1, "Quarenta e cinco minutos contêm três intervalos de 15. Três vezes 9 kg são 27 kg."],
	"farm": ["Sustentabilidade", "Dois canteiros são irrigados igualmente. Um fica coberto com palha.",
		"Qual mecanismo tende a conservar a umidade do canteiro coberto?",
		["Menos evaporação direta do solo", "Mais exposição ao vento", "Calor extra gerado pela passagem da água"], 0,
		"A palha limita a exposição direta ao sol e ao vento, reduzindo a evaporação."],
	"observatory": ["Geografia", "Uma haste vertical projeta sombras sobre um piso nivelado em três horários do mesmo dia.",
		"Qual comprimento registrado ocorre mais perto do meio-dia solar?",
		["4 m", "3 m", "1 m"], 2,
		"Perto do meio-dia solar, o Sol alcança sua maior altura no céu e a sombra tende a encurtar."],
	"research": ["Sustentabilidade", "O centro mede turbidez antes e depois de uma confluência. Choveu em um dia e fez sol no outro.",
		"Como melhorar a comparação entre os dois pontos?",
		["Medir simultaneamente sob condições semelhantes", "Comparar apenas a cor dos frascos", "Variar o volume do coletor a cada medição"], 0,
		"Amostras da mesma janela de tempo reduzem a influência de diferenças meteorológicas."],
	"infirmary": ["Organização urbana", "A enfermaria atende moradores do mercado, das casas e da estrada. A entrada tem um degrau.",
		"Qual mudança melhora o acesso desde os três caminhos?",
		["Abrir a porta somente pelo pátio de carga", "Conectar a calçada à entrada por uma rampa", "Aumentar o número de degraus"], 1,
		"Uma conexão contínua com a calçada remove a barreira do degrau e atende mais pessoas."],
	"square": ["Organização urbana", "A praça tem vendedores, bancos, fonte e fluxo entre duas ruas principais.",
		"Onde instalar bancas durante a feira?",
		["Em toda a largura do cruzamento", "Bloqueando a passagem até a fonte", "Nas bordas, com corredores livres para circular"], 2,
		"Manter um corredor contínuo permite a travessia e deixa espaço para permanecer nas bordas."],
	"monument": ["História", "Uma placa restaurada em 210 descreve um pacto celebrado em 120.",
		"Como registrar as datas no inventário do monumento?",
		["120 é a data do evento e 210 a do restauro", "Somar as datas e registrar apenas 330", "Registrar 210 como data da assinatura do pacto"], 0,
		"Separar a data do evento da data de restauração preserva a história do próprio objeto."],
}

static func objective_for(kind: String) -> Objective:
	var objective := Objective.new()
	objective.id = "city_" + kind
	objective.title = String(ACTIVITIES[kind][0]) + " · " + titles()[kind]
	objective.description = ACTIVITIES[kind][1]
	objective.required_evidence = PackedStringArray([EVIDENCE])
	return objective

static func titles() -> Dictionary:
	return {"house": "Moradia", "mansion": "Solar", "castle": "Conselho", "tower": "Torre",
		"market": "Mercado", "school": "Escola", "academy": "Academia", "library": "Biblioteca", "museum": "Museu",
		"laboratory": "Laboratório", "workshop": "Oficina", "smithy": "Ferraria", "inn": "Hospedaria",
		"stable": "Estábulo", "port": "Porto", "mill": "Moinho", "farm": "Fazenda", "observatory": "Observatório",
		"research": "Centro de pesquisa", "infirmary": "Enfermaria", "square": "Praça", "monument": "Monumento"}

static func register(record: RefCounted) -> void:
	for kind: String in ACTIVITIES:
		record.register(objective_for(kind))

static func answer(record: RefCounted, kind: String, index: int) -> Dictionary:
	if record == null or not ACTIVITIES.has(kind) or index not in range(3):
		return {}
	var activity: Array = ACTIVITIES[kind]
	var key := "city_" + kind
	var passed: bool = index == activity[4]
	var feedback: String = activity[5] if passed else "Compare sua decisão com os dados do enunciado e tente novamente."
	var changed: bool = not record.mastered(key)
	if changed:
		record.attempt(key, EVIDENCE, passed, feedback)
	return {"passed": passed, "message": feedback, "mastered": record.mastered(key), "changed": changed}
