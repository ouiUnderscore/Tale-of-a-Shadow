extends SceneTree
## Le pilote de la vidéo : il joue la démo du début à la fin, comme un joueur,
## avec les seules commandes (stick, saut, E, A, transformation, s'étirer).
## Les passages de pièce se font par les vraies sorties ; aucune
## téléportation. Les trajets viennent de navigation.gd (le chemin le moins
## exposé à la lumière), les actions de chaque pièce sont écrites ici.
##
## Un morceau à la fois (voir MORCEAUX), sans fenêtre pour la mise au point :
##     godot --headless --path . -s res://tools/video/pilote_demo.gd -- cuisine
## Filmé (Movie Maker : 30 images/s, son capté dans le fichier) : voir
## tools/video/filmer.sh. Sans argument : toute la démo d'un trait.

const NAV := preload("res://tools/video/navigation.gd")
const L := "res://scenes/levels/"
const P := "res://scenes/prototypes/"
const MAISON := P + "salon_refonte.tscn"
const ACTIONS := [&"move_right", &"move_left", &"move_back", &"move_forward"]

var niveau: Node
var piece: Node
var ombre: ShadowController
var nav: RefCounted
## Un seul morceau : on s'arrête à l'arrivée dans la pièce suivante.
var seul := ""
var morts := 0
var rates := 0
var trace := false
var _images := 0
var _trace := 0


func _initialize() -> void:
	physics_frame.connect(func(): _images += 1)
	_jouer.call_deferred()


func _jouer() -> void:
	var args := OS.get_cmdline_user_args()
	Monde.chemin = "user://pilote.cfg"
	Monde.reinitialiser()
	seul = args[0] if args.size() > 0 else ""
	var depart: Dictionary = MORCEAUX[seul if seul != "" else "chambre"]
	if depart.get("etirer", false):
		Monde.recuperer(&"etirer", &"etirer")
	if depart.has("entree"):
		Monde.passer("", depart.scene, depart.entree)
	if depart.scene.ends_with("chambre.tscn"):
		MenuTitre.demander()       # la vidéo s'ouvre sur le menu du début
	change_scene_to_file(depart.scene)
	var vue: Node = null
	var pieces := 0
	while true:
		await process_frame
		if current_scene == null or current_scene == vue or not current_scene.has_node("Shadow"):
			continue
		pieces += 1
		vue = current_scene
		niveau = current_scene
		piece = niveau.get_node_or_null("Piece")
		ombre = niveau.get_node("Shadow")
		await _frames(2)
		var passage := "%s#%s" % [niveau.scene_file_path.get_file().get_basename(), Monde.entree]
		_log("arrivée : %s" % passage)
		if (seul != "" and pieces > 1) or visites.has(passage):
			_log("FIN : %d mort(s)" % morts)
			quit(0 if morts == 0 else 1)
			return
		visites[passage] = true
		ombre.died.connect(_sur_mort)
		if not PLANS.has(passage):
			_log("pas de plan pour %s" % passage)
			quit(1)
			return
		await call(PLANS[passage])
		if is_instance_valid(niveau) and current_scene == niveau:
			_log("PLAN FINI SANS SORTIR")
			quit(1)
			return


## Le plan de chaque passage : « scène#entrée ».
const PLANS := {
	"chambre#": "_chambre",
	"salon_refonte#Entree_Chambre": "_etage",
	"salon_refonte#Entree_Bain": "_bain",
	"cuisine_refonte#Entree_Bonde": "_cuisine",
	"salon_refonte#Entree_Cuisine": "_cave_puis_salon",
	"salon_refonte#Entree_Cave": "_salon",
	"jardin#Entree_Hall": "_jardin",
}
var visites := {}

## Les morceaux de la vidéo, filmés un par un : où l'on démarre, ce que
## l'ombre sait déjà. Chacun s'arrête à l'arrivée dans la pièce suivante.
const MORCEAUX := {
	"chambre": {"scene": L + "chambre.tscn"},
	"etage": {"scene": MAISON, "entree": &"Entree_Chambre"},
	"bain": {"scene": MAISON, "entree": &"Entree_Bain"},
	"cuisine": {"scene": P + "cuisine_refonte.tscn", "entree": &"Entree_Bonde"},
	"cave": {"scene": MAISON, "entree": &"Entree_Cuisine", "etirer": true},
	"salon": {"scene": MAISON, "entree": &"Entree_Cave", "etirer": true},
	"jardin": {"scene": L + "jardin.tscn", "entree": &"Entree_Hall", "etirer": true},
}


# --- Pièces ------------------------------------------------------------------

## Le menu du début : le temps de voir l'ombre du titre, un tour des boutons, et
## « Jouer ». Au clavier : les boutons n'écoutent que de vraies touches.
func _menu() -> void:
	var menu := niveau.get_node_or_null("MenuTitre")
	if menu == null:
		_log("PAS DE MENU")
		return
	await _attendre(6.0)
	for touche: Key in [KEY_DOWN, KEY_DOWN, KEY_UP, KEY_UP]:
		await _taper(touche)
		await _attendre(0.55)
	await _attendre(0.8)
	_log("menu : %s" % root.gui_get_focus_owner().name)
	await _taper(KEY_ENTER)


func _taper(touche: Key) -> void:
	for appuyee in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = touche
		e.keycode = touche
		e.pressed = appuyee
		Input.parse_input_event(e)
		await _frames(4)


## La chambre : d'îlot en îlot jusque sous le bureau (noir total), forme
## humaine, sur le plateau par les tiroirs, renverser la pile sur la lampe ;
## la lampe tombée face au mur, en flaque jusque sous la porte.
func _chambre() -> void:
	await _menu()
	await _attendre_que(_intro_finie, 120.0)
	await _attendre(0.6)
	var zone := AABB(Vector3(0.0, -0.05, -4.15), Vector3(5.1, 1.7, 4.15))
	_carte(zone)
	await aller(Vector3(4.3, 0.0, -3.62))
	await se_transformer(ShadowController.Form.HUMAN)
	var pile := niveau.find_child("InteractionPile", true, false) as Node3D
	# Les tiroirs ouverts en escalier (0,22 puis 0,45), puis le plateau (0,75).
	await aller(Vector3(4.62, 0.0, -3.08), 0.04)
	await grimper(Vector3(0.0, 0.0, -1.0), 0.7)
	_carte(zone, true)
	await aller(Vector3(4.40, 0.76, -3.66), 0.05)
	if not await _attendre_que(func(): return ombre.focus_activate == pile, 0.5):
		await pousser(Vector3(1.0, 0.0, 0.0), 0.3)
		await _attendre_que(func(): return ombre.focus_activate == pile, 1.0)
	await appui(&"interact")
	await _attendre(0.5)
	await _attendre_que(func(): return not ombre.is_in_action() and niveau.find_child("Cinematique*", true, false) == null, 10.0)
	await se_transformer(ShadowController.Form.FLAT)
	_carte(zone)
	await aller(Vector3(2.55, 0.0, -4.0))
	await pousser(Vector3(0.0, 0.0, -1.0), 3.0)


## L'étage, puis le hall : on descend voir la porte d'entrée, l'eau arrive ;
## on remonte jusque sous la porte de la salle de bain.
const HALL := AABB(Vector3(0.25, -0.05, -5.95), Vector3(4.9, 1.0, 5.7))


func _etage() -> void:
	await _attendre_controle()
	await suite([Vector2(5.95, 5.4), Vector2(5.95, 0.6), Vector2(5.1, 0.55)])
	await vers(1.9, 0.6)
	_carte(HALL)
	await aller(piece._m(3.3, 5.6), 0.06)
	await _attendre_controle(60.0)
	await _attendre(1.0)
	nav.remesurer()
	await aller(piece._m(1.6, 0.6), 0.06)
	await monter(Vector2(5.1, 0.55))
	await monter(Vector2(5.95, 0.6))
	await monter(Vector2(5.95, 5.4))
	await vers(6.98, 5.45)
	await _bain()


## La salle de bain : la baignoire (le noir), debout, l'eau chaude ; la
## vapeur voile le grand miroir ; on traverse, on grimpe au lavabo, et en
## flaque on coule dans la bonde.
func _bain() -> void:
	await _attendre_controle()
	await droit(_b(1.4, -1.6), 0.05, 6.0)
	await droit(_b(1.47, -1.95), 0.03, 4.0)
	for z in [-2.2, -2.38, -2.5]:
		await droit(_b(1.47, z), 0.03, 1.0, true)
		await _attendre(0.25)
	await droit(_b(2.7, -2.85), 0.04, 4.0)
	await _attendre(1.0)
	await se_transformer(ShadowController.Form.HUMAN)
	await droit(_b(1.65, -2.85), 0.03, 3.0)
	await appui(&"interact")
	await _attendre_controle()
	var bain: Node = piece.bain
	_log("eau chaude : %s" % bain._ouverte())
	await _attendre_que(func(): return bain.buee > 0.98, 30.0)
	_log("grand miroir voilé")
	await _attendre(0.5)
	await droit(_b(1.5, -2.3), 0.04, 1.4, true)
	await droit(_b(1.9, -1.85), 0.05, 2.5)
	await droit(_b(4.0, -1.85), 0.05, 6.0)
	for x in [4.3, 4.55, 4.72, 4.85]:
		await droit(_b(x, -1.85), 0.03, 1.0, true)
		await _attendre(0.25)
	await se_transformer(ShadowController.Form.FLAT)
	await droit(_b(4.96, -1.85), 0.01, 3.0)
	await _attendre(3.0)


## La cuisine : du bac au sol ; le banc poussé au buffet, le morceau ; le
## frigo ouvert, l'ombre du balai ; jusque dans le placard, le seau dehors ;
## le seau tiré par son ombre, et l'on s'étire sous la porte de la cave.
func _cuisine() -> void:
	await _attendre(1.0)
	await _attendre_controle()
	await saut_vers(8.85, 5.42)
	for i in 4:
		if ombre.global_position.y < 0.1:
			break
		await saut_vers(8.55, 5.15)
	_log("au sol : %s" % _ou())
	await _nav_cuisine(Vector2(7.42, 3.5))
	await se_transformer(ShadowController.Form.HUMAN)
	await vers(7.45, 4.52)
	await _tourner_vers(piece.banc)
	await appui(&"grab")
	await deplacer(piece.banc, Vector2(7.3, 3.2))
	await deplacer(piece.banc, Vector2(7.02, 3.2))
	await appui(&"grab")
	var b := _plan(piece.banc)
	await vers(b.x + 0.32, b.y)
	await saut_vers(b.x, b.y)
	await saut_vers(6.64, 3.07)
	await _attendre(0.5)
	await _attendre_controle(60.0)
	_log("s'étirer : %s" % Monde.a(&"etirer"))
	await saut_vers(7.4, 3.2)
	await se_transformer(ShadowController.Form.FLAT)
	await _nav_cuisine(Vector2(9.8, 3.95))
	await se_transformer(ShadowController.Form.HUMAN)
	await vers(9.8, 3.75)
	await appui(&"interact")
	await _attendre(1.5)
	await _attendre_controle(80.0)
	_log("frigo ouvert : %s" % piece.frigo_ouvert)
	await vers(8.92, 4.54)
	await _attendre(1.2)
	await tenir_etirer()
	await main_vers(piece._m(7.65, 5.55), 9.0)
	await lacher_etirer()
	await vers(7.66, 5.8)
	await _attendre(0.8)
	await se_transformer(ShadowController.Form.HUMAN)
	for q in [Vector2(7.92, 5.88), Vector2(8.16, 5.78), Vector2(8.16, 5.6)]:
		await vers(q.x, q.y)
	await appui(&"interact")
	await _attendre(0.5)
	await _attendre_controle(30.0)
	await se_transformer(ShadowController.Form.FLAT)
	for q in [Vector2(8.2, 5.5), Vector2(8.3, 5.31), Vector2(8.8, 5.25), Vector2(9.1, 4.9), Vector2(8.95, 4.6)]:
		await vers(q.x, q.y)
	await _attendre(1.0)
	await _attendre_controle()
	await tenir_etirer()
	await main_vers(piece._m(8.36, 4.92), 3.0)
	await appui(&"grab")
	var t := 0.0
	while t < 5.0 and _plan(piece.seau).y > 4.82:
		_pousser_vers(Vector3(0, 0, 1))
		await physics_frame
		t += get_physics_frame_time()
	_relacher()
	await appui(&"grab")
	await lacher_etirer()
	await _attendre(1.6)
	await _attendre_controle()
	_log("l'ombre du seau sous la porte : %s" % piece.ombre_sous_la_porte())
	await tenir_etirer()
	await main_vers(piece._m(6.1, 5.8), 12.0)
	await lacher_etirer()
	await vers(6.0, 5.7)
	await _attendre(3.0)


func _nav_cuisine(but: Vector2) -> void:
	var o: Vector3 = piece._m(6.4, 6.0)
	_carte(AABB(Vector3(o.x, -0.05, o.z), Vector3(4.6, 1.3, 4.0)))
	await aller(piece._m(but.x, but.y), 0.05)


const RETOUR := [Vector3(4.72, 0, -3.2), Vector3(4.6, 0, -2.9), Vector3(3.8, 0, -3.0), Vector3(1.6, 0, -3.2), Vector3(1.12, 0, -2.75), Vector3(1.15, 0, -0.45), Vector3(0.7, 0, -0.1), Vector3(0.53, 0, 0.0)]
const COIN := Vector3(4.8, 0.0, -3.44)


func _cave_puis_salon() -> void:
	await _attendre_controle()
	# Premier aller : la porte du hall est verrouillée.
	await vers(5.65, 5.42)
	await _attendre(1.5)
	await _attendre_controle()
	await _au_tableau()
	await _fusible_sur(&"cave")
	await _remonter()
	await vers(5.6, 5.42)
	await _attendre(1.0)
	await tenir_etirer()
	var t := 0.0
	while t < 8.0 and ombre.etiree and not (ombre._dirige._cible and ombre._dirige._cible.arrachable):
		_pousser_vers(Vector3(-1, 0, 0))
		await physics_frame
		t += get_physics_frame_time()
	await appui(&"grab")
	await lacher_etirer()
	await _attendre(3.0)
	_log("porte de la cave ouverte : %s" % piece.cave_ouverte)
	# Le hall et le salon dans le noir : il faut la télé. Deuxième aller.
	for q in [Vector2(5.65, 5.6), Vector2(5.25, 5.6), Vector2(4.9, 5.4)]:
		await vers(q.x, q.y)
	await _attendre(1.0)
	await _attendre_controle(40.0)
	await _attendre(1.0)
	for q in [Vector2(5.25, 5.6), Vector2(5.93, 5.55)]:
		await vers(q.x, q.y)
	await _au_tableau()
	await _fusible_sur(&"salon")
	await _remonter()
	for q in [Vector2(5.65, 5.6), Vector2(5.25, 5.6), Vector2(4.9, 5.4)]:
		await vers(q.x, q.y)
	await _salon()


func _au_tableau() -> void:
	await vers(5.93, 5.4)
	await vers(5.93, 2.12, 14.0)
	# Lampe allumée, on longe les caisses, comme pour remonter.
	var trajet: Array = RETOUR.duplicate() if piece.fusible == &"cave" else [Vector3(1.4, 0, -0.35), Vector3(1.5, 0, -1.95), Vector3(4.35, 0, -2.0), Vector3(4.35, 0, -2.95), Vector3(4.75, 0, -3.0)]
	if piece.fusible == &"cave":
		trajet.reverse()
	for c: Vector3 in trajet + [COIN]:
		if not await droit(_c(c), 0.04, 6.0):
			_log("  cave : pas arrivé à %s, on est à %s" % [c, (ombre.global_position - _c(Vector3.ZERO)).snapped(Vector3.ONE * 0.01)])
	_log("au tableau : %s, encre %.2f" % [_ou(), ombre.ink])
	await _attendre(0.7)
	await se_transformer(ShadowController.Form.HUMAN)
	for i in 3:
		await droit(_c(Vector3(4.8, 0.0, -3.95)), 0.03, 0.75, true)
		await _attendre(0.35)


func _fusible_sur(circuit: StringName) -> void:
	for k in 3:
		if piece.fusible == circuit:
			break
		await appui(&"interact")
		await _attendre(1.2)
		await _attendre_controle(40.0)
	_log("fusible sur %s" % piece.fusible)
	await _attendre(0.5)


func _remonter() -> void:
	await se_transformer(ShadowController.Form.FLAT)
	await droit(_c(COIN), 0.05, 3.0)
	for c: Vector3 in RETOUR:
		await droit(_c(c), 0.04, 8.0)
	await monter(Vector2(5.93, 5.4))
	_log("remontée : %s, encre %.2f" % [_ou(), ombre.ink])


## Le salon : dans les noirs du film, le pouf, l'écharpe, la porte ouverte ;
## le dessin animé pour le fauteuil, la météo pour l'antenne ; puis l'ombre du
## portemanteau jusque sous la porte d'entrée.
func _salon() -> void:
	await _attendre_controle(40.0)
	for q in [Vector2(3.6, 4.6), Vector2(1.8, 4.3), Vector2(0.5, 4.6), Vector2(-0.2, 4.6)]:
		await vers(q.x, q.y)
	await _attendre_controle()
	# On regarde le film une fois, puis on part au noir suivant.
	await noir_du_film()
	await vers(-0.35, 4.2)
	await _attendre(0.3)
	await se_transformer(ShadowController.Form.HUMAN)
	var p := _plan(piece.pouf)
	await vers(p.x - 0.05, p.y - 0.4)
	await saut_vers(p.x + 0.08, p.y - 0.02)
	await appui(&"interact")
	await _attendre(1.2)
	_log("écharpe tirée : %s" % piece.deverrouillee)
	await vers(-0.3, 4.2, 1.5)
	await se_transformer(ShadowController.Form.FLAT)
	await vers(-0.2, 4.6)
	await noir_du_film()
	await vers(-0.6, 5.05)
	await se_transformer(ShadowController.Form.HUMAN)
	await _tourner_vers(piece.pouf)
	await appui(&"grab")
	var t := 0.0
	while t < 4.0 and _plan(piece.pouf).y > 3.65:
		_pousser_vers(Vector3(0, 0, 1))
		await physics_frame
		t += get_physics_frame_time()
	_relacher()
	await appui(&"grab")
	await _attendre(0.4)
	await se_transformer(ShadowController.Form.FLAT)
	await vers(-0.18, 4.6)
	await vers(0.5, 4.3)
	_log("porte du salon ouverte : %s, encre %.2f" % [piece.porte_ouverte, ombre.ink])
	await noir_du_film()
	for q in [Vector2(-0.18, 4.25), Vector2(-0.24, 3.67), Vector2(-0.9, 3.3), Vector2(-2.75, 2.75)]:
		await vers(q.x, q.y)
	await zapper(&"dessin")
	await _attendre(1.0)
	await au_fauteuil()
	await tenir_etirer()
	await _attendre(0.7)
	await appui(&"grab")
	t = 0.0
	while t < 5.0:
		_pousser_vers(Vector3(0, 0, 1))
		await physics_frame
		t += get_physics_frame_time()
	_relacher()
	await appui(&"grab")
	await lacher_etirer()
	_log("fauteuil avancé de %.2f m" % (piece.fauteuil.global_position.z - piece.fauteuil.get_node("Prise").origine.z))
	await du_fauteuil_au_canape()
	await zapper(&"meteo")
	await _attendre(1.0)
	await au_fauteuil()
	await tenir_etirer()
	t = 0.0
	while t < 16.0 and ombre.etiree and not (ombre._dirige._cible and ombre._dirige._cible.arrachable):
		_pousser_vers(Vector3(0, 0, -1))
		await physics_frame
		t += get_physics_frame_time()
	_relacher()
	await appui(&"grab")
	await lacher_etirer()
	await _attendre(2.5)
	await _attendre_controle(30.0)
	_log("antenne tombée : %s" % piece.antenne_tombee)
	await du_fauteuil_au_canape()
	for q in [Vector2(-2.7, 2.6), Vector2(-0.9, 3.3), Vector2(-0.24, 3.67), Vector2(-0.18, 4.25), Vector2(0.5, 4.2),
			Vector2(1.8, 4.3), Vector2(2.5, 4.75), Vector2(2.62, 5.48)]:
		await vers(q.x, q.y)
	_log("à l'ombre du portemanteau : %s, encre %.2f" % [_ou(), ombre.ink])
	await _attendre(1.2)
	await tenir_etirer()
	await main_vers(piece._m(3.95, 5.93), 6.0)
	await main_vers(piece._m(4.35, 6.6), 5.0)
	await lacher_etirer()
	await _attendre(3.0)


func zapper(chaine: StringName) -> void:
	for k in 4:
		if piece.chaine == chaine:
			break
		await appui(&"interact")
		await _attendre(1.3)
	_log("chaîne : %s" % piece.chaine)


## De la télécommande au fauteuil, par les ombres du canapé et de la malle.
func au_fauteuil() -> void:
	for q in [Vector2(-3.5, 2.8), Vector2(-3.6, 3.05), Vector2(-4.0, 3.2)]:
		await vers(q.x, q.y)
	await reprendre_encre()
	for q in [Vector2(-4.6, 3.42), Vector2(-4.55, 3.9)]:
		await vers(q.x, q.y)
	_log("à la malle, chaîne %s : %s, encre %.2f" % [piece.chaine, _ou(), ombre.ink])
	await reprendre_encre()
	if _plan(piece.fauteuil).y > 4.0:      # à sa place : une halte dans l'ombre des livres
		await vers(-4.6, 4.25)
		await vers(-4.95, 4.38)
		await reprendre_encre()
	for q in [Vector2(-5.6, 4.62), Vector2(-5.8, 5.0)]:
		await vers(q.x, q.y)
	_log("au fauteuil : %s, encre %.2f" % [_ou(), ombre.ink])
	await _attendre(1.2)


func reprendre_encre() -> void:
	await _attendre_que(func(): return ombre.ink > 0.99, 8.0)


func du_fauteuil_au_canape() -> void:
	for q in [Vector2(-4.55, 4.2), Vector2(-4.6, 3.6)]:
		await vers(q.x, q.y)
	await reprendre_encre()
	for q in [Vector2(-4.4, 3.25), Vector2(-4.0, 3.2), Vector2(-3.6, 3.05), Vector2(-3.5, 2.8), Vector2(-2.75, 2.75)]:
		await vers(q.x, q.y)
	_log("au canapé : %s, encre %.2f" % [_ou(), ombre.ink])
	await _attendre(1.0)


## Attend que l'écran passe au noir, au film (8 s de noir, 4 s de scène).
func noir_du_film() -> void:
	var cycle: float = piece.film_noir + piece.film_jour
	await _attendre_que(func(): return fmod(piece._temps, cycle) > piece.film_noir, cycle + 1.0)
	await _attendre_que(func(): return fmod(piece._temps, cycle) < 1.0, piece.film_jour + 1.0)
	await _attendre(0.15)


## Le jardin, au rythme de l'orage (l'énigme du 24/12, comme `test_jardin`) :
## la brouette, la balançoire, la niche, le chariot, puis sous le portillon.
func _jardin() -> void:
	await _attendre_controle()
	# 1. Dans le noir, de la porte jusque derrière la brouette ; debout, on y
	# attend le projecteur, puis on la tire à soi, à l'abri dans son ombre.
	await droit(Vector3(6.6, 0.0, -2.9), 0.05, 8.0)
	await droit(Vector3(7.12, 0.0, -3.18), 0.04, 4.0)
	await se_transformer(ShadowController.Form.HUMAN)
	await _attendre_cycle(piece, 0.4)
	await _attendre(0.5)
	await _tourner_vers(piece.brouette)
	await appui(&"grab")
	await _rouler(piece.brouette, piece.brouette_but, Vector3(7.12, 0.0, -4.2))
	await appui(&"grab")
	await se_transformer(ShadowController.Form.FLAT)
	# 2. On s'étire le long de la balançoire ; projecteur éteint, la niche.
	await etirer_a_gauche()
	await _attendre_cycle(piece, piece.duree_projecteur + 0.1)
	await droit(Vector3(4.83, 0.0, -8.12), 0.05, 5.0)
	# 3. De la niche, la main attrape le chariot et le roule devant le portillon.
	await _attendre_cycle(piece, 0.4)
	await tenir_etirer()
	await main_vers(Vector3(3.95, 0.0, -9.6), 5.0)
	await appui(&"grab")
	await _rouler(piece.chariot, piece.chariot_but, Vector3(4.1, 0.0, -10.9))
	await appui(&"grab")
	await lacher_etirer()
	# 4. Au cycle suivant, son ombre mène sous le portillon.
	await _attendre_cycle(piece, 0.5)
	await tenir_etirer()
	await main_vers(Vector3(3.75, 0.0, -10.4), 5.0)
	await main_vers(Vector3(3.0, 0.0, -12.5), 7.0)
	await lacher_etirer()
	# La fin de la démo : la caméra lève les yeux vers l'œil, le noir, le menu.
	if niveau.has_node("FinDemo"):
		_log("sous le portillon : la fin")
		await _attendre_que(func(): return not is_instance_valid(niveau) or current_scene != niveau, 60.0)


## Roule ce qu'on tient (à pied ou de la main étirée) en allant vers `cap`,
## jusqu'à ce qu'il soit à sa place.
func _rouler(o: Node3D, but: Vector3, cap: Vector3) -> void:
	var t := 0.0
	while t < 6.0 and is_instance_valid(ombre) and not ombre.is_dead and o.position.distance_to(but) > 0.02:
		_pousser_vers(cap - ombre.global_position)
		await physics_frame
		t += get_physics_frame_time()
	_relacher()
	_log("  %s à %.2f m de sa place, %s, encre %.2f, cycle %.1f s" % [o.name, o.position.distance_to(but), _ou(), ombre.ink, piece._t])


func piece_active() -> bool:
	return is_instance_valid(ombre) and ombre.is_physics_processing()


func etirer_a_gauche() -> void:
	Input.action_press(&"etirer")
	Input.action_press(&"move_left")
	await _attendre(0.2)
	await _attendre_que(func(): return not piece_active() or ombre.is_dead or not ombre.etiree, 10.0)
	Input.action_release(&"etirer")
	Input.action_release(&"move_left")
	await _attendre(0.4)
	if is_instance_valid(ombre):
		_log("étirée jusqu'à %s, encre %.2f" % [_ou(), ombre.ink])


# --- Gestes en cotes de la carte -----------------------------------------------

func _b(x: float, z: float) -> Vector3:
	return Vector3(x + 6.53, 2.8, z - 2.8)


func _c(p: Vector3) -> Vector3:
	return p + Vector3(5.4, -2.4, -2.0)


## La place d'un objet, en cotes de la carte.
func _plan(o: Node3D) -> Vector2:
	var o0: Vector3 = piece._m(0.0, 0.0)
	return Vector2(o.global_position.x - o0.x, o0.z - o.global_position.z)


func _ou() -> String:
	if not is_instance_valid(ombre):
		return "(partie)"
	var q := _plan(ombre) if piece.has_method(&"_m") else Vector2(ombre.global_position.x, -ombre.global_position.z)
	return "(%.2f ; %.2f ; h %.2f)" % [q.x, q.y, ombre.global_position.y]


func vers(x: float, y: float, max_s := 6.0) -> bool:
	if not is_instance_valid(ombre):
		return false
	var ok := await droit(piece._m(x, y), 0.03, max_s)
	if not ok and is_instance_valid(ombre):
		_log("  PAS ARRIVÉ à (%.2f ; %.2f) : %s, encre %.2f" % [x, y, _ou(), ombre.ink])
		rates += 1
		if rates >= 4:
			_log("ABANDON")
			quit(1)
	return ok


func suite(points: Array) -> void:
	for q: Vector2 in points:
		await vers(q.x, q.y, 14.0)


func saut_vers(x: float, y: float) -> void:
	Input.action_press(&"jump")
	await get_root().get_tree().physics_frame
	var t := 0.0
	while t < 0.9 and is_instance_valid(ombre):
		var d: Vector3 = piece._m(x, y) - ombre.global_position
		d.y = 0.0
		if d.length() < 0.03:
			break
		_pousser_vers(d)
		await physics_frame
		t += get_physics_frame_time()
	Input.action_release(&"jump")
	_relacher()
	await _attendre(0.5)


## L'escalier, en flaque : un saut par marche.
func monter(but: Vector2) -> void:
	for i in 1200:
		if not is_instance_valid(ombre) or ombre.is_dead:
			break
		var d: Vector3 = piece._m(but.x, but.y) - ombre.global_position
		d.y = 0.0
		if d.length() < 0.05:
			break
		_pousser_vers(d)
		if i % 24 == 12:
			Input.action_press(&"jump")
		elif i % 24 == 18:
			Input.action_release(&"jump")
		await physics_frame
	Input.action_release(&"jump")
	_relacher()
	await _attendre(0.2)


func _tourner_vers(o: Node3D) -> void:
	await _attendre_que(func(): return ombre.focus_move != null, 0.4)
	if ombre.focus_move == null:
		await pousser(o.global_position - ombre.global_position, 0.25)


## Pousse ce qu'on tient jusqu'à `but`.
func deplacer(o: Node3D, but: Vector2) -> void:
	var t := 0.0
	while t < 10.0 and ombre.held != null:
		var d := but - _plan(o)
		if d.length() < 0.03:
			break
		_pousser_vers(Vector3(d.x, 0.0, -d.y))
		await physics_frame
		t += get_physics_frame_time()
	_relacher()
	_log("  poussé à %s (but %s), tenu %s" % [_plan(o).snapped(Vector2.ONE * 0.01), but, ombre.held != null])


func tenir_etirer() -> void:
	Input.action_press(&"etirer")
	await _attendre(0.25)
	if not ombre.etiree:
		_log("  ON NE S'ÉTIRE PAS en %s (lumière %.3f)" % [_ou(), ombre.light_level])


## Dirige la main étirée, jusqu'à y être ou jusqu'à ce que la flaque passe.
func main_vers(cible: Vector3, max_s: float) -> void:
	var t := 0.0
	while t < max_s and is_instance_valid(ombre) and ombre.etiree:
		var d := cible - ombre.global_position
		d.y = 0.0
		if d.length() < 0.03:
			break
		_pousser_vers(d)
		await physics_frame
		t += get_physics_frame_time()
	_relacher()
	await _attendre(0.2)


func lacher_etirer() -> void:
	_relacher()
	await _attendre(0.5)
	Input.action_release(&"etirer")
	await _attendre(0.8)
	if is_instance_valid(ombre):
		_log("  main lâchée : %s, encre %.2f" % [_ou(), ombre.ink])


## Attend que le cycle du jardin passe l'instant `t`.
func _attendre_cycle(piece: Node, t: float) -> void:
	var avant: float = piece._t
	for i in int(piece.periode * 60.0) + 60:
		await physics_frame
		if not is_instance_valid(piece) or ombre.is_dead:
			return
		var maintenant: float = piece._t
		if (avant < t and maintenant >= t) or (maintenant < avant and t <= maintenant):
			return
		avant = maintenant


func _sur_mort() -> void:
	morts += 1
	_log("MORTE à %s" % ombre.global_position.snapped(Vector3.ONE * 0.01))


func _intro_finie() -> bool:
	return niveau.find_children("*", "PrologueEclair", true, false).is_empty() \
			and niveau.find_children("*", "IntroCamera", true, false).is_empty() and not ombre.is_in_action()


# --- Primitives --------------------------------------------------------------

## Trace la carte : pour chaque case, la surface la plus haute, sa hauteur
## (chiffre, en dm) et sa lumière (. noir, : pénombre, o brûle, # fort).
func _dump_carte(bas := false) -> void:
	for k in nav.nz:
		var h := ""
		var l := ""
		for i in nav.nx:
			var liste: Array = nav.cases[i + k * nav.nx]
			if liste.is_empty():
				h += " "
				l += " "
				continue
			var v: Vector2 = liste[liste.size() - 1] if bas else liste[0]
			h += str(clampi(int(round(v.x * 10)), 0, 9))
			l += "." if v.y < 0.02 else (":" if v.y < 0.1 else ("o" if v.y < 0.5 else "#"))
		print("%6.2f %s   %s" % [nav.bornes.position.z + (k + 0.5) * nav.pas, h, l])


## Attend d'avoir la main une demi-seconde d'affilée : deux plans, ou un plan
## puis un dessin, peuvent se suivre.
func _attendre_controle(max_s := 30.0) -> void:
	var libre := 0
	for i in int(max_s * Engine.physics_ticks_per_second):
		await physics_frame
		if not is_instance_valid(ombre):
			return
		var prise := not ombre.visible or ombre.is_in_action() or niveau.find_child("Cinematique*", true, false) != null
		libre = 0 if prise else libre + 1
		if libre > 30:
			return
	_log("LES COMMANDES NE REVIENNENT PAS (%.0f s)" % max_s)


## Quadrille la pièce pour la forme actuelle (humaine : plus de place, sauts
## plus hauts).

func _carte(zone: AABB, humain := false, pas := 0.05) -> void:
	nav = NAV.new()
	var corps := (ombre.get_node("Collision") as CollisionShape3D).shape as CylinderShape3D
	nav.rayon = corps.radius
	nav.garde = corps.height
	if humain:
		# Gabarit indulgent : debout, on tient sur un tiroir qui ne dépasse
		# que de quelques centimètres (le corps porte par son bord).
		nav.rayon = 0.03
		nav.garde = 0.2
		nav.saut = 0.42
		nav.marche = 0.06
	_log("corps : rayon %.3f, hauteur %.3f" % [nav.rayon, nav.garde])
	var t := Time.get_ticks_msec()
	nav.construire(ombre, zone, pas)
	_log("carte %dx%d en %d ms" % [nav.nx, nav.nz, Time.get_ticks_msec() - t])


## Va jusqu'à `cible` par le chemin le moins exposé, aux commandes.
func aller(cible: Vector3, tolerance := 0.05, essais := 3) -> bool:
	for n in essais:
		var ok := await _aller_une_fois(cible, tolerance)
		if ok or not is_instance_valid(ombre) or ombre.is_dead:
			return ok
		if ombre.is_in_action():
			return false      # une scène a pris la main : à l'appelant d'attendre
		_log("  nouvel essai vers %s" % cible)
	return false


func _aller_une_fois(cible: Vector3, tolerance: float) -> bool:
	var c: Array = nav.chemin(ombre.global_position, cible, tolerance)
	if c.is_empty():
		_log("AUCUN CHEMIN de %s à %s" % [ombre.global_position.snapped(Vector3.ONE * 0.01), cible])
		return false
	var pire := 0.0
	for p in c:
		pire = maxf(pire, p[2])
	_log("chemin : %d cases, %d sauts, lumière max %.2f, encre %.2f" % [c.size(), c.filter(func(p): return p[1] == 1).size(), pire, ombre.ink])
	if trace:
		print("   ", " ".join(c.map(func(q): return "%s/%d/%.2f" % [q[0].snapped(Vector3.ONE * 0.01), q[1], q[2]])))
	var ok := await suivre(c)
	# Un temps d'arrêt à l'arrivée, comme un joueur.
	await _attendre(0.5)
	if is_instance_valid(ombre):
		_log("  arrivé à %s, encre %.2f" % [ombre.global_position.snapped(Vector3.ONE * 0.01), ombre.ink])
	return ok


## Suit un chemin de navigation.gd : marcher, sauter quand la case suivante
## est plus haute, se laisser tomber des bords.
func suivre(c: Array) -> bool:
	var idx := 1
	var bloque := 0.0
	var perdu := 0.0
	var sur_point := 0.0
	# Au-delà, quelque chose cloche (on tourne autour d'un rebord) : abandon,
	# l'appelant recalcule le chemin d'où l'on est.
	var limite := 8.0 + c.size() * 0.4
	var ecoule := 0.0
	var derniere := ombre.global_position
	while idx < c.size():
		if not is_instance_valid(ombre) or ombre.is_dead or ombre.is_in_action():
			_relacher()
			return false
		var p: Vector3 = c[idx][0]
		var genre: int = c[idx][1]
		var ici := ombre.global_position
		ecoule += get_physics_frame_time()
		if ecoule > limite:
			_log("TROP LONG vers %s (point %d/%d) à %s" % [p.snapped(Vector3.ONE * 0.01), idx, c.size(), ici.snapped(Vector3.ONE * 0.01)])
			# Ce point ne se laisse pas atteindre (un livre tombé qui bascule
			# sous le saut…) : retiré de la carte, le prochain essai l'évite.
			if p.y > ici.y + 0.05:
				nav.interdire(AABB(p - Vector3(nav.pas * 0.6, 0.03, nav.pas * 0.6), Vector3(nav.pas * 1.2, 0.06, nav.pas * 1.2)))
			_relacher()
			return false
		var d := Vector2(p.x - ici.x, p.z - ici.z)
		# Une chute : tant qu'on est en haut, on pousse au-delà du bord, dans
		# le sens de la chute (le centre doit passer l'arête pour tomber).
		if genre == 2 and ici.y > p.y + 0.05 and ombre.is_on_floor():
			var avant: Vector3 = c[idx - 1][0]
			var sens := Vector3(p.x - avant.x, 0.0, p.z - avant.z)
			if sens.length() < 0.001:
				sens = Vector3(d.x, 0.0, d.y)
			_pousser_vers(sens)
			await physics_frame
			if not is_instance_valid(ombre):
				break
			perdu += get_physics_frame_time()
			if perdu > 3.0:
				_log("CHUTE ratée à %s" % ombre.global_position.snapped(Vector3.ONE * 0.01))
				_relacher()
				return false
			continue
		# Assez près : point suivant.
		if d.length() < 0.035 and absf(ici.y - p.y) < 0.08 and ombre.is_on_floor():
			idx += 1
			perdu = 0.0
			sur_point = 0.0
			continue
		# Un saut : la flaque saute court, on s'approche du rebord d'abord
		# (ou on saute si on bute déjà dessus).
		# Juste sous la marche visée : reculer pour prendre l'élan.
		if ombre.is_on_floor() and ici.y < p.y - 0.03 and d.length() < 0.05:
			var avant2: Vector3 = c[maxi(idx - 1, 0)][0]
			var recul := Vector3(avant2.x - p.x, 0.0, avant2.z - p.z)
			if recul.length() < 0.01:
				recul = Vector3(-d.x, 0.0, -d.y)
			_pousser_vers(recul)
			for k in 8:
				await physics_frame
			sur_point += 0.15
			if sur_point > 8.0:
				_log("BLOQUÉ sous %s" % p.snapped(Vector3.ONE * 0.01))
				_relacher()
				return false
			continue
		if ombre.is_on_floor() and ici.y < p.y - 0.03 and (d.length() < 0.11 or bloque > 0.12):
			await appui(&"jump", false)
		_pousser_vers(Vector3(p.x, 0.0, p.z) - Vector3(ici.x, 0.0, ici.z))
		await physics_frame
		if not is_instance_valid(ombre):
			break
		_trace += 1
		if trace and _trace % 15 == 0:
			_log("  pos %s cible[%d] %s encre %.2f lum %.2f (prévu %.2f) sol %s" % [ombre.global_position.snapped(Vector3.ONE * 0.01), idx, p.snapped(Vector3.ONE * 0.01), ombre.ink, ombre.light_level, c[idx][2], ombre.is_on_floor()])
		bloque = bloque + get_physics_frame_time() if ombre.global_position.distance_to(derniere) < 0.002 else 0.0
		derniere = ombre.global_position
		perdu = perdu + get_physics_frame_time() if bloque > 0.0 else 0.0
		if perdu > 5.0:
			_log("BLOQUÉ à %s vers %s" % [ombre.global_position.snapped(Vector3.ONE * 0.01), p.snapped(Vector3.ONE * 0.01)])
			_relacher()
			return false
		if bloque > 1.0 and ombre.is_on_floor():
			# Coincé contre un rebord : un saut le passe souvent.
			await appui(&"jump", false)
			bloque = 0.0
	_relacher()
	return true


func get_physics_frame_time() -> float:
	return 1.0 / Engine.physics_ticks_per_second


## Pousse le stick dans la direction du monde `dir` (selon la caméra).
func _pousser_vers(dir: Vector3) -> void:
	var cam := root.get_viewport().get_camera_3d()
	if cam == null or dir.length() < 0.0001:
		_relacher()
		return
	var droite := cam.global_basis.x
	var avant := -cam.global_basis.z
	# La caméra vient de changer, touche tenue : le jeu garde l'ancienne orientation.
	if is_instance_valid(ombre) and ombre._last_camera != null and cam != ombre._last_camera:
		droite = ombre._input_basis.x
		avant = -ombre._input_basis.z
	elif cam is FixedCamera and is_instance_valid(ombre) and ombre.etiree:
		avant = (cam as FixedCamera).regard_du_plan()
		droite = avant.cross(Vector3.UP)
	droite.y = 0.0
	avant.y = 0.0
	if avant.length() < 0.01:
		avant = -cam.global_basis.y
		avant.y = 0.0
	dir = dir.normalized()
	var v := Vector2(dir.dot(droite.normalized()), -dir.dot(avant.normalized())).normalized()
	var forces := [maxf(v.x, 0.0), maxf(-v.x, 0.0), maxf(v.y, 0.0), maxf(-v.y, 0.0)]
	for k in 4:
		if forces[k] > 0.0:
			Input.action_press(ACTIONS[k], forces[k])
		else:
			Input.action_release(ACTIONS[k])


func _relacher() -> void:
	for a in ACTIONS:
		Input.action_release(a)


## Pousse dans une direction du monde pendant `duree` secondes.
func pousser(dir: Vector3, duree: float) -> void:
	var t := 0.0
	while t < duree and is_instance_valid(ombre) and not ombre.is_dead:
		_pousser_vers(dir)
		await physics_frame
		t += get_physics_frame_time()
	_relacher()


## Marche droit vers `cible` (x, z) pendant au plus `max_s` secondes, en
## tenant le saut si `sauter` (un saut dès qu'on touche le sol).
func droit(cible: Vector3, tolerance: float, max_s: float, sauter := false) -> bool:
	var t := 0.0
	var ok := false
	if sauter:
		Input.action_press(&"jump")
	while t < max_s and is_instance_valid(ombre) and not ombre.is_dead:
		_trace += 1
		if trace and _trace % 10 == 0:
			_log("  droit %s -> %s sol %s" % [ombre.global_position.snapped(Vector3.ONE * 0.01), cible, ombre.is_on_floor()])
		var d := Vector3(cible.x - ombre.global_position.x, 0.0, cible.z - ombre.global_position.z)
		if d.length() < tolerance:
			ok = true
			break
		_pousser_vers(d.normalized() * clampf(d.length() / 0.08, 0.35, 1.0))
		await physics_frame
		t += get_physics_frame_time()
	Input.action_release(&"jump")
	_relacher()
	return ok


## Prend son élan vers `cible` et saute quand il en reste `dist_saut` à
## parcourir (la flaque saute court : le saut part près du rebord).
func sauter_vers(cible: Vector3, dist_saut: float, max_s := 3.0) -> bool:
	var t := 0.0
	var parti := false
	while t < max_s and is_instance_valid(ombre) and not ombre.is_dead:
		var ici := ombre.global_position
		var d := Vector3(cible.x - ici.x, 0.0, cible.z - ici.z)
		if ici.y > cible.y - 0.03 and ombre.is_on_floor():
			_relacher()
			return true
		_pousser_vers(d)
		if not parti and d.length() < dist_saut and ombre.is_on_floor():
			await appui(&"jump", false)
			parti = true
		elif parti and ombre.is_on_floor() and t > 0.5:
			parti = false
		await physics_frame
		t += get_physics_frame_time()
	_relacher()
	_log("SAUT raté vers %s : %s" % [cible, ombre.global_position.snapped(Vector3.ONE * 0.01)])
	return false


## Grimpe vers `dir` de saut en saut jusqu'à la hauteur `y_vise`, comme un
## joueur : la direction tenue, un saut à chaque atterrissage.
func grimper(dir: Vector3, y_vise: float, essais := 8) -> bool:
	for n in essais:
		if not is_instance_valid(ombre) or ombre.is_dead:
			break
		if ombre.global_position.y >= y_vise:
			_relacher()
			_log("grimpé à %.2f" % ombre.global_position.y)
			return true
		_pousser_vers(dir)
		await appui(&"jump", false)
		await _attendre(0.15)
		await _attendre_que(func(): return ombre.is_on_floor(), 1.5)
		await _attendre(0.05)
	_relacher()
	_log("GRIMPER échoué : %.2f" % ombre.global_position.y)
	return false


## Change de forme et attend la fin de la métamorphose.
func se_transformer(forme: ShadowController.Form) -> bool:
	if ombre.form == forme:
		return true
	await appui(&"transform")
	var ok := await _attendre_que(func(): return ombre.form == forme and absf(ombre.morph - (1.0 if forme == ShadowController.Form.HUMAN else 0.0)) < 0.01 and not ombre.is_in_action(), 4.0)
	if not ok:
		_log("TRANSFORMATION refusée (lumière %.3f)" % ombre.light_level)
	return ok


func appui(action: StringName, relacher_stick := true) -> void:
	if relacher_stick:
		_relacher()
	Input.action_press(action)
	await physics_frame
	await physics_frame
	Input.action_release(action)
	await physics_frame


func _attendre(s: float) -> void:
	await _frames(int(ceil(s * Engine.physics_ticks_per_second)))


## S'arrête si la pièce a changé : appeler une fonction de l'ancienne ombre,
## supprimée, peut faire tomber Godot (signal 11) au lieu d'une simple erreur.
func _attendre_que(cond: Callable, max_s: float) -> bool:
	var t := 0.0
	while t < max_s:
		if not is_instance_valid(ombre):
			return false
		if cond.call():
			return true
		await physics_frame
		t += get_physics_frame_time()
	_log("attente trop longue (%.0f s)" % max_s)
	return false


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


func _log(s: String) -> void:
	print("[%6.1f] %s" % [_images / float(Engine.physics_ticks_per_second), s])


