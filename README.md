# FollowTank

**1.0.1** · World of Warcraft: Forever 1.60.1 · Interface 16001 · [Changelog / Notes de version](CHANGELOG.md)

When your tank switches targets, click the **Tank's target** frame or press your FollowTank key to select the same enemy. The frame shows the tank's name, the enemy's name and health, and your threat against that enemy when the game provides those details. It appears when you join a party or raid, outdoors or in an instance, and hides when you leave. FollowTank works as a standalone addon.

[Lire en français](#français)

## Install FollowTank

1. Close the game. Extract the `FollowTank` folder from the release ZIP into `World of Warcraft\_forever_\Interface\AddOns\`.
2. Check that the manifest sits directly at `AddOns\FollowTank\FollowTank.toc`. If you use **Code → Download ZIP** on GitHub, rename the extracted folder to `FollowTank` before moving it into `AddOns`.
3. Start Forever and enable **FollowTank** in the **AddOns** menu on the character selection screen.

## Use the target frame

| Action | What it does |
| --- | --- |
| Left-click the body of the frame or press the assigned key | Selects the tank's current enemy, including in combat. If the tank targets a friendly unit or clears their target, you keep your current target. |
| Click the small shield | Collapses the frame to the shield. Click it again to expand. |
| Left-click the gear | Opens FollowTank settings. In combat, the settings open when combat ends. |
| Right-click the gear, then click a name | Returns that character to automatic role detection. Saved members of your current group appear first. You can also select someone who has left. |

The key and the left mouse button follow WoW’s action timing. With actions on key down enabled, pressing selects the enemy. With it disabled, releasing selects the enemy.

To assign a shortcut, click the gear on the frame. Under **Target the tank’s enemy**, choose **None**, **Alt**, **Ctrl** or **Shift** on the left. Click **Choose a key** or the current key on the right, then press the base key. For **Shift + F**, choose **Shift** and press **F**. If you hold a different modifier, release it and press the base key again. Escape cancels capture. FollowTank asks for confirmation before reassigning another action’s shortcut. Right-clicking removes the displayed primary shortcut. If a secondary shortcut is configured in **Esc → Options → Keybindings → FollowTank**, it becomes the new primary.

The **border** turns green when you target the same enemy as the tank. It turns red when the tank has an enemy and you target something else or have no target. A gray border means there is no tank enemy to compare, or the game cannot compare the targets.

The **threat percentage** reaches 100% at the threshold for pulling aggro. While the tank holds the enemy, WoW’s own indicator can show a different number because it compares your threat with the tank’s. FollowTank is green below 45%, changes gradually to yellow between 45% and 50%, stays yellow below 70%, and turns red at 70%. If WoW protects the percentage, the number turns red when WoW reports that you exceed the tank’s threat or have aggro. Otherwise the protected number appears in gray. A gray dash means the percentage is unavailable.

## Choose who to follow

By default, FollowTank follows the first eligible tank in group order. To override a role, right-click a group member's portrait or unit frame, open **FollowTank**, and choose **Tank**, **Healer**, **DPS**, or **Automatic**. Choosing **DPS** excludes that member from tank tracking and nameplate role icons, even if the game assigns them another role. **Automatic** restores the role reported by the game.

- **In a party**, FollowTank tracks at most one tank and one healer. When you join a new party without your saved tank, the frame follows the first eligible tank reported by WoW. Your manual choice stays saved. If you switch parties in combat and the saved tank has priority in one of them, automatic tracking can wait until combat ends. If your manually chosen tank has been with you in this party and then leaves, the frame waits for their return. Choosing a new player for either role replaces your previous choice for that role.
- **In a raid**, several tanks and healers can have nameplate role icons. The single target frame follows your most recently chosen tank who is present. If they leave, it follows the next tank in your priority order. Choose **Tank** again on a member to move them to the top.

Role choices are saved per character. A change requested in combat takes effect when combat ends. Use `/ft auto` to clear all your manual tank choices, including absent players. Your healer and DPS choices are preserved. You can click the target frame to follow your tank’s enemy even when both party markers are set to **None**.

## Mark the tank and healer in a party

Open **Esc → Options → AddOns → FollowTank** to choose a party marker for the tank and one for the healer. Each selector offers **None** and WoW’s eight target symbols. Both start at **None**, including for characters upgrading from beta.01. FollowTank saves the choices per character.

Choose a symbol only for the roles you want to mark. For example, choosing a star for the tank and **None** for the healer enables only the tank button. WoW allows each symbol on one target at a time, so the star is grayed out for the healer. To transfer it before marking either role, first choose a spare symbol for the tank that is unused on allies and enemies, including dead enemies. A symbol already in use causes FollowTank to skip that role for this party. Next choose the star for the healer, then set the tank to **None**. If the designated player sets both roles to **None**, even between two selections, the offer ends for the whole party.

These markers appear above the characters for everyone in a party of 2–5, including players without FollowTank. A player with both selectors set to **None** steps aside when the party chooses who can offer marks.

Compatible copies announce their presence over WoW's addon channel. A few seconds after the group changes, they choose one player who has a marker configured for a role present in the party. Priority goes to an eligible tank, then a healer, then another member. Only the designated player can see the marking buttons next to their expanded target frame. They keep the offer if someone joins later. Click the small shield to expand the frame.

The buttons use the designated player’s settings. In a new party, that player can get a button for the automatically detected tank if the tank is unmarked and the chosen symbol is available. While their frame is waiting for a tank who left this party, the tank button stays hidden. An absent manually chosen healer also keeps the healer button hidden.

If the designated player has configured only the healer and the healer switches to DPS after the election, nobody gets a button. The offer stays with the same player. A button can return when a healer is present again or when that player configures a marker for another eligible role still awaiting a mark.

If you share a first name with another party member, have both markers off and someone leaves while your addon is checking who holds the offer, you may have to wait until the next party to volunteer. This can happen even with full names and before anyone has been designated. Reloading the interface preserves this decision for your character.

The offer only works where the game allows addon messages. Inside dungeons, raids, Mythic+ keystones, boss encounters and PvP matches the buttons stay hidden, so place the marks before you enter. While the game blocks addon messages, while a premade party is inside a dungeon-finder or battleground group, or while a copy cannot confirm its own messages, the offer is only hidden: it comes back when the channel works again. Exception: if a player with FollowTank joins while the other copies are blocked, nobody can answer them, so they may get the buttons themselves; when the channel works again, the offer then ends for the whole group. A copy that does not get its own messages back in time steps aside for the next candidate and retries on its own. A copy whose messages the game refuses keeps its priority and retries on its own, and the other copies wait for it.

Each click places one marker outside combat. The upper slot is reserved for the tank. If only the healer is present, you can mark the healer first. To choose a tank afterwards, right-click another member’s portrait and select **FollowTank → Tank**.

FollowTank leaves an ally’s existing mark in place. If that ally wears a different symbol, you can explicitly choose another unmarked member for the role. If the chosen symbol is already in use elsewhere (including on a dead enemy), FollowTank skips that role for the rest of the group. A mark moved by another player stays where they put it. Changing the recipient or symbol while holding down the button cancels the click. Once a player has been designated, dismissing the offer, setting both roles to **None**, reloading, reconnecting or leaving the party ends the offer for everyone.

Converting to a raid ends the offer, even with five people still present. Existing marks stay where the group put them. The tank's target frame and the role icons on accessible friendly nameplates continue to work in raids of 10, 20 or 40. Returning to a party within the same group does not open another offer.

## Nameplates and settings

Enable **friendly nameplates** in WoW to see a shield with a health ring over the tank and a healing cross with a mana ring over the healer. If the game doesn't supply the resource, the icon appears on its own. In instances where Forever restricts friendly nameplates, you can still use the target frame.

Open **Esc → Options → AddOns → FollowTank**. The language selector comes first and offers 12 regional options. It uses your game language by default. Below it are frame position and size, the targeting shortcut, party markers, and nameplate role icon size.

Type **`/ft`** to show the editing handles. If you’re solo or the target frame is collapsed, left-click the gear in the preview to open FollowTank’s settings. Drag the top bar to move the frame or the bottom-right corner to resize it. Click **Lock** when you're done. The position and size are saved for your account. The default size is 192 × 60 UI units and the minimum is 160 × 54. Use **`/ft reset`** to restore the default position and size.

## Test coverage

Local simulations with the interface code from Forever build 1.60.1.71346 cover roster changes just before a click, binding conflicts, all eight symbols for each role, upgrading from beta.01, marker coordination and raid conversion. Physical clicks, addon message delivery between players, reading an ally’s mark outside combat, and the display of restricted PvP data still need in-game checks. If the frame shows **Checking tank…**, clicking rechecks the roster. You keep your target if no eligible tank has an enemy.

## License

Copyright (c) 2026 aranud87. FollowTank is distributed under the [MIT License](LICENSE).

## Français

Quand le tank change d’ennemi, cliquez sur la case **Cible du tank** ou appuyez sur votre raccourci FollowTank pour sélectionner sa nouvelle cible. La case affiche le nom du tank, le nom et la vie de son ennemi, ainsi que votre menace sur lui lorsque le jeu fournit ces informations. Elle apparaît en groupe ou en raid, en extérieur comme en instance, et disparaît en solo. FollowTank fonctionne sans autre addon.

### Installation

1. Fermez le jeu. Extrayez le dossier `FollowTank` du ZIP dans `World of Warcraft\_forever_\Interface\AddOns\`.
2. Vérifiez que le manifeste se trouve directement dans `AddOns\FollowTank\FollowTank.toc`. Si vous utilisez **Code → Download ZIP** sur GitHub, renommez le dossier extrait en `FollowTank` avant de le placer dans `AddOns`.
3. Relancez Forever et activez **FollowTank** dans le menu **AddOns** de l’écran de sélection du personnage.

### Utiliser la case

| Geste | Résultat |
| --- | --- |
| Clic gauche sur le corps de la case ou appui sur la touche attribuée | Sélectionne l’ennemi actuel du tank, y compris en combat. Si le tank vise un allié ou perd sa cible, vous gardez votre sélection. |
| Clic sur le petit bouclier | Replie la case. Un second clic la rouvre. |
| Clic gauche sur l’engrenage | Ouvre les options de FollowTank. En combat, elles s’ouvrent à la fin du combat. |
| Clic droit sur l’engrenage, puis clic sur un nom | Remet ce personnage en automatique. Les membres du groupe apparaissent en premier, et les anciens coéquipiers restent accessibles. |

La touche et le clic gauche suivent le réglage de WoW pour le déclenchement des actions. Si l’action à l’appui est activée, l’ennemi est sélectionné quand vous enfoncez la touche ou le bouton. Si elle est désactivée, il est sélectionné au relâchement.

Pour attribuer un raccourci, cliquez sur l’engrenage de la case. Sous **Cibler l’ennemi du tank**, choisissez **Aucune**, **Alt**, **Ctrl** ou **Maj** à gauche. À droite, cliquez sur **Choisir une touche** ou sur la touche affichée, puis appuyez sur la touche voulue. Pour **Maj + F**, choisissez **Maj** et appuyez sur **F**. Si vous maintenez une autre touche de modification, relâchez-la puis appuyez de nouveau sur **F**. Échap annule la saisie. Si la combinaison est déjà attribuée, FollowTank affiche le nom de l’action et demande confirmation. Un clic droit retire le raccourci principal affiché. Si un raccourci secondaire est configuré dans **Échap → Options → Raccourcis clavier → FollowTank**, il devient le raccourci principal.

La **bordure** devient verte quand vous ciblez le même ennemi que le tank. Elle devient rouge si le tank vise un ennemi et que vous avez une autre cible ou aucune cible. Elle est grise si le tank ne vise aucun ennemi ou si le jeu ne peut pas comparer les cibles.

Le **pourcentage de menace** atteint 100 % au seuil de reprise d’aggro. Tant que le tank tient l’ennemi, l’indicateur de WoW peut afficher un autre chiffre car il compare votre menace à celle du tank. Dans FollowTank, le chiffre est vert sous 45 %, passe progressivement au jaune entre 45 et 50 %, reste jaune en dessous de 70 % et devient rouge dès 70 %. Si WoW protège le pourcentage, le chiffre passe au rouge lorsque le jeu signale que votre menace dépasse celle du tank ou que vous avez l’aggro. Sinon, le chiffre protégé reste gris. Un tiret gris indique que le pourcentage est indisponible.

### Choisir les rôles

Par défaut, FollowTank suit le premier tank admissible dans l’ordre du groupe. Pour forcer un choix, faites un **clic droit sur le portrait ou le cadre d’un coéquipier → FollowTank**, puis choisissez **Tank**, **Heal**, **DPS** ou **Automatique**. **DPS** exclut ce joueur du suivi et des repères, même si le jeu lui attribue un autre rôle. **Automatique** rétablit le rôle détecté.

- **En groupe (2 à 5 joueurs)**, FollowTank suit au plus un tank et un heal. Si vous rejoignez un nouveau groupe sans votre tank mémorisé, la case suit le premier tank admissible indiqué par WoW. Votre choix manuel reste mémorisé. Si vous changez de groupe en combat et que le tank mémorisé a la priorité dans l’un des groupes, le suivi automatique peut attendre la fin du combat. Si votre tank désigné était présent dans ce groupe puis s’absente, la case attend son retour. Un nouveau choix manuel remplace le précédent pour ce rôle.
- **En raid**, plusieurs tanks et heals peuvent porter un repère. La case reste unique. Elle suit le dernier tank désigné encore présent, puis le suivant dans votre ordre de choix si le premier part. Désignez à nouveau un tank pour le rendre prioritaire.

Les choix sont mémorisés par personnage. Une modification demandée en combat prend effet à sa fin. La commande `/ft auto` efface toutes vos désignations de tank, y compris celles des absents, et conserve vos choix Heal et DPS. Vous pouvez cliquer sur la case pour cibler l’ennemi du tank même si les deux marques de groupe sont réglées sur **Aucune**.

### Marquer le tank et le heal en groupe

Ouvrez **Échap → Options → AddOns → FollowTank** pour choisir la marque du tank et celle du heal. Chaque menu propose **Aucune** et les huit symboles de WoW. Les deux choix démarrent sur **Aucune**, y compris pour un personnage venant de la beta.01. FollowTank les mémorise par personnage.

Choisissez un symbole pour chaque rôle que vous souhaitez marquer. Par exemple, une étoile pour le tank et **Aucune** pour le heal activent uniquement le bouton du tank. Dans WoW, un symbole ne peut apparaître que sur une cible à la fois. L’étoile est donc grisée pour le heal. Pour la lui transférer avant de marquer l’un ou l’autre rôle, choisissez d’abord pour le tank un symbole provisoire qu’aucun allié ni ennemi ne porte, y compris les ennemis morts. Si ce symbole est déjà pris, FollowTank passe ce rôle pour le reste du groupe. Choisissez ensuite l’étoile pour le heal, puis **Aucune** pour le tank. Si le joueur désigné règle les deux rôles sur **Aucune**, même entre deux sélections, la proposition prend fin pour tout le groupe.

En groupe de 2 à 5, tout le monde voit ces marques au-dessus des personnages, y compris les joueurs sans FollowTank. Un joueur qui laisse ses deux choix sur **Aucune** passe son tour lors de la désignation du joueur qui proposera les marques.

Les copies compatibles se signalent sur le canal d’addons de WoW. Quelques secondes après un changement de groupe, elles désignent un joueur qui a choisi une marque pour un rôle présent. Parmi ces joueurs, la priorité va au tank, puis au heal, puis à un autre membre. Seul le joueur désigné peut voir les boutons de marquage à côté de sa case de ciblage dépliée. Il garde la proposition si quelqu’un rejoint le groupe. Cliquez sur le petit bouclier pour déplier la case.

Les boutons suivent les réglages du joueur désigné. Dans un nouveau groupe, ce joueur peut voir un bouton pour le tank détecté automatiquement si ce tank ne porte pas de marque et que le symbole choisi est libre. Tant que sa case attend le retour d’un tank qui a quitté ce groupe, le bouton du tank reste masqué. L’absence d’un heal choisi manuellement masque aussi le bouton du heal.

Si le joueur désigné a configuré seulement le heal et que celui-ci passe DPS après la désignation, personne n’a de bouton. La proposition reste au même joueur. Un bouton peut revenir lorsqu’un heal est de nouveau présent ou que le joueur désigné configure un symbole pour un autre rôle admissible qui reste à marquer.

Si vous partagez un prénom avec un autre membre, que vos deux marques sont désactivées et que quelqu’un part pendant que votre addon cherche qui détient la proposition, vous pouvez devoir attendre le groupe suivant pour vous porter candidat. Cela peut arriver même avec des noms complets et avant toute désignation. Cette décision est mémorisée pour votre personnage, y compris après un rechargement de l’interface.

La proposition ne fonctionne que là où le jeu autorise les messages d’addons : en donjon, en raid, en clé mythique+, en rencontre de boss et en JcJ, les boutons restent masqués. Posez donc les marques avant d’entrer. Tant que le jeu bloque ces messages, qu’un groupe préformé se trouve dans un groupe de recherche ou de champ de bataille, ou qu’une copie ne reçoit pas l’écho de ses propres messages, la proposition est seulement masquée : elle revient quand le canal fonctionne de nouveau. Exception : si un joueur équipé de FT rejoint le groupe pendant que les autres copies sont bloquées, personne ne peut lui répondre et il peut recevoir lui-même les boutons ; quand le canal fonctionne de nouveau, la proposition prend alors fin pour tout le groupe. Une copie qui ne reçoit pas à temps l’écho de ses propres messages s’efface devant le candidat suivant et réessaie seule. Une copie dont le jeu refuse les messages garde sa priorité et réessaie seule, et les autres copies l’attendent.

Chaque clic pose une marque hors combat. La place du haut est réservée au tank. Si seul le heal est présent, vous pouvez le marquer en premier. Pour choisir ensuite un tank, faites un clic droit sur le portrait d’un autre membre et sélectionnez **FollowTank → Tank**.

FT préserve la marque d’un allié qui en porte déjà une. Si son symbole est différent, vous pouvez désigner manuellement un autre membre sans marque pour ce rôle. Si le symbole choisi est déjà pris ailleurs, y compris sur un ennemi mort, FT passe ce rôle pour le reste du groupe. Une marque déplacée par un joueur reste là où il l’a posée. Changer de destinataire ou de symbole pendant l’appui annule le clic. Une fois désigné, le joueur met fin à la proposition pour tout le groupe s’il la ferme, règle les deux rôles sur **Aucune**, recharge son interface, se reconnecte ou quitte le groupe.

Dès la conversion en raid, les deux commandes de marquage disparaissent, même si le groupe compte encore cinq joueurs. Les marques posées restent en place. La case de ciblage et les repères sur les plaques alliées accessibles continuent de fonctionner en raid de 10, 20 ou 40. Repasser en groupe dans la même formation ne relance pas la proposition.

### Repères et réglages

Activez les **plaques de noms alliées** dans WoW pour voir le bouclier du tank et son anneau de vie, ainsi que la croix du heal et son anneau de mana. L’icône apparaît seule quand sa ressource est indisponible. Dans les instances où Forever protège les plaques alliées, la case flottante reste accessible.

Ouvrez **Échap → Options → AddOns → FollowTank**. Le premier réglage permet de choisir parmi 12 variantes régionales et utilise la langue du jeu par défaut. Vous trouverez ensuite la position et la taille de la case, le raccourci de ciblage, les marques de groupe et la taille des repères de rôle sur les plaques de nom.

Tapez **`/ft`** pour afficher les poignées. En solo ou lorsque la case de ciblage est repliée, un clic gauche sur l’engrenage de l’aperçu ouvre les options de FollowTank. Déplacez la case par la barre du haut et ajustez sa taille par le coin inférieur droit. Cliquez sur **Verrouiller** pour terminer. La position et la taille sont mémorisées pour le compte. La case mesure 192 × 60 unités par défaut et peut descendre à 160 × 54. **`/ft réinitialiser`** restaure le placement initial.

### Vérifications

Les simulations locales avec le code de l’interface de Forever 1.60.1.71346 couvrent les changements de groupe juste avant le clic, les conflits de raccourcis, les huit symboles pour chaque rôle, la reprise des réglages de la beta.01, la coordination du marquage et la conversion en raid. Les clics physiques, la réception des messages entre joueurs, la lecture de la marque d’un allié hors combat et le rendu des données protégées en JcJ restent à confirmer en jeu. Si la case indique **Vérification du tank…**, le clic revérifie le groupe. Vous gardez votre cible si aucun tank admissible ne vise un ennemi.

### Licence

Copyright (c) 2026 aranud87. FollowTank est distribué sous [licence MIT](LICENSE).
