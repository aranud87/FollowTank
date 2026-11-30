# FollowTank

**Version 1.0.0-beta** · World of Warcraft: Forever 1.60.1 · Interface 16001

En donjon, quand le tank change d’ennemi, cliquez sur la case **Cible du tank** pour sélectionner sa nouvelle cible. La case affiche le nom du tank, le nom et la vie de son ennemi, ainsi que votre menace sur lui. Elle apparaît en groupe ou en raid, en extérieur comme en instance, et disparaît en solo. FollowTank fonctionne sans autre addon.

## Installation

1. Fermez le jeu. Extrayez le dossier `FollowTank` du ZIP dans `World of Warcraft\_forever_\Interface\AddOns\`.
2. Vérifiez que le manifeste se trouve directement dans `AddOns\FollowTank\FollowTank.toc`. Si vous utilisez **Code → Download ZIP** sur GitHub, renommez le dossier extrait en `FollowTank` avant de le placer dans `AddOns`.
3. Relancez Forever et activez **FollowTank** dans le menu **AddOns** de l’écran de sélection du personnage.

## Utiliser la case

| Geste | Résultat |
| --- | --- |
| Clic gauche sur le corps de la case | Sélectionne l’ennemi actuel du tank, y compris en combat. Si le tank vise un allié ou perd sa cible, vous gardez votre sélection. |
| Clic sur le petit bouclier | Replie la case. Un second clic la rouvre. |
| Clic gauche sur l’engrenage | Ouvre les options de FollowTank. En combat, elles s’ouvrent à la fin du combat. |
| Clic droit sur l’engrenage, puis clic sur un nom | Remet ce personnage en automatique. Les membres du groupe apparaissent en premier, et les anciens coéquipiers restent accessibles. |

La **bordure** indique votre menace sur l’ennemi affiché. **Verte**, la menace est basse. **Orange**, vous approchez du seuil de reprise. **Rouge**, vous avez l’aggro. **Grise**, le jeu ne fournit pas cet état. Le pourcentage exprime votre menace par rapport au seuil de reprise d’aggro. Un tiret indique que le chiffre est indisponible.

## Choisir les rôles

Par défaut, FollowTank suit le premier tank admissible dans l’ordre du groupe. Pour forcer un choix, faites un **clic droit sur le portrait ou le cadre d’un coéquipier → FollowTank**, puis choisissez **Tank**, **Heal**, **DPS** ou **Automatique**. **DPS** exclut ce joueur du suivi et des repères, même si le jeu lui attribue un autre rôle. **Automatique** rétablit le rôle détecté.

- **En groupe de cinq**, il y a au plus un tank et un heal. Un nouveau choix manuel remplace le précédent pour ce rôle. Si votre tank désigné quitte le groupe, la case attend son retour.
- **En raid**, plusieurs tanks et heals peuvent porter un repère. La case reste unique. Elle suit le dernier tank désigné encore présent, puis le suivant dans votre ordre de choix si le premier part. Désignez à nouveau un tank pour le rendre prioritaire.

Les choix sont mémorisés par personnage. Une modification demandée en combat prend effet à sa fin. La commande `/ft auto` efface toutes vos désignations de tank, y compris celles des absents, et conserve vos choix Heal et DPS.

## Repères et réglages

Activez les **plaques de noms alliées** dans WoW pour voir le bouclier du tank et son anneau de vie, ainsi que la croix du heal et son anneau de mana. L’icône apparaît seule quand sa ressource est indisponible. Dans les instances où Forever protège les plaques alliées, la case flottante reste accessible.

Les réglages se trouvent sous **Échap → Options → AddOns → FollowTank**. Vous pouvez choisir la taille des repères et la langue de l’addon parmi 12 variantes régionales. Par défaut, FollowTank utilise la langue du jeu.

Tapez **`/ft`** pour afficher les poignées, même en solo. Déplacez la case par la barre du haut et ajustez sa taille par le coin inférieur droit. Cliquez sur **Verrouiller** pour terminer. La position et la taille sont mémorisées pour le compte. La case mesure 192 × 60 unités par défaut et peut descendre à 160 × 54. **`/ft réinitialiser`** restaure le placement initial.

## Vérification de la bêta

Le ciblage sécurisé, les changements de groupe et les transitions en combat ont été testés en simulation avec l’interface du client Forever 1.60.1.71139. Le clic physique après un changement de tank et le rendu des données protégées en JcJ restent à confirmer en jeu. Si la case indique **Vérification du tank…**, le clic cible l’ennemi du tank retenu par le jeu à cet instant.
