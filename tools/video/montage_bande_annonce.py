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
    son_de : (morceau, début), le son capté vient de là
    prise : images refilmées à part (docs/video/prises/<nom>), déjà à la vitesse du
            montage ; elles remplacent l'extrait. Commandes : voir PRISES.
"""

# Les plans filmés d'un trait le 27/12, sur la vraie carte, à vitesse normale : dossier de
# docs/video/prises et instant de sa première image dans le morceau « chambre ».
#     powershell tools/video/prise.ps1 "chambre 13.2 20.4 1 docs/video/prises/intro_a" -Carte 0
FILMS = {"titre": 2.5, "intro_a": 13.2, "intro_b": 33.6, "intro_c": 47.4, "livres_2": 82.77}

# Un temps de la musique du jardin (s) : pendant le jeu, on coupe dessus.
T = 0.488
# Les cartons du jeu claquent ; ceux du conte prennent leur temps.
VIF = {"entre": 0.1, "sort": 0.1}

# Les plans où l'on voit l'ombre, refilmés le 26/12 avec son nouveau corps :
#     powershell tools/video/prise.ps1 "<morceau> <début> <durée> <vitesse> docs/video/prises/<nom>"
PRISES = {
    "pense": ("cuisine", 28.75, 7.23, 2.95),
    "idee_1": ("cuisine", 36.25, 0.98, 1),
    "frigo": ("cuisine", 50.9, 1.47, 1),
    "seau": ("cuisine", 106.5, 1.76, 1.8),
    "glisse": ("cave", 80.1, 1.83, 1.25),
    "main": ("cave", 82.1, 2.15, 1.1),
    "porte": ("cave", 276.7, 2.2, 1.5),
    "imagine": ("etage", 115.95, 7.69, 3.5),
    "idee_2": ("etage", 124.25, 0.74, 1),
    "brouette": ("jardin", 18.0, 1.17, 1.6),
    "chariot": ("jardin", 57.3, 0.98, 2),
    "corps": ("jardin", 63.2, 5.04, 1.4),
}

MONTAGE = [
    # --- L'enfant, la tempête ---
    ("", "Une nuit d'orage…", 2.0, {"nom": "orage", "sort": 0.25}),
    ("intro_a", 14.0, 1.7, {"entre": 0.3}),
    ("intro_a", 19.7, 1.6, {"vite": 1.35}),                     # le mobile, puis le lit
    ("intro_a", 24.5, 1.3, {}),                                 # il dort
    ("intro_a", 27.2, 0.8, {"nom": "fenetre"}),                 # l'éclair ouvre la fenêtre
    ("intro_a", 28.1, 2.0, {"nom": "vole"}),                    # tout décolle, et lui avec
    ("intro_a", 30.6, 1.1, {}),                                 # sur le mur, elle ouvre les yeux
    ("intro_a", 32.15, 1.4, {"nom": "saute"}),
    ("intro_b", 34.1, 1.2, {"nom": "mains"}),
    ("intro_b", 36.6, 0.9, {"nom": "tire"}),
    ("intro_b", 38.3, 0.65, {"nom": "tranche"}),                # l'éclair tranche le lien, à 38,5
    ("intro_b", 38.97, 0.7, {}),
    ("intro_b", 40.7, 0.8, {"nom": "poussiere"}),
    ("intro_b", 42.5, 1.9, {"nom": "part", "sort": 0.15}),      # il s'en va, la fenêtre claque
    ("", "la tempête emporte un enfant.", 1.9, {"entre": 0.2, "sort": 0.25}),
    ("intro_b", 44.6, 1.5, {"nom": "vide", "entre": 0.15}),     # il ne manque que lui
    ("intro_c", 47.4, 1.0, {"nom": "morceau"}),                 # un morceau d'elle file sous la porte
    ("", "Son ombre est restée.", 1.8, {"nom": "restee", "entre": 0.2, "sort": 0.25}),
    # --- Le jeu ---
    ("intro_c", 51.85, 2 * T, {"nom": "brule"}),                # sa main entre dans la lumière
    ("intro_c", 54.25, 1.5 * T, {"nom": "eclair"}),             # l'éclair la prend toute
    ("intro_c", 55.05, 2.5 * T, {"vite": 1.5}),
    ("", "Fuis la lumière.", 2.5 * T, {"nom": "fuis", **VIF}),
    ("jardin", 6.0, 3 * T, {"nom": "projecteur", "vite": 1.2}),
    ("", "Réfléchis.", 2.5 * T, {"nom": "reflechis", **VIF}),
    ("cuisine", 26.2, 5 * T, {"nom": "pense", "prise": "pense", "bandes": False}),  # son dessin : le bras trop court
    ("cuisine", 33.65, 2 * T, {"nom": "idee_1", "prise": "idee_1", "bandes": False}),              # l'idée !
    ("cuisine", 46.2, 3 * T, {"nom": "frigo", "prise": "frigo"}),
    ("", "Glisse-toi partout.", 2.5 * T, {"nom": "glisse", **VIF}),
    ("cave", 78.1, 3 * T, {"prise": "glisse", "lumiere": 1.15}),
    ("etage", 108.9, 4.5 * T, {"nom": "imagine", "prise": "imagine", "bandes": False}),   # son dessin : par la bonde
    ("etage", 116.95, 1.5 * T, {"nom": "idee_2", "prise": "idee_2", "bandes": False}),
    ("etage", 126.7, 2 * T, {}),                                # et elle y va
    ("etage", 137.3, 3 * T, {"nom": "tuyau", "vite": 1.6}),
    ("etage", 142.2, 3 * T, {"vite": 1.6}),
    ("", "Étire-toi.", 2.5 * T, {"nom": "etire", **VIF}),
    ("cave", 80.1, 4 * T, {"nom": "main", "prise": "main", "lumiere": 1.15}),
    ("dessin", "seau", 2.5 * T, {"nom": "dessin_1", "fond": ("prise", "seau")}),
    ("cuisine", 101.2, 2 * T, {"prise": "seau"}),
    ("dessin", "porte", 2.5 * T, {"nom": "dessin_2", "fond": ("prise", "porte")}),
    ("cave", 279.3, 3 * T, {"prise": "porte"}),                      # jusqu'à la porte d'entrée
    ("", "Relève-toi.", 2.5 * T, {"nom": "releve", **VIF}),
    ("livres_2", 82.77, 6.5 * T, {"nom": "livres", "son": 0.9, "son_de": ("chambre", 65.07)}),   # les livres sur la lampe
    ("livres_2", 87.45, 1.5 * T, {}),                           # et elle saute de joie
    # La rafale.
    ("etage", 40.0, 1.5 * T, {"nom": "fuite"}),
    ("etage", 83.9, 1.5 * T, {"nom": "miroir", "vite": 1.6}),   # la lune par la fenêtre de la salle de bain
    ("jardin", 18.0, 1.5 * T, {"nom": "rallume", "prise": "brouette"}),
    ("cave", 254.7, 1.5 * T, {"nom": "neige", "vite": 1.7}),
    ("jardin", 57.3, 1.0 * T, {"prise": "chariot"}),
    ("cave", 41.9, 1.0 * T, {"nom": "flash"}),
    # --- Le silence : le corps, l'œil de la tempête, sans les bandes ---
    ("jardin", 61.6, 3.6, {"nom": "corps", "prise": "corps", "entre": 0.3, "bandes": False, "lumiere": 1.15}),
    ("jardin", 67.0, 2.8, {"nom": "oeil", "vite": 1.4, "entre": 0.1, "sort": 0.1, "bandes": False}),
    # --- Le titre : le menu du jeu, puis l'ombre du titre qui s'enfuit ---
    ("", " ", 0.6, {"nom": "noir", "eteint": True}),
    ("titre", 2.8, 2.8, {"nom": "titre", "entre": 0.4, "bandes": False}),
    ("titre", 9.7, 2.2, {"sort": 0.5, "bandes": False}),
    ("", "Projet de M2 TILL-A", 4.2, {"corps": 58, "pied": 0.33, "bandes": False, "noms": "Kévin Tambon  ·  Clément Mabileau  ·  Émilie Zammit", "logo": "assets/ui/logo_ubo.png",
                                     "sous": "Sons : freesound.org, auteurs dans les crédits du jeu"}),
]


def pistes(t, total):
    """Les musiques et les bruitages : (fichier, instant, dB, réglages).
    `t` : l'instant de chaque plan nommé."""
    rafale = t["corps"] - t["fuite"]
    coup = t["tranche"] + 0.2
    return [
        # L'orage, coupé net un instant : tout s'arrête, puis l'éclair tranche.
        ("ambiance/orage.ogg", 0.0, 2, {"duree": t["tranche"], "entre": 0.6, "sort": 0.04}),
        ("ambiance/orage.ogg", coup, 2, {"debut": 40.0, "duree": t["brule"] + 1.0 - coup, "sort": 1.5}),
        ("effets/tonnerre_loin.ogg", 0.2, -3, {}),
        ("musique/maison.ogg", 1.2, -8, {"duree": t["fenetre"] - 1.2, "entre": 0.8, "sort": 0.06}),
        # La tempête entre : les bruits de la scène du jeu, et les cordes qui montent dessous.
        ("effets/tonnerre.ogg", t["fenetre"], -2, {"debut": 0.33, "duree": 5.5, "sort": 2.5}),
        ("effets/rafale.wav", t["fenetre"], -3, {}),
        ("musique/jardin.ogg", t["vole"], 0, {"debut": 17.4 - (t["tranche"] - t["vole"]), "duree": t["tranche"] - t["vole"], "entre": 0.6, "sort": 0.04, "monte": 3.0}),
        ("effets/etirer.ogg", t["saute"], -6, {"duree": 1.2, "entre": 0.1, "sort": 0.2}),
        ("effets/separation.ogg", t["saute"] + 0.9, -5, {"duree": 1.6, "sort": 0.8}),
        ("effets/accroche.wav", t["mains"], -4, {}),
        ("effets/rafale.wav", t["mains"] + 0.2, -3, {"duree": t["tranche"] - t["mains"] - 0.2, "sort": 0.04}),
        ("effets/etirer.ogg", t["tire"], -5, {"duree": 0.9, "sort": 0.04}),
        ("effets/tonnerre.ogg", coup, 0, {"debut": 0.33, "duree": 6.0, "sort": 3.0}),
        ("effets/separation.ogg", coup + 0.35, -3, {}),
        ("effets/disparition.wav", t["poussiere"], -4, {}),
        ("effets/rafale.wav", t["poussiere"], -4, {}),
        ("effets/placard.wav", t["part"] + 1.75, 0, {"debut": 0.28, "duree": 0.8, "sort": 0.4}),
        ("effets/morceau.wav", t["morceau"], -8, {}),
        ("effets/action_cle.ogg", t["restee"] + 0.1, -7, {}),
        # Les cordes montent sous l'ombre seule, portent le jeu, grandissent dans la rafale, puis se taisent.
        ("musique/jardin.ogg", t["vide"] - 0.6, -4, {"debut": 24.4, "duree": t["fuite"] - t["vide"] + 0.7, "entre": 0.8, "sort": 0.15, "monte": 3.0}),
        ("musique/jardin.ogg", t["fuite"] - 0.05, 0, {"debut": 36.6 - rafale, "duree": rafale + 0.05, "entre": 0.15, "sort": 0.05, "monte": 2.0}),
        ("effets/brulure.mp3", t["brule"], 6, {"debut": 4.0, "duree": 1.4, "entre": 0.1, "sort": 0.4}),
        ("effets/tonnerre.ogg", t["eclair"], -6, {"debut": 0.33, "duree": 2.5, "sort": 1.5}),
        ("effets/action_cle.ogg", t["fuis"], -7, {}),
        ("effets/projecteur.wav", t["projecteur"], -3, {}),
        ("effets/action_cle.ogg", t["reflechis"], -7, {}),
        # Les dessins : un petit coup quand la feuille arrive, quand elle change, et à l'idée.
        ("effets/menu_choix.wav", t["pense"] + 0.17, -4, {}),
        ("effets/menu_choix.wav", t["pense"] + 1.6, -4, {}),
        ("effets/menu_valide.wav", t["idee_1"] + 0.08, -4, {}),
        ("effets/frigo.wav", t["frigo"] + 0.86, -4, {}),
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
        ("effets/separation.ogg", t["corps"] + 0.85, -4, {}),
        ("musique/jardin.ogg", t["oeil"] - 0.1, 0, {"debut": 36.6, "duree": 3.0, "entre": 0.15, "sort": 0.1}),
        ("effets/separation.ogg", t["oeil"] + 0.8, -5, {}),
        ("effets/tonnerre.ogg", t["noir"] - 0.1, -1, {"duree": 6.0, "sort": 4.0}),
        # La boîte à musique revient sur le titre.
        ("musique/maison.ogg", t["titre"] - 0.1, -9, {"duree": total - t["titre"] + 0.1, "entre": 0.5, "sort": 2.0}),
    ]
