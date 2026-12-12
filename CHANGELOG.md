# FollowTank changelog

## 1.0.1 · 2026-12-12

### English

- **Targeting.** When party or raid members change places, clicking the frame or pressing your shortcut rechecks who the tank is. The frame may briefly show **Checking tank…** while the roster updates.
- **Saved roles.** If your chosen tank is absent from a new party, FollowTank can follow the tank assigned by WoW again. It also recovers valid role choices after a gap in a saved list.
- **Party markers.** Fixed a case where two players could see the marking buttons at once after a reconnect involving identical first names. A new party can offer marks after leaving a raid. A click blocked by combat leaves the mark available.
- **Key bindings.** If WoW refuses to clear your current FollowTank shortcut, the other action keeps its keys.
- **Nameplate icons.** Role icons refresh when an ally turns hostile or a previously hidden nameplate becomes accessible again.
- **Frame resizing.** Dragging the bottom-right corner to the edge of the screen now keeps the top-left corner in place.

### Français

- **Ciblage.** Quand des joueurs changent de place en groupe ou en raid, FollowTank revérifie qui est le tank au clic ou à l’utilisation du raccourci. La case peut brièvement afficher **Vérification du tank…** pendant la mise à jour du groupe.
- **Rôles mémorisés.** Si le tank choisi est absent d’un nouveau groupe, FollowTank reprend le suivi du tank désigné par WoW. Une entrée manquante dans la liste des rôles n’efface plus les choix suivants.
- **Marques de groupe.** Quand deux membres avaient le même prénom, une reconnexion pouvait faire apparaître les boutons chez deux joueurs à la fois. Ce cas est corrigé. Un nouveau groupe peut aussi proposer les marques après la sortie d’un raid. Un clic bloqué par le combat laisse la marque disponible.
- **Raccourcis.** Si WoW refuse de libérer votre touche FollowTank, l’autre action conserve ses raccourcis.
- **Plaques de nom.** Les repères de rôle s’actualisent lorsqu’un allié devient hostile ou qu’une plaque masquée redevient accessible.
- **Redimensionnement.** Quand vous tirez le coin inférieur droit jusqu’au bord de l’écran, le coin supérieur gauche de la case reste en place.

## 1.0.0 · 2026-12-05

### English

First stable release. It uses the same addon code as **1.0.0-beta.03**, including the targeting shortcut, target border, threat colors and settings gear in the `/ft` preview.

### Français

Première version stable. Elle reprend le code de la **1.0.0-beta.03**, avec le raccourci de ciblage, la bordure de cible, les couleurs de menace et l’engrenage des options dans l’aperçu `/ft`.

## 1.0.0-beta.03 · 2026-12-04

### English

- **Targeting shortcut.** The assigned key and a left-click on the frame select the tank’s current enemy, including in combat. Both follow WoW’s setting for triggering actions on press or release. Existing FollowTank bindings carry over.
- **Assigning a key.** In FollowTank’s options, choose **None**, **Alt**, **Ctrl** or **Shift**, click the key field and press the base key. If you hold a different modifier, the editor asks you to release it and try again. Escape cancels. Before reassigning another action’s shortcut, FollowTank shows its name and asks for confirmation. Right-clicking removes the primary shortcut. A secondary shortcut then takes its place if you have one.
- **Target border.** Green means you target the tank’s enemy. Red means the tank has an enemy and you target something else or have no target. Gray means there is no enemy to compare or WoW cannot compare the targets.
- **Threat percentage.** The number is green below 45%, blends to yellow from 45% to 50%, stays yellow below 70%, and turns red at 70%. When WoW protects the value, red indicates that WoW reports high threat or aggro. Otherwise the protected number appears in gray. A gray dash means no percentage is available.
- **FollowTank settings.** The gear in the `/ft` preview opens settings when you’re solo or the target frame is collapsed. The panel lists language first, followed by frame position and size, the targeting shortcut, party markers, and nameplate role icon size.

### Français

- **Raccourci de ciblage.** La touche attribuée et le clic gauche sur la case sélectionnent l’ennemi du tank, y compris en combat. Tous deux suivent le réglage de WoW qui déclenche les actions à l’appui ou au relâchement. Les raccourcis FollowTank déjà configurés sont conservés.
- **Attribution d’une touche.** Dans les options de FollowTank, choisissez **Aucune**, **Alt**, **Ctrl** ou **Maj**, cliquez sur le champ de saisie, puis appuyez sur la touche seule. Si vous maintenez une autre touche de modification, l’éditeur vous invite à la relâcher et à réessayer. Échap annule la saisie. Si le raccourci est déjà attribué à une autre action, son nom s’affiche avant confirmation. Un clic droit retire le raccourci principal. Un raccourci secondaire déjà configuré prend alors sa place.
- **Bordure de ciblage.** Elle est verte quand vous ciblez l’ennemi du tank. Elle est rouge si le tank vise un ennemi et que vous avez une autre cible ou aucune cible. Elle est grise en l’absence d’ennemi ou si WoW ne peut pas comparer les cibles.
- **Pourcentage de menace.** Le chiffre est vert sous 45 %, passe progressivement au jaune entre 45 et 50 %, reste jaune sous 70 % et devient rouge dès 70 %. Si WoW protège la valeur, le rouge indique que le jeu signale une menace élevée ou l’aggro. En l’absence d’alerte, le chiffre protégé apparaît en gris. Un tiret gris indique qu’aucun pourcentage n’est disponible.
- **Options de FollowTank.** L’engrenage de l’aperçu `/ft` ouvre les options en solo ou lorsque la case de ciblage est repliée. La langue apparaît en premier, suivie de la position et de la taille de la case, du raccourci de ciblage, des marques de groupe et de la taille des repères de rôle sur les plaques de nom.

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
