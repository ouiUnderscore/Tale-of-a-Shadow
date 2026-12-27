class_name Ouverture
extends Control
## L'ouverture du jeu (27/12) : qui l'a fait, joué par l'ombre dessinée du menu. Sous une
## lampe, elle crache le logo de l'université, l'avale, fait jaillir nos trois noms en
## rebondissant, puis se redresse à côté du logo de Godot. À la fin elle emplit l'écran, ses
## yeux se ferment, et l'encre s'ouvre sur la chambre.
##
## La chambre se charge derrière (EcranPassage) ; pas encore prête, l'ombre patiente à côté
## du dernier logo. Une touche passe à la suite (`passer`).
##
## Tout se déduit de `t`, le temps écoulé : passer, c'est avancer `t`. Coordonnées : le
## centre de l'écran en (0, 0), y vers le bas, 1 = sa hauteur.

const ECOLE := "Projet de M2 TILL-A"
const JEU_DE := "Un jeu de"
const NOMS: Array[String] = ["Kévin Tambon", "Clément Mabileau", "Émilie Zammit"]
const MOTEUR := "Fait avec Godot"
const LOGO_ECOLE := preload("res://assets/ui/logo_ubo.png")
const LOGO_MOTEUR := preload("res://assets/ui/logo_godot.svg")

const ENCRE := PenseeDessin.ENCRE
const OEIL := Color(0.95, 0.96, 1.0)
## La pluie de la chambre, tout bas ; la chambre la remonte.
const PLUIE := -16.0
## Sa musique part quand l'ombre arrive. Elle s'éteint tout doucement dès que l'encre remplit
## l'écran, pendant que celle de la chambre monte : jamais de coupure.
const MUSIQUE := 0.35
const FONDU := 7.0
## Les bruits : [instant où il part, nom, ton]. Il part un peu avant ce qu'on voit, le temps
## que son attaque arrive. À chaque nom, le rebond monte d'un ton.
const BRUITS := [
	[0.16, &"ouverture_lampe", 1.0], [1.08, &"ouverture_crache", 1.0],
	[A + 0.4, &"ouverture_hop", 1.0], [A + 0.98, &"ouverture_mot", 1.0],
	[A + SAUTS[0], &"ouverture_rebond", 1.0], [A + SAUTS[1], &"ouverture_rebond", 1.12], [A + SAUTS[2], &"ouverture_rebond", 1.26],
	[B + 0.49, &"ouverture_lettres", 1.0], [TOMBE - 0.055, &"ouverture_chute", 1.0],
]

## La ligne où les choses sont posées, et celle où glisse la flaque.
const SOL := 0.1
const DEVANT := SOL + 0.075
## Les cartes : le logo de l'école, les noms (depuis A), Godot (depuis B).
const A := 2.9
const B := 6.5
## On peut s'arrêter là.
const FIN := 9.0
## Les noms : la hauteur des lettres, l'instant où elle retombe devant chacun.
const NOM := 0.071
const SAUTS := [1.4, 1.72, 2.04]

var avance := 0.0
var t := 0.0
## 0 : la scène ; 1 : l'encre a rempli l'écran.
var plein := 0.0

var _ouvre := 0.0
## La musique : 0 pas encore, 1 elle joue, 2 elle s'éteint.
var _air := 0
var _k := 648.0
var _centre := Vector2.ZERO
var _balance := 0.0
var _lampe := 0.0
var _fond := ColorRect.new()
var _scene := Control.new()
var _groupe := CanvasGroup.new()
var _toile := Control.new()
var _dessus := Control.new()
## Ses oreilles, les mêmes que dans les dessins de ses pensées.
var _plume := PenseeDessin.new()
var _largeurs := {}
## Les yeux de cette image : [place, rayon, ouverture, regard, joie].
var _yeux: Array[Array] = []


func _init() -> void:
	name = "Ouverture"
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/fond_ouverture.gdshader")
	_fond.material = mat
	mat = ShaderMaterial.new()
	mat.shader = preload("res://shaders/encre_dessinee.gdshader")
	_groupe.material = mat
	_groupe.fit_margin = 24.0
	_groupe.clear_margin = 24.0
	for c: Control in [_fond, _scene, _toile, _dessus]:
		c.set_anchors_preset(Control.PRESET_FULL_RECT)
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fond)
	add_child(_scene)
	add_child(_groupe)
	_groupe.add_child(_toile)
	add_child(_dessus)
	_scene.draw.connect(_dessiner_scene)
	_toile.draw.connect(_dessiner_encre)
	_dessus.draw.connect(_dessiner_dessus)
	_plume._feuille = _toile


func _ready() -> void:
	Son.ambiance(&"chambre_nuit", PLUIE, 5.0)


func _exit_tree() -> void:
	_plume.free()


## La chambre peut arriver : le dernier logo est posé, et on a eu le temps de le voir.
func peut_finir() -> bool:
	return t >= FIN


## Une touche : la carte suivante.
func passer() -> void:
	for fin: float in [A, B, FIN]:
		if t < fin:
			t = fin
			return


## Ce que règle l'écran de chargement : l'encre qui s'ouvre.
func regler(quoi: StringName, valeur: Variant) -> void:
	if quoi == &"ouvre":
		_ouvre = valeur


func _process(delta: float) -> void:
	var avant := t
	t += minf(delta, 0.05)
	# Une carte passée d'une touche se tait : `t` a sauté par-dessus ses bruits.
	for b: Array in BRUITS:
		if avant < b[0] and t >= b[0]:
			Son.jouer(b[1], null, 0.0, 0.0, b[2])
	if _air == 0 and t >= MUSIQUE:
		_air = 1
		Son.musique(&"ouverture", 0.0, 0.3)
	elif _air == 1 and plein > 0.0:
		_air = 2
		Son.musique(&"", 0.0, FONDU)
	_k = minf(size.y, size.x / 1.6)
	_centre = size * 0.5
	_toile.size = size
	_balance = 0.16 * sin(t * 1.7) * (0.55 + 0.45 * exp(-t * 0.6))
	# La lampe s'allume : deux hoquets, puis pour de bon.
	_lampe = _s(0.15, 0.2) - 0.8 * _s(0.24, 0.27) + 0.8 * _s(0.36, 0.42)
	_lampe *= 1.0 + 0.02 * sin(t * 13.0)
	var m := _fond.material as ShaderMaterial
	m.set_shader_parameter(&"lampe", _lampe)
	m.set_shader_parameter(&"balance", _balance)
	m.set_shader_parameter(&"taille", size)
	# Trois noms : la lumière s'élargit pour eux.
	m.set_shader_parameter(&"large", 1.0 + 0.32 * (_s(A + 0.9, A + 1.4) - _s(B, B + 0.5)))
	m.set_shader_parameter(&"sol", SOL)
	(_groupe.material as ShaderMaterial).set_shader_parameter(&"epais", _k * 0.0042 * get_viewport().get_screen_transform().get_scale().y)
	_plume._t = t
	_plume._graine = int(t * 7.0) % 4
	for c: CanvasItem in [_fond, _scene, _groupe]:
		c.visible = _ouvre <= 0.0
	for c: CanvasItem in [_scene, _toile, _dessus]:
		c.queue_redraw()


# --- Le temps -----------------------------------------------------------------------

## De 0 à 1 entre `a` et `b` secondes, tout droit ou en douceur.
func _e(a: float, b: float) -> float:
	return clampf((t - a) / (b - a), 0.0, 1.0)


func _s(a: float, b: float) -> float:
	return smoothstep(a, b, t)


## Jaillit à l'instant `a`, dépasse 1 et tremblote avant de s'y poser.
func _jaillit(a: float, duree := 0.5) -> float:
	var u := (t - a) / duree
	return 0.0 if u <= 0.0 else 1.0 - exp(-5.0 * u) * cos(10.0 * u)


## Un choc à l'instant `a` : 1 d'un coup, puis ça tremblote jusqu'à 0.
func _choc(a: float, duree := 0.4) -> float:
	var u := (t - a) / duree
	return 0.0 if u <= 0.0 else exp(-4.5 * u) * cos(11.0 * u)


# --- La scène : la lampe, les lettres, les logos, et leurs ombres ---------------------

func _ecran(p: Vector2) -> Vector2:
	return _centre + p * _k


## Pose le crayon en `p` ; `x` et `y` : les axes, en pixels.
func _poser(p: Vector2, x := Vector2.RIGHT, y := Vector2.DOWN) -> void:
	_scene.draw_set_transform_matrix(Transform2D(x, y, _ecran(p)))


## L'ombre d'une chose posée en `x` : de côté (la lampe est au milieu), et en longueur.
func _couchee(x: float, longueur := 0.62) -> Vector2:
	return Vector2(x * 0.55 - _balance * 0.9, longueur)


func _dessiner_scene() -> void:
	_scene.draw_set_transform_matrix(Transform2D())
	_dessiner_lampe()
	if t < A + 0.75:
		_carte_ecole()
	if t > A and t < B + 1.0:
		_carte_noms()
	if t > B:
		_carte_moteur()
	_scene.draw_set_transform_matrix(Transform2D())


## Une ampoule sous son abat-jour, à la craie, qui se balance au bout de son fil.
func _dessiner_lampe() -> void:
	var haut := _ecran(Vector2(0.0, -0.56))
	var sens := Vector2(0.0, 1.0).rotated(-_balance * 0.5)
	var bout := haut + sens * 0.15 * _k
	var cote := sens.orthogonal() * _k
	_scene.draw_line(haut, bout, Color(StyleMenu.CRAIE, 0.6), 0.004 * _k, true)
	_scene.draw_circle(bout + sens * 0.036 * _k, 0.02 * _k, StyleMenu.LAMPE.lerp(Color(0.2, 0.18, 0.2), 1.0 - _lampe), true, -1.0, true)
	if _lampe > 0.0:
		for i in 4:
			_scene.draw_circle(bout + sens * 0.036 * _k, (0.03 + 0.022 * i) * _k, Color(StyleMenu.LAMPE, 0.07 * _lampe), true, -1.0, true)
	var abat := PackedVector2Array([bout - cote * 0.02, bout + cote * 0.02, bout + cote * 0.066 + sens * 0.036 * _k, bout - cote * 0.066 + sens * 0.036 * _k])
	_scene.draw_colored_polygon(abat, Color(0.1, 0.1, 0.17))
	abat.append(abat[0])
	_scene.draw_polyline(abat, StyleMenu.CRAIE, 0.0045 * _k, true)


## Une image posée sur le sol en `pied`, et son ombre. `forme` : largeur et hauteur.
func _image(image: Texture2D, pied: Vector2, forme: Vector2, couleur: Color, ombre: float) -> void:
	if forme.x < 0.004 or forme.y < 0.004:
		return
	var r := Rect2(-forme.x * 0.5 * _k, -forme.y * _k, forme.x * _k, forme.y * _k)
	if ombre > 0.0:
		for p in 5:
			var e := p * 0.5 - 1.0
			var o := _couchee(pied.x)
			_poser(Vector2(pied.x, SOL + 0.004), Vector2.RIGHT, Vector2(-(o.x + e * 0.03), -o.y * (1.0 + e * 0.05)))
			_scene.draw_texture_rect(image, r, false, Color(ENCRE, 0.3 * ombre))
	_poser(pied)
	_scene.draw_texture_rect(image, r, false, couleur)


## Où commence chaque lettre, et la largeur du tout (en hauteurs d'écran).
func _mesurer(police: Font, texte: String, px: int) -> PackedFloat32Array:
	var cle := [texte, px]
	if not _largeurs.has(cle):
		var x := PackedFloat32Array()
		for i in texte.length() + 1:
			x.append(police.get_string_size(texte.left(i), HORIZONTAL_ALIGNMENT_LEFT, -1, px).x / _k)
		_largeurs[cle] = x
	return _largeurs[cle]


## Des lettres posées en `milieu`. `lettre` donne pour chacune : [écart, étirement, angle,
## opacité, longueur de son ombre (0 : aucune)].
func _mot(police: Font, texte: String, milieu: Vector2, haut: float, couleur: Color, lettre: Callable) -> void:
	var px := maxi(int(haut * _k), 8)
	var x := _mesurer(police, texte, px)
	for i in texte.length():
		if texte[i] == " ":
			continue
		var f: Array = lettre.call(i)
		var tire: Vector2 = f[1]
		if f[3] <= 0.0 or tire.y <= 0.01:
			continue
		var gauche := milieu.x - x[-1] * 0.5 + x[i]
		var demi := (x[i + 1] - x[i]) * 0.5
		var large := Vector2(-demi * _k, 0.0)      # la lettre tourne et s'étire sur son milieu
		if f[4] > 0.0:
			var o := _couchee(gauche + demi, f[4])
			for p in 5:
				var e := p * 0.5 - 1.0
				_poser(Vector2(gauche + demi, milieu.y + 0.003), Vector2(tire.x, 0.0), Vector2(-(o.x + e * 0.035), -o.y * tire.y * (1.0 + e * 0.05)))
				_scene.draw_char(police, large, texte[i], px, Color(ENCRE, 0.3 * f[3]))
		var axe := Vector2.RIGHT.rotated(f[2])
		_poser(Vector2(gauche + demi, milieu.y) + (f[0] as Vector2), axe * tire.x, axe.orthogonal() * -tire.y)
		_scene.draw_char(police, large, texte[i], px, Color(couleur, f[3]))


## Une lettre qui tombe depuis l'instant `a` : un hoquet, puis elle bascule et disparaît.
func _tombe(a: float, i: int) -> Array:
	var u := maxf(t - a - 0.05 * fposmod(i * 2.7, 3.0), 0.0)
	var sens := 1.0 if i % 2 == 0 else -1.0
	return [Vector2(0.05 * sens * u, -0.25 * u + 2.6 * u * u), Vector2.ONE, sens * 5.0 * u * u, 1.0 - smoothstep(0.3, 0.5, u)]


## 1. Elle crache le logo ; le nom du projet s'écrit dessous. Puis elle avale tout.
func _carte_ecole() -> void:
	var sort := _jaillit(1.32, 0.55)
	var avale := _s(A + 0.38, A + 0.5)
	if sort > 0.0 and avale < 1.0:
		var monte := lerpf(0.05, 0.0, clampf(sort, 0.0, 1.0))
		var tire := Vector2(lerpf(0.4, 1.0, sort), sort) * (1.0 - avale)
		# L'encre en coule encore : elle blanchit de seconde en seconde.
		var couleur := ENCRE.lerp(StyleMenu.CRAIE, _s(1.4, 1.95))
		_image(LOGO_ECOLE, Vector2(0.0, SOL + monte - 0.12 * avale), Vector2(0.6, 0.6 * 213.0 / 500.0) * tire, couleur, _s(1.6, 1.95) * (1.0 - _s(A, A + 0.2)))
	_mot(StyleMenu.ECRITURE, ECOLE, Vector2(0.0, 0.385), 0.066, StyleMenu.CRAIE, func(i: int) -> Array:
		if t > A + 0.12:
			return _tombe(A + 0.12, i) + [0.0]
		var v := _jaillit(1.75 + 0.025 * i, 0.3)
		return [Vector2(0.0, 0.012 * (1.0 - v)), Vector2(1.0, clampf(v, 0.0, 1.3)), 0.0, clampf(v * 2.0, 0.0, 1.0), 0.0])


## 2. Elle rebondit de nom en nom : chacun jaillit du sol là où elle retombe.
func _carte_noms() -> void:
	var fin := B + 0.2
	_mot(StyleMenu.ECRITURE, JEU_DE, Vector2(0.0, -0.17), 0.075, StyleMenu.CRAIE, func(i: int) -> Array:
		if t > fin:
			return _tombe(fin, i) + [0.0]
		# Une bulle éclate : le mot sort de sa bouche et grandit en montant.
		var v := _jaillit(A + 0.98 + 0.02 * i, 0.45)
		return [Vector2(0.0, 0.3 * (1.0 - v)), Vector2.ONE * maxf(v, 0.0), 0.12 * _choc(A + 1.1 + 0.02 * i, 0.6), clampf(v * 3.0, 0.0, 1.0), 0.0])
	for n in NOMS.size():
		var la := A + float(SAUTS[n])
		_mot(StyleMenu.TITRE, NOMS[n], Vector2(_place(n), SOL), NOM, StyleMenu.CRAIE, func(i: int) -> Array:
			if t > fin:
				return _tombe(fin + 0.04 * n, i) + [0.0]
			var milieu := NOMS[n].length() * 0.5
			var v := _jaillit(la + 0.022 * absf(i - milieu), 0.5)
			# Son ombre, quand l'ombre s'y cache : elle s'étire et ondule.
			var cache := _s(la + 0.9, la + 1.1) * (1.0 - _s(la + 1.35, la + 1.6))
			var long := (0.7 + 0.3 * cache + 0.12 * sin(t * 7.0 - i * 0.7) * cache) * (1.0 - _s(B, B + 0.2))
			return [Vector2(0.0, -0.05 * maxf(sin(PI * clampf((t - la) / 0.3, 0.0, 1.0)), 0.0)), Vector2(lerpf(1.25, 1.0, clampf(v, 0.0, 1.2)), clampf(v, 0.0, 1.5)), 0.0, clampf(v * 3.0, 0.0, 1.0), long])


## Le milieu du nom `n` : les trois se suivent, l'ensemble au milieu.
func _place(n: int) -> float:
	var px := maxi(int(NOM * _k), 8)
	var ecart := 0.07
	var total := -ecart
	var x := 0.0
	for i in NOMS.size():
		var l := _mesurer(StyleMenu.TITRE, NOMS[i], px)[-1]
		if i == n:
			x = total + ecart + l * 0.5
		total += ecart + l
	return x - total * 0.5


const TOMBE := B + 0.8
const LOGO_X := 0.1

## 3. Le logo de Godot tombe du ciel et rebondit ; l'ombre s'est redressée à côté.
func _carte_moteur() -> void:
	var u := (t - B - 0.45) / (TOMBE - B - 0.45)
	if u > 0.0:
		var y := -0.75 * (1.0 - u * u) if u < 1.0 else -0.05 * absf(sin((t - TOMBE) * 11.0)) * exp(-(t - TOMBE) * 6.0)
		var plat := 0.28 * _choc(TOMBE, 0.4)
		var tire := Vector2(1.0 + plat, 1.0 - plat) if u >= 1.0 else Vector2(0.93, 1.08)
		_image(LOGO_MOTEUR, Vector2(LOGO_X, SOL + y + 0.012), Vector2(0.3, 0.3) * tire, Color.WHITE, clampf(u, 0.0, 1.0))
	_mot(StyleMenu.ECRITURE, MOTEUR, Vector2(0.0, 0.385), 0.066, StyleMenu.CRAIE, func(i: int) -> Array:
		var v := _jaillit(TOMBE + 0.05 + 0.025 * i, 0.3)
		return [Vector2(0.0, 0.012 * (1.0 - v)), Vector2(1.0, clampf(v, 0.0, 1.3)), 0.0, clampf(v * 2.0, 0.0, 1.0), 0.0])


# --- L'ombre --------------------------------------------------------------------------

func _dessiner_encre() -> void:
	_yeux.clear()
	_toile.draw_set_transform_matrix(Transform2D(0.0, Vector2.ONE * _k, 0.0, _centre))
	_plume._repere = Transform2D(0.0, Vector2.ONE * _k, 0.0, _centre)
	var tete := Vector3(0.0, DEVANT, 0.1)         # d'où l'encre grossira
	if t < A:
		_jouer_ecole()
	elif t < B:
		_jouer_noms()
	else:
		tete = _jouer_moteur()
	if plein > 0.0:
		var c := Vector2(tete.x, tete.y).lerp(Vector2.ZERO, smoothstep(0.0, 0.8, plein))
		_toile.draw_circle(c, tete.z + 1.5 * plein * plein * size.x / size.y, ENCRE, true, -1.0)
		# Ses yeux viennent au milieu de l'écran et se plissent.
		var k := smoothstep(0.0, 0.85, plein)
		while _yeux.size() < 2:
			_yeux.append([c, 0.001, 1.0, Vector2.ZERO, 0.0])
		for i in 2:
			var o := _yeux[i]
			_yeux[i] = [(o[0] as Vector2).lerp(Vector2(-0.095 if i == 0 else 0.095, -0.02), k), lerpf(o[1], 0.055, k), lerpf(o[2], 1.0, k), (o[3] as Vector2) * (1.0 - k), maxf(o[4], smoothstep(0.6, 0.95, plein))]


## Une goutte d'encre lancée à l'instant `a`, qui retombe sur la ligne `sol` et s'étale.
func _goutte(a: float, d: Vector2, v: Vector2, r: float, sol: float) -> void:
	var u := t - a
	if u < 0.0 or u > 0.9:
		return
	var p := d + v * u + Vector2(0.0, 1.5 * u * u)
	if p.y < sol:
		_toile.draw_circle(p, r, ENCRE)
	else:
		_toile.draw_set_transform_matrix(_plume._repere * Transform2D(0.0, Vector2(1.6, 0.45), 0.0, Vector2(p.x, sol)))
		_toile.draw_circle(Vector2.ZERO, r * (1.0 - smoothstep(0.55, 0.9, u)), ENCRE)
		_toile.draw_set_transform_matrix(_plume._repere)


func _gicler(a: float, ou: Vector2, combien: int, force: float) -> void:
	for i in combien:
		var h := fposmod(i * 0.618 + a, 1.0)
		var c := lerpf(-1.0, 1.0, (i + 0.2 + 0.6 * h) / combien)
		_goutte(a, ou + Vector2(c * 0.05, 0.0), Vector2(c * (0.4 + 0.3 * h), -0.35 - 0.35 * fposmod(i * 0.382 + a, 1.0)) * force, 0.007 + 0.009 * h, DEVANT - 0.03 + 0.1 * fposmod(i * 0.47 + a, 1.0))


## La flaque du menu : une tache molle. `tire` : son étirement ; `leve` : 0 à plat, 1 en
## boule. `regard` : où vont ses pupilles (de -1 à 1) ; `joie` : ses yeux plissés.
func _flaque(p: Vector2, r: float, tire: Vector2, leve: float, regard: Vector2, ouvert := 1.0, joie := 0.0, gros := 1.0) -> void:
	if r < 0.004:
		return
	var bord := PackedVector2Array()
	for i in 40:
		var a := TAU * i / 40.0
		var mou := 1.0 + (0.07 * sin(a * 3.0 + t * 5.0) + 0.04 * sin(a * 5.0 - t * 7.0)) * (1.0 - 0.6 * leve)
		bord.append(p + Vector2(cos(a) * lerpf(1.35, 1.0, leve), sin(a) * lerpf(0.6, 1.0, leve)) * tire * r * mou)
	_toile.draw_colored_polygon(bord, ENCRE)
	var clin := 0.08 if fposmod(t, 1.9) < 0.09 else 1.0
	var o := r * 0.235 * gros
	for s: float in [-1.0, 1.0]:
		_yeux.append([p + Vector2(s * r * 0.36 * tire.x + regard.x * r * 0.22, -r * lerpf(0.1, 0.22, leve) * tire.y + regard.y * r * 0.12), o, ouvert * clin, regard, joie])


func _jouer_ecole() -> void:
	# Elle arrive de la gauche, étirée, freine, s'écrase… et crache.
	var u := _e(0.4, 1.0)
	var x := lerpf(-1.15, 0.0, 1.0 - pow(1.0 - u, 2.6))
	var vite := pow(1.0 - u, 1.6)
	var gonfle := _s(1.0, 1.28) * (1.0 - _s(1.3, 1.36))
	var crache := _choc(1.33, 0.45)
	var fond := 1.0 - _s(1.62, 1.95)            # elle devient l'ombre du logo
	var r := 0.1 * (1.0 + 0.3 * gonfle)
	for i in 7:
		var a := 0.46 + i * 0.055
		var xa := lerpf(-1.15, 0.0, 1.0 - pow(1.0 - (a - 0.4) / 0.6, 2.6))
		_toile.draw_circle(Vector2(xa, DEVANT + 0.012 * sin(i * 4.0)), 0.016 * (1.0 - _e(a + 0.1, a + 0.75)) * float(t > a), ENCRE)
	_flaque(Vector2(x, DEVANT), r * fond, Vector2(1.0 + 0.75 * vite - 0.12 * gonfle + 0.35 * crache, 1.0 - 0.3 * vite + 0.5 * gonfle - 0.4 * crache), 0.5 * gonfle,
			Vector2(1.0 - _s(0.8, 1.0), -0.9 * _s(1.3, 1.45)), 1.0, _s(1.1, 1.2) * (1.0 - _s(1.3, 1.36)))
	_gicler(1.33, Vector2(0.0, DEVANT - 0.03), 11, 1.0)
	if fond <= 0.02:
		# Cachée dans l'ombre du logo : deux yeux qui regardent à côté, en haut, puis nous.
		_yeux.clear()
		var sort := _jaillit(1.95, 0.35) * (1.0 - _s(A - 0.12, A))
		var ou := Vector2(-0.8, 0.0).lerp(Vector2(0.3, -1.0), _s(2.2, 2.3)).lerp(Vector2.ZERO, _s(2.5, 2.6))
		for s: float in [-1.0, 1.0]:
			_yeux.append([Vector2(s * 0.036, DEVANT), 0.024 * sort, 1.0 if fposmod(t, 0.83) > 0.08 else 0.08, ou, 0.0])


func _jouer_noms() -> void:
	var a := t - A
	var r := 0.105 * _jaillit(A, 0.25)
	var p := Vector2(0.0, DEVANT)
	var tire := Vector2.ONE
	var leve := 0.0
	var regard := Vector2(0.0, -1.0)
	var joie := 0.0
	if a < 0.3:                      # elle se ramasse
		var bas := _s(A + 0.12, A + 0.3)
		tire = Vector2(1.0 + 0.3 * bas, 1.0 - 0.35 * bas)
	elif a < 0.82:                   # et gobe le logo
		var u := (a - 0.3) / 0.52
		var saut := sin(PI * u)
		p.y -= 0.17 * saut
		r = lerpf(0.105, 0.16, u) + 0.16 * saut
		tire = Vector2(1.0 + 0.12 * saut, 0.85 - 0.1 * saut)
		leve = saut
		regard = Vector2(0.0, 1.0 - 2.0 * u)
	elif a < 1.05:                   # trop mangé
		var c := _choc(A + 0.82, 0.35)
		r = 0.16
		leve = 0.35
		p.y -= 0.02
		tire = Vector2(1.0 + 0.3 * c, 1.0 - 0.3 * c)
		joie = 1.0
		regard = Vector2.ZERO
	else:
		r = lerpf(0.16, 0.088, _s(A + 1.0, A + 1.15))
		# De nom en nom, en boule ; à plat à chaque rebond.
		var d := [1.12, SAUTS[0], SAUTS[1], SAUTS[2], 2.4]
		var lieux := [0.0, _place(0), _place(1), _place(2), 0.0]
		for i in 4:
			if a >= d[i] and a < d[i + 1]:
				var u: float = (a - d[i]) / (d[i + 1] - d[i])
				var saut := 4.0 * u * (1.0 - u)
				p = Vector2(lerpf(lieux[i], lieux[i + 1], u), DEVANT - 0.2 * saut)
				leve = smoothstep(0.0, 0.5, saut)
				var ecrase := maxf(1.0 - saut * 3.5, 0.0) * float(i > 0)
				tire = Vector2(1.0 - 0.16 * leve * absf(1.0 - 2.0 * u) + 0.4 * ecrase, 1.0 + 0.22 * leve * absf(1.0 - 2.0 * u) - 0.35 * ecrase)
				regard = Vector2(signf(lieux[i + 1] - lieux[i]), lerpf(-0.6, 0.8, u))
				joie = float(i > 0 and i < 3) * float(u < 0.5)
		if a >= 2.4:                 # elle se glisse dans l'ombre des noms
			r *= 1.0 - _s(A + 2.4, A + 2.62)
			tire = Vector2(1.0 + 1.2 * _s(A + 2.4, A + 2.62), 0.8)
	if a > 0.3 and a < 1.0:
		joie = maxf(joie, _s(A + 0.7, A + 0.8))
	_flaque(p, r, tire, leve, regard, 1.0, joie)
	_gicler(A + 0.82, Vector2(0.0, DEVANT), 8, 0.8)
	for n in NOMS.size():
		_gicler(A + float(SAUTS[n]), Vector2(_place(n), DEVANT), 6, 0.6)
	# Coucou : dans l'ombre de chaque nom, l'un après l'autre.
	for n in NOMS.size():
		var la := A + float(SAUTS[n]) + 0.95
		var ouvert := _jaillit(la, 0.25) * (1.0 - _s(la + 0.36, la + 0.46))
		if t > la and ouvert > 0.02:
			for s: float in [-1.0, 1.0]:
				_yeux.append([Vector2(_place(n) * 1.03 + s * 0.026, SOL + 0.042), 0.019, minf(ouvert, 1.1), Vector2(0.0, -0.2), 0.0])


const ELLE_X := -0.27
const DEBOUT := 0.27

## Rend d'où l'encre grossira : sa tête, et sa taille.
func _jouer_moteur() -> Vector3:
	var pied := Vector2(ELLE_X, DEVANT - 0.02)
	var leve := _jaillit(TOMBE + 0.42, 0.55)
	if t < TOMBE + 0.42:
		# Les ombres des noms la rejoignent ; le choc du logo la fait sauter en l'air.
		var u := _e(TOMBE + 0.02, TOMBE + 0.42)
		var saut := 4.0 * u * (1.0 - u)
		var peur := _s(TOMBE - 0.25, TOMBE - 0.15)
		_flaque(pied - Vector2(0.0, 0.15 * saut), 0.095 * _jaillit(B + 0.05, 0.4), Vector2(1.0 - 0.1 * saut, 1.0 + 0.15 * saut), smoothstep(0.0, 0.5, saut), Vector2(0.9 * peur, -0.9), 1.0, 0.0, 1.0 + 0.35 * peur)
		return Vector3(pied.x, pied.y, 0.09)
	_gicler(TOMBE + 0.42, pied, 7, 0.6)
	# Elle dévisage le logo, ses yeux aussi ronds que les siens ; puis nous regarde, ravie.
	var vers := _s(TOMBE + 0.75, TOMBE + 0.95) * (1.0 - _s(TOMBE + 1.4, TOMBE + 1.55))
	var attend := maxf(t - FIN - 0.6, 0.0)       # la chambre tarde : elle regarde ailleurs
	var regard := Vector2(vers + 0.9 * sin(attend * 1.3) * minf(attend, 1.0), 0.1 * vers)
	var joie := _s(TOMBE + 1.45, TOMBE + 1.55) * (1.0 - _s(FIN + 0.1, FIN + 0.2))
	return _debout(pied, DEBOUT * maxf(leve, 0.05), vers, regard, joie)


## Elle, debout : la créature du jeu, une oreille pliée, l'écharpe en lambeaux.
func _debout(pied: Vector2, h: float, penche: float, regard: Vector2, joie: float) -> Vector3:
	var r := DEBOUT * 0.29
	var base := h / DEBOUT
	var souffle := 0.012 * sin(t * 3.2) * DEBOUT
	var cou := pied + Vector2(0.09 * penche * DEBOUT, -h * 0.46)
	var tete := pied + Vector2(0.2 * penche * DEBOUT, -h * 0.7 + souffle)
	var socle := PackedVector2Array()
	for i in 24:
		var a := TAU * i / 24.0
		socle.append(pied + Vector2(cos(a), sin(a) * 0.36) * DEBOUT * 0.25 * (1.0 + 0.07 * sin(a * 5.0 + t * 3.0)))
	_toile.draw_colored_polygon(socle, ENCRE)
	_echarpe(cou + Vector2(0.0, 0.035) * DEBOUT)
	var corps := PackedVector2Array()
	for i in 20:
		var a := TAU * i / 20.0
		var y := 0.31 + 0.2 * cos(a)
		corps.append(pied.lerp(cou, y / 0.46) * Vector2(1, 0) + Vector2(sin(a) * DEBOUT * (0.128 - 0.035 * cos(a)), pied.y - h * y))
	_toile.draw_colored_polygon(corps, ENCRE)
	_toile.draw_circle(pied - Vector2(0.0, 0.07 * h), DEBOUT * 0.09, ENCRE)
	for s: float in [-1.0, 1.0]:
		var jambe: Array[Vector2] = [pied + Vector2(s * 0.07 * DEBOUT, -0.2 * h), pied + Vector2(s * 0.09 * DEBOUT, -0.1 * h), pied + Vector2(s * 0.08 * DEBOUT, 0.0)]
		_plume._trace(jambe, DEBOUT * 0.095, ENCRE)
		# Les bras : le long du corps ; ravie, elle les lève.
		var leve := joie if s < 0.0 else joie * 0.9
		var coude := cou + Vector2(s * lerpf(0.17, 0.2, leve), lerpf(0.12, 0.07, leve)) * DEBOUT
		var main := cou + Vector2(s * lerpf(0.19, 0.36, leve), lerpf(0.23, -0.07 + 0.03 * sin(t * 16.0), leve)) * DEBOUT
		var bras: Array[Vector2] = [cou + Vector2(s * 0.05, 0.06) * DEBOUT, coude, main]
		_plume._trace(bras, DEBOUT * 0.055, ENCRE)
		_toile.draw_circle(main, DEBOUT * 0.038, ENCRE)
	_toile.draw_colored_polygon(_rond(tete, r * Vector2(1.0, lerpf(1.25, 1.0, clampf(base, 0.0, 1.2)))), ENCRE)
	for gros: PackedVector2Array in [PenseeDessin.OREILLE_PLIEE, PenseeDessin.OREILLE_DROITE]:
		_toile.draw_colored_polygon(_plume._oreille(gros, tete, r, regard.x + 0.6 * _choc(TOMBE + 0.5, 0.7), 0.0), ENCRE)
	var clin := 0.08 if fposmod(t, 2.3) < 0.09 else 1.0
	for s: float in [-1.0, 1.0]:
		_yeux.append([tete + Vector2(s * r * 0.36 + regard.x * r * 0.24, r * (0.05 + 0.15 * regard.y)), r * lerpf(0.25, 0.31, penche), clin, regard, joie])
	return Vector3(tete.x, tete.y, r)


## Son écharpe, dans son dos : deux pans qui flottent, déchirés au bout.
func _echarpe(cou: Vector2) -> void:
	for k in 2:
		var long: float = DEBOUT * [0.62, 0.46][k]
		var haut := PackedVector2Array()
		var bas := PackedVector2Array()
		for i in 15:
			var u := i / 14.0
			var c := cou + Vector2(-long * u, DEBOUT * ((0.16 * k - 0.1) * u + 0.045 * sin(t * 4.5 + k * 1.3 - u * 4.5) * u))
			var demi := DEBOUT * (0.055 - 0.012 * u) * (1.0 - 0.45 * float(i % 4 == 3) * u)
			haut.append(c - Vector2(0.0, demi))
			bas.append(c + Vector2(0.0, demi))
		# Le bout : une encoche.
		haut.append((haut[14] + bas[14]) * 0.5 + Vector2(DEBOUT * 0.06, 0.0))
		bas.reverse()
		_toile.draw_colored_polygon(haut + bas, ENCRE)
	_toile.draw_line(cou - Vector2(DEBOUT * 0.12, 0.0), cou + Vector2(DEBOUT * 0.12, 0.0), ENCRE, DEBOUT * 0.08)


func _rond(c: Vector2, r: Vector2) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 36:
		var a := TAU * i / 36.0
		pts.append(c + Vector2(cos(a), sin(a)) * r * (1.0 + 0.012 * sin(a * 5.0 + t * 4.0)))
	return pts


# --- Par-dessus : ses yeux, puis l'encre qui s'ouvre ----------------------------------

func _dessiner_dessus() -> void:
	if _ouvre > 0.0:
		_dessiner_trou()
	var reste := 1.0 - smoothstep(0.0, 0.08, _ouvre)
	if reste <= 0.0:
		return
	for o in _yeux:
		_oeil(o[0], o[1], o[2], o[3], o[4], reste)
	_dessus.draw_set_transform_matrix(Transform2D())


## Un œil rond et sa pupille ; plissé de joie, un arc.
func _oeil(p: Vector2, r: float, ouvert: float, regard: Vector2, joie: float, reste: float) -> void:
	if r < 0.002:
		return
	if joie > 0.5:
		_dessus.draw_set_transform_matrix(Transform2D())
		_dessus.draw_arc(_ecran(p + Vector2(0.0, r * 0.35)), r * 0.85 * _k, PI + 0.25, TAU - 0.25, 16, Color(OEIL, reste), maxf(r * 0.42 * _k, 1.5), true)
		return
	_dessus.draw_set_transform_matrix(Transform2D(0.0, Vector2(0.86, 1.12 * maxf(ouvert, 0.05)), 0.0, _ecran(p)))
	_dessus.draw_circle(Vector2.ZERO, r * _k, Color(OEIL, reste), true, -1.0, true)
	_dessus.draw_circle(regard.limit_length(1.0) * r * 0.42 * _k, r * 0.46 * _k, ENCRE, true, -1.0, true)


## L'encre s'écarte depuis le milieu, cernée du même trait pâle.
func _dessiner_trou() -> void:
	var loin := size.length()
	var r := pow(_ouvre, 1.5) * loin * 0.62
	var dedans := PackedVector2Array()
	for i in 65:
		var a := TAU * (i % 64) / 64.0
		dedans.append(_centre + Vector2(cos(a), sin(a)) * r * (1.0 + 0.07 * sin(a * 3.0 + t * 4.0) + 0.045 * sin(a * 5.0 - t * 6.0)))
	for i in 64:
		var b0 := _centre + Vector2.from_angle(TAU * i / 64.0) * loin * 2.0
		var b1 := _centre + Vector2.from_angle(TAU * (i + 1) / 64.0) * loin * 2.0
		if b0.distance_to(_centre) > dedans[i].distance_to(_centre):
			_dessus.draw_colored_polygon(PackedVector2Array([dedans[i], dedans[i + 1], b1, b0]), ENCRE)
	_dessus.draw_polyline(dedans, Color(0.86, 0.88, 1.0), 0.006 * _k, true)
