# FollowTank

**Version 1.0.0-beta** · World of Warcraft: Forever 1.60.1 · Interface 16001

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

By default, FollowTank follows the first eligible tank in group order. To override a role, right-click a group member's portrait or unit frame, open **FollowTank**, and choose **Tank**, **Healer**, **DPS**, or **Automatic**. Choosing **DPS** excludes that member from tank tracking and role markers, even if the game assigns them another role. **Automatic** restores the role reported by the game.

- **In a party**, FollowTank tracks at most one tank and one healer. Choosing a new player for either role replaces your previous choice for that role. If the tank you picked leaves, the frame waits for their return.
- **In a raid**, several tanks and healers can have markers. The single target frame follows your most recently chosen tank who is present. If they leave, it follows the next tank in your priority order. Choose **Tank** again on a member to move them to the top.

Role choices are saved per character. A change requested in combat takes effect when combat ends. Use `/ft auto` to clear all your manual tank choices, including absent players. Your healer and DPS choices are preserved.

## Nameplates and settings

Enable **friendly nameplates** in WoW to see a shield with a health ring over the tank and a healing cross with a mana ring over the healer. If the game doesn't supply the resource, the icon appears on its own. In instances where Forever restricts friendly nameplates, you can still use the target frame.

Open **Esc → Options → AddOns → FollowTank** to change the marker size or select one of 12 regional language options. By default, FollowTank uses your game language.

Type **`/ft`** to show the editing handles, even while solo. Drag the top bar to move the frame or the bottom-right corner to resize it. Click **Lock** when you're done. The position and size are saved for your account. The default size is 192 × 60 UI units and the minimum is 160 × 54. Use **`/ft reset`** to restore the default position and size.

## Beta testing

Secure targeting, group changes, and combat transitions were tested in simulation using the interface code from Forever build 1.60.1.71139. Physical clicks immediately after a tank change and the display of restricted PvP data still need in-game verification. If the frame shows **Checking tank…**, clicking selects the enemy of the tank the game identifies at that moment.

## License

Copyright (c) 2026 aranud87. FollowTank is distributed under the [MIT License](LICENSE).

## Français

En donjon, quand le tank change d’ennemi, cliquez sur la case **Cible du tank** pour sélectionner sa nouvelle cible. La case affiche le nom du tank, le nom et la vie de son ennemi, ainsi que votre menace sur lui. Elle apparaît en groupe ou en raid, en extérieur comme en instance, et disparaît en solo. FollowTank fonctionne sans autre addon.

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

- **En groupe de cinq**, il y a au plus un tank et un heal. Un nouveau choix manuel remplace le précédent pour ce rôle. Si votre tank désigné quitte le groupe, la case attend son retour.
- **En raid**, plusieurs tanks et heals peuvent porter un repère. La case reste unique. Elle suit le dernier tank désigné encore présent, puis le suivant dans votre ordre de choix si le premier part. Désignez à nouveau un tank pour le rendre prioritaire.

Les choix sont mémorisés par personnage. Une modification demandée en combat prend effet à sa fin. La commande `/ft auto` efface toutes vos désignations de tank, y compris celles des absents, et conserve vos choix Heal et DPS.

### Repères et réglages

Activez les **plaques de noms alliées** dans WoW pour voir le bouclier du tank et son anneau de vie, ainsi que la croix du heal et son anneau de mana. L’icône apparaît seule quand sa ressource est indisponible. Dans les instances où Forever protège les plaques alliées, la case flottante reste accessible.

Les réglages se trouvent sous **Échap → Options → AddOns → FollowTank**. Vous pouvez choisir la taille des repères et la langue de l’addon parmi 12 variantes régionales. Par défaut, FollowTank utilise la langue du jeu.

Tapez **`/ft`** pour afficher les poignées, même en solo. Déplacez la case par la barre du haut et ajustez sa taille par le coin inférieur droit. Cliquez sur **Verrouiller** pour terminer. La position et la taille sont mémorisées pour le compte. La case mesure 192 × 60 unités par défaut et peut descendre à 160 × 54. **`/ft réinitialiser`** restaure le placement initial.

### Vérification de la bêta

Le ciblage sécurisé, les changements de groupe et les transitions en combat ont été testés en simulation avec l’interface du client Forever 1.60.1.71139. Le clic physique après un changement de tank et le rendu des données protégées en JcJ restent à confirmer en jeu. Si la case indique **Vérification du tank…**, le clic cible l’ennemi du tank retenu par le jeu à cet instant.

### Licence

Copyright (c) 2026 aranud87. FollowTank est distribué sous [licence MIT](LICENSE).
