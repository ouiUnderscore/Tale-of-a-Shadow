extends "res://tools/tests/cuisine_joue.gd"
## Moufles à la cuisine (voir moufles.gd) :
##     bash tools/tests/personnage.sh moufles_cuisine 1 3
## (première graine ; nombre de parties). La graine 0 joue sans moufles, et raconte.


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var bilan := {}
	var finies := 0
	var debut := int(args[0])
	for g in range(debut, debut + int(args[1])):
		alea.seed = g
		await preparer()
		maladresse = 1.0 if g > 0 else 0.0
		bavard = g == 0
		var i0 := Engine.get_physics_frames()
		var ok := await finir()
		finies += 1 if ok else 0
		print("%s partie %d : %.0f s de jeu, %d mort(s) %s, R %d fois" % ["OK   " if ok else "ÉCHEC", g, (Engine.get_physics_frames() - i0) / 60.0, total_morts(), morts, recommence])
		if not ok:
			print("      arrêté à « %s »" % etape)
		for e in morts:
			bilan[e] = int(bilan.get(e, 0)) + morts[e]
		maladresse = 0.0
		await ranger()
	print("MOUFLES : %d partie(s) finie(s) sur %s ; morts par étape : %s" % [finies, args[1], bilan])
	quit()
