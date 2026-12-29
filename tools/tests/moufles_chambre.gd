extends "res://tools/tests/chambre_joue.gd"
## Moufles dans la chambre (voir moufles.gd) :
##     bash tools/tests/personnage.sh moufles_chambre 1 3
## (première graine ; nombre de parties ; maladresse, 1 si l'on ne dit rien). La graine 0
## joue sans moufles, et raconte.


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var bilan := {}
	var finies := 0
	var debut := int(args[0])
	for g in range(debut, debut + int(args[1])):
		alea.seed = g
		seed(g)
		await preparer()
		maladresse = (float(args[2]) if args.size() > 2 else 1.0) if g > 0 else 0.0
		bavard = g == 0
		var i0 := Engine.get_physics_frames()
		var ok := await finir()
		var travers := de_travers()
		finies += 1 if ok else 0
		print("%s partie %d : %.0f s de jeu, %d mort(s) %s, R %d fois%s" % ["OK   " if ok and travers == "" else "ÉCHEC", g,
				(Engine.get_physics_frames() - i0) / 60.0, total_morts(), morts, recommence, " ; " + travers if travers else ""])
		if not ok:
			print("      arrêté à « %s », en %s" % [etape, _o.global_position.snapped(Vector3.ONE * 0.01)])
		for e in morts:
			bilan[e] = int(bilan.get(e, 0)) + morts[e]
		maladresse = 0.0
		await ranger()
	print("MOUFLES : %d partie(s) finie(s) sur %s ; morts par étape : %s" % [finies, args[1], bilan])
	quit()
