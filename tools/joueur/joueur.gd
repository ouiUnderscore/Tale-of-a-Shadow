extends SceneTree
## Le jeu, tel que l'agent joueur le reçoit (voir tools/joueur/LISEZMOI.md) : il avance quand
## l'agent appuie sur des touches, et se fige pendant qu'il réfléchit. L'agent ne reçoit que
## ce qu'un joueur a : l'image, et les bruits qu'on entend.
##
##     -- <port> <morceau>      lancé par serveur.py, avec --fixed-fps 30
## <morceau> : une pièce de pilote_demo.gd, ou « demo » : tout, depuis le menu.
##
## Seules les images que l'agent regarde sont calculées : la carte logicielle suffit.

const PILOTE := preload("res://tools/video/pilote_demo.gd")
const IPS := 30.0
## Images calculées avant celle qu'on regarde : le brouillard et les reflets se posent.
const CHAUFFE := 4
## Après un appui (F, E, Espace…), on regarde ce que ça fait : au moins ce temps (s), en
## deux images de plus. Une personne le voit sans rien demander ; l'agent, lui, rejouait
## avant la fin du mouvement. Jamais dans la lumière : ça le ferait brûler.
const SUITE := 2.2
const DIRECTIONS: Array[String] = ["haut", "bas", "gauche", "droite", "z", "q", "s", "d"]
const TAILLE := Vector2i(1280, 720)
const TOUCHES := {
	"espace": KEY_SPACE, "maj": KEY_SHIFT, "entrée": KEY_ENTER, "échap": KEY_ESCAPE,
	"haut": KEY_UP, "bas": KEY_DOWN, "gauche": KEY_LEFT, "droite": KEY_RIGHT,
}

var _lien := StreamPeerTCP.new()
var _recu := PackedByteArray()
## L'ordre en cours : les gestes, les images où il faut regarder, où on en est.
var _gestes: Array = []
var _regards: Array = []
var _image := 0
var _total := 0
var _suite := 0
var _tenues: Array = []
var _a_garder := false
## Faux quand Godot n'a rien dessiné depuis l'image d'avant : fenêtre réduite.
var _dessinee := false
var _active := true
var _vues: Array = []
var _bruits: Array = []
var _morts := 0
var _temps := 0.0
var _scene: Node
var _depart := ""
var _fini := false
var _demo := false
var _au_jardin := false


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	_lien.connect_to_host("127.0.0.1", int(args[0]))
	while _lien.get_status() == StreamPeerTCP.STATUS_CONNECTING:
		_lien.poll()
		OS.delay_msec(10)
	Monde.chemin = "user://joueur.cfg"
	Monde.reinitialiser()
	GraphicsConfig._charge = true
	GraphicsConfig._prendre(GraphicsConfig.Qualite.MOYEN)
	_demo = args[1] == "demo"
	var depart: Dictionary = PILOTE.MORCEAUX["chambre" if _demo else args[1]]
	if depart.get("etirer", false):
		Monde.recuperer(&"etirer", &"etirer")
	if depart.has("entree"):
		Monde.passer("", depart.scene, depart.entree)
	if _demo or args[1] == "chambre":
		MenuTitre.demander()
	Son.instance().child_entered_tree.connect(_entendre)
	# La pièce arrive ; on regarde quand elle est installée.
	_preparer([{"touches": [], "duree": 2.5}], 1)
	RenderingServer.frame_post_draw.connect(func() -> void: _dessinee = true)
	process_frame.connect(_avancer)
	change_scene_to_file.call_deferred(depart.scene)


func _preparer(gestes: Array, regards: int) -> void:
	_gestes.clear()
	var a := 0
	for g: Dictionary in gestes:
		var n := maxi(roundi(float(g.duree) * IPS), 2)
		_gestes.append({"de": a, "a": a + n, "touches": g.touches})
		a += n
	_total = a
	_image = 0
	_regards.clear()
	for i in range(1, regards + 1):
		_regards.append(roundi(float(a) * i / regards))
	_suite = 0
	for i in range(_gestes.size() - 1, -1, -1):
		var touches: Array = _gestes[i].touches
		if touches.is_empty():
			continue
		if not touches.any(func(t: String) -> bool: return t.to_lower() in DIRECTIONS):
			_suite = maxi(roundi(SUITE * IPS) - (a - int(_gestes[i].a)), 0)
		break


## Le geste est fini : s'il y a une suite à voir, on la laisse se jouer.
func _voir_la_suite() -> void:
	var ombre := _scene.get_node_or_null("Shadow") as ShadowController if _scene else null
	if _suite > CHAUFFE * 2 and ombre and not ombre.is_lit and not ombre.is_dead:
		_tenir([])      # relâchée : le menu ne valide qu'à ce moment-là
		_regards.append(_total + _suite / 2)
		_total += _suite
		_regards.append(_total)
	_suite = 0


## Avant chaque image : ce que la précédente montrait, puis les touches de celle-ci.
func _avancer() -> void:
	_suivre()
	if root.size != TAILLE:      # --resolution l'emporte au démarrage
		root.size = TAILLE
	if _a_garder:
		_a_garder = false
		if not _dessinee:      # l'agent verrait une vieille image, comme si le jeu était bloqué
			for i in CHAUFFE:
				RenderingServer.force_draw(false, 1.0 / IPS)
		_vues.append(Marshalls.raw_to_base64(root.get_texture().get_image().save_jpg_to_buffer(0.85)))
	if _image >= _total and _suite > 0 and not _fini:
		_voir_la_suite()
	if _image >= _total or _fini:
		_tenir([])
		_rendre_compte()
		if not _attendre_un_ordre():
			quit()
			return
	for g: Dictionary in _gestes:
		if _image == g.de:
			_tenir(g.touches)
	_dessinee = false
	_image += 1
	_temps += 1.0 / IPS
	_a_garder = _image in _regards
	var utile := _regards.any(func(r: int) -> bool: return _image <= r and _image > r - CHAUFFE - 1)
	if utile != _active:
		_active = utile
		RenderingServer.viewport_set_active(root.get_viewport_rid(), utile)


func _suivre() -> void:
	if current_scene == null or current_scene == _scene:
		return
	_scene = current_scene
	var ici := "%s#%s" % [_scene.scene_file_path, Monde.entree]
	if _demo:      # finie quand, après le jardin, le menu revient
		_au_jardin = _au_jardin or ici.contains("jardin")
		_fini = _au_jardin and ici.contains("chambre")
	elif _depart == "":
		_depart = ici
	elif ici != _depart:
		_fini = true
	var ombre := _scene.get_node_or_null("Shadow")
	if ombre:
		ombre.died.connect(func() -> void: _morts += 1)


func _entendre(n: Node) -> void:
	if (n is AudioStreamPlayer or n is AudioStreamPlayer3D) and n.stream and n.stream.resource_path.contains("/effets/"):
		var nom: String = n.stream.resource_path.get_file().get_basename()
		if not nom in _bruits:
			_bruits.append(nom)


# --- Les touches ----------------------------------------------------------------

func _tenir(touches: Array) -> void:
	for t: String in _tenues:
		if not t in touches:
			_appuyer(t, false)
	for t: String in touches:
		if not t in _tenues:
			_appuyer(t, true)
	_tenues = touches.duplicate()


func _appuyer(touche: String, enfoncee: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = _place(touche)
	e.keycode = e.physical_keycode
	e.pressed = enfoncee
	Input.parse_input_event(e)


## La touche marquée `touche` sur ce clavier (en AZERTY, « Z » est à la place du W).
func _place(touche: String) -> Key:
	var t := touche.to_lower()
	if t in TOUCHES:
		return TOUCHES[t]
	for k in range(KEY_A, KEY_Z + 1):
		if ControlsConfig.key_label(k as Key) == touche.to_upper():
			return k as Key
	return KEY_NONE


# --- Où il en est (pour la fiche, jamais dit à l'agent) -----------------------------

## L'étape de la fiche d'essai où se trouve l'ombre.
func _etape() -> String:
	var p := _scene.get_node_or_null("Piece")
	match _scene.scene_file_path.get_file().get_basename():
		"chambre": return "chambre"
		"tuyau_refonte": return "bain"
		"cuisine_refonte": return "cuisine_seau" if p.frigo_ouvert else "cuisine_frigo"
		"jardin": return "jardin"
		"salon_refonte":
			if p.lieu == &"bain":
				return "bain"
			if p.antenne_tombee:
				return "sortie"
			if p.deverrouillee:
				return "antenne"
			if p.cave_ouverte and p.lieu in [&"hall", &"salon"]:
				return "salon"
			return "hall" if Monde.entree == &"Entree_Chambre" else "cave"
	return ""


## Bloqué depuis trop longtemps : au début de l'étape `quoi`, comme s'il avait trouvé.
func _passer(quoi: String) -> void:
	_tenir([])
	_preparer([{"touches": [], "duree": 9.0}], 1)
	paused = false
	var ombre := _scene.get_node("Shadow") as ShadowController
	var p := _scene.get_node_or_null("Piece")
	if ombre.is_dead:
		ombre.respawn()
	match quoi:
		"cuisine_seau":
			Monde.recuperer(&"etirer", &"etirer")
			ombre.peut_etirer = true
			ombre.set_form(ShadowController.Form.HUMAN, true)
			ombre.placer(p._m(9.8, 3.75, 0.02), p._m(9.8, 3.0))
			if is_instance_valid(p.morceau):
				p.morceau.queue_free()
			p._ouvrir_frigo(ombre)
		"antenne":
			ombre.placer(p.repere(&"Sous_Canape").global_position + Vector3.UP * 0.01, p._m(-0.6, 5.0))
			p._sur_echarpe(ombre)
		"sortie":
			p._tomber_antenne()
		_:
			var m: Dictionary = PILOTE.MORCEAUX[{"hall": "etage", "bain": "bain", "cuisine_frigo": "cuisine", "cave": "cave", "salon": "salon", "jardin": "jardin"}[quoi]]
			if m.get("etirer", false):
				Monde.recuperer(&"etirer", &"etirer")
			Monde.passer("", m.scene, m.entree, self)


# --- Le lien avec le serveur ------------------------------------------------------

func _rendre_compte() -> void:
	var ombre := _scene.get_node_or_null("Shadow") as ShadowController if _scene else null
	var r := {"vues": _vues, "bruits": _bruits, "morts": _morts, "temps": _temps, "fini": _fini, "ici": "%s#%s" % [_scene.scene_file_path.get_file(), Monde.entree] if _scene else ""}
	if ombre:      # pour nous, jamais pour l'agent
		r["secret"] = {"place": [snappedf(ombre.global_position.x, 0.01), snappedf(ombre.global_position.y, 0.01), snappedf(ombre.global_position.z, 0.01)],
				"forme": "debout" if ombre.form == ShadowController.Form.HUMAN else "flaque", "etiree": ombre.etiree,
				"etape": _etape(), "devant": String(ombre.focus_activate.name) if ombre.focus_activate else (String(ombre.focus_move.name) if ombre.focus_move else "")}
	_lien.put_data((JSON.stringify(r) + "\n").to_utf8_buffer())
	_vues = []
	_bruits = []
	_morts = 0


## Tout est figé ici : le jeu n'avance que par images, et aucune ne passe.
func _attendre_un_ordre() -> bool:
	while true:
		_lien.poll()
		if _lien.get_status() != StreamPeerTCP.STATUS_CONNECTED:
			return false
		var n := _lien.get_available_bytes()
		if n > 0:
			_recu.append_array(_lien.get_data(n)[1])
			var fin := _recu.find(10)
			if fin >= 0:
				var o: Dictionary = JSON.parse_string(_recu.slice(0, fin).get_string_from_utf8())
				_recu = _recu.slice(fin + 1)
				if _fini:
					return false
				if o.has("passer"):
					_passer(o.passer)
					return true
				_preparer(o.gestes, int(o.images))
				return true
		OS.delay_msec(15)
	return false
