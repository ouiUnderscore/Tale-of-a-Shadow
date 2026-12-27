extends Node
## La scène de départ du jeu (27/12) : vide. L'ouverture joue tout de suite (les logos, nos
## noms), pendant que la chambre se charge ; l'encre s'ouvre sur elle et sur le menu.


func _ready() -> void:
	# Le plein écran d'abord : la fenêtre ne change pas de taille pendant le numéro.
	GraphicsConfig.appliquer(get_tree(), self)
	EcranPassage.aller.call_deferred(get_tree(), MenuTitre.CHAMBRE, Ouverture)
