# FollowTank 0.7.0 · Dossier d’audit pour Claude

**Objet de la revue.** FollowTank aide un joueur à sélectionner l’ennemi que vise son tank. L’audit doit vérifier en priorité qu’après un changement de tank, de cible ou de composition en combat, le premier clic sélectionne bien l’ennemi annoncé par la case.

**Version de référence du 26 novembre 2026.** Addon autonome pour *World of Warcraft: Forever*, client **1.60.1.71139**, interface **16001**, type de jeu **camelot**. Les 13 fichiers de la distribution 0.7.0 sont identiques octet par octet aux sources correspondantes du projet et aux fichiers installés. Le SHA-256 du **ZIP de distribution** est `dd84125acdf18976581d05b5e8d7fd5cdacf14959f87bf5718a6aca93dfd489b`. L’archive d’audit y ajoute les tests et l’historique. CraftAutoBuy a servi de référence pour les langues. FollowTank fonctionne seul.

## Ce que le joueur doit observer

| Situation | Comportement attendu |
| --- | --- |
| Connexion en solo | Une case flottante visible par défaut indique « En attente d’un groupe ». L’engrenage ouvre les options. |
| Groupe, donjon ou raid | Une seule case affiche le tank suivi, le nom et la vie de son ennemi lorsque le client les fournit. Le clic gauche dans la case, hors engrenage, sélectionne l’ennemi. Si le tank vise un allié ou perd sa cible, la sélection du joueur est conservée. La case distingue aussi le tank absent, le tank hors ligne et l’absence de tank admissible. |
| Choix des rôles | Clic droit sur le portrait ou le cadre du membre → **FollowTank**. **Automatique** efface le choix individuel. **Tank** et **Heal** attribuent le rôle pour FollowTank. **DPS** exclut le membre des deux rôles, même si le jeu lui en attribue un. Ces choix sont personnels et persistent par personnage. |
| Groupe de cinq | Au plus un tank et un heal. Un nouveau choix manuel remplace le précédent pour ce rôle. Si le tank choisi part, la case attend son retour. Sans choix manuel, le premier tank natif admissible dans l’ordre du groupe est suivi. |
| Raid | Plusieurs tanks et heals peuvent porter un repère. La case suit le tank désigné le plus récemment parmi ceux présents, puis le suivant dans l’ordre mémorisé. Si tous les tanks désignés sont absents, elle attend. `/ft auto` efface toutes les désignations manuelles de tank, y compris celles des absents. |
| Menace | La bordure concerne **le joueur face à l’ennemi du tank**. Les états natifs 0, 1 et 2–3 donnent respectivement vert, orange et rouge. Le gris indique un état indisponible. Le pourcentage natif ajusté au seuil de reprise est indépendant de la couleur. Un tiret signale son absence. |
| Plaques alliées et options | Sur une plaque accessible, un bouclier entouré d’un anneau de vie marque le tank, et une croix entourée d’un anneau de mana marque le heal. Si la ressource manque, seule l’icône apparaît. Sur les plaques protégées en instance, la case reste le moyen de ciblage. Les options permettent de déplacer, redimensionner et verrouiller la case, de régler les repères à 24, 32 ou 44 unités et de choisir la langue. |

## Où lire le code

| Fichiers | Chemin à suivre pendant la revue |
| --- | --- |
| `Roles.lua`, `UnitMenu.lua` | Du clic sur le membre à l’identité « prénom + nom de famille » propre à Forever. Examiner les exclusions DPS/Heal, le classement des tanks, le passage groupe ↔ raid et la migration des anciens choix. |
| `Targeting.lua`, `Core.lua` | Des cadres de groupe sécurisés Blizzard au bouton unique et à sa commande `/target` conditionnée à une cible hostile. L’affichage en groupe se rafraîchit aussi toutes les 0,2 s. Un changement de rôle natif en combat peut déclencher un aperçu ou le texte « Vérification du tank… ». Le bouton sécurisé réévalue les rôles au survol et avant le clic. Une désignation manuelle demandée en combat est appliquée à sa fin. |
| `Threat.lua`, `Plates.lua` | Du statut et du pourcentage de menace aux composants d’affichage natifs, puis de la plaque alliée à son repère. Examiner les données secrètes ou absentes, les plaques réutilisées pour un autre personnage et les rafales de notifications de noms. |
| `Layout.lua`, `Editor.lua`, `Settings.lua` | Position, taille et verrouillage au niveau du compte. Langue, taille des repères et rôles au niveau du personnage. Vérifier les limites de la zone cliquable après redimensionnement et l’ouverture différée des options en combat. |
| `Translations.lua`, `Localization.lua`, `FollowTank.toc` | 12 variantes régionales, détection par le client, choix manuel immédiat et repli sur `enUS`. Vérifier aussi le sens des messages, les noms longs et le rendu à la largeur minimale. |

## Rejouer les contrôles

Depuis le dossier extrait contenant `FollowTank.toc`, utiliser **Lua 5.1**. Les six suites emploient des simulations du client. Deux exécutent en plus du code de l’interface Blizzard. Pour celles-ci, remplacer le chemin de la première ligne par celui de l’export Forever ou du miroir à la révision indiquée.

```powershell
$ref = 'C:\chemin\vers\Interface\AddOns'
lua tests/card.lua
lua tests/plates.lua
lua tests/settings.lua
lua tests/unitmenu.lua
lua tests/roles.lua $ref
lua tests/targeting.lua $ref
```

Les quatre fichiers de référence ont été comparés avec l’export du client installé. Leur contenu correspond après normalisation des fins de ligne. [NameUtil.lua](https://github.com/Gethe/wow-ui-source/blob/d9c22e32cb240afb82bb2ecefbb78ef935333f59/Interface/AddOns/Blizzard_FrameXMLUtil/Camelot/NameUtil.lua) · [SecureGroupHeaders.lua](https://github.com/Gethe/wow-ui-source/blob/d9c22e32cb240afb82bb2ecefbb78ef935333f59/Interface/AddOns/Blizzard_RestrictedAddOnEnvironment/SecureGroupHeaders.lua) · [SecureHandlers.lua](https://github.com/Gethe/wow-ui-source/blob/d9c22e32cb240afb82bb2ecefbb78ef935333f59/Interface/AddOns/Blizzard_RestrictedAddOnEnvironment/SecureHandlers.lua) · [SecureTemplates.lua](https://github.com/Gethe/wow-ui-source/blob/d9c22e32cb240afb82bb2ecefbb78ef935333f59/Interface/AddOns/Blizzard_FrameXML/SecureTemplates.lua)

Les six suites passent sur la copie extraite du dossier d’audit. Elles couvrent entre autres le premier clic simulé après réattribution de rôle, les noms partiels, des historiques de 3 000 choix, les 12 variantes de langue et une rafale de 40 notifications de noms regroupée en un parcours de plaques. Les API du moteur et les gestes physiques du joueur sont simulés. Le dépôt contient le rapport historique et le suivi des corrections. L’instantané 0.6.0 est joint à l’archive d’audit locale. [Rapport historique et suivi des corrections](AUDIT-0.6.0.md) · [Notice utilisateur](README.md)

## Essais prioritaires dans Forever

1. **Premier clic en combat.** Donner des ennemis distincts à deux tanks. Laisser la souris immobile sur la case, changer le rôle natif du tank, puis cliquer une seule fois. Relever le nom affiché, la cible réellement sélectionnée et toute erreur d’action protégée. Refaire le test après un nouveau survol et lors du passage d’aucun tank à un tank.
2. **Priorités et homonymes.** Désigner deux tanks en raid, faire partir puis revenir le prioritaire et repasser en groupe de cinq. Répéter avec deux personnages de même prénom dont l’un est marqué DPS. Comparer la case, les repères et la cible obtenue pendant le chargement des noms puis après réception des noms complets.
3. **Menace et plaques protégées.** Sur un même ennemi, observer la bordure et le pourcentage lors d’un changement d’aggro. Comparer extérieur et instance avec les plaques alliées activées. Vérifier le clic quand les plaques sont protégées et l’absence de repère résiduel quand une plaque est réutilisée.
4. **Options et affichage réel.** À la taille minimale, essayer les bords de la case et l’engrenage, puis changer de langue et de personnage. Observer un nom JcJ long, une langue à alphabet différent et les trois tailles de repères. Recharger l’interface en combat et vérifier la création de la case à sa fin.

**Compte rendu attendu de Claude.** Rendre les constats par gravité. Pour chacun, donner le fichier et la ligne de la **0.7.0**, le scénario reproductible, le résultat attendu, le résultat observé ou déduit, et la correction proposée. Préciser ce qui a pu être exécuté et ce qui exige encore le client Forever. Pour les API sensibles, citer la référence correspondant à ce build.
