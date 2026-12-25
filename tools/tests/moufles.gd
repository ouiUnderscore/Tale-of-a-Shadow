extends "res://tools/tests/salon_joue.gd"
## Moufles : il connaît la solution, mais il a des moufles. Il vise à côté, appuie
## en retard, s'arrête en pleine lumière. On compte où il meurt : une étape qui
## le tue souvent demande trop d'adresse.
##     godot --headless --fixed-fps 60 --path . -s res://tools/tests/moufles.gd -- 1 3
## (première graine ; nombre de parties)


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var bilan := {}
	var finies := 0
	var debut := int(args[0])
	for g in range(debut, debut + int(args[1])):
		alea.seed = g
		maladresse = 0.0
		await preparer()
		maladresse = 1.0
		var i0 := Engine.get_physics_frames()
		var ok := await finir()
		finies += 1 if ok else 0
		print("%s partie %d : %.0f s de jeu, %d mort(s) %s" % ["OK   " if ok else "ÉCHEC", g, (Engine.get_physics_frames() - i0) / 60.0, total_morts(), morts])
		if not ok:
			print("      arrêté à « %s »" % etape)
		for e in morts:
			bilan[e] = int(bilan.get(e, 0)) + morts[e]
		await ranger()
	print("MOUFLES : %d partie(s) finie(s) sur %s ; morts par étape : %s" % [finies, args[1], bilan])
	quit()
