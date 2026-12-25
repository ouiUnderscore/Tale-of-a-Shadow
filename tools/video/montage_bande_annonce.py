"""Le montage de la bande-annonce (voir bande_annonce.py).

Un extrait : (morceau, début, durée, options) ; un carton : ("", texte, durée, options) ;
un dessin de l'ombre : ("dessin", nom, durée, {"fond": (morceau, instant)}).
Les débuts sont en secondes du morceau filmé : à revoir si le pilote ou une
cinématique change.
    nom : pour caler un son (voir pistes)   son : volume du son capté (sans lui : coupé)
    entre / sort : s de fondu au noir       blanc : s de fondu depuis le blanc (la foudre)
    vite : accéléré tant de fois            lumiere : éclaircit (gamma), pour les plans très sombres
    zoom : (x, y, k), on resserre peu à peu, k fois, vers ce point de l'image
    bandes : False, sans les bandes noires  corps, pied : taille et hauteur du carton
    noms, logo, sous : ce que la fiche de fin a en plus
"""

# Un temps de la musique du jardin (s) : pendant le jeu, on coupe dessus.
T = 0.488
# Les cartons du jeu claquent ; ceux du conte prennent leur temps.
VIF = {"entre": 0.1, "sort": 0.1}

MONTAGE = [
    # --- L'enfant, la tempête ---
    ("", "Une nuit d'orage…", 2.0, {"nom": "orage", "sort": 0.25}),
    ("chambre", 13.0, 2.3, {"entre": 0.3, "zoom": (0.6, 0.3, 1.1)}),
    ("chambre", 20.7, 1.7, {"vite": 1.3}),                      # le lit, le lapin
    ("chambre", 24.2, 1.6, {"zoom": (0.6, 0.5, 1.14)}),         # il dort
    ("chambre", 26.9, 3.9, {"nom": "arrache", "blanc": 0.35, "vite": 1.3}),   # l'ombre s'arrache, le corps s'envole
    ("", "la tempête emporte un enfant.", 2.0, {"entre": 0.2, "sort": 0.25}),
    ("chambre", 32.9, 2.3, {"nom": "vide", "entre": 0.2}),      # l'ombre devant le lit vide
    ("", "Son ombre est restée.", 2.0, {"nom": "restee", "entre": 0.2, "sort": 0.25}),
    # --- Le jeu ---
    ("chambre", 37.9, 6 * T, {"nom": "brule", "vite": 1.35}),   # la lumière la brûle, elle se fait flaque
    ("", "Fuis la lumière.", 2.5 * T, {"nom": "fuis", **VIF}),
    ("jardin", 6.0, 3 * T, {"nom": "projecteur", "vite": 1.2}),
    ("", "Réfléchis.", 2.5 * T, {"nom": "reflechis", **VIF}),
    ("cuisine", 26.2, 5 * T, {"nom": "pense", "vite": 2.95, "bandes": False}),  # son dessin : le bras trop court
    ("cuisine", 33.65, 2 * T, {"nom": "idee_1", "bandes": False}),              # l'idée !
    ("cuisine", 46.2, 3 * T, {"nom": "frigo"}),
    ("", "Glisse-toi partout.", 2.5 * T, {"nom": "glisse", **VIF}),
    ("cave", 78.1, 3 * T, {"vite": 1.25, "lumiere": 1.15}),
    ("etage", 108.9, 4.5 * T, {"nom": "imagine", "vite": 3.5, "bandes": False}),   # son dessin : par la bonde
    ("etage", 116.95, 1.5 * T, {"nom": "idee_2", "bandes": False}),
    ("etage", 126.7, 2 * T, {}),                                # et elle y va
    ("etage", 137.3, 3 * T, {"nom": "tuyau", "vite": 1.6}),
    ("etage", 142.2, 3 * T, {"vite": 1.6}),
    ("", "Étire-toi.", 2.5 * T, {"nom": "etire", **VIF}),
    ("cave", 80.1, 4 * T, {"nom": "main", "vite": 1.1, "lumiere": 1.15}),
    ("dessin", "seau", 2.5 * T, {"nom": "dessin_1", "fond": ("cuisine", 101.2)}),
    ("cuisine", 101.2, 2 * T, {"vite": 1.8}),
    ("dessin", "porte", 2.5 * T, {"nom": "dessin_2", "fond": ("cave", 279.3)}),
    ("cave", 279.3, 3 * T, {"vite": 1.5}),                      # jusqu'à la porte d'entrée
    ("", "Relève-toi.", 2.5 * T, {"nom": "releve", **VIF}),
    ("chambre", 64.95, 7 * T, {"nom": "livres", "son": 0.9}),   # les livres sur la lampe
    # La rafale.
    ("etage", 40.0, 1.5 * T, {"nom": "fuite"}),
    ("etage", 83.9, 1.5 * T, {"nom": "miroir", "vite": 1.6}),   # la lune par la fenêtre de la salle de bain
    ("jardin", 18.0, 1.5 * T, {"nom": "rallume", "vite": 1.6}),
    ("cave", 254.7, 1.5 * T, {"nom": "neige", "vite": 1.7}),
    ("jardin", 57.3, 1.0 * T, {"vite": 2.0}),
    ("cave", 41.9, 1.0 * T, {"nom": "flash"}),
    # --- Le silence : le corps, l'œil de la tempête, sans les bandes ---
    ("jardin", 61.6, 3.6, {"nom": "corps", "entre": 0.3, "bandes": False, "lumiere": 1.15}),
    ("jardin", 67.0, 2.8, {"nom": "oeil", "vite": 1.4, "entre": 0.1, "sort": 0.1, "bandes": False}),
    # --- Le titre : le menu du jeu, puis l'ombre du titre qui s'enfuit ---
    ("", " ", 0.6, {"nom": "noir", "eteint": True}),
    ("chambre", 2.8, 2.8, {"nom": "titre", "entre": 0.4, "bandes": False}),
    ("chambre", 9.0, 2.2, {"sort": 0.5, "bandes": False}),
    ("", "Projet de M2 TILL-A", 4.2, {"corps": 58, "pied": 0.33, "bandes": False, "noms": "Kévin Tambon  ·  Clément Mabileau  ·  Émilie Zammit", "logo": "assets/ui/logo_ubo.png",
                                     "sous": "Sons : freesound.org, auteurs dans les crédits du jeu"}),
]


def pistes(t, total):
    """Les musiques et les bruitages : (fichier, instant, dB, réglages).
    `t` : l'instant de chaque plan nommé."""
    rafale = t["corps"] - t["fuite"]
    return [
        ("ambiance/orage.ogg", 0.0, 2, {"duree": t["brule"] + 1.0, "entre": 0.6, "sort": 1.5}),
        ("effets/tonnerre_loin.ogg", 0.2, -3, {}),
        ("musique/maison.ogg", 1.2, -8, {"duree": t["arrache"] - 1.2, "entre": 0.8, "sort": 0.06}),
        ("effets/tonnerre.ogg", t["arrache"] - 0.05, -2, {"duree": 5.5, "sort": 2.5}),
        ("effets/separation.ogg", t["arrache"] + 0.8, -4, {}),
        ("effets/separation.ogg", t["arrache"] + 2.3, -7, {}),
        ("effets/action_cle.ogg", t["restee"] + 0.1, -7, {}),
        # Les cordes montent sous l'ombre seule, portent le jeu, grandissent dans la rafale, puis se taisent.
        ("musique/jardin.ogg", t["vide"] - 0.6, -4, {"debut": 24.4, "duree": t["fuite"] - t["vide"] + 0.7, "entre": 0.8, "sort": 0.15, "monte": 3.0}),
        ("musique/jardin.ogg", t["fuite"] - 0.05, 0, {"debut": 36.6 - rafale, "duree": rafale + 0.05, "entre": 0.15, "sort": 0.05, "monte": 2.0}),
        ("effets/brulure.mp3", t["brule"], 6, {"debut": 4.0, "duree": 1.4, "entre": 0.1, "sort": 0.4}),
        ("effets/transformation_retombe.wav", t["brule"] + 1.5, -5, {}),
        ("effets/action_cle.ogg", t["fuis"], -7, {}),
        ("effets/projecteur.wav", t["projecteur"], -3, {}),
        ("effets/action_cle.ogg", t["reflechis"], -7, {}),
        # Les dessins : un petit coup quand la feuille arrive, quand elle change, et à l'idée.
        ("effets/menu_choix.wav", t["pense"] + 0.17, -4, {}),
        ("effets/menu_choix.wav", t["pense"] + 1.4, -4, {}),
        ("effets/menu_valide.wav", t["idee_1"] + 0.08, -4, {}),
        ("effets/frigo.wav", t["frigo"], -4, {}),
        ("effets/action_cle.ogg", t["glisse"], -7, {}),
        ("effets/menu_choix.wav", t["imagine"] + 0.1, -4, {}),
        ("effets/menu_valide.wav", t["idee_2"] + 0.07, -4, {}),
        ("ambiance/glouglou.ogg", t["tuyau"], -6, {"duree": 6 * T, "entre": 0.1, "sort": 0.4}),
        ("effets/action_cle.ogg", t["etire"], -7, {}),
        ("effets/etirer.ogg", t["main"], -5, {"duree": 4 * T, "entre": 0.1, "sort": 0.2}),
        ("effets/menu_choix.wav", t["dessin_1"], -4, {}),
        ("effets/menu_choix.wav", t["dessin_1"] + 1.1 * T, -4, {}),
        ("effets/seau.ogg", t["dessin_1"] + 2.5 * T, -6, {"duree": 2 * T, "sort": 0.15}),
        ("effets/menu_choix.wav", t["dessin_2"], -4, {}),
        ("effets/menu_choix.wav", t["dessin_2"] + 1.1 * T, -4, {}),
        ("effets/etirer.ogg", t["dessin_2"] + 2.5 * T, -5, {"duree": 3 * T, "entre": 0.1, "sort": 0.15}),
        ("effets/action_cle.ogg", t["releve"], -7, {}),
        ("effets/transformation_monte.wav", t["releve"] + 0.5, -5, {}),
        ("ambiance/fuite.ogg", t["fuite"], -3, {"duree": 1.5 * T}),
        ("effets/action_cle.ogg", t["miroir"], -6, {}),
        ("effets/projecteur.wav", t["rallume"], -3, {}),
        ("effets/tele_zapping.wav", t["neige"], -5, {}),
        ("effets/projecteur.wav", t["flash"], -2, {}),
        # Plus de musique : le vent, le corps qui se défait. Elle revient d'un coup sur l'œil.
        ("ambiance/orage.ogg", t["corps"], -10, {"debut": 12.0, "duree": 3.8, "entre": 0.3, "sort": 0.3}),
        ("effets/separation.ogg", t["corps"] + 1.6, -4, {}),
        ("musique/jardin.ogg", t["oeil"] - 0.1, 0, {"debut": 36.6, "duree": 3.0, "entre": 0.15, "sort": 0.1}),
        ("effets/separation.ogg", t["oeil"] + 0.8, -5, {}),
        ("effets/tonnerre.ogg", t["noir"] - 0.1, -1, {"duree": 6.0, "sort": 4.0}),
        # La boîte à musique revient sur le titre.
        ("musique/maison.ogg", t["titre"] - 0.1, -9, {"duree": total - t["titre"] + 0.1, "entre": 0.5, "sort": 2.0}),
    ]
