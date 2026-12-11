extends Piece
## Pièce 2 : le couloir de l'étage, puis l'escalier.
##
## Décor : `assets/levels/couloir/couloir.glb` (Blender, `tools/blender/couloir.py`),
## dans le repère de la maison : le couloir longe le mur du fond de la chambre.
## On y arrive en glissant sous la porte de la chambre (repère Entree_Chambre).
##
## Énigme : le premier morceau de soi (le mur) est piégé dans le halo de la
## veilleuse branchée au pied du mur. On l'éteint à la multiprise, plus loin
## dans le noir, puis on accule la goutte qui fuit. En haut de l'escalier, la
## barrière de sécurité arrête une flaque : on passe par-dessus en montant au
## mur. En bas, la porte de la cuisine.

@export_multiline var message_morceau := "Un morceau de toi revient.\nTu te souviens : une ombre, ça monte aux murs."


func _preparer() -> void:
	# Interrupteur de la multiprise : coupe la veilleuse.
	var prise := find_child("OBJ_Multiprise", true, false) as MeshInstance3D
	var veilleuse := find_child("LUM_Veilleuse", true, false) as Light3D
	if prise and veilleuse:
		var c := centre(prise)
		poser_interrupteur("Interrupteur", [veilleuse], "la veilleuse", Vector3(c.x, 0.0, c.z))
	poser_morceau("Goutte_Couloir", &"goutte_couloir", &"mur", message_morceau, "Morceau_Veilleuse")
