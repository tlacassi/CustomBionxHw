# Règles pour les agents — matériel BionX custom

À lire en entier avant de modifier quoi que ce soit. L'état du projet et les prochaines étapes sont dans [HANDOFF.md](HANDOFF.md).

## Le projet en bref

Deux cartes ESP32-S3 remplacent l'électronique d'origine d'un vélo BionX (moteur 36 V, pack 10S, 42 V max) :

- **Power Control** (`pcb_power_control/`), près du pack : commutation et précharge du moteur, mesures, 12 V du moteur, lien avec le BMS DALY, feux, buzzer. Seule carte qui parle au moteur.
- **Display** (`pcb_display/`), au guidon : écran rond tactile, encodeur, frein, gâchette. PCB rond de 42 mm conçu, pas encore fabriqué.

Les deux cartes et le moteur partagent un bus CAN. Le firmware est dans un autre dépôt : [BIONX_console_ESP32](https://github.com/tlacassi/BIONX_console_ESP32).

## Interdits sans accord explicite

- **Aucun achat, aucune commande, aucun envoi des fichiers** à JLCPCB ou à un autre service.
- **Aucun commit ni push** sans demande. Une demande de commit ne vaut pas pour le push.
- Ne pas pousser vers `origin`. Le dépôt de travail est le remote `custom`, et il est **public** : aucune information personnelle.
- Ne pas toucher à `.history/` ni aux fichiers `~*.lck`.
- Ne pas remettre en cause une décision figée (voir HANDOFF.md) sans en parler d'abord.

## Ne jamais inventer une mesure

Chaque affirmation technique porte un statut :

- **[C]** confirmé par une fiche technique, la netlist ou une commande lancée ;
- **[H]** hypothèse, avec sa raison ;
- **[M]** à mesurer sur le vrai matériel.

Capacité et courant du moteur, tensions du faisceau, niveaux du DALY : tant que ce n'est pas mesuré, c'est **[M]**. Si une décision en dépend, demander.

## Quel document croire

En cas de contradiction, dans cet ordre :

1. les fichiers KiCad (`.kicad_sch`, `.kicad_pcb`) ;
2. `docs/BOM_BionX_Power_Control.csv`, généré depuis le schéma ;
3. `HANDOFF.md` ;
4. les lots **les plus récents** de `docs/AUDIT_PCB_POWER_CONTROL.md` ;
5. les autres documents.

Les vieux passages ne sont pas réécrits : l'audit est un journal. Une valeur lue dans un lot ancien peut avoir changé depuis (exemple : R11, R10, TVS, L2, R65).

| Document | Contenu | État |
|---|---|---|
| `HANDOFF.md` | État, brochages, réglages, suite | À jour |
| `docs/AUDIT_PCB_POWER_CONTROL.md` | Journal des points et des lots jusqu’au 22 | À jour, ordre chronologique |
| `docs/TODO_PRODUCTION.md` | Décisions, mesures au banc, mise en route | À jour pour les mesures B1 à B7 et la phase 7 |
| `docs/PHASE2_SCHEMAS.md` | GPIO des deux cartes, faisceau J10/J101 | GPIO et faisceau à jour, certaines valeurs de composants périmées |
| `docs/BOM.md` | Choix de composants, coûts, pièces à souder à la main | À jour pour les lots récents |
| `docs/PCB_POWER_CONTROL.md` | Historique du routage | Historique |
| `docs/POWER_BUDGET.md` | Consommation en veille | En partie périmé (INA228, SN65HVD230) |
| `docs/DISPLAY_SCHEMA.md` | Connecteurs, mécanique et réveil du Display | À jour (lot 20) |
| `docs/CHOIX_TECHNIQUES.md`, `TODO.md`, `README_KICAD_STARTER.md`, `docs/PROMPT_FABLE.md` | Départ du projet | Périmés, à garder comme historique |

## Modifier le schéma ou le PCB

1. Demander si KiCad est fermé avant d'écrire. Un `~*.lck` peut indiquer qu'il est ouvert.
2. Travailler sur une **copie hors du dépôt**, puis recopier seulement ce qui passe les contrôles.
3. Modifier le schéma **et** le PCB : valeur, `MPN`, `LCSC` et empreinte doivent être identiques des deux côtés.
4. Lancer les contrôles (ci-dessous). Rien n'est « fait » tant qu'ils ne sont pas tous à 0.
5. Regarder un rendu de la zone modifiée. Le DRC ne voit pas un texte caché sous un composant.
6. Régénérer la BOM CSV, puis ajouter un lot daté à la fin du journal de l'audit et mettre `HANDOFF.md` à jour.

### Contrôles

```bash
tools/check_power_control.sh
```

Le script copie la carte dans un dossier temporaire et ne modifie pas le projet. Il lance l'ERC, le DRC avec et sans recalcul des zones, et la parité schéma/PCB.

### Outils

- KiCad **10**. Sur macOS : `/Applications/KiCad/KiCad.app/Contents/MacOS/kicad-cli`.
- Python avec `pcbnew` : `/Applications/KiCad/KiCad.app/Contents/Frameworks/Python.framework/Versions/3.9/bin/python3`.
- `pcbnew.SaveBoard` réécrit aussi le `.kicad_pro` : restaurer l'original après chaque sauvegarde par script.
- Après une modification du cuivre par script, recalculer les zones (`ZONE_FILLER`) avant de sauvegarder.

BOM, depuis la racine du dépôt :

```bash
kicad-cli sch export bom --fields 'Reference,Value,Footprint,MPN,LCSC,${QUANTITY},${DNP},Montage' --labels 'Reference,Value,Footprint,MPN,LCSC,Qty,DNP,Montage' --group-by 'Value,Footprint,MPN,LCSC,${DNP},Montage' --ref-range-delimiter '' -o docs/BOM_BionX_Power_Control.csv pcb_power_control/BionX_Power_Control.kicad_sch
```

## Contraintes de fabrication à respecter

- **100 × 88,5 mm maximum** (limite de prix JLC à 100 mm), 4 couches, cuivre extérieur 1 oz.
- Perçage de **0,3 mm minimum** : en dessous, JLC facture un supplément.
- **Pas de via ouvert dans une pastille CMS** : la soudure coule dedans. Exceptions acceptées : plots thermiques de U3 et U5, points de test, R46.2.
- Préférer les pièces JLC **Basic**. Chaque référence *Extended* ajoute environ 3 USD par commande. Vérifier le stock avant de choisir.
- Isolement : 0,3 mm entre les nets à 42 V et la basse tension, 0,5 mm autour du BMS (`.kicad_dru`). **Un nouveau net à 42 V doit être ajouté à la règle « Isolement HV »**.
- Chemin de masse entre les deux XT60 : aucune piste ne doit le couper en face arrière.
- Textes : chaque nom de signal **en face de sa broche**. Un texte peut être juste et quand même faire câbler à l'envers.

## Erreurs déjà faites, à ne pas répéter

- **Changer une tension sans recalculer l'inductance.** Le passage de U5 de 5 à 12 V demandait 47 µH au lieu de 22 µH (lot 19).
- **Croire qu'un DRC à 0 suffit.** Il ne signale ni les vias dans les pastilles, ni les textes trompeurs, ni une bobine sous-dimensionnée.
- **Affirmer sans source.** Il avait été écrit que le moteur n'avait pas besoin de basse tension : il lui faut du 12 V (lot 18).
- **Se fier à l'empreinte pour la polarité.** Le « + » et le « − » des XT60 ont été inversés une fois (point 1).

## Sécurité

- Prototype non validé : ne pas raccorder à un pack avant la mise en route de la phase 7 de `docs/TODO_PRODUCTION.md`.
- Première mise sous tension sur alimentation à limite de courant, **sans pack ni moteur**.
- Ne jamais lancer un mouvement du moteur automatiquement.
- Le DALY est la protection de dernier recours. L'ESP32 ne l'est pas.

## Style

- Répondre et écrire la documentation en **français**, simplement et directement. Le `README.md` reste en anglais.
- Donner une recommandation, pas seulement une liste d'options.
- Dire clairement ce qui n'a pas pu être vérifié, et corriger ses propres erreurs ouvertement.
