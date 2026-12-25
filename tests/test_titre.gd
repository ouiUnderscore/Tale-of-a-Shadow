extends SceneTree
## Test du menu du début, sans fenêtre :
##   godot --headless --path . -s res://tests/test_titre.gd

const CHAMBRE := "res://scenes/levels/chambre.tscn"
const CUISINE := "res://scenes/prototypes/cuisine_refonte.tscn"

var _failures := 0
var _niveau: Node


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	Monde.chemin = "user://test_titre.cfg"
	PenseeAVenir.actives = false
	_oublier()

	# --- Sans partie : Jouer ---
	_check(not MenuTitre.a_montrer(), "un test ne voit pas le menu")
	await _ouvrir()
	var menu := _menu()
	_check(menu != null, "le menu est posé sur la chambre")
	var liste := menu.find_child("Liste", true, false)
	_check(_noms(liste) == ["Jouer", "Choisir une pièce", "Réglages", "Crédits", "Quitter"], "sans partie : %s" % ", ".join(_noms(liste)))
	_check((liste.get_child(0) as Button).has_focus(), "« Jouer » est choisi d'avance")
	var prologue := _niveau.get_node("Prologue") as PrologueEclair
	var ombre := _niveau.get_node("Shadow") as ShadowController
	var enfant := _niveau.find_child("SET_Lit_Enfant", true, false) as Node3D
	_check(prologue.attend and enfant.visible and not ombre.visible and not ombre.is_physics_processing(), "derrière : l'enfant dort, l'ombre n'est pas là")
	_check(not (_niveau.get_node("Hud") as CanvasLayer).visible, "le HUD est caché")

	# Rien ne traverse le menu.
	await _touche(KEY_ESCAPE)
	_check(not (_niveau.find_child("PauseMenu", false, false) as PauseMenu).is_open() and not paused, "Échap n'ouvre pas le menu pause")
	await _touche(KEY_R)
	_check(prologue.attend and is_instance_valid(menu), "R ne fait rien")

	# --- Les pages ---
	await _cliquer(menu, "Reglages")
	var reglages := menu.find_child("OptionsPanel", true, false) as MenuReglages
	_check(reglages.is_visible_in_tree() and not liste.is_visible_in_tree(), "Réglages : le même panneau que dans la pause")
	reglages.ouvrir(MenuReglages.TOUCHES)
	reglages.demander_touche(&"jump")
	await _touche(KEY_ESCAPE)
	_check(reglages.is_visible_in_tree() and not reglages.attend_une_touche(), "Échap annule d'abord l'attente d'une touche")
	await _touche(KEY_ESCAPE)
	_check(liste.is_visible_in_tree() and (menu.find_child("Reglages", true, false) as Button).has_focus(), "puis revient au menu, sur le même bouton")

	await _cliquer(menu, "Credits")
	var page := _page_credits(menu)
	_check(page.is_visible_in_tree(), "Crédits ouverts")
	_verifier_credits()
	var logo := page.find_child("Logo", true, false) as TextureRect
	var ecrits := page.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)
	var bas := logo.get_global_rect().end.y if logo else INF
	# Sans fenêtre, l'écran du test est plus haut que celui du jeu ; le bouton Retour prend le bas.
	var visible := int(ProjectSettings.get_setting("display/window/size/viewport_height")) - 96
	_check(PageCredits.PROJET in ecrits and PageCredits.NOMS in ecrits and bas < visible,
			"le projet, les noms et le logo se voient dès l'ouverture (bas du logo %.0f sur %.0f)" % [bas, visible])
	await _touche(KEY_ESCAPE)

	await _cliquer(menu, "Pieces")
	var grille := menu.find_child("Grille", true, false)
	_check(grille.get_child_count() == Voyage.ETAPES.size() and _ouvertes(grille) == 1, "au début, seule la chambre est ouverte (%d sur %d)" % [_ouvertes(grille), grille.get_child_count()])
	_check(not "cuisine" in _textes(grille), "les pièces à venir ne donnent pas leur nom")
	await _touche(KEY_ESCAPE)

	# --- Jouer : l'ombre s'en va, le prologue commence sans coupure ---
	var camera := root.get_camera_3d()
	var avant := camera.global_position
	await _cliquer(menu, "Jouer")
	_check(not prologue.attend and root.get_camera_3d() == camera and camera.global_position.distance_to(avant) < 0.2, "Jouer : même caméra, qui part d'où elle était")
	await _touche(KEY_ENTER)
	await _attendre_que(func() -> bool: return get_first_node_in_group(MenuTitre.GROUPE) == null, 400)
	_check(not is_instance_valid(menu), "le menu a disparu")
	_check(is_instance_valid(prologue) and not prologue._fini, "le prologue joue")
	await _touche(KEY_SPACE)
	await _frames(5)
	_check(ombre.visible and ombre.is_physics_processing() and (_niveau.get_node("Hud") as CanvasLayer).visible, "Espace le passe : on joue")
	_check(Monde.piece == CHAMBRE and Monde.capacites.is_empty(), "partie neuve")
	await _fermer()

	# --- Le voyage : les pièces atteintes restent ouvertes ---
	Voyage.noter("res://scenes/prototypes/salon_refonte.tscn", &"Entree_Chambre")
	_check(Voyage.atteinte() == 1, "arrivée au palier : notée")
	Voyage.noter(CUISINE, &"Entree_Bonde")
	Voyage.noter("res://scenes/prototypes/salon_refonte.tscn", &"Entree_Chambre")
	_check(Voyage.atteinte() == 4, "la cuisine : tout ce qui précède est ouvert ; revenir en arrière n'enlève rien")
	Voyage.ignorer_la_prochaine = true
	Voyage.noter("res://scenes/levels/jardin.tscn", &"")
	_check(Voyage.atteinte() == 4, "un raccourci de debug n'ouvre rien")
	for i in Voyage.ETAPES.size():
		_check(ResourceLoader.exists((Voyage.ETAPES[i][0] as String).get_slice("#", 0))
				and ResourceLoader.exists("res://assets/ui/pieces/%s.jpg" % Voyage.ETAPES[i][2]), "étape « %s » : scène et image" % Voyage.ETAPES[i][1])

	# --- Avec une partie : Continuer ---
	Monde.recuperer(&"etirer", &"etirer")
	Monde.passer("", CUISINE, &"Entree_Bonde")
	Monde.reinitialiser(false)
	_check(Monde.partie_en_cours() and Monde.capacites.is_empty(), "une partie enregistrée, pas encore chargée")
	await _ouvrir()
	menu = _menu()
	liste = menu.find_child("Liste", true, false)
	_check(_noms(liste).slice(0, 2) == ["Continuer", "Nouvelle partie"], "avec une partie : Continuer d'abord")
	_check((menu.find_child("Lieu", true, false) as Label).text == "la cuisine", "« Continuer » dit où l'on en est")
	_check(Monde.partie_en_cours(), "ouvrir le menu n'efface pas la partie")
	await _cliquer(menu, "Jouer")
	_check((menu.find_child("Question", true, false) as Label).is_visible_in_tree() and Monde.partie_en_cours(), "Nouvelle partie : demande avant d'effacer")
	_check((menu.find_child("Oui", true, false) as Button).has_focus() == false, "« Oui » n'est pas choisi d'avance")
	await _touche(KEY_ESCAPE)
	await _cliquer(menu, "Pieces")
	_check(_ouvertes(menu.find_child("Grille", true, false)) == 5, "cinq pièces ouvertes")
	await _touche(KEY_ESCAPE)
	await _cliquer(menu, "Continuer")
	await _attendre_que(func() -> bool: return current_scene != null and current_scene.scene_file_path == CUISINE, 400)
	_check(current_scene != null and current_scene.scene_file_path == CUISINE, "Continuer : la cuisine")
	_check(Monde.a(&"etirer") and Monde.entree == &"Entree_Bonde", "avec ses pouvoirs, à la bonne entrée")
	_check(not MenuTitre.a_montrer(), "le menu ne revient pas tout seul")

	# --- Menu principal, depuis la pause ---
	await _frames(20)
	var pause := current_scene.find_child("PauseMenu", false, false) as PauseMenu
	pause.open()
	(pause.find_child("MenuPrincipal", true, false) as Button).pressed.emit()
	await _attendre_que(func() -> bool: return current_scene != null and current_scene.scene_file_path == CHAMBRE, 400)
	await _frames(10)
	_niveau = current_scene
	_check(_menu() != null and not paused, "Menu principal : retour au menu du début")
	_check(Monde.partie_en_cours() and _noms(_menu().find_child("Liste", true, false))[0] == "Continuer", "la partie est toujours là")

	# --- Et recommencer pour de vrai ---
	await _cliquer(_menu(), "Jouer")
	await _cliquer(_menu(), "Oui")
	_check(not Monde.partie_en_cours() and Voyage.atteinte() == 4, "Oui : partie effacée, les pièces atteintes restent")
	await _fermer()

	_oublier()
	print("RESULT: %s (%d échec(s))" % ["OK" if _failures == 0 else "ÉCHEC", _failures])
	quit(_failures)


## Chaque auteur de CREDITS.md est cité à l'écran.
func _verifier_credits() -> void:
	var cites := PageCredits.ECOLE + " "
	for partie in PageCredits.PARTIES:
		cites += partie[0] + " " + partie[1] + " " + " ".join(PackedStringArray(partie[2])) + " "
	var manque: Array[String] = []
	var lus := 0
	var colonne := -1
	for ligne in FileAccess.get_file_as_string("res://CREDITS.md").split("\n"):
		if not ligne.begins_with("|"):
			colonne = -1
			continue
		var cases := Array(ligne.split("|")).map(func(c: String) -> String: return c.strip_edges())
		if colonne < 0:
			colonne = cases.find("Auteur")
			if colonne < 0:
				colonne = 999
		elif colonne < cases.size() and not cases[colonne].begins_with("-") and not ligne.contains("addons/"):
			for nom: String in cases[colonne].replace("(photo)", "").split(","):
				lus += 1
				if not cites.contains(nom.strip_edges()):
					manque.append(nom.strip_edges())
	_check(manque.is_empty() and lus > 15, "les %d auteurs de CREDITS.md sont cités %s" % [lus, ", ".join(manque)])


# --- Outils -------------------------------------------------------------------

func _oublier() -> void:
	Monde.reinitialiser()
	if FileAccess.file_exists(Voyage.chemin()):
		DirAccess.remove_absolute(Voyage.chemin())


func _ouvrir() -> void:
	MenuTitre.demander()
	_niveau = (load(CHAMBRE) as PackedScene).instantiate()
	root.add_child(_niveau)
	current_scene = _niveau
	await _frames(10)


func _fermer() -> void:
	current_scene.queue_free()
	await _frames(4)


func _menu() -> MenuTitre:
	return _niveau.find_child("MenuTitre", false, false) as MenuTitre


func _page_credits(menu: Node) -> PageCredits:
	for c in menu.find_children("*", "Control", true, false):
		if c is PageCredits:
			return c
	return null


func _cliquer(menu: Node, nom: String) -> void:
	for b in menu.find_children(nom, "Button", true, false):
		(b as Button).grab_focus()
		(b as Button).pressed.emit()
		break
	await _frames(3)


func _noms(liste: Node) -> Array:
	return liste.get_children().map(func(b: Node) -> String: return (b as Button).text)


func _ouvertes(grille: Node) -> int:
	return grille.get_children().filter(func(b: Node) -> bool: return not (b as Button).disabled).size()


func _textes(grille: Node) -> String:
	var r := ""
	for l in grille.find_children("Nom", "Label", true, false):
		r += (l as Label).text.to_lower() + " "
	return r


func _touche(code: Key) -> void:
	for appuyee in [true, false]:
		var ev := InputEventKey.new()
		ev.physical_keycode = code
		ev.keycode = code
		ev.pressed = appuyee
		Input.parse_input_event(ev)
		await _frames(2)


func _attendre_que(vrai: Callable, images: int) -> void:
	for i in images:
		if vrai.call():
			return
		await process_frame


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _check(ok: bool, label: String) -> void:
	print(("  ok   " if ok else "  FAIL ") + label)
	if not ok:
		_failures += 1
