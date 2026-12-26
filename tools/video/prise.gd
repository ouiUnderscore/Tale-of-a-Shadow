extends "res://tools/video/pilote_demo.gd"
## Filme un seul plan de la démo, image par image : le pilote joue le morceau,
## et l'écran n'est calculé que pendant le plan. Bien plus léger que de filmer le
## morceau entier (voir tools/video/prise.ps1, qui le lance sans faire chauffer le PC).
##
##     -- cuisine                             sans fenêtre : le journal, pour trouver les instants
##     -- cuisine 26.2 7.2 2.95 dossier       filme 7,2 s dès 26,2 s, une image toutes les 2,95/30 s
##
## Les images (0000.jpg…) sont déjà à la vitesse du montage : 30 par seconde.
## À lancer avec --fixed-fps 30, comme un film.

## Images calculées avant la première : le brouillard et les reflets se posent.
const CHAUFFE := 4

var _de := -1.0
var _duree := 0.0
var _vite := 1.0
var _dossier := ""
var _vues := 0
var _prises := 0
var _reprise := 0
var _a_garder := false
var _active := true
## La taille des images ; variable REPERAGE=1 : tout petit, pour chercher un instant.
var _taille := Vector2i(1152, 648)
var _dernier := ""
var _debut_reel := 0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() >= 5:
		_de = float(args[1])
		_duree = float(args[2])
		_vite = float(args[3])
		_dossier = args[4]
		if args.size() > 5:
			_reprise = int(args[5])       # reprendre une prise coupée
			_prises = _reprise
		DirAccess.make_dir_recursive_absolute(_dossier)
	if OS.get_environment("REPERAGE") == "1":
		_taille = Vector2i(320, 180)
	process_frame.connect(_avant_image)
	_debut_reel = Time.get_ticks_msec()
	super()


## La vue du jeu est désactivée en dehors du plan : un pas coûte alors 4 ms au lieu
## de 760 (éteindre la boucle de rendu ne suffit pas, Godot dessine quand même).
func _avant_image() -> void:
	if _dossier == "":
		_suivre_le_fil()
		return
	if _a_garder:              # le pas précédent vient d'être dessiné
		root.get_texture().get_image().save_jpg(_dossier.path_join("%04d.jpg" % _prises), 0.95)
		_prises += 1
		if _prises % 10 == 1:
			_log("image %d, réel %.0f s" % [_prises, (Time.get_ticks_msec() - _debut_reel) / 1000.0])
	var t := _vues / 30.0
	_vues += 1
	if t >= _de + _duree - 1e-4:
		_log("PRISE FINIE : %d images, %.0f s" % [_prises, (Time.get_ticks_msec() - _debut_reel) / 1000.0])
		quit()
		return
	var but := _de + _prises * _vite / 30.0
	_a_garder = t >= but - 1e-4
	var chauffe := _prises == _reprise and t >= but - CHAUFFE / 30.0
	if chauffe and root.size != _taille:
		root.size = _taille
	var touches := current_scene.get_node_or_null("Hud") as CanvasLayer if current_scene else null
	if touches and (_a_garder or chauffe):
		touches.visible = false
	if _active != (_a_garder or chauffe):
		_active = not _active
		RenderingServer.viewport_set_active(root.get_viewport_rid(), _active)


## Le fil du morceau : une ligne quand la caméra, la forme ou l'humeur change.
func _suivre_le_fil() -> void:
	if not is_instance_valid(ombre) or not ombre.is_inside_tree():
		return
	var cam := root.get_camera_3d()
	var etat := "%s  %s  %s%s%s  %s" % [cam.name if cam else &"?", "debout" if ombre.form == ShadowController.Form.HUMAN else "flaque",
			ombre.humeur.nom if ombre.humeur else &"", "  action" if ombre.is_in_action() else "", "  étirée" if ombre.etiree else "",
			" ".join(root.find_children("*", "", true, false).filter(func(n: Node) -> bool: return n is PenseeDessin or n is BrasEncre).map(func(n: Node) -> String: return "dessin" if n is PenseeDessin else "bras"))]
	if etat != _dernier:
		_dernier = etat
		_log("   · " + etat)
