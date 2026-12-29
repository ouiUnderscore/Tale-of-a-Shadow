class_name Monde
extends RefCounted
## État du monde continu : ce que l'ombre a retrouvé d'elle-même et où elle en
## est du voyage (chambre → cuisine → cave → salon → hall → jardin → forêt).
##
## Même principe que GraphicsConfig : des variables statiques, enregistrées
## dans user://monde.cfg à chaque passage de pièce. Chaque lancement repart
## d'une partie neuve : la sauvegarde n'est relue que par reprendre()
## (« Continuer », dans MenuTitre).
##
## Les morceaux de soi : au prologue, quand l'enfant lui échappe, la tempête
## arrache des gouttes de l'ombre. En récupérer une rend un pouvoir naturel d'ombre (monter
## sur les murs, s'étirer...) et un peu de la taille perdue (qui ne revient
## qu'une fois sortie de la maison : voir MAISON).

const CHEMIN_DEFAUT := "user://monde.cfg"
const SECTION := "monde"

## Les pièces du voyage, dans l'ordre (sert à la progression de la tempête).
const PIECES := [
	"res://scenes/levels/chambre.tscn",
	"res://scenes/prototypes/salon_refonte.tscn",   # la maison : hall, étage, salle de bain, cave, salon
	"res://scenes/prototypes/tuyau_refonte.tscn",
	"res://scenes/prototypes/cuisine_refonte.tscn",
	"res://scenes/levels/jardin.tscn",
]
## Les pièces de la maison : leurs portes, abris et sauts sont réglés pour la
## taille du départ. Les morceaux y rendent leur pouvoir, mais la taille
## retrouvée ne revient qu'une fois dehors (jardin, forêt).
const MAISON := [
	"res://scenes/levels/chambre.tscn",
	"res://scenes/prototypes/salon_refonte.tscn",
	"res://scenes/prototypes/tuyau_refonte.tscn",
	"res://scenes/prototypes/cuisine_refonte.tscn",
	# Les anciennes pièces, hors du parcours, gardées en attendant l'essai.
	"res://scenes/levels/salle_de_bain.tscn",
	"res://scenes/levels/descente.tscn",
	"res://scenes/levels/cuisine.tscn",
	"res://scenes/levels/cave.tscn",
	"res://scenes/levels/salon.tscn",
	"res://scenes/levels/hall.tscn",
]
## Gain de taille par morceau récupéré, hors de la maison (facteur appliqué à
## l'échelle de la pièce) : 6 morceaux → ×1,75.
const GAIN_PAR_MORCEAU := 0.125

## Fichier de sauvegarde (les tests en prennent un autre).
static var chemin := CHEMIN_DEFAUT
## Identifiants des morceaux récupérés, et capacités qu'ils ont rendues.
static var morceaux: Array[StringName] = []
static var capacites: Array[StringName] = []
## Pièces terminées (chemins de scène).
static var pieces_faites: Array[String] = []
## Pièce où reprendre, et nom du nœud d'arrivée dans cette pièce ("" : le
## départ prévu par la scène).
static var piece := ""
static var entree: StringName = &""
## État de la maison, qui survit aux changements de pièce : chaque pièce y
## note ce que l'ombre y a changé (fusible déplacé, lampe tournée...) et le
## relit à son arrivée. Clés : « piece/chose ».
static var etat := {}
static var _charge := true   # partie neuve à chaque lancement


## Reprend la partie enregistrée (rien à faire si elle n'existe pas).
static func reprendre() -> void:
	_charge = false
	charger()


## Charge la sauvegarde une fois, si reprendre() l'a demandé.
static func charger() -> void:
	if _charge:
		return
	_charge = true
	var cfg := ConfigFile.new()
	if cfg.load(chemin) != OK:
		return
	morceaux = _noms(cfg.get_value(SECTION, "morceaux", []))
	capacites = _noms(cfg.get_value(SECTION, "capacites", []))
	pieces_faites.assign(cfg.get_value(SECTION, "pieces_faites", []))
	piece = cfg.get_value(SECTION, "piece", "")
	entree = StringName(cfg.get_value(SECTION, "entree", ""))
	etat = cfg.get_value(SECTION, "etat", {})


## Vrai s'il y a une partie enregistrée, plus loin que la chambre.
static func partie_en_cours() -> bool:
	var ou := lieu_enregistre().get_slice("#", 0)
	return ou != "" and ou != PIECES[0] and ResourceLoader.exists(ou)


## Où en est la partie enregistrée (« scène#Entrée »), sans la charger.
static func lieu_enregistre() -> String:
	var cfg := ConfigFile.new()
	if cfg.load(chemin) != OK:
		return ""
	return "%s#%s" % [cfg.get_value(SECTION, "piece", ""), cfg.get_value(SECTION, "entree", "")]


## Vrai si la partie enregistrée, sans la charger, a cette note ou ce pouvoir.
static func enregistre(cle: String, capacite: StringName) -> bool:
	var cfg := ConfigFile.new()
	if cfg.load(chemin) != OK:
		return false
	return (cfg.get_value(SECTION, "etat", {}) as Dictionary).get(cle, false) \
			or capacite in _noms(cfg.get_value(SECTION, "capacites", []))


static func sauvegarder() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value(SECTION, "morceaux", Array(morceaux))
	cfg.set_value(SECTION, "capacites", Array(capacites))
	cfg.set_value(SECTION, "pieces_faites", Array(pieces_faites))
	cfg.set_value(SECTION, "piece", piece)
	cfg.set_value(SECTION, "entree", String(entree))
	cfg.set_value(SECTION, "etat", etat)
	cfg.save(chemin)


## Nouvelle partie : tout oublier (et effacer la sauvegarde si `effacer`).
static func reinitialiser(effacer := true) -> void:
	morceaux.clear()
	capacites.clear()
	pieces_faites.clear()
	piece = ""
	entree = &""
	etat = {}
	_charge = true
	if effacer and FileAccess.file_exists(chemin):
		DirAccess.remove_absolute(chemin)


## Vrai si l'ombre a retrouvé ce pouvoir.
static func a(capacite: StringName) -> bool:
	charger()
	return capacite in capacites


## Un morceau de soi est récupéré : son pouvoir revient. Faux s'il l'était déjà.
static func recuperer(id: StringName, capacite: StringName = &"") -> bool:
	charger()
	if id in morceaux:
		return false
	morceaux.append(id)
	if capacite != &"" and not capacite in capacites:
		capacites.append(capacite)
	sauvegarder()
	return true


## Valeur notée dans l'état de la maison (`defaut` si rien n'est noté).
static func lire(cle: String, defaut: Variant = null) -> Variant:
	charger()
	return etat.get(cle, defaut)


## Note une valeur dans l'état de la maison, et enregistre.
static func noter(cle: String, valeur: Variant) -> void:
	charger()
	etat[cle] = valeur
	sauvegarder()


## Le tableau de la cave : un seul fusible, sur un des trois circuits ; seul
## ce circuit a du courant. Sur la cuisine au départ.
const CIRCUITS: Array[StringName] = [&"cuisine", &"salon", &"cave"]


## Le circuit qui a le fusible.
static func fusible() -> StringName:
	return StringName(lire("maison/fusible", "cuisine"))


## Vrai si `circuit` a le courant (le fusible est sur lui).
static func courant(circuit: StringName) -> bool:
	return fusible() == circuit


## Pose le fusible sur `circuit`, et enregistre.
static func poser_fusible(circuit: StringName) -> void:
	noter("maison/fusible", String(circuit))


## Facteur de taille dû aux morceaux récupérés, dans `scene` (par défaut la
## pièce courante) : 1 au départ, et toujours 1 dans la maison.
static func facteur_taille(scene := "") -> float:
	charger()
	if (scene if scene != "" else piece) in MAISON:
		return 1.0
	return 1.0 + GAIN_PAR_MORCEAU * morceaux.size()


## Avancée du voyage, 0 (chambre) à 1 (dernière pièce) : l'œil de la tempête
## s'éloigne d'autant.
static func avancee() -> float:
	var i := PIECES.find(piece)
	return 0.0 if i <= 0 else float(i) / float(PIECES.size() - 1)


## Note la pièce courante (appelé à l'arrivée dans une pièce du monde continu).
static func arriver(scene: String) -> void:
	charger()
	piece = scene


## La pièce `depuis` est terminée : on part vers `scene`, où l'ombre apparaîtra
## sur le nœud `vers` (Marker3D ou autre Node3D). Enregistre, puis change de
## scène si `arbre` est donné.
static func passer(depuis: String, scene: String, vers: StringName, arbre: SceneTree = null) -> void:
	charger()
	if depuis != "" and not depuis in pieces_faites:
		pieces_faites.append(depuis)
	piece = scene
	entree = vers
	sauvegarder()
	if arbre:
		EcranPassage.aller(arbre, scene)


static func _noms(liste: Array) -> Array[StringName]:
	var r: Array[StringName] = []
	for x in liste:
		r.append(StringName(x))
	return r
