class_name MenuTitre
extends CanvasLayer
## Le menu du début, posé sur la vraie chambre : l'enfant dort, il pleut. « Jouer »
## lance le prologue sans coupure (voir PrologueEclair.attend et chambre.gd).
##
## Montré au lancement du jeu, après la fin de la démo et par « Menu principal ».
## Ni par les tests (ils ont leur propre boucle), ni par les raccourcis 1 à 9.

signal jouer_demande

const GROUPE := &"menu_titre"
const CHAMBRE := "res://scenes/levels/chambre.tscn"
const NIVEAU := preload("res://scripts/levels/test_level.gd")

## -1 : pas encore décidé ; 1 : à montrer à la prochaine chambre.
static var _demande := -1

## Rend le point de l'écran où l'ombre du titre s'enfuit (la fenêtre).
var fuite := Callable()

var _racine: Control
var _accueil: Control
var _titre: TitreVivant
var _liste: VBoxContainer
var _repere: Repere
var _voile: ColorRect
var _pieces: Control
var _reglages: Control
var _credits: Control
var _question: Control
var _question_texte: Label
var _question_oui := Callable()
var _pages: Array[Control] = []
var _dernier: Button               # le bouton d'où l'on est parti
var _noir: ColorRect
var _ferme := false


static func demander(oui := true) -> void:
	_demande = 1 if oui else 0


static func a_montrer() -> bool:
	if _demande < 0:
		var boucle := Engine.get_main_loop()
		_demande = 1 if boucle and boucle.get_script() == null else 0
	return _demande == 1


func _ready() -> void:
	_demande = 0
	name = "MenuTitre"
	layer = 9
	add_to_group(GROUPE)
	ControlsConfig.load_saved()
	StyleMenu.taire(800)
	_construire()
	_racine.modulate.a = 0.0
	create_tween().tween_property(_racine, "modulate:a", 1.0, 1.4).set_delay(0.7)
	_aller(_accueil)


func _unhandled_input(event: InputEvent) -> void:
	if _ferme:
		return
	if event.is_action_pressed(&"ui_cancel") or event.is_action_pressed(&"pause"):
		_aller(_accueil)
	# Les raccourcis 1 à 9 marchent d'ici ; rien d'autre n'atteint la pièce.
	if event is InputEventKey and (event as InputEventKey).physical_keycode in range(KEY_0, KEY_9 + 1):
		return
	get_viewport().set_input_as_handled()


# --- Ce que font les boutons --------------------------------------------------

func _jouer() -> void:
	if Monde.partie_en_cours():
		_demander("Recommencer depuis le début ?\nTa partie en cours sera effacée.", _lancer)
	else:
		_lancer()


func _lancer() -> void:
	if _ferme:
		return
	Monde.reinitialiser()
	Monde.arriver(CHAMBRE)
	_aller(_accueil)
	_fermer()
	var t := create_tween()
	t.tween_property(_liste, "modulate:a", 0.0, 0.5)
	t.parallel().tween_property(_repere, "modulate:a", 0.0, 0.3)
	t.parallel().tween_property(_voile, "modulate:a", 0.0, 1.6)
	_titre.partir(fuite)
	_titre.partie.connect(queue_free)
	jouer_demande.emit()


func _continuer() -> void:
	_partir_vers(func():
		Monde.reprendre()
		get_tree().change_scene_to_file(Monde.piece))


func _choisir(etape: int) -> void:
	var scene: String = Voyage.ETAPES[etape][0]
	var y_aller := func():
		_partir_vers(func():
			NIVEAU.preparer_arrivee(scene)
			get_tree().change_scene_to_file(scene.get_slice("#", 0)))
	if Monde.partie_en_cours():
		_demander("Commencer à cet endroit ?\nTa partie en cours sera remplacée.", y_aller)
	else:
		y_aller.call()


## Fondu au noir, puis `ensuite`.
func _partir_vers(ensuite: Callable) -> void:
	if _ferme:
		return
	_fermer()
	var t := create_tween()
	t.tween_property(_noir, "color:a", 1.0, 0.9)
	t.tween_callback(ensuite)


## Plus rien ne répond : le même appui ne doit pas aussi passer le prologue.
func _fermer() -> void:
	_ferme = true
	var choisi := get_viewport().gui_get_focus_owner()
	if choisi:
		choisi.release_focus()
	for b in _racine.find_children("*", "BaseButton", true, false):
		(b as BaseButton).focus_mode = Control.FOCUS_NONE
		(b as BaseButton).mouse_filter = Control.MOUSE_FILTER_IGNORE


func _demander(texte: String, oui: Callable) -> void:
	_question_texte.text = texte
	_question_oui = oui
	_aller(_question)


# --- Les pages ----------------------------------------------------------------

func _aller(page: Control) -> void:
	if page != _accueil and _accueil.visible:
		_dernier = get_viewport().gui_get_focus_owner() as Button
	# Les crédits ont la musique de la fin.
	if page == _credits:
		Son.musique(&"fin", 0.0, 2.0)
	elif _credits.visible:
		Son.musique(&"chambre", get_parent().get(&"volume_musique") if &"volume_musique" in get_parent() else 0.0, 2.0)
	for p in _pages:
		p.visible = p == page
	var contenu: Control = page.get_meta(&"contenu", page)
	if contenu.has_method(&"ouvrir"):
		contenu.call(&"ouvrir")
	elif page == _accueil:
		(_dernier if is_instance_valid(_dernier) else _liste.get_child(0) as Button).grab_focus()
	else:
		(page.find_child("Premier", true, false) as Control).grab_focus()


func _construire() -> void:
	_racine = Control.new()
	_racine.name = "Racine"
	_racine.theme = StyleMenu.theme()
	_racine.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_racine)
	_accueil = _faire_accueil()
	_pieces = _faire_pieces()
	var reglages := MenuReglages.new()
	reglages.scene = get_parent()
	reglages.retour.connect(func(): _aller(_accueil))
	_reglages = _page(reglages, 0.55)
	var credits := PageCredits.new()
	credits.retour.connect(func(): _aller(_accueil))
	_credits = _page(credits, 0.85, false)
	_question = _faire_question()
	_noir = _rect(Color(0, 0, 0, 0))
	add_child(_noir)


## Une page plein écran : `contenu` au milieu, la chambre assombrie derrière.
func _page(contenu: Control, sombre: float, centree := true) -> Control:
	var page := Control.new()
	page.set_anchors_preset(Control.PRESET_FULL_RECT)
	page.visible = false
	page.set_meta(&"contenu", contenu)
	page.add_child(_rect(Color(0, 0, 0.02, sombre)))
	if centree:
		var milieu := CenterContainer.new()
		milieu.set_anchors_preset(Control.PRESET_FULL_RECT)
		page.add_child(milieu)
		milieu.add_child(contenu)
	else:
		page.add_child(contenu)
	_racine.add_child(page)
	_pages.append(page)
	return page


func _rect(couleur: Color) -> ColorRect:
	var r := ColorRect.new()
	r.color = couleur
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


func _faire_accueil() -> Control:
	var page := Control.new()
	page.name = "Accueil"
	page.set_anchors_preset(Control.PRESET_FULL_RECT)
	_racine.add_child(page)
	_pages.append(page)
	# Du côté des boutons, un peu plus sombre : ils se lisent sur n'importe quel mur.
	_voile = _rect(Color.WHITE)
	_voile.material = ShaderMaterial.new()
	(_voile.material as ShaderMaterial).shader = preload("res://shaders/voile_menu.gdshader")
	page.add_child(_voile)
	_titre = TitreVivant.new()
	_titre.name = "Titre"
	_titre.position = Vector2(70, 22)
	page.add_child(_titre)
	_repere = Repere.new()
	page.add_child(_repere)
	_liste = VBoxContainer.new()
	_liste.name = "Liste"
	_liste.position = Vector2(108, 272)
	_liste.add_theme_constant_override(&"separation", 2)
	page.add_child(_liste)
	var reprise := Monde.partie_en_cours()
	if reprise:
		var c := _entree("Continuer", _continuer)
		var ou := StyleMenu.texte(Voyage.nom_de(Monde.lieu_enregistre()), 22, true)
		ou.name = "Lieu"
		ou.position = Vector2(c.get_minimum_size().x + 22, 14)
		c.add_child(ou)
	_entree("Nouvelle partie" if reprise else "Jouer", _jouer, "Jouer")
	_entree("Choisir une pièce", func(): _aller(_pieces), "Pieces")
	_entree("Réglages", func(): _aller(_reglages), "Reglages")
	_entree("Crédits", func(): _aller(_credits), "Credits")
	_entree("Quitter", func(): get_tree().quit())
	return page


## Une ligne de la liste : juste des mots ; la petite flaque montre où l'on est.
func _entree(texte: String, au_clic: Callable, nom := "") -> Button:
	var b := StyleMenu.bouton(texte, au_clic, nom)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.custom_minimum_size = Vector2(0, 0)
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	b.add_theme_font_size_override(&"font_size", 36)
	for etat in [&"normal", &"hover", &"pressed", &"hover_pressed", &"focus"]:
		b.add_theme_stylebox_override(etat, StyleBoxEmpty.new())
	b.focus_entered.connect(func(): _repere.suivre(b))
	_liste.add_child(b)
	return b


func _faire_pieces() -> Control:
	var panneau := PanelContainer.new()
	var boite := VBoxContainer.new()
	boite.add_theme_constant_override(&"separation", 18)
	panneau.add_child(boite)
	boite.add_child(StyleMenu.titre("Choisir une pièce"))
	var grille := GridContainer.new()
	grille.name = "Grille"
	grille.columns = 4
	grille.add_theme_constant_override(&"h_separation", 18)
	grille.add_theme_constant_override(&"v_separation", 14)
	boite.add_child(grille)
	var atteinte := Voyage.atteinte()
	for i in Voyage.ETAPES.size():
		grille.add_child(_carte(i, i <= atteinte))
	var retour := StyleMenu.bouton("Retour", func(): _aller(_accueil))
	retour.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	boite.add_child(retour)
	return _page(panneau, 0.55)


## L'image de la pièce et son nom ; pas encore atteinte : du noir et un « ? ».
func _carte(etape: int, atteinte: bool) -> Button:
	var b := StyleMenu.bouton("", _choisir.bind(etape), "Premier" if etape == 0 else "Etape%d" % etape)
	b.custom_minimum_size = Vector2(214, 162)
	b.disabled = not atteinte
	b.focus_mode = Control.FOCUS_ALL if atteinte else Control.FOCUS_NONE
	var image: Control
	if atteinte:
		var vue := TextureRect.new()
		vue.texture = load("res://assets/ui/pieces/%s.jpg" % Voyage.ETAPES[etape][2])
		vue.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		vue.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		image = vue
	else:
		var inconnu := StyleMenu.titre("?", 60)
		inconnu.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		inconnu.modulate.a = 0.35
		image = inconnu
	image.name = "Image"
	image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	image.position = Vector2(9, 9)
	image.size = Vector2(196, 110)
	b.add_child(image)
	var nom := StyleMenu.texte(Voyage.ETAPES[etape][1] if atteinte else "…", 22, not atteinte)
	nom.name = "Nom"
	nom.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nom.position = Vector2(0, 124)
	nom.size = Vector2(214, 30)
	b.add_child(nom)
	return b


func _faire_question() -> Control:
	var panneau := PanelContainer.new()
	var boite := VBoxContainer.new()
	boite.add_theme_constant_override(&"separation", 26)
	panneau.add_child(boite)
	_question_texte = StyleMenu.texte("", 30)
	_question_texte.name = "Question"
	_question_texte.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	boite.add_child(_question_texte)
	var rang := HBoxContainer.new()
	rang.alignment = BoxContainer.ALIGNMENT_CENTER
	rang.add_theme_constant_override(&"separation", 24)
	boite.add_child(rang)
	# « Non » d'abord : un appui de trop ne perd rien.
	rang.add_child(StyleMenu.bouton("Non, la garder", func(): _aller(_accueil), "Premier"))
	rang.add_child(StyleMenu.bouton("Oui", func(): _question_oui.call(), "Oui"))
	return _page(panneau, 0.55)


## La petite flaque à côté du bouton choisi. Elle glisse de l'un à l'autre.
class Repere:
	extends Control

	var _y := -1.0
	var _vers: Control
	var _t := 0.0
	var _vitesse := 0.0

	func _init() -> void:
		name = "Repere"
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func suivre(b: Control) -> void:
		_vers = b

	func _process(delta: float) -> void:
		_t += delta
		if not is_instance_valid(_vers):
			return
		var but := _vers.global_position.y + _vers.size.y * 0.5
		var avant := _y
		_y = but if _y < 0.0 else lerpf(_y, but, 1.0 - exp(-14.0 * delta))
		_vitesse = lerpf(_vitesse, absf(_y - avant) / maxf(delta, 0.001), 0.3)
		global_position = Vector2(_vers.global_position.x - 32.0, _y)
		queue_redraw()

	func _draw() -> void:
		# Elle s'allonge en glissant, comme en jeu.
		var tire := clampf(_vitesse / 900.0, 0.0, 0.7)
		var bord := PackedVector2Array()
		for k in 24:
			var a := TAU * k / 24.0
			var r := 13.0 * (1.0 + 0.08 * sin(a * 3.0 + _t * 3.0))
			bord.append(Vector2(cos(a) * r * (1.25 - tire * 0.5), sin(a) * r * (0.72 + tire)))
		draw_colored_polygon(bord, Color(0.008, 0.01, 0.03))
		bord.append(bord[0])
		draw_polyline(bord, StyleMenu.LAMPE, 2.0, true)
		draw_circle(Vector2(4, 0), 3.6, Color(0.96, 0.96, 1.0), true, -1.0, true)
		draw_circle(Vector2(5.2, 0), 1.7, Color(0.008, 0.01, 0.03), true, -1.0, true)
