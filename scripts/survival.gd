class_name Survival
extends RefCounted

var saude := 100.0
var fome := 100.0
var sede := 100.0
var energia := 100.0
var temperatura := 37.0
var sono := 100.0
var xp := 0
var dia := 1
var ferido := false

func nivel() -> int:
	return 1 + floori(xp / 100.0)

func tick(delta: float, correndo: bool, chuva: float, noite: bool, perto_fogo: bool, na_agua: bool) -> void:
	var esforco := 2.5 if correndo else 1.0
	sono = maxf(sono - 0.085 * delta, 0.0)
	fome = maxf(fome - 0.11 * esforco * delta, 0.0)
	sede = maxf(sede - 0.19 * esforco * delta, 0.0)
	if correndo:
		energia = maxf(energia - 6.0 * delta, 0.0)
	else:
		energia = minf(energia + (5.0 if fome > 20.0 and sede > 20.0 else 1.5) * delta, 100.0)
	if sono < 15.0:
		energia = minf(energia, 40.0)

	var alvo := 37.0 - chuva * 2.0
	if noite:
		alvo -= 1.6
	if na_agua:
		alvo -= 2.0
	if perto_fogo:
		alvo = 37.0
	temperatura = move_toward(temperatura, alvo, (0.15 if perto_fogo else 0.035) * delta)

	var dano := 0.0
	if fome <= 0.0:
		dano += 0.5
	if sede <= 0.0:
		dano += 0.9
	if temperatura < 34.5:
		dano += 0.6
	if dano > 0.0:
		saude = maxf(saude - dano * delta, 0.0)
	elif fome > 50.0 and sede > 50.0:
		saude = minf(saude + 0.3 * delta, 100.0)

func to_dict() -> Dictionary:
	return {"saude": saude, "fome": fome, "sede": sede, "energia": energia, "temperatura": temperatura, "sono": sono, "xp": xp, "dia": dia, "ferido": ferido}

func from_dict(d: Dictionary) -> void:
	saude = float(d.get("saude", 100.0))
	fome = float(d.get("fome", 100.0))
	sede = float(d.get("sede", 100.0))
	energia = float(d.get("energia", 100.0))
	temperatura = float(d.get("temperatura", 37.0))
	sono = float(d.get("sono", 100.0))
	xp = int(d.get("xp", 0))
	dia = int(d.get("dia", 1))
	ferido = bool(d.get("ferido", false))
