extends SceneTree
## Le pilote de la vidéo : il joue la démo du début à la fin, comme un joueur,
## avec les seules commandes (stick, saut, E, A, transformation, s'étirer).
## Les passages de pièce se font par les vraies sorties ; aucune
## téléportation. Les trajets viennent de navigation.gd (le chemin le moins
## exposé à la lumière), les actions de chaque pièce sont écrites ici.
##
## Mise au point d'une pièce, sans fenêtre (arrivée comme en jouant) :
##     godot --headless --path . -s res://tools/video/pilote_demo.gd -- cuisine
## La vidéo complète (Movie Maker : 30 images/s, son capté dans le fichier) :
##     godot --path . --write-movie demo.avi --fixed-fps 30 --resolution 1280x720 \
##           -s res://tools/video/pilote_demo.gd

const NAV := preload("res://tools/video/navigation.gd")
const L := "res://scenes/levels/"
const TEST_LEVEL := preload("res://scripts/levels/test_level.gd")
const ACTIONS := [&"move_right", &"move_left", &"move_back", &"move_forward"]

var niveau: Node
var ombre: ShadowController
var nav: RefCounted
## Pièce seule (mise au point) : on s'arrête à sa sortie.
var seul := ""
var morts := 0
var _t0 := 0
var _trace := 0
var trace := false


func _initialize() -> void:
	_jouer.call_deferred()


func _jouer() -> void:
	var args := OS.get_cmdline_user_args()
	Monde.chemin = "user://pilote.cfg"
	Monde.reinitialiser()
	if args.size() > 0:
		seul = args[0]
		var cle := seul + ".tscn"
		var depart: String = L + seul + ".tscn"
		if seul.contains("#"):
			depart = L + seul.get_slice("#", 0) + ".tscn"
			cle = seul.get_slice("#", 0) + ".tscn#" + seul.get_slice("#", 1)
		var a: Dictionary = TEST_LEVEL.ARRIVEE.get(cle, TEST_LEVEL.ARRIVEE.get(seul.get_slice("#", 0) + ".tscn", {}))
		# Premières visites du salon et du hall (« salon#Entree_Hall »,
		# « hall#Entree_Salon#1 ») : rien de retrouvé, fusible sur la cuisine.
		if seul == "salon#Entree_Hall" or seul.ends_with("#1"):
			a = {"capacites": [], "fusible": &"cuisine"}
		# Retour de la cave : le fusible est sur le salon.
		if seul == "cuisine#Entree_Cave":
			a = {"capacites": [&"etirer"], "morceaux": [&"goutte_hotte"], "fusible": &"salon"}
		if seul.get_slice_count("#") > 2:
			visites[seul.get_slice("#", 0) + "#" + seul.get_slice("#", 1)] = int(seul.get_slice("#", 2)) - 1
		var entree := seul.get_slice("#", 1) if seul.contains("#") else String(ENTREES.get(seul, ""))
		if entree != "":
			Monde.passer("", depart, StringName(entree))
		for c in a.get("capacites", []):
			Monde.capacites.append(c)
		for m in a.get("morceaux", []):
			Monde.morceaux.append(m)
		Monde.sauvegarder()
		if a.has("fusible"):
			Monde.poser_fusible(a["fusible"])
		change_scene_to_file(depart)
	else:
		change_scene_to_file(L + "chambre.tscn")
	_t0 = Time.get_ticks_msec()
	var vue: Node = null
	while true:
		await process_frame
		if current_scene == null or current_scene == vue or not current_scene.has_node("Shadow"):
			continue
		vue = current_scene
		niveau = current_scene
		ombre = niveau.get_node("Shadow")
		await _frames(2)
		var piece := String(niveau.scene_file_path.get_file().get_basename())
		var entree := String(Monde.entree)
		_log("arrivée : %s par %s" % [piece, entree])
		if seul != "" and vue != null and piece != seul.get_slice("#", 0):
			_log("sortie atteinte vers %s : %d mort(s), %.0f s" % [piece, morts, (Time.get_ticks_msec() - _t0) / 1000.0])
			quit(0 if morts == 0 else 1)
			return
		var passage := piece + "#" + entree
		# La démo finie repart de la chambre : la partie est jouée.
		if passage == "chambre#" and visites.has(passage):
			_log("FIN DE LA PARTIE : %d mort(s), %.0f s" % [morts, (Time.get_ticks_msec() - _t0) / 1000.0])
			await _attendre(2.0)
			quit(0 if morts == 0 else 1)
			return
		ombre.died.connect(_sur_mort)
		visites[passage] = visites.get(passage, 0) + 1
		var plan := PLANS.get(passage + "#" + str(visites[passage]), PLANS.get(passage, "")) as String
		if plan == "" and seul != "":
			plan = PLANS.get(passage + "#" + str(2 if Monde.courant(&"salon") else 1), "")
		if plan == "" or not has_method(plan):
			_log("pas de plan pour %s" % passage)
			quit(1)
			return
		await call(plan)


## Le plan de chaque passage : « pièce#entrée », suivi du numéro de la
## visite quand on repasse par la même porte.
const PLANS := {
	"chambre#": "_chambre",
	"hall#Entree_Chambre": "_hall_palier",
	"salon#Entree_Hall": "_salon_fausse_piste",
	"hall#Entree_Salon#1": "_hall_vers_bain",
	"salle_de_bain#Entree_Palier": "_salle_de_bain",
	# La descente (la bonde → le robinet) est un film sans ombre : la boucle
	# l'attend sans plan.
	"cuisine#Entree_Evier": "_cuisine",
	"cave#Entree_Cuisine": "_cave",
	"cuisine#Entree_Cave": "_cuisine_vers_arche",
	"salon#Entree_Cuisine": "_salon_retour",
	"hall#Entree_Salon#2": "_hall_vers_jardin",
	"jardin#Entree_Hall": "_jardin",
}
var visites := {}


## Entrée d'arrivée par défaut des pièces, en mise au point.
const ENTREES := {
	"hall": "Entree_Chambre", "salle_de_bain": "Entree_Palier",
	"cuisine": "Entree_Evier", "cave": "Entree_Cuisine", "salon": "Entree_Cuisine", "jardin": "Entree_Hall",
}


# --- Pièces ------------------------------------------------------------------

## La chambre : d'îlot en îlot jusque sous le bureau (noir total), forme
## humaine, sur le plateau par les tiroirs, renverser la pile sur la lampe ;
## la lampe tombée face au mur, en flaque jusque sous la porte.
func _chambre() -> void:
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


## Le palier : la cinématique de l'œil, puis l'escalier, marche à marche,
## jusqu'à la porte du salon (le perron brûle, la porte d'entrée attendra).
func _hall_palier() -> void:
	await _attendre_controle()
	_carte(ZONE_HALL)
	await aller(Vector3(0.15, 0.0, -1.4), 0.05)
	await pousser(Vector3(-1.0, 0.0, 0.0), 4.0)


const ZONE_HALL := AABB(Vector3(-0.6, -0.05, -7.1), Vector3(7.7, 3.6, 7.0))
const ZONE_SALON := AABB(Vector3(-0.6, -0.05, -5.2), Vector3(8.3, 2.6, 5.3))


## Le salon, la fausse piste : jusque sous le canapé, d'où l'on voit l'arche
## et la lumière de la cuisine qui barre le sol ; puis retour au hall.
func _salon_fausse_piste() -> void:
	await _attendre_controle()
	_carte(ZONE_SALON)
	await aller(Vector3(2.85, 0.0, -2.6), 0.05)
	await _attendre(2.0)
	await aller(Vector3(0.25, 0.0, -2.1), 0.05)
	await pousser(Vector3(-1.0, 0.0, 0.0), 4.0)


## Le hall, deuxième passage : remonter l'escalier d'un saut par marche,
## jusqu'à la porte de la salle de bain, sur le palier.
func _hall_vers_bain() -> void:
	await _attendre_controle()
	_carte(ZONE_HALL)
	await aller(Vector3(6.0, 2.8, -5.45), 0.05)
	await pousser(Vector3(1.0, 0.0, 0.0), 4.0)


## La salle de bain : la marche du bain, le rebord, le fond de la baignoire
## (le noir) ; debout, l'eau chaude ; la vapeur embue le miroir et la bande
## pâlit ; on la traverse debout, on grimpe (marchepied, tiroir, plan), et
## en flaque on coule dans la bonde. Les gestes de test_salle_de_bain.
func _salle_de_bain() -> void:
	await _attendre_controle()
	_carte(AABB(Vector3(-0.2, -0.05, -3.9), Vector3(5.5, 2.0, 3.9)))
	await aller(Vector3(0.22, 0.0, -1.95), 0.04)
	for z in [-2.2, -2.38, -2.5]:
		await droit(Vector3(0.22, 0.0, z), 0.03, 1.2, true)
		await _attendre(0.25)
	await droit(Vector3(0.35, 0.0, -2.85), 0.04, 3.0)
	await _attendre(0.6)
	await se_transformer(ShadowController.Form.HUMAN)
	await droit(Vector3(0.2, 0.0, -2.82), 0.03, 1.5)
	var mitigeur := niveau.find_child("Mitigeur", true, false)
	await _attendre_que(func(): return ombre.focus_activate == mitigeur, 1.0)
	await appui(&"interact")
	await _attendre_controle()
	# La vapeur monte, le reflet pâlit (8 s) : on regarde.
	await _attendre(8.5)
	await droit(Vector3(0.25, 0.0, -2.36), 0.04, 1.2, true)
	await droit(Vector3(0.6, 0.0, -1.85), 0.05, 2.5)
	await droit(Vector3(4.0, 0.0, -1.85), 0.05, 8.0)
	for x in [4.3, 4.55, 4.72, 4.85]:
		await droit(Vector3(x, 0.0, -1.85), 0.03, 1.0, true)
		await _attendre(0.25)
	await se_transformer(ShadowController.Form.FLAT)
	await droit(Vector3(4.96, 0.0, -1.85), 0.01, 3.0)


const ZONE_CUISINE := AABB(Vector3(-0.3, -0.05, -4.1), Vector3(5.0, 1.6, 4.1))


## La cuisine : le robinet crache l'ombre dans le bac ; d'abri en abri sur
## le plan jusqu'à l'interrupteur (l'ombre de la boîte à pain) ; la hotte
## éteinte, la goutte derrière le faitout rend « s'étirer » ; sous la table,
## debout, on pousse le tabouret ; du bord de la table, on s'étire d'ombre
## en ombre jusqu'à la porte de la cave.
func _cuisine() -> void:
	await _attendre_controle()
	_carte(ZONE_CUISINE)
	await aller(Vector3(3.18, 0.9, -3.88), 0.04)
	var inter := niveau.find_child("Interrupteur_Hotte", true, false)
	await _attendre_que(func(): return ombre.focus_activate == inter, 1.0)
	await appui(&"interact")
	await _attendre(1.2)
	nav.remesurer()
	# La goutte, libérée de la lumière, fuit : on la poursuit jusqu'à
	# l'acculer.
	var goutte := niveau.find_child("Goutte_Hotte", true, false) as Node3D
	var t0 := 0.0
	while t0 < 20.0 and not Monde.a(&"etirer") and is_instance_valid(goutte) and not ombre.is_dead:
		_pousser_vers(goutte.global_position - ombre.global_position)
		await physics_frame
		t0 += get_physics_frame_time()
	_relacher()
	_log("goutte %s en %.1f s, encre %.2f" % ["prise" if Monde.a(&"etirer") else "MANQUÉE", t0, ombre.ink])
	await _attendre_controle()
	nav.remesurer()
	# Descendre du plan par la chaise repoussée contre lui : l'assise, à
	# l'ombre du dossier, puis dessous ; de là, sous la table.
	await aller(Vector3(3.3, 0.0, -3.17), 0.05)
	await aller(Vector3(2.6, 0.0, -2.3), 0.05)
	# Le tabouret, poussé de derrière jusqu'où son ombre rejoint celles de la
	# table et du buffet.
	var corps := niveau.find_child("Tabouret_Corps", true, false) as Node3D
	var prise := corps.get_node("Prise")
	var but := Vector3(3.25, 0.0, -1.65)
	var sens := (but - corps.global_position).normalized()
	# Debout sous la table, puis tout droit le long de la table jusque
	# derrière lui : la pénombre y reste sous le seuil de brûlure (on ne
	# pourrait pas s'y transformer), et la carte, qui ne voit pas le
	# tabouret, faisait des détours où l'ombre retombait à plat.
	# Un éclair par la fenêtre toutes les 7 s : trop bref pour brûler, mais
	# il remet à plat l'ombre debout. On se lève juste après l'un d'eux.
	var piece := niveau.get_node("Piece")
	var fin_eclair := 0.0
	for d in piece.motif_eclair:
		fin_eclair += d
	while not (piece._t_eclair > fin_eclair + 0.05 and piece._t_eclair < fin_eclair + 0.3):
		await physics_frame
	await se_transformer(ShadowController.Form.HUMAN)
	await droit(Vector3(3.0, 0.0, -2.3), 0.03, 4.0)
	await droit(Vector3(3.3, 0.0, -2.3), 0.03, 4.0)
	await droit(Vector3(3.55, 0.0, -2.2), 0.03, 4.0)
	await droit(corps.global_position - sens * 0.3, 0.03, 4.0)
	await droit(corps.global_position - sens * 0.14, 0.03, 3.0)
	var t_prise := 0.0
	while t_prise < 2.0 and ombre.focus_move != prise:
		_pousser_vers(corps.global_position - ombre.global_position)
		await physics_frame
		t_prise += get_physics_frame_time()
	_relacher()
	await appui(&"grab")
	var t := 0.0
	while t < 6.0 and Vector2(but.x - corps.global_position.x, but.z - corps.global_position.z).length() > 0.03:
		_pousser_vers(but - corps.global_position)
		await physics_frame
		t += get_physics_frame_time()
	_relacher()
	await appui(&"grab")
	_log("tabouret à %s (but %s), tenu %s" % [corps.global_position.snapped(Vector3.ONE * 0.01), but, ombre.held != null])
	await se_transformer(ShadowController.Form.FLAT)
	_carte(ZONE_CUISINE)
	await aller(Vector3(2.9, 0.0, -2.0), 0.03)
	# Un temps pour regarder l'ombre du tabouret. (S'étirer aussitôt après
	# avoir lâché le tabouret fait planter Godot : bug noté dans A_FAIRE.)
	await _attendre(1.0)
	await s_etirer()
	await pousser(Vector3(1.0, 0.0, 0.0), 3.0)


const ZONE_CAVE := AABB(Vector3(-0.3, -0.05, -4.3), Vector3(5.6, 3.2, 4.3))


## La cave : descendre l'escalier, par l'ombre du ballon jusqu'au coin du
## tableau (noir total) ; debout, trois sauts sur le marchepied ; le fusible
## sur le salon (la cuisine et le perron s'éteignent) ; remonter en flaque,
## un saut par marche, et sous la porte.
func _cave() -> void:
	await _attendre_controle()
	_carte(ZONE_CAVE)
	await aller(Vector3(4.8, 0.0, -3.44), 0.05)
	await _attendre(0.3)
	await se_transformer(ShadowController.Form.HUMAN)
	await grimper(Vector3(0.0, 0.0, -1.0), 0.78, 6)
	var tableau := niveau.find_child("Tableau", true, false)
	await _attendre_que(func(): return ombre.focus_activate == tableau, 1.0)
	# Cuisine → cave (l'ampoule s'allume, le coin du tableau reste noir) → salon.
	for k in 3:
		await appui(&"interact")
		await _attendre(1.5)
		_log("fusible sur %s" % Monde.fusible())
		if Monde.fusible() == &"salon":
			break
	await se_transformer(ShadowController.Form.FLAT)
	await _attendre(0.5)
	_carte(ZONE_CAVE)
	await aller(Vector3(0.475, 0.0, -0.1), 0.04)
	# Un saut par marche, dans l'axe de l'escalier (gestes de test_cave).
	for k in range(11, -1, -1):
		var m := Vector3(0.475, 0.0, -(3.15 - 0.26 * k + 0.13)) if k > 0 else Vector3(0.475, 0.0, -3.5)
		await droit(m, 0.04, 1.0, true)
		await _attendre(0.2)
	_log("en haut de l'escalier : %s" % ombre.global_position.snapped(Vector3.ONE * 0.01))
	await pousser(Vector3(-1.0, 0.0, 0.0), 4.0)


## La cuisine éteinte : de la porte de la cave à l'arche, dans le noir.
func _cuisine_vers_arche() -> void:
	await _attendre_controle()
	_carte(ZONE_CUISINE)
	await aller(Vector3(0.3, 0.0, -0.85), 0.05)
	await pousser(Vector3(-1.0, 0.0, 0.0), 4.0)


## Le salon, le courant revenu : le lustre tue sous les pales. Par l'ombre du
## canapé, dessous ; au bout, sous l'accoudoir, la télécommande : deux
## chaînes plus loin, la neige ; la télé domine et l'ombre du canapé file
## vers la porte du hall : on s'y étire.
func _salon_retour() -> void:
	await _attendre_controle()
	_carte(ZONE_SALON)
	await aller(Vector3(3.5, 0.0, -3.35), 0.05)
	await droit(Vector3(2.85, 0.0, -3.35), 0.04, 3.0)
	await droit(Vector3(2.85, 0.0, -2.1), 0.04, 4.0)
	await droit(Vector3(2.8, 0.0, -2.8), 0.03, 3.0)
	var telecommande := niveau.find_child("Telecommande", true, false)
	await _attendre_que(func(): return ombre.focus_activate == telecommande, 1.0)
	# Film → météo → dessin animé → neige.
	for k in 4:
		if StringName(Monde.lire("salon/chaine", "film")) == &"neige":
			break
		await appui(&"interact")
		await _attendre(1.2)
	await droit(Vector3(2.85, 0.0, -2.1), 0.04, 3.0)
	await _attendre(0.8)
	await s_etirer()
	await pousser(Vector3(-1.0, 0.0, 0.0), 4.0)


## Le hall, le perron éteint : la lampe de secours, posée au sol, garde la
## porte d'entrée. Derrière elle, dans son ombre, on se redresse et on la
## tourne vers le mur ; puis sous la porte, dehors.
func _hall_vers_jardin() -> void:
	await _attendre_controle()
	_carte(ZONE_HALL)
	await aller(Vector3(4.75, 0.0, -5.25), 0.04)
	await se_transformer(ShadowController.Form.HUMAN)
	var tourner := niveau.find_child("Tourner_Lampe", true, false)
	await _attendre_que(func(): return ombre.focus_activate == tourner, 1.0)
	await appui(&"interact")
	await _attendre_controle()
	await _attendre(1.0)
	_log("lampe tournée : %s" % niveau.get_node("Piece").lampe_tournee())
	await se_transformer(ShadowController.Form.FLAT)
	nav.remesurer()
	await aller(Vector3(2.0, 0.0, -4.9), 0.05)
	await droit(Vector3(2.9, 0.0, -6.5), 0.03, 8.0)
	await pousser(Vector3(0.0, 0.0, -1.0), 2.0)


## Le jardin, l'examen, au rythme de l'orage (cycle de 14 s : le
## projecteur, le noir, l'éclair). Dans le noir, de la porte jusque sous la
## brouette ; l'éclair passe ; au projecteur, on s'étire le long de l'ombre
## de la balançoire ; le projecteur éteint, à pied jusqu'à la niche ;
## l'éclair passe ; au projecteur, on s'étire sous le portillon : la fin.
## Les gestes de test_jardin.
func _jardin() -> void:
	await _attendre_controle()
	var piece := niveau.get_node("Piece")
	await droit(Vector3(6.75, 0.0, -2.9), 0.05, 10.0)
	await droit(Vector3(7.2, 0.0, -2.9), 0.04, 3.0)
	await _attendre_cycle(piece, 0.2)
	await s_etirer()
	await _attendre_cycle(piece, piece.duree_projecteur + 0.1)
	await droit(Vector3(3.67, 0.0, -10.6), 0.05, 10.0)
	await _attendre_cycle(piece, 0.2)
	await s_etirer()
	# La fin de la démo : la caméra lève les yeux vers l'œil, le noir.
	await _attendre(20.0)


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


## Attend la fin des cinématiques et des actions qui bloquent les commandes.
func _attendre_controle(max_s := 30.0) -> void:
	await _attendre(0.3)
	await _attendre_que(func(): return not ombre.is_in_action() \
			and niveau.find_children("Cinematique*", "", true, false).is_empty(), max_s)
	await _attendre(0.2)


## Quadrille la pièce pour la forme actuelle (humaine : plus de place, sauts
## plus hauts).
## Pièges connus, retirés des cartes : le socle sous les placards de la
## cuisine (la flaque se coince sur son rebord, dans la lumière).
const INTERDITS := {
	"cuisine": [AABB(Vector3(0.9, 0.05, -3.65), Vector3(3.7, 0.15, 0.3))],
}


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
	for z in INTERDITS.get(String(niveau.scene_file_path.get_file().get_basename()), []):
		nav.interdire(z)
	_log("carte %dx%d en %d ms" % [nav.nx, nav.nz, Time.get_ticks_msec() - t])


## Va jusqu'à `cible` par le chemin le moins exposé, aux commandes.
func aller(cible: Vector3, tolerance := 0.05, essais := 3) -> bool:
	for n in essais:
		var ok := await _aller_une_fois(cible, tolerance)
		if ok or not is_instance_valid(ombre) or ombre.is_dead:
			return ok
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
	# Un temps d'arrêt à l'arrivée. (Enchaîner aussitôt une autre action fait
	# parfois planter Godot, deux fois sur trois au salon près du canapé :
	# bug noté dans A_FAIRE.)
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
		if not is_instance_valid(ombre) or ombre.is_dead:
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
	droite.y = 0.0
	avant.y = 0.0
	if avant.length() < 0.01:
		avant = cam.global_basis.y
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


## S'étire d'ombre en ombre (touche de « s'étirer »), jusqu'au bout du glissé.
func s_etirer() -> void:
	await appui(&"etirer")
	await _attendre_que(func(): return not ombre.glisse(), 10.0)
	_log("étiré jusqu'à %s" % ombre.global_position.snapped(Vector3.ONE * 0.01))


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
	await create_timer(s).timeout


func _attendre_que(cond: Callable, max_s: float) -> bool:
	var t := 0.0
	while t < max_s:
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
	print("[%6.1f] %s" % [(Time.get_ticks_msec() - _t0) / 1000.0, s])


