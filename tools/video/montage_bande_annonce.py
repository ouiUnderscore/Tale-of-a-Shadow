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
    prise : images refilmées à part (docs/video/prises/<nom>), déjà à la vitesse du
            montage ; elles remplacent l'extrait. Commandes : voir PRISES.
"""

# Un temps de la musique du jardin (s) : pendant le jeu, on coupe dessus.
T = 0.488
# Les cartons du jeu claquent ; ceux du conte prennent leur temps.
VIF = {"entre": 0.1, "sort": 0.1}

# Les plans où l'on voit l'ombre, refilmés le 26/12 avec son nouveau corps :
#     powershell tools/video/prise.ps1 "<morceau> <début> <durée> <vitesse> docs/video/prises/<nom>"
PRISES = {
    "arrache": ("chambre", 26.9, 5.07, 1.3),
    "vide": ("chambre", 32.9, 2.3, 1),
    "brule": ("chambre", 37.9, 3.96, 1.35),
    "livres": ("chambre", 65.07, 3.27, 1),       # au-delà, la caméra passe sur elle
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
    ("chambre", 13.0, 2.3, {"entre": 0.3, "zoom": (0.6, 0.3, 1.1)}),
    ("chambre", 20.7, 1.7, {"vite": 1.3}),                      # le lit, le lapin
    ("chambre", 24.2, 1.6, {"zoom": (0.6, 0.5, 1.14)}),         # il dort
    ("chambre", 26.9, 3.9, {"nom": "arrache", "prise": "arrache", "blanc": 0.35}),   # l'ombre s'arrache, le corps s'envole
    ("", "la tempête emporte un enfant.", 2.0, {"entre": 0.2, "sort": 0.25}),
    ("chambre", 32.9, 2.3, {"nom": "vide", "prise": "vide", "entre": 0.2}),      # l'ombre devant le lit vide
    ("", "Son ombre est restée.", 2.0, {"nom": "restee", "entre": 0.2, "sort": 0.25}),
    # --- Le jeu ---
    ("chambre", 37.9, 6 * T, {"nom": "brule", "prise": "brule"}),   # la lumière la brûle, elle se fait flaque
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
    ("chambre", 65.07, 7 * T, {"nom": "livres", "prise": "livres", "son": 0.9}),   # les livres sur la lampe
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
        ("effets/transformation_retombe.wav", t["brule"] + 2.35, -5, {}),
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
