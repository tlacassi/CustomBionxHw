# Display PCB

Version 0.3 (lot 20, 2026-12-22). Puce ESP32-S3FH4R2 nue, sans antenne, et TCAN3413DR comme sur Power Control. J109 est un USB-C de programmation en données seules : **la carte s’alimente uniquement par le faisceau**. Les références Display commencent à 100.

## Connecteurs

Connecteurs JST GH verticaux, au pas de 1,25 mm : les fils sortent par le dessous, perpendiculaires au PCB. Le nom de chaque broche est imprimé au verso, en face de la broche.

| Connecteur | Fonction et brochage |
|---|---|
| J101 (GH 6) | 1 = GND, 2 = 3,3 V permanent, 3 = 5 V commuté (gâchette), 4 = CANH, 5 = CANL, 6 = WAKE. Même ordre que J10 de Power Control, qui est en JST XH : câble XH vers GH, broche 1 à broche 1. |
| J211 (GH 2) | 1 = bouton externe, actif bas (GPIO8), 2 = masse. |
| J212 (GH 3) | Frein : 1 = 3,3 V UI, 2 = signal, 3 = masse. Contact normalement fermé vers la masse. Rappel R224 de 47 kΩ sur le 3,3 V permanent : l’entrée reste sûre si le 3,3 V UI tombe seul. |
| J221 (GH 4) | Gâchette : 1 = 5 V du faisceau, 2 = signal, 3 et 4 = masse. Quatre points pour ne pas pouvoir la confondre avec le frein. |
| J220 (nappe 15 points, 0,5 mm) | 1 GND, 2 LED K, 3 LED A, 4 VDD, 5 DC, 6 CS, 7 SCK, 8 MOSI, 9 RST, 10 VDD tactile, 11 GND, 12 RST tactile, 13 INT, 14 SDA, 15 SCL. |
| J107 | Terminaison CAN, pont de soudure **ouvert** par défaut. |
| SW101, SW102, J201 | BOOT, RESET et UART : pastilles nues, à ponter ou à souder si besoin. |

## Écran et encodeur

- Écran nu BuyDisplay **ER-TFT1.28-3, version tactile** : verre Ø 42,5 mm, épaisseur 3,15 mm, brochage de nappe repris de sa fiche [C].
- Rétroéclairage : Q120 côté masse, R246 = 15 Ω, environ 27 mA calculés [H], 40 mA maximum selon la fiche. R245 le garde éteint au démarrage.
- J220 a des contacts sur ses deux faces, mais l’ordre des broches dépend du sens du pli de la nappe. **À vérifier sur une vraie dalle avant commande [M].**
- Encodeur Bourns **PEC09-2220F-S0012** à souder à la main, axe à 6,5 mm du PCB. 12 impulsions et 24 crans par tour, clic prévu pour 20 000 cycles, IP40 [C]. Couper les pattes à ras du côté écran.
- U120 coupe le 3,3 V UI en veille (écran, tactile, frein, encodeur A/B). Mettre les GPIO de l’écran au niveau bas ou en haute impédance avant la coupure.

## Mécanique

- PCB rond Ø 42 mm avec un méplat en bas (40,5 mm de haut) et un petit méplat au ras de l’USB-C (à 20,45 mm du centre), épaisseur **1,0 mm**, 4 couches. Tous les composants sont à l’arrière.
- Vis M2 dans trois encoches, vues du cycliste, origine au centre : (−15,6 ; −11,9), (15,1 ; −12,5), (7,2 ; 18,2) mm.
- La nappe passe par le bord bas et se replie derrière la carte. L’encodeur sort à droite, l’USB-C à gauche.

## Frein et gâchette

L’entrée limite est prévue pour une demande de coupure ou de limitation traitée par firmware. Une coupure de fil amène l’entrée à l’état haut. Un court-circuit à la masse peut imiter un contact fermé. Les conditions de validation, le seuil de vitesse et la stratégie en cas de perte du CAN restent à définir. La gâchette dispose d’un diviseur 18 kΩ / 22 kΩ et de 100 nF. 5 V donnent 2,75 V à l’ADC. L’entrée est réservée à un capteur compatible. Calibrer sa plage et traiter les valeurs invalides, le démarrage avec gâchette actionnée et la perte de signal avant d’autoriser une commande de couple.

## Réveil prévu

Le Display se réveille par le clic ou le bouton, **pas par le CAN** : RXD est sur GPIO38, qui n’est pas une broche RTC. Il ne peut donc pas réveiller la puce depuis la veille profonde.

1. Le Display laisse GPIO5 (clic) et GPIO8 (bouton) en réveil EXT1 sur niveau bas. Les deux rappels sont sur le 3,3 V permanent.
2. Power Control garde son module alimenté et son TCAN3413 en standby avec STB haut. RXD arrive sur GPIO5, utilisable comme entrée RTC. Les sorties de puissance restent à l’arrêt pendant le sommeil.
3. Après le réveil du Display, celui-ci passe son transceiver en mode normal et émet une séquence CAN dont le motif satisfait le WUP du TCAN3413 au débit réel du bus. Sur WUP, RXD réveille Power Control. La première trame peut ne pas être reçue par le contrôleur CAN Power Control.
4. Après le démarrage des deux contrôleurs, le Display envoie une demande applicative et attend une réponse explicite. Définir les identifiants, la fenêtre de réponse et le nombre maximal de tentatives dans le firmware. L’échange de réveil laisse les commandes de traction désactivées jusqu’à validation des préconditions.

Le CAN réutilise le faisceau existant. Vérifier le WUP et l’échange au banc, notamment si aucun nœud réveillé n’acquitte la première émission. Une ligne de réveil dédiée reste une option si le bus ne permet pas un réveil suffisamment fiable. [Espressif EXT1](https://docs.espressif.com/projects/esp-idf/en/latest/esp32s3/api-reference/system/sleep_modes.html) · [TI TCAN3413](https://www.ti.com/lit/ds/symlink/tcan3413.pdf)

Le faisceau 3,3 V est une hypothèse de conception. Le buck permanent de Power Control fournit les deux modules en service sur pack. Vérifier le courant de pointe cumulé et la chute de tension au connecteur Display avec la longueur de câble réelle, écran allumé. L’USB du Display permet la programmation locale et l’essai de l’écran sans pack. Le phare et la gâchette exigent le 12 V du faisceau. Les références définitives de l’écran, du phare et des capteurs restent à confirmer.
