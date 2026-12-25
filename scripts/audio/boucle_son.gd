class_name BoucleSon
extends AudioStreamPlayer3D
## Un son en boucle dont on règle la force en continu : `cible`, de 0 (il se
## tait) à 1. Ce qu'on pousse, la main qui s'étire, la télé, l'eau qui fuit…
## Sans fichier, il ne joue rien.

var cible := 0.0
var niveau := 0.0
## Ce que la force gagne ou perd par seconde.
var monte := 6.0
var descend := 4.0
## dB, à pleine force (le gain du fichier s'y ajoute, voir Son.REGLAGES).
var volume := 0.0


## `base` : « effets/meuble », « ambiance/fuite »… `portee` : la distance (m) où
## on l'entend à son volume.
static func creer(base: String, parent: Node, volume_db := 0.0, portee := 3.0) -> BoucleSon:
	var b := BoucleSon.new()
	b.name = "Son" + base.get_file().to_pascal_case()
	var flux := Son.flux_en_boucle(base)
	b.stream = flux[0]
	b.volume = volume_db + flux[1]
	b.volume_db = -80.0
	b.unit_size = portee
	b.max_db = 0.0
	b.attenuation_filter_cutoff_hz = 12000.0
	b.bus = Son.BUS_AMBIANCE if base.begins_with("ambiance/") else Son.BUS_EFFETS
	parent.add_child(b)
	return b


func _process(delta: float) -> void:
	niveau = move_toward(niveau, clampf(cible, 0.0, 1.0), (monte if cible > niveau else descend) * delta)
	if stream == null:
		return
	if niveau <= 0.01:
		if playing:
			stop()
		return
	if not playing:
		# Repart d'un endroit au hasard : on ne reconnaît pas la boucle.
		play(randf() * maxf(stream.get_length() - 0.2, 0.0))
	volume_db = volume + linear_to_db(niveau)
