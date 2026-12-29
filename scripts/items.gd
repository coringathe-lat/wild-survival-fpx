class_name Items

const DATA: Dictionary = {
	"galho": {"nome": "Galho", "desc": "Galho seco. Base de ferramentas.", "cor": Color(0.5, 0.35, 0.2)},
	"madeira": {"nome": "Madeira", "desc": "Tronco cortado. Construção e fogo.", "cor": Color(0.62, 0.42, 0.22)},
	"pedra": {"nome": "Pedra", "desc": "Pedra firme.", "cor": Color(0.55, 0.57, 0.6)},
	"fibra": {"nome": "Fibra", "desc": "Fibra vegetal para amarrações.", "cor": Color(0.55, 0.7, 0.3)},
	"fruta": {"nome": "Fruta silvestre", "desc": "Mata a fome e um pouco da sede.", "cor": Color(0.75, 0.15, 0.3), "usar": true},
	"cogumelo": {"nome": "Cogumelo cru", "desc": "Asse na fogueira antes de comer.", "cor": Color(0.7, 0.5, 0.35), "usar": true},
	"cogumelo_assado": {"nome": "Cogumelo assado", "desc": "Alimento quente e nutritivo.", "cor": Color(0.45, 0.25, 0.12), "usar": true},
	"vara": {"nome": "Vara de pesca", "desc": "Toque em AÇÃO perto da água.", "cor": Color(0.55, 0.4, 0.2)},
	"peixe": {"nome": "Peixe cru", "desc": "Asse na fogueira antes de comer.", "cor": Color(0.55, 0.66, 0.75), "usar": true},
	"peixe_assado": {"nome": "Peixe assado", "desc": "A melhor refeição da floresta.", "cor": Color(0.7, 0.45, 0.2), "usar": true},
	"bandagem": {"nome": "Bandagem", "desc": "Cura ferimentos de queda.", "cor": Color(0.9, 0.9, 0.82), "usar": true},
	"carne": {"nome": "Carne crua", "desc": "Asse na fogueira antes de comer.", "cor": Color(0.7, 0.2, 0.2), "usar": true},
	"carne_assada": {"nome": "Carne assada", "desc": "Sustenta por muito tempo.", "cor": Color(0.5, 0.25, 0.1), "usar": true},
	"machado": {"nome": "Machado", "desc": "Permite colher o dobro de madeira.", "cor": Color(0.8, 0.8, 0.85)},
	"cantil": {"nome": "Cantil vazio", "desc": "Recipiente para água.", "cor": Color(0.3, 0.45, 0.35)},
	"agua_suja": {"nome": "Água não tratada", "desc": "Beber faz mal. Ferva na fogueira.", "cor": Color(0.45, 0.4, 0.2), "usar": true},
	"agua_limpa": {"nome": "Água limpa", "desc": "Segura para beber.", "cor": Color(0.25, 0.6, 0.9), "usar": true},
	"picareta": {"nome": "Picareta", "desc": "Colhe o dobro de pedra.", "cor": Color(0.6, 0.62, 0.66)},
	"tocha": {"nome": "Tocha", "desc": "Ilumina a noite enquanto estiver na mochila.", "cor": Color(0.95, 0.5, 0.1)},
}

# "bancada": true exige uma bancada de trabalho por perto. "obra": abre a pré-visualização.
const RECIPES: Array = [
	{"saida": "machado", "custo": {"galho": 2, "pedra": 2, "fibra": 2}},
	{"saida": "vara", "custo": {"galho": 3, "fibra": 4}},
	{"saida": "bandagem", "custo": {"fibra": 4}},
	{"saida": "armadilha", "custo": {"galho": 4, "fibra": 3}, "obra": true},
	{"saida": "cantil", "custo": {"fibra": 3, "madeira": 1}},
	{"saida": "tocha", "custo": {"galho": 2, "fibra": 2}},
	{"saida": "picareta", "custo": {"galho": 2, "pedra": 4, "fibra": 3}, "bancada": true},
	{"saida": "fogueira", "custo": {"madeira": 3, "pedra": 4, "galho": 2}, "obra": true},
	{"saida": "bancada", "custo": {"madeira": 6, "pedra": 2}, "obra": true},
	{"saida": "barraca", "custo": {"galho": 6, "fibra": 8}, "obra": true},
	{"saida": "cama", "custo": {"madeira": 4, "fibra": 8}, "obra": true},
	{"saida": "bau", "custo": {"madeira": 6, "fibra": 2}, "obra": true},
	{"saida": "abrigo", "custo": {"madeira": 8, "galho": 6, "fibra": 6}, "obra": true, "bancada": true},
	{"saida": "cabana", "custo": {"madeira": 30, "pedra": 10, "fibra": 12}, "obra": true, "bancada": true},
]
