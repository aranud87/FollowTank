# FollowTank

**Version 1.0.0-beta.01** · World of Warcraft: Forever 1.60.1 · Interface 16001 · [Changelog / Notes de version](CHANGELOG.md)

When your tank switches targets, click the **Tank's target** frame to select the same enemy. The frame shows the tank's name, the enemy's name and health, and your threat against that enemy when the game provides those details. It appears when you join a party or raid, outdoors or in an instance, and hides when you leave. FollowTank works as a standalone addon.

[Lire en français](#français)

## Install FollowTank

1. Close the game. Extract the `FollowTank` folder from the release ZIP into `World of Warcraft\_forever_\Interface\AddOns\`.
2. Check that the manifest sits directly at `AddOns\FollowTank\FollowTank.toc`. If you use **Code → Download ZIP** on GitHub, rename the extracted folder to `FollowTank` before moving it into `AddOns`.
3. Start Forever and enable **FollowTank** in the **AddOns** menu on the character selection screen.

## Use the target frame

| Action | What it does |
| --- | --- |
| Left-click the body of the frame | Selects the tank's current enemy, including in combat. If the tank targets a friendly unit or clears their target, you keep your current target. |
| Click the small shield | Collapses the frame to the shield. Click it again to expand. |
| Left-click the gear | Opens FollowTank settings. In combat, the settings open when combat ends. |
| Right-click the gear, then click a name | Returns that character to automatic role detection. Saved members of your current group appear first. You can also select someone who has left. |

The **border** shows your threat against the displayed enemy. **Green** means low threat, **orange** means you're close to pulling aggro, **red** means you have aggro, and **gray** means the game hasn't supplied a threat state. The percentage shows your threat relative to the threshold for pulling aggro. A dash means the percentage is unavailable.

## Choose who to follow

By default, FollowTank follows the first eligible tank in group order. To override a role, right-click a group member's portrait or unit frame, open **FollowTank**, and choose **Tank**, **Healer**, **DPS**, or **Automatic**. Choosing **DPS** excludes that member from tank tracking and nameplate role icons, even if the game assigns them another role. **Automatic** restores the role reported by the game.

- **In a party**, FollowTank tracks at most one tank and one healer. Choosing a new player for either role replaces your previous choice for that role. If the tank you picked leaves, the frame waits for their return.
- **In a raid**, several tanks and healers can have nameplate role icons. The single target frame follows your most recently chosen tank who is present. If they leave, it follows the next tank in your priority order. Choose **Tank** again on a member to move them to the top.

Role choices are saved per character. A change requested in combat takes effect when combat ends. Use `/ft auto` to clear all your manual tank choices, including absent players. Your healer and DPS choices are preserved.

## Mark the tank and healer in a party

In a party of 2–5, FollowTank can offer a **green triangle for the tank** and a **pink diamond for the healer**. These WoW target markers are visible above the players to the whole party, including people who don't use FollowTank. You can turn the offer off for your character under **Esc → Options → AddOns → FollowTank**. If you are already the designated player, turning it off skips the remaining marks for the whole party, and turning it back on does not reopen the offer for this group.

Compatible copies announce their presence over WoW's addon channel. Once they choose a player, that player sees the buttons next to the expanded target frame. Priority goes to a tank with FollowTank, then a healer, then another member. It applies among the copies present when the choice is made, a few seconds after the group changes, and is not handed over to someone who joins later. Open the frame with the small shield if it is collapsed. The buttons use the designated player's own FollowTank role choices, including a manual Tank, Healer or DPS override; a pinned tank or healer who is not in the group hides that button until you clear the pin (right-click the gear, or use `/ft auto` for tanks).

The offer only works where the game allows addon messages. Inside dungeons, raids, Mythic+ keystones, boss encounters and PvP matches the buttons stay hidden, so place the marks before you enter. While the game blocks addon messages, while a premade party is inside a dungeon-finder or battleground group, or while a copy cannot confirm its own messages, the offer is only hidden: it comes back when the channel works again. Exception: if a player with FollowTank joins while the other copies are blocked, nobody can answer them, so they may get the buttons themselves; when the channel works again, the offer then ends for the whole group. A copy that does not get its own messages back in time steps aside for the next candidate and retries on its own. A copy whose messages the game refuses keeps its priority and retries on its own, and the other copies wait for it.

Each click places one marker outside combat. The upper slot is reserved for the tank and can stay empty until one is chosen. If only a healer is offered, you can mark the healer first. To designate a tank afterwards, right-click that member’s portrait and choose **FollowTank → Tank**. The green triangle can then appear in the upper slot.

FollowTank leaves an ally’s existing mark in place. If that ally wears a different symbol, you can explicitly choose another unmarked member for the role. A symbol already in use elsewhere (including on a dead enemy) is skipped for the rest of the group. If someone moves a triangle that FT placed, it stays there. Changing the recipient while holding down a button cancels that click. Dismissing the offer, or the designated player reloading, reconnecting, leaving the party or turning the option off, ends it for everyone.

Converting to a raid ends the offer, even with five people still present. Existing marks stay where the group put them. The tank's target frame and the role icons on accessible friendly nameplates continue to work in raids of 10, 20 or 40. Returning to a party within the same group does not open another offer.

## Nameplates and settings

Enable **friendly nameplates** in WoW to see a shield with a health ring over the tank and a healing cross with a mana ring over the healer. If the game doesn't supply the resource, the icon appears on its own. In instances where Forever restricts friendly nameplates, you can still use the target frame.

Open **Esc → Options → AddOns → FollowTank** to change the size of the nameplate role icons or select one of 12 regional language options. By default, FollowTank uses your game language.

Type **`/ft`** to show the editing handles, even while solo. Drag the top bar to move the frame or the bottom-right corner to resize it. Click **Lock** when you're done. The position and size are saved for your account. The default size is 192 × 60 UI units and the minimum is 160 × 54. Use **`/ft reset`** to restore the default position and size.

## Beta testing

Targeting, marker clicks and group changes were tested in simulation using the interface code from Forever build 1.60.1.71139. In-game checks are still needed for delivery between players, physical clicks and the display of restricted PvP data, and for whether an ally's current mark is readable by addons out of combat (the marking buttons need it). If the frame shows **Checking tank…**, clicking selects the enemy of the tank the game identifies at that moment.

## Roadmap

Let players choose the default party marker for each role in **FollowTank settings**. The tank and healer will each have their own selector from WoW’s eight target symbols. The initial choices will be the green triangle for the tank and the pink diamond for the healer.

## License

Copyright (c) 2026 aranud87. FollowTank is distributed under the [MIT License](LICENSE).

## Français

Quand le tank change d’ennemi, cliquez sur la case **Cible du tank** pour sélectionner sa nouvelle cible. La case affiche le nom du tank, le nom et la vie de son ennemi, ainsi que votre menace sur lui lorsque le jeu fournit ces informations. Elle apparaît en groupe ou en raid, en extérieur comme en instance, et disparaît en solo. FollowTank fonctionne sans autre addon.

### Installation

1. Fermez le jeu. Extrayez le dossier `FollowTank` du ZIP dans `World of Warcraft\_forever_\Interface\AddOns\`.
2. Vérifiez que le manifeste se trouve directement dans `AddOns\FollowTank\FollowTank.toc`. Si vous utilisez **Code → Download ZIP** sur GitHub, renommez le dossier extrait en `FollowTank` avant de le placer dans `AddOns`.
3. Relancez Forever et activez **FollowTank** dans le menu **AddOns** de l’écran de sélection du personnage.

### Utiliser la case

| Geste | Résultat |
| --- | --- |
| Clic gauche sur le corps de la case | Sélectionne l’ennemi actuel du tank, y compris en combat. Si le tank vise un allié ou perd sa cible, vous gardez votre sélection. |
| Clic sur le petit bouclier | Replie la case. Un second clic la rouvre. |
| Clic gauche sur l’engrenage | Ouvre les options de FollowTank. En combat, elles s’ouvrent à la fin du combat. |
| Clic droit sur l’engrenage, puis clic sur un nom | Remet ce personnage en automatique. Les membres du groupe apparaissent en premier, et les anciens coéquipiers restent accessibles. |

La **bordure** indique votre menace sur l’ennemi affiché. **Verte**, la menace est basse. **Orange**, vous approchez du seuil de reprise. **Rouge**, vous avez l’aggro. **Grise**, le jeu ne fournit pas cet état. Le pourcentage exprime votre menace par rapport au seuil de reprise d’aggro. Un tiret indique que le chiffre est indisponible.

### Choisir les rôles

Par défaut, FollowTank suit le premier tank admissible dans l’ordre du groupe. Pour forcer un choix, faites un **clic droit sur le portrait ou le cadre d’un coéquipier → FollowTank**, puis choisissez **Tank**, **Heal**, **DPS** ou **Automatique**. **DPS** exclut ce joueur du suivi et des repères, même si le jeu lui attribue un autre rôle. **Automatique** rétablit le rôle détecté.

- **En groupe (2 à 5 joueurs)**, FollowTank suit au plus un tank et un heal. Un nouveau choix manuel remplace le précédent pour ce rôle. Si votre tank désigné quitte le groupe, la case attend son retour.
- **En raid**, plusieurs tanks et heals peuvent porter un repère. La case reste unique. Elle suit le dernier tank désigné encore présent, puis le suivant dans votre ordre de choix si le premier part. Désignez à nouveau un tank pour le rendre prioritaire.

Les choix sont mémorisés par personnage. Une modification demandée en combat prend effet à sa fin. La commande `/ft auto` efface toutes vos désignations de tank, y compris celles des absents, et conserve vos choix Heal et DPS.

### Marquer le tank et le heal en groupe

En groupe de 2 à 5, FollowTank peut proposer un **triangle vert sur le tank** et un **losange rose sur le heal**. Ces marqueurs de WoW sont visibles au-dessus des personnages pour tout le groupe, y compris les joueurs qui n’ont pas FollowTank. Vous pouvez désactiver la proposition pour votre personnage sous **Échap → Options → AddOns → FollowTank**. Si vous êtes déjà le joueur désigné, la désactiver passe les marques restantes pour tout le groupe, et la réactiver ne relance pas la proposition dans ce groupe.

Les copies compatibles se signalent sur le canal d’addons de WoW. Le joueur désigné voit les boutons à côté de la case de ciblage dépliée. La priorité va au tank équipé de FT, puis au heal, puis à un autre membre. Elle s’applique entre les copies présentes au moment du choix, quelques secondes après un changement de groupe, et n’est pas transmise à un joueur arrivé plus tard. Si la case est repliée, cliquez sur le petit bouclier pour l’ouvrir. Les boutons suivent les choix de rôles FollowTank du joueur désigné, y compris un Tank, Heal ou DPS forcé à la main ; un tank ou un heal désigné absent du groupe masque le bouton correspondant jusqu’à ce que vous retiriez ce choix (clic droit sur l’engrenage, ou `/ft auto` pour un tank).

La proposition ne fonctionne que là où le jeu autorise les messages d’addons : en donjon, en raid, en clé mythique+, en rencontre de boss et en JcJ, les boutons restent masqués. Posez donc les marques avant d’entrer. Tant que le jeu bloque ces messages, qu’un groupe préformé se trouve dans un groupe de recherche ou de champ de bataille, ou qu’une copie ne reçoit pas l’écho de ses propres messages, la proposition est seulement masquée : elle revient quand le canal fonctionne de nouveau. Exception : si un joueur équipé de FT rejoint le groupe pendant que les autres copies sont bloquées, personne ne peut lui répondre et il peut recevoir lui-même les boutons ; quand le canal fonctionne de nouveau, la proposition prend alors fin pour tout le groupe. Une copie qui ne reçoit pas à temps l’écho de ses propres messages s’efface devant le candidat suivant et réessaie seule. Une copie dont le jeu refuse les messages garde sa priorité et réessaie seule, et les autres copies l’attendent.

Chaque clic pose une marque hors combat. La place du haut est réservée au tank et peut rester vide tant qu’aucun tank n’a été choisi. Si seul le heal est proposé, vous pouvez le marquer en premier. Pour désigner ensuite le tank, faites un clic droit sur son portrait puis choisissez **FollowTank → Tank**. Le triangle vert peut alors apparaître à la place du haut.

FT préserve la marque d’un allié qui en porte déjà une. Si son symbole est différent, vous pouvez désigner manuellement un autre membre sans marque pour ce rôle. Un symbole déjà pris ailleurs, y compris sur un ennemi mort, est passé pour le reste du groupe. Si quelqu’un déplace un triangle posé par FT, il y reste. Changer de destinataire pendant l’appui annule ce clic. Fermer la proposition, ou le rechargement, la reconnexion, le départ du joueur désigné ou la désactivation de l’option par celui-ci, y met fin pour tout le groupe.

Dès la conversion en raid, les deux commandes de marquage disparaissent, même si le groupe compte encore cinq joueurs. Les marques posées restent en place. La case de ciblage et les repères sur les plaques alliées accessibles continuent de fonctionner en raid de 10, 20 ou 40. Repasser en groupe dans la même formation ne relance pas la proposition.

### Repères et réglages

Activez les **plaques de noms alliées** dans WoW pour voir le bouclier du tank et son anneau de vie, ainsi que la croix du heal et son anneau de mana. L’icône apparaît seule quand sa ressource est indisponible. Dans les instances où Forever protège les plaques alliées, la case flottante reste accessible.

Les réglages se trouvent sous **Échap → Options → AddOns → FollowTank**. Vous pouvez choisir la taille des repères de rôle sur les plaques et la langue de l’addon parmi 12 variantes régionales. Par défaut, FollowTank utilise la langue du jeu.

Tapez **`/ft`** pour afficher les poignées, même en solo. Déplacez la case par la barre du haut et ajustez sa taille par le coin inférieur droit. Cliquez sur **Verrouiller** pour terminer. La position et la taille sont mémorisées pour le compte. La case mesure 192 × 60 unités par défaut et peut descendre à 160 × 54. **`/ft réinitialiser`** restaure le placement initial.

### Vérification de la bêta

Le ciblage, les clics de marquage et les changements de groupe ont été testés en simulation avec l’interface du client Forever 1.60.1.71139. La réception des messages entre joueurs, les clics physiques, le rendu des données protégées en JcJ et la lisibilité, hors combat, de la marque actuelle d’un allié (nécessaire aux boutons de marquage) restent à confirmer en jeu. Si la case indique **Vérification du tank…**, le clic cible l’ennemi du tank retenu par le jeu à cet instant.

### Feuille de route

Permettre de choisir dans les **options de FollowTank** la marque de groupe par défaut de chaque rôle. Le tank et le heal auront chacun un sélecteur parmi les huit symboles de WoW. Les choix initiaux seront le triangle vert pour le tank et le losange rose pour le heal.

### Licence

Copyright (c) 2026 aranud87. FollowTank est distribué sous [licence MIT](LICENSE).
