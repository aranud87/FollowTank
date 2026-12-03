# FollowTank changelog

## 1.0.0-beta.03 · 2026-12-04

### English

- **Target the tank’s enemy with a key.** In FollowTank’s options, choose **None**, **Alt**, **Ctrl** or **Shift**, then press the key you want to bind. If another action uses that shortcut, you can review its name and confirm the change. Right-click the key to remove the binding.
- **Check your target at a glance.** The frame border turns green when you target the tank’s enemy and red when you need to switch or select a target. It turns gray when there is no enemy to compare or WoW cannot compare the targets.
- **Read your threat on the percentage.** The number is green below 45%, changes gradually to yellow from 45% to 50%, stays yellow until 70%, and turns red at 70%. A restricted percentage appears in gray. A dash means WoW has supplied no percentage.
- **Find settings in their new order.** The panel lists language first, followed by frame position and size, the targeting shortcut, party markers, and nameplate role icon size.

### Français

- **Ciblez l’ennemi du tank avec une touche.** Dans les options de FollowTank, choisissez **Aucune**, **Alt**, **Ctrl** ou **Maj**, puis appuyez sur la touche à attribuer. Si une autre action utilise ce raccourci, son nom s’affiche et vous pouvez confirmer le changement. Un clic droit sur la touche retire le raccourci.
- **Vérifiez votre cible sur la bordure.** Elle devient verte si vous ciblez l’ennemi du tank et rouge si vous devez changer de cible ou en sélectionner une. Elle devient grise en l’absence d’ennemi ou si WoW ne peut pas comparer les cibles.
- **Lisez votre menace sur le pourcentage.** Le chiffre est vert sous 45 %, passe progressivement au jaune entre 45 et 50 %, reste jaune jusqu’à 70 % et devient rouge dès 70 %. Une valeur protégée s’affiche en gris. Un tiret indique que WoW ne fournit aucun pourcentage.
- **Retrouvez les réglages dans leur nouvel ordre.** La langue apparaît en premier, suivie de la position et de la taille de la case, du raccourci de ciblage, des marques de groupe et de la taille des repères de rôle sur les plaques de nom.

## 1.0.0-beta.02 · 2026-12-02

### English

- **Fixed tank tracking in new parties.** When the saved tank is absent on entry, FollowTank follows the tank assigned by WoW and keeps the manual choice. If the chosen tank temporarily leaves the same party, the frame waits for their return.
- **Added per-character party markers.** The tank and healer each have a choice of eight symbols or **None**. Both default to **None**, including after an upgrade. Only configured roles can offer a button, and each symbol can be assigned to one role at a time.
- **Improved marker coordination.** A player with both markers disabled before selection leaves the offer to another eligible player. FollowTank rechecks the roster and roles before assigning the buttons.
- **Fixed the marking tooltip.** The recipient’s name now updates when the target changes under a stationary pointer.

### Français

- **Correction du suivi du tank dans un nouveau groupe.** Si le tank mémorisé est absent à l’arrivée, FollowTank suit le tank désigné par WoW et conserve le choix manuel. Si le tank choisi quitte temporairement le même groupe, la case attend son retour.
- **Ajout des marques de groupe par personnage.** Le tank et le heal disposent chacun de huit symboles et du choix **Aucune**, sélectionné par défaut même après une mise à jour. Seuls les rôles configurés peuvent proposer un bouton. Chaque symbole peut être attribué à un seul rôle à la fois.
- **Amélioration de la coordination du marquage.** Un joueur dont les deux marques sont désactivées avant la désignation laisse la proposition à un autre joueur admissible. FollowTank revérifie la composition du groupe et les rôles avant d’attribuer les boutons.
- **Correction de l’infobulle de marquage.** Le nom du destinataire s’actualise lorsqu’il change, même si le pointeur reste immobile.

## 1.0.0-beta.01 · 2026-12-01

### English

- **Shared party markers.** In parties of 2–5, FollowTank can offer a green triangle for the tank and a pink diamond for the healer. Compatible copies coordinate who sees the buttons. Each mark takes one click outside combat and is visible to party members who do not have the addon.
- **Healer first, tank chosen later.** After marking the healer, you can designate another player through **FollowTank → Tank**. If the healer briefly becomes the tank while wearing the diamond, the triangle can still be offered for the new tank. Existing marks are respected. Moving the triangle to an enemy leaves it there.
- **Safer clicks.** Each button keeps its position when the other disappears. Changing the recipient between pressing and releasing cancels the click. Converting the party to a raid closes the offer and preserves the marks.
- **Role and connection updates.** Accessible nameplates can recover their role when a name is incomplete. Role indicators refresh when WoW delivers role data after its notification. The marking offer can resume after a temporary interruption of addon messages.

**Beta testing.** The healer's diamond was seen by a second player in Forever. The late tank assignment passed in simulation. The next in-game checks are the triangle after marking the healer first, and a single offer when multiple party members run FollowTank.

### Français

- **Marques partagées en groupe.** En groupe de 2 à 5, FollowTank peut proposer un triangle vert pour le tank et un losange rose pour le heal. Les copies compatibles se coordonnent pour désigner le joueur qui reçoit les boutons. Un clic hors combat pose chaque marque, visible aussi par les coéquipiers qui n’ont pas l’addon.
- **Heal marqué avant le choix du tank.** Après avoir marqué le heal, vous pouvez désigner un autre joueur via **FollowTank → Tank**. Si le heal devient brièvement tank alors qu’il porte le losange, le triangle peut toujours être proposé pour le nouveau tank. Les marques existantes sont préservées. Un triangle déplacé sur un ennemi y reste.
- **Clics de marquage.** Chaque bouton garde sa place quand l’autre disparaît. Si le destinataire change entre l’appui et le relâchement, le clic est annulé. La conversion en raid ferme la proposition et conserve les marques.
- **Actualisation des rôles et des échanges.** Sur une plaque alliée accessible, FT peut retrouver le rôle malgré un nom incomplet. Les repères se mettent à jour lorsque WoW fournit les rôles après leur notification. La proposition de marquage peut reprendre après une interruption temporaire des messages entre addons.

**Essais de la bêta.** Un deuxième joueur a confirmé en jeu qu’il voyait le losange du heal. La désignation tardive du tank passe en simulation. Restent à vérifier en jeu le triangle après avoir marqué le heal en premier et l’affichage d’une seule proposition lorsque plusieurs membres du groupe ont FollowTank.
