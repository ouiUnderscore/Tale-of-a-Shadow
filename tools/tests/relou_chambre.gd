extends "res://tools/tests/chambre_joue.gd"
## Le relou dans la chambre (voir relou.gd) :
##     bash tools/tests/personnage.sh relou_chambre 0 12
## (premier cas ; nombre de cas ; un mot de plus et il raconte). « R » : il a dû
## recommencer la pièce, donc un joueur peut s'y retrouver coincé.

const CAS := [
	"rien touché", "R juste après E", "R pendant que la pile penche", "R pendant la scène de la lampe",
	"R quand elle se rassure", "morte pendant que les livres tombent", "sous la lampe quand elle tombe",
	"sur le bureau, redevenue flaque", "livres par terre, revenue au départ", "sous le tapis, livres par terre",
	"E deux fois de suite", "debout devant la porte, lampe tombée",
]
## Après E, en images : quand appuyer sur R.
const QUAND := {1: 3, 2: 30, 3: 150, 4: 330}


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	bavard = args.size() > 2
	var rates := 0
	var coinces := 0
	var debut := int(args[0])
	for k in range(debut, debut + int(args[1])):
		var t := Time.get_ticks_msec()
		alea.seed = 1000 + k
		seed(1000 + k)
		await preparer()
		var quoi := await _installer(k)
		var ok := await finir()
		var travers := de_travers()
		if ok and travers == "" and not _n._lampe_tombee:
			travers = "sortie lampe debout"
		rates += 0 if ok and travers == "" else 1
		coinces += 1 if recommence > 0 else 0
		print("%s cas %d, %s : %d mort(s) %s%s%s (%.0f s)" % ["OK   " if ok and travers == "" else "ÉCHEC", k, quoi, total_morts(), morts,
				", R %d fois" % recommence if recommence else "", " ; " + travers if travers else "", (Time.get_ticks_msec() - t) / 1000.0])
		if not ok:
			print("      arrêté à « %s », en %s" % [etape, _o.global_position.snapped(Vector3.ONE * 0.01)])
		await ranger()
	print("RELOU : %s cas, %d échec(s), coincé %d fois (sorti avec R)" % [args[1], rates, coinces])
	quit()


func _installer(k: int) -> String:
	etape = "mise en place"
	match k:
		1, 2, 3, 4:
			await _sur_le_bureau()
			await _appui(&"interact")
			await _images(QUAND[k])
			await appuyer_sur_r()
		5:
			_n._renverser_pile(null)
			await _images(20)
			_poser(Vector3(2.6, 0.02, -3.3))
			_o._set_ink(0.1)
			await _images(200)
		6:
			_o.invincible = true
			_poser(Vector3(3.25, 0.02, -3.75))
			_n._renverser_pile(null)
			await _images(260)
			_o.invincible = false
		7:
			await _sur_le_bureau()
			await _appui(&"transform")
			await _images(40)
		8:
			_n._renverser_pile(null)
			await appuyer_sur_r()
		9:
			_n._renverser_pile(null)
			_poser(Vector3(2.7, 0.02, -2.3))
			await _images(200)
		10:
			await _sur_le_bureau()
			await _appui(&"interact")
			await _appui(&"interact")
		11:
			_n._renverser_pile(null)
			await _images(300)
			_poser(Vector3(2.55, 0.02, -3.6))
			_o.set_form(ShadowController.Form.HUMAN, true)
			for i in 90:
				_pousser(Vector2(0.0, -1.0))
				await physics_frame
			_lacher_tout()
			if _n._fini:
				return CAS[k] + " (passée debout)"
	if k >= CAS.size():
		await _au_hasard()
	return (CAS[k] if k < CAS.size() else "au hasard") + " (de %s, livres %s)" % [_o.global_position.snapped(Vector3.ONE * 0.01), "tombés" if _n._pile_renversee else "en pile"]


## N'importe où l'on peut aller, meubles compris ; les livres en pile, en train de
## tomber, ou tombés.
func _au_hasard() -> void:
	var perchee := alea.randf() < 0.7
	if alea.randf() < 0.6:
		_n._renverser_pile(null)
		await _images(alea.randi_range(0, 300))
	var carte := carte_debout()
	var ou: Array[Vector3i] = carte.atteints(PILE if alea.randf() < 0.5 else _o.global_position)
	for essai in 2000:
		var n: Vector3i = ou[alea.randi() % ou.size()]
		if carte.lumiere(n) < _o.seuil_brulure and (carte.position(n).y > 0.1) == perchee \
				and _o._tient_en(carte.position(n) + Vector3.UP * 0.02, 0.95):
			_poser(carte.position(n) + Vector3.UP * 0.02)
			break
	await _images(20)


func _sur_le_bureau() -> void:
	_poser(PILE)
	_o.set_form(ShadowController.Form.HUMAN, true)
	await _images(20)
	for ecart in [0.0, 0.05, 0.1, -0.05]:
		await _droit(Vector2(PILE.x + ecart, PILE.z), 120, 0.03)
		if _o.focus_activate == _n._interaction_pile:
			return
	print("ÉCHEC mise en place : pas de touche près des livres")


func _poser(p: Vector3) -> void:
	_o.global_position = p
	_o.velocity = Vector3.ZERO
