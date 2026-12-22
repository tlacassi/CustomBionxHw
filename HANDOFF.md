# Point de reprise — 2026-12-22

Règles de travail : [AGENTS.md](AGENTS.md). Légende : **[C]** confirmé, **[H]** hypothèse, **[M]** à mesurer.

## Où en est le projet

| Élément | État |
|---|---|
| Power Control, conception | **GO** après le lot 19 : ERC, DRC et parité à 0 |
| Power Control, fabrication | Fichiers JLC **pas encore générés**, rien n'est commandé |
| Display, conception | Schéma v0.3 et PCB rond Ø 42 mm (lots 20 et 21) : ERC, DRC et parité à 0. Sens de la nappe à vérifier sur une vraie dalle |
| Display, fabrication | Fichiers JLC **pas encore générés**, rien n'est commandé |
| Firmware | Tourne sur un banc HUZZAH32 + MCP2515. **Pas encore porté** sur ces cartes (ESP32-S3 + TWAI) |
| Essais sur le vrai matériel | Aucun : la carte n'existe pas encore |

## Prochaines étapes, dans l'ordre

1. **Avant de payer [M]** : comparer un vrai XT60PW-M à l'empreinte (« − » du côté du pan coupé, pattes dans des fentes de 0,80 × 1,90 mm).
2. **Avant de payer [M]** : courant continu du moteur. Jusqu'à 20 A, la carte convient ; au-delà, commander en cuivre extérieur 2 oz.
3. Générer les fichiers JLC (Gerbers, perçage, BOM, placement) **quand c'est demandé**. Retirer du placement les pièces soudées à la main et D1 (non monté).
4. Vérifier le devis : stock (le LMR36510 est le plus bas, 334 pièces le 2026-12-22), orientation des composants dans l'aperçu.
5. Souder à la main : J2, J3, J6, J7, J8, J10 à J13, BZ1. Tout est traversant. Les XT60 demandent un fer de 80 W ou plus.
6. Mise en route : phase 7 de [docs/TODO_PRODUCTION.md](docs/TODO_PRODUCTION.md).
7. En parallèle : mesures B1 à B7 (même document), portage du firmware.
8. **Avant de commander le Display [M]** : avoir en main un écran ER-TFT1.28-3 (version tactile) et un PEC09-2220F-S0012, puis vérifier le sens de la nappe et le boîtier avec une impression 1:1 de la carte.

## Décisions figées

- Moteur BionX 350 W 36 V, pack 10S3P, fusible de pack 30 A, BMS DALY Smart 10S 40 A en UART.
- Seul Power Control parle au moteur. Le Display n'émet que ses propres identifiants CAN.
- Frein (contact NC, fil coupé = frein actif) et gâchette Hall 5 V sur le **Display**, transmis par CAN.
- Réveil : clic de l'encodeur → Display → CAN → Power Control. Le fil WAKE est un secours. Le moteur se réveille seul.
- Feux alimentés par la tension du pack (jusqu'à 42 V), commutés côté masse.
- Cavalier de terminaison CAN **ouvert** par défaut.
- 5 cartes, budget minimal, livraison en Suisse. D'où 100 mm, cuivre 1 oz et pièces Basic.

## Architecture de Power Control

```text
Pack (J2) ─ R1 shunt 1 mΩ ─ Q1/Q2 ─ Moteur (J3)        U1 TPS48111 : commande, précharge (Q3), protections
   │            └─ U2 INA237 : courant dans les deux sens, tension du pack
   └─ D9 ─┬─ U3 → 3,3 V permanent ─ ESP32-S3 (U4), CAN (U7), U14 → 3,3 V du Display
          └─ U5 → 12 V moteur (J6.4) ─ U6 → 5 V (buzzer, gâchette)
BMS DALY (J12) ─ optocoupleurs U12/U13 ─ UART de l'ESP32
```

La feuille principale du schéma montre les liens entre feuilles (lot 22). Une étiquette globale par signal fixe le nom du net du PCB : ne pas la supprimer.

| Réglage | Valeur calculée | Composants |
|---|---|---|
| Surintensité | ≈ 33 A, verrouillée après ≈ 1,6 ms | R11 36 kΩ, C11 100 nF, R38 100 kΩ |
| Court-circuit | ≈ 58,7 A, 1,2 µs | R10 3,3 kΩ |
| 3,3 V | 3,35 V, 1 A max | R2 47 kΩ, R3 20 kΩ, L1 22 µH |
| 12 V moteur | 11,99 V | R24 100 kΩ, R25 9,1 kΩ, L2 47 µH |
| Limite du 3,3 V Display | 0,68 A (0,51 à 0,85 A) | R65 10 kΩ |
| Courant par l'INA237 | ±41 A, I²C 0x40 | R1, plage ±40,96 mV |
| Courant par IMON | 45,9 mV/A, décharge seulement | R48 5,1 kΩ |
| Tension du pack (ADC) | rapport 47 / 1047 | R63 1 MΩ, R64 47 kΩ |
| Tension moteur (ADC) | rapport 10 / 160 | R50 150 kΩ, R51 10 kΩ |

### GPIO

| GPIO | Signal | GPIO | Signal |
|---:|---|---:|---|
| 0 | BOOT | 13 | `ACCESSORY_EN` (12 V moteur **et** 5 V) |
| 1 | WAKE de secours | 14 | Feu arrière |
| 2 | Courant IMON (ADC) | 15 | Buzzer |
| 3 | Tension du pack (ADC) | 16 | Alimentation du pont de la sonde |
| 4 / 5 / 6 | CAN TX / RX / STB | 17 / 18 | Défauts FLT_I / FLT_T du TPS48111 |
| 7 | Tension moteur (ADC) | 19 / 20 | USB D− / D+ |
| 8 | Sonde de température (ADC) | 38 | Feu avant |
| 9 | LED d'état | 39 / 40 | I²C SDA / SCL |
| 10 | `POWER_ENABLE` | 43 / 44 | UART0 TX / RX |
| 11 | `PRECHARGE_ON` | 47 / 48 | DALY TX / RX |
| 12 | `MAIN_ON` | 41 / 42 | Réserve, points de test TP33 / TP34 |

### Connecteurs

| Repère | Broches, dans l'ordre |
|---|---|
| J2 pack, J3 moteur (XT60) | 1 = GND, 2 = + |
| J6 moteur, basse tension | CANH, CANL, GND, +12 V |
| J8 feu arrière, J11 feu avant | + pack **permanent**, retour commuté |
| J10 Display (J101 côté Display, câble droit) | GND, 3V3, 5V, CANH, CANL, WAKE |
| J12 DALY | 3V3 du BMS, TX du BMS, RX du BMS, masse du BMS |
| J13 sonde | signal, GND |

J6 vers la prise moteur Hirose HR30, d'après le projet BionXtool : 1 → 6, 2 → 2, 3 → 3 et 4, 4 → 1. **[M]** à vérifier au multimètre avant de brancher. La prise de la console a la même forme mais un autre brochage : **ne pas la brancher sur J6**.

### Display (lot 20)

ESP32-S3FH4R2 nu : flash 4 Mo, PSRAM 2 Mo, sans antenne. **Radio à ne pas utiliser.** Pas de réveil par le CAN depuis la veille profonde (GPIO38 n'est pas RTC).

| GPIO | Signal | GPIO | Signal |
|---:|---|---:|---|
| 0 | BOOT | 13 / 14 / 15 | Écran RST / MOSI / SCK |
| 1 | Alimentation UI (`UI_EN`) | 16 / 17 | Écran CS / DC |
| 2 | WAKE de secours | 18 | Frein |
| 4 | Gâchette (ADC1) | 19 / 20 | USB D− / D+ |
| 5 | Clic encodeur (réveil) | 21 | Rétroéclairage (actif haut) |
| 7 / 11 | Tactile SDA / SCL | 35 | Encodeur B |
| 8 | Bouton externe (réveil) | 38 / 39 / 42 | CAN RX / TX / STB |
| 9 | Encodeur A | 43 / 44 | UART0 TX / RX |
| 10 / 12 | Tactile INT / RST | | |

Connecteurs, vis et cotes : [docs/DISPLAY_SCHEMA.md](docs/DISPLAY_SCHEMA.md). Le câble du Display va de JST XH (J10) à JST GH (J101), broche 1 à broche 1.

## Ce que le firmware doit garantir

- Sorties de puissance à l'arrêt au démarrage, tant que les conditions ne sont pas validées.
- **Ne jamais couper `ACCESSORY_EN` en roulant** : cela coupe le 12 V du moteur. Un redémarrage de l'ESP32 le coupe aussi.
- Précharge bornée en durée (≈ 5τ) et en nombre d'essais, vérifiée sur la tension moteur avant `MAIN_ON`.
- Régénération limitée à ≈ 9,3 A, et à zéro si le DALY ne répond plus.
- Perte des trames du Display = freinage, assistance interdite.
- En veille : INA237 en mode SHUTDOWN, GPIO47 jamais laissé à l'état bas, `ACCESSORY_EN` coupé.
- Étalonner tension et courant au multimètre. IMON est imprécis sous 1 à 2 A.
- Buzzer par bips : en continu, U6 est à sa limite thermique.

## Limites connues de la carte

- Pack inversé : D9 protège les convertisseurs et le 3,3 V. U1, U2 et les feux **ne sont pas protégés**. Le fusible du pack reste indispensable.
- La coupure à 33 A ne protège pas d'un échauffement prolongé entre 20 et 33 A.
- L'effet d'une coupure de charge du DALY pendant une régénération n'est pas mesuré (B7).
- Le réveil par CAN n'est pas testé (B4).
- Deux repères se touchent sur la sérigraphie (C45 et R63) : esthétique.
- C40 (100 nF, C1525) est à 0 en stock chez LCSC le 2026-12-22. Le stock d'assemblage JLC peut différer : à vérifier au devis. Remplaçant : C307331, 50 V, même boîtier, déjà utilisé sur le Display.
