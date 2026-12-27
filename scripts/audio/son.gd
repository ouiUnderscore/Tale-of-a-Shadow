class_name Son
extends Node
## Sons du jeu : effets ponctuels (2D ou placés dans la pièce), ambiance et
## musique en boucle avec fondu enchaîné. Rien à déclarer dans le projet : le
## nœud se crée tout seul sous la racine au premier appel.
##
## Les fichiers sont cherchés par nom, dans cet ordre d'extension :
##   res://assets/audio/effets/<nom>.(ogg|wav|mp3)
##   res://assets/audio/effets/<nom>_1 … _8   (variantes tirées au hasard)
##   res://assets/audio/ambiance/<nom>.*       res://assets/audio/musique/<nom>.*
## Pour remplacer un son provisoire, il suffit de déposer un fichier du même
## nom ; un nom sans fichier ne joue rien (pas d'erreur).
##
## Bus créés au besoin : Musique, Ambiance, Effets (avec une petite réverbération
## de pièce). Le mélange passe par un limiteur : plusieurs sons forts à la fois (le
## tonnerre, la rafale, l'orage) ne grésillent plus. Pendant un ralenti
## (Engine.time_scale < 1), les effets lancés sont plus graves et la réverbération
## plus longue.

const DOSSIER := "res://assets/audio/"
## Un fichier compressé (le vrai son) passe avant un .wav du même nom (le son
## provisoire généré par tools/audio/generer_sons.py).
const EXTENSIONS := ["ogg", "mp3", "wav"]
const BUS_MUSIQUE := &"Musique"
const BUS_AMBIANCE := &"Ambiance"
const BUS_EFFETS := &"Effets"
## Le plus fort que le mélange puisse sortir (dB). Mesuré le 27/12 : sans limiteur, la
## coupure du prologue montait à +5,5 dB, au-delà de ce que la carte son sait rendre.
const PLAFOND := -1.0

## Réglages par son, pour utiliser un fichier tel quel sans le retoucher :
##   gain     dB ajoutés (les fichiers n'ont pas tous le même niveau)
##   debut    s sautées au début (silence avant le son)
##   duree    s jouées, puis fondu de sortie (0 = jusqu'au bout)
##   decoupes [[debut, duree], …] : plusieurs sons dans un même fichier, un
##            morceau tiré au hasard à chaque fois
##   boucle   [debut, fin] : partie jouée en boucle (sons longs avec des
##            silences ou des à-coups au début et à la fin)
##   coup     s jouées, prises au hasard, quand une boucle sert en coup isolé
## Une clé de variante (« effets/x_2 ») complète la clé du son (« effets/x »).
## Niveaux mesurés sur les fichiers des 9 et 10/12/2026 (pic et moyenne),
## alignés sur les sons provisoires. Les effets courts sont déjà à niveau et sans
## silence (tools/audio/sons_choisis.py) : pas de réglage.
const REGLAGES := {
	"effets/glisse_flaque": {"gain": 20.0, "boucle": [0.0, 29.9], "coup": 0.9},
	"effets/brulure": {"gain": 12.0, "boucle": [0.0, 29.9]},
	# Les livres et la lampe de la chambre : les sons d'origine, trouvés à la main
	# et repris le 25/12/2026 avec leurs réglages. Deux chutes dans le même fichier.
	"effets/livre_choc": {"gain": 5.0, "decoupes": [[0.47, 0.45], [2.62, 0.45]]},
	"effets/livres_glissent": {"gain": -4.0},   # entre le coup et les chocs
	"effets/lampe_choc": {"gain": 2.0, "debut": 0.2},
	"effets/lampe_gresille": {"gain": 6.0, "duree": 0.8},
	"ambiance/chambre_nuit": {"gain": 26.0},
	"musique/chambre": {"gain": 16.0},
	# Freesound, CC0 (16/12/2026), niveaux mesurés : orage -29 dB, frigo
	# -30 dB, ventilateur -44,5 dB en moyenne ; visés vers -24 à -34 dB.
	"ambiance/orage": {"gain": 5.0},
	"ambiance/cuisine": {"gain": -4.0},
	"ambiance/ventilateur": {"gain": 10.0},
	# Freesound, CC0 (17/12/2026) : douche -37,8 dB, très régulière (boucle
	# entière) ; robinet -35 dB, la poignée puis l'eau : 3 s suffisent, la
	# douche prend le relais.
	"ambiance/douche": {"gain": 6.0},
	"effets/robinet": {"gain": 6.0, "duree": 3.0},
	# Choisis à l'écoute le 25/12/2026. Les fonds sont à -24 dB, les musiques à
	# -20 dB (et leur bus à -6) : on les entend à peine sous les gestes.
	"effets/frigo": {"gain": 2.0},
	"effets/saut_humain": {"gain": 2.0},
	"effets/action_cle": {"gain": -5.0},   # il s'ajoute au choc des livres
	"effets/projecteur": {"gain": 3.0},
	"ambiance/maison_nuit": {"gain": -9.0},
	"ambiance/cave": {"gain": -7.0},
	"ambiance/glouglou": {"gain": -6.0},
	"musique/ouverture": {"gain": -1.5},   # « doucement », sur la page d'écoute
	"musique/maison": {"gain": -9.0},
	"musique/cave": {"gain": -13.0},
	"musique/jardin": {"gain": -5.0},
	"musique/fin": {"gain": -2.0},
}

static var _instance: Son

var _cache := {}                        # chemin sans extension -> Array[AudioStream]
var _boucles := {}                      # bus -> AudioStreamPlayer en cours
var _attente := {}                      # bus -> ce qu'on a demandé avant d'être dans l'arbre


static func instance() -> Son:
	if is_instance_valid(_instance):
		return _instance
	var arbre := Engine.get_main_loop() as SceneTree
	_instance = Son.new()
	_instance.name = "Son"
	_instance.process_mode = Node.PROCESS_MODE_ALWAYS
	# Différé : on est souvent appelé depuis un _ready, racine occupée.
	arbre.root.add_child.call_deferred(_instance)
	return _instance


## Effet ponctuel. `ou` : position dans la pièce (son 3D) ou null (son 2D). `ton` : plus
## aigu au-dessus de 1, plus grave en dessous.
static func jouer(nom: StringName, ou: Variant = null, volume_db := 0.0, variation := 0.06, ton := 1.0) -> void:
	instance()._jouer(nom, ou, volume_db, variation, ton)


## Ambiance en boucle (remplace la précédente en fondu). Nom vide : silence.
static func ambiance(nom: StringName, volume_db := 0.0, duree_fondu := 2.0) -> void:
	instance()._boucle(BUS_AMBIANCE, "ambiance/", nom, volume_db, duree_fondu)


## Musique en boucle (remplace la précédente en fondu). Nom vide : silence.
static func musique(nom: StringName, volume_db := 0.0, duree_fondu := 3.0) -> void:
	instance()._boucle(BUS_MUSIQUE, "musique/", nom, volume_db, duree_fondu)


## Effet à faire tourner en boucle par un lecteur à soi (ex. grésillement qui
## suit l'ombre) : le flux prêt à boucler et son gain, ou null s'il n'y a pas
## de fichier.
static func boucle_effet(nom: StringName) -> Array:
	var base := "effets/" + String(nom)
	var flux := instance()._charger(base)
	if flux.is_empty():
		return [null, 0.0]
	return [instance()._en_boucle(flux[0]), reglage(base, flux[0])]


## Un son prêt à boucler et son gain (dB), pour BoucleSon ; [null, 0.0] sans fichier.
static func flux_en_boucle(base: String) -> Array:
	var flux := instance()._charger(base)
	if flux.is_empty():
		return [null, 0.0]
	return [instance()._en_boucle(flux[0]), float(reglage(base, flux[0]).get("gain", 0.0))]


## Un son en boucle posé dans la pièce (`base`, ex. « ambiance/glouglou ») :
## on l'entend plus fort en s'en approchant. Rien (null) s'il n'y a pas
## encore de fichier : le jeu reste muet à cet endroit.
static func poser_boucle(base: String, parent: Node, ou: Vector3, volume_db := 0.0,
		portee := 1.5) -> AudioStreamPlayer3D:
	var flux := instance()._charger(base)
	if flux.is_empty():
		return null
	var lecteur := AudioStreamPlayer3D.new()
	lecteur.name = base.get_file().capitalize().replace(" ", "")
	lecteur.stream = instance()._en_boucle(flux[0])
	lecteur.volume_db = volume_db + float(reglage(base, flux[0]).get("gain", 0.0))
	lecteur.unit_size = portee
	lecteur.bus = BUS_AMBIANCE if AudioServer.get_bus_index(BUS_AMBIANCE) >= 0 else &"Master"
	lecteur.autoplay = true
	parent.add_child(lecteur)
	lecteur.global_position = ou
	return lecteur


## Réglages d'un son (`base`, ex. « effets/pas »), complétés par ceux de la
## variante `flux` si elle en a.
static func reglage(base: String, flux: AudioStream = null) -> Dictionary:
	var r: Dictionary = REGLAGES.get(base, {}).duplicate()
	if flux:
		var variante := flux.resource_path.get_basename().trim_prefix(DOSSIER)
		if variante != base:
			r.merge(REGLAGES.get(variante, {}), true)
	return r


func _init() -> void:
	_preparer_bus()


func _ready() -> void:
	for bus: StringName in _attente:
		_boucle.callv([bus] + _attente[bus])
	_attente.clear()


func _exit_tree() -> void:
	_cache.clear()
	if _instance == self:
		_instance = null


func _process(_delta: float) -> void:
	# Ralenti : la pièce « résonne » plus.
	var i := AudioServer.get_bus_index(BUS_EFFETS)
	var reverb := AudioServer.get_bus_effect(i, 0) as AudioEffectReverb
	if reverb:
		var lent := 1.0 - clampf(Engine.time_scale, 0.0, 1.0)
		reverb.room_size = lerpf(0.35, 0.8, lent)
		reverb.wet = lerpf(0.12, 0.3, lent)


func _preparer_bus() -> void:
	for nom in [BUS_MUSIQUE, BUS_AMBIANCE, BUS_EFFETS]:
		if AudioServer.get_bus_index(nom) != -1:
			continue
		AudioServer.add_bus()
		var i := AudioServer.bus_count - 1
		AudioServer.set_bus_name(i, nom)
		AudioServer.set_bus_send(i, &"Master")
		if nom == BUS_EFFETS:
			var reverb := AudioEffectReverb.new()
			reverb.room_size = 0.35
			reverb.damping = 0.6
			reverb.wet = 0.12
			reverb.dry = 1.0
			AudioServer.add_bus_effect(i, reverb)
	_preparer_limiteur()
	# Le niveau de chaque bus, et le volume choisi par le joueur.
	SonsConfig.appliquer()


## Il retient les pointes, et elles seules ; le reste passe tel quel.
func _preparer_limiteur() -> void:
	for e in AudioServer.get_bus_effect_count(0):
		if AudioServer.get_bus_effect(0, e) is AudioEffectHardLimiter:
			return
	var limiteur := AudioEffectHardLimiter.new()
	limiteur.ceiling_db = PLAFOND
	limiteur.release = 0.12
	AudioServer.add_bus_effect(0, limiteur)


func _jouer(nom: StringName, ou: Variant, volume_db: float, variation: float, ton := 1.0) -> void:
	var base := "effets/" + String(nom)
	var flux := _charger(base)
	if flux.is_empty():
		return
	if not is_inside_tree():
		await tree_entered
	var choisi: AudioStream = flux.pick_random()
	var r := reglage(base, choisi)
	var debut: float = r.get("debut", 0.0)
	var duree: float = r.get("duree", 0.0)
	if r.has("decoupes"):
		var morceau: Array = (r["decoupes"] as Array).pick_random()
		debut = morceau[0]
		duree = morceau[1]
	if duree <= 0.0 and r.has("coup"):
		duree = r["coup"]
		debut = randf_range(r["boucle"][0], r["boucle"][1] - duree)
	var hauteur := ton * randf_range(1.0 - variation, 1.0 + variation)
	hauteur *= lerpf(1.0, clampf(Engine.time_scale, 0.25, 1.0), 0.5)
	var lecteur: Node
	if ou is Vector3:
		var l3 := AudioStreamPlayer3D.new()
		l3.unit_size = 3.0                 # échelle de la pièce : audible à 2-3 m
		l3.attenuation_filter_cutoff_hz = 12000.0
		l3.max_db = maxf(3.0, float(r.get("gain", 0.0)))   # un fichier faible doit pouvoir monter
		lecteur = l3
	else:
		lecteur = AudioStreamPlayer.new()
	lecteur.set(&"stream", choisi)
	lecteur.set(&"bus", BUS_EFFETS)
	lecteur.set(&"volume_db", volume_db + float(r.get("gain", 0.0)))
	lecteur.set(&"pitch_scale", hauteur)
	lecteur.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(lecteur)
	if lecteur is Node3D:
		(lecteur as Node3D).global_position = ou
	lecteur.call(&"play", debut)
	lecteur.connect(&"finished", lecteur.queue_free)
	if duree > 0.0:
		# Durée en temps réel : un son ralenti (plus grave) dure plus longtemps.
		var fondu := minf(0.12, duree * 0.3)
		var t := lecteur.create_tween().set_ignore_time_scale()
		t.tween_interval((duree - fondu) / hauteur)
		t.tween_property(lecteur, "volume_db", -60.0, fondu / hauteur)
		t.tween_callback(lecteur.queue_free)


func _boucle(bus: StringName, dossier: String, nom: StringName, volume_db: float, duree: float) -> void:
	if not is_inside_tree():
		# Seule la dernière demande compte (25/12 : au lancement, deux ambiances
		# démarraient, et la première ne s'arrêtait plus de toute la partie).
		_attente[bus] = [dossier, nom, volume_db, duree]
		return
	var ancien: AudioStreamPlayer = _boucles.get(bus)
	var flux: Array = [] if nom == &"" else _charger(dossier + String(nom))
	volume_db += float(REGLAGES.get(dossier + String(nom), {}).get("gain", 0.0))
	if ancien and is_instance_valid(ancien) and not flux.is_empty() and ancien.get_meta(&"source", null) == flux[0]:
		# Déjà en cours : il continue, au volume demandé.
		if not is_equal_approx(ancien.get_meta(&"volume"), volume_db):
			_fondre(ancien, volume_db, duree)
		return
	if ancien and is_instance_valid(ancien):
		_fondre(ancien, -60.0, duree).tween_callback(ancien.queue_free)
		_boucles.erase(bus)
	if flux.is_empty():
		return
	var lecteur := AudioStreamPlayer.new()
	lecteur.stream = _en_boucle(flux[0])
	lecteur.set_meta(&"source", flux[0])
	lecteur.bus = bus
	lecteur.volume_db = -60.0
	add_child(lecteur)
	lecteur.play()
	_fondre(lecteur, volume_db, duree)
	_boucles[bus] = lecteur


## Un seul fondu à la fois par lecteur : le dernier demandé l'emporte.
func _fondre(lecteur: AudioStreamPlayer, volume_db: float, duree: float) -> Tween:
	if lecteur.has_meta(&"fondu"):
		(lecteur.get_meta(&"fondu") as Tween).kill()
	var t := lecteur.create_tween()
	t.tween_property(lecteur, "volume_db", volume_db, duree).set_trans(Tween.TRANS_SINE)
	lecteur.set_meta(&"fondu", t)
	lecteur.set_meta(&"volume", volume_db)
	return t


## Une copie du flux qui boucle. Jamais le flux lui-même : il est partagé
## (cache de Son, ressource chargée), et un même son sert aussi en coup isolé
## (23/12 : « glisse_flaque », mis en boucle pour la flaque, bouclait ensuite
## sans fin à chaque à-coup de la descente).
func _en_boucle(flux: AudioStream) -> AudioStream:
	if flux is AudioStreamWAV:
		var w := flux.duplicate() as AudioStreamWAV
		if w.loop_mode == AudioStreamWAV.LOOP_DISABLED:
			w.loop_mode = AudioStreamWAV.LOOP_FORWARD
			w.loop_begin = 0
			w.loop_end = int(w.get_length() * w.mix_rate)
		return w
	elif flux is AudioStreamOggVorbis:
		var o := flux.duplicate() as AudioStreamOggVorbis
		o.loop = true
		return o
	elif flux is AudioStreamMP3:
		var m := flux.duplicate() as AudioStreamMP3
		m.loop = true
		return m
	return flux


## Toutes les variantes d'un son (`nom`, puis `nom_1` … `nom_8`).
func _charger(base: String) -> Array:
	if _cache.has(base):
		return _cache[base]
	var trouves: Array = []
	for suffixe in [""] + range(1, 9).map(func(k): return "_%d" % k):
		for ext in EXTENSIONS:
			var chemin: String = DOSSIER + base + str(suffixe) + "." + ext
			if ResourceLoader.exists(chemin):
				trouves.append(load(chemin))
				break
	_cache[base] = trouves
	return trouves
