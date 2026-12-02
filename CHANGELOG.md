# FollowTank changelog

## Candidate « beta.02 » · In development / En développement

### English

- **Tank tracking in a new party.** If your saved tank is absent when you join, the frame follows an eligible tank reported by WoW and keeps your saved choice. If your manually chosen tank leaves the current party temporarily, the frame waits for their return. A separate marking button can appear for the designated player.
- **Per-character party markers.** Both roles start at **None**, including on upgrade. This supersedes the beta.01 roadmap’s proposed triangle and diamond defaults. Each role with a selected symbol can have a button. With both roles off before the election, you leave the offer to another eligible player. If you already hold the offer, setting both to **None** ends it for the entire party, even briefly during a transfer.
- **Changing a marker.** To move your only symbol to the other role during an offer, first replace it with a symbol unused anywhere in the party or on enemies. A symbol already in use can close that role for the rest of the formation. The tooltip now updates when the recipient changes under the pointer.
- **Choosing who can mark.** FollowTank checks the roster and roles again just before claiming and committing. A copy loaded mid-party can learn the group ID from a peer without restarting an otherwise unchanged election. A change that becomes readable after the commitment can leave the designated player with no eligible recipient.
- **Mixed versions and shared first names.** Copies still coordinate with beta.01. In simulation, a player with both roles off can leave the offer to a peer even when they share a first name with another member. Under some simulated short-name deliveries, joins or enabling a marker can still hide the designated player’s buttons. The sender format and these effects need an in-game check.

### Français

- **Suivi du tank dans un nouveau groupe.** Si votre tank mémorisé est absent à votre arrivée, la case suit un tank admissible indiqué par WoW et conserve votre choix. Si votre tank désigné s’absente temporairement du groupe en cours, la case attend son retour. Le bouton de marquage peut apparaître chez le joueur désigné pour poser les marques.
- **Marques par personnage.** Les deux rôles démarrent sur **Aucune**, y compris après mise à jour. Ce choix remplace le triangle et le losange envisagés dans la feuille de route de la beta.01. Seuls les rôles configurés peuvent avoir un bouton. Avec deux marques désactivées avant la désignation, vous laissez la main à un autre joueur équipé. Si vous détenez déjà la proposition, tout passage par deux choix **Aucune** y met fin pour le groupe, même brièvement pendant un transfert.
- **Changement de marque.** Pour transférer votre seule icône en cours de proposition, remplacez-la d’abord par un symbole inutilisé sur les membres du groupe comme sur les ennemis. Un symbole déjà pris peut clore le rôle pour le reste de la formation. L’infobulle suit désormais le destinataire quand il change sous le pointeur.
- **Désignation.** FollowTank relit la composition et les rôles juste avant la candidature et l’engagement. Une copie chargée en cours de groupe peut apprendre l’identifiant du groupe auprès d’un pair sans recommencer une élection dont les autres conditions sont identiques. Un changement lisible seulement après l’engagement peut laisser le joueur désigné sans destinataire admissible.
- **Versions mixtes et prénoms partagés.** La coordination fonctionne aussi avec la beta.01. En simulation, un homonyme ayant désactivé ses deux marques peut laisser la proposition à un autre joueur. Dans certains scénarios où le jeu transmet seulement le prénom, une arrivée ou l’activation d’une marque peut encore masquer les boutons du joueur désigné. Le format de l’émetteur et ces effets restent à vérifier en jeu.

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
