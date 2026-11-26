# FollowTank

FollowTank affiche la case flottante **Cible du tank** dès la connexion, sous le centre de l’écran par défaut. En solo, elle indique **En attente d’un groupe**. Elle passe au suivi du tank dès que vous rejoignez un groupe ou un raid. L’addon est autonome, pour World of Warcraft: Forever 1.60.1.

## Installation

1. Fermez le jeu et extrayez le dossier `FollowTank` de l’archive dans `World of Warcraft\_forever_\Interface\AddOns\`. Le manifeste doit se trouver directement dans `AddOns\FollowTank\FollowTank.toc`.
2. À la sélection du personnage, ouvrez **AddOns** et activez **FollowTank**. Pour installer depuis les sources, copiez le manifeste et les fichiers `.lua` de la racine dans ce même dossier.

## Choisir le tank ou le soigneur

Faites un **clic droit sur le portrait ou le cadre d’un membre du groupe ou du raid**, puis ouvrez **FollowTank**.

- **Automatique** efface votre choix pour ce membre et réactive la détection de son rôle par le jeu.
- **Tank** désigne ce joueur pour le suivi de sa cible et le repère de tank, même sans rôle déclaré.
- **Heal** désigne ce joueur pour le repère de soin.
- **DPS** exclut ce joueur du suivi et retire son repère, même si le jeu le déclare tank ou soigneur. Plusieurs joueurs peuvent être marqués DPS.

**En groupe de cinq**, il y a au plus un tank et un heal. Désigner un nouveau tank ou heal remplace la sélection précédente pour ce rôle. Si le tank manuel quitte le groupe, la case attend son retour. En automatique, si plusieurs joueurs ont le même rôle, le premier dans l’ordre du groupe est retenu.

**En raid**, plusieurs tanks et heals peuvent porter leur repère. La case reste unique et suit le dernier tank désigné présent. S’il quitte le raid, elle suit le suivant dans votre ordre de choix. Sélectionnez de nouveau **Tank** sur un autre tank pour le rendre prioritaire. Si tous les tanks désignés sont absents, la case attend. Au retour en groupe de cinq, seul le premier choix de chaque rôle reste forcé.

Ces préférences sont personnelles, mémorisées par personnage et conservent leur priorité lorsque le jeu réattribue les rôles. Un changement demandé pendant un combat prend effet à sa fin. **`/ft auto`** efface toutes vos désignations de tank, y compris celles des absents, et conserve vos choix Heal et DPS.

**Pour remettre un personnage en automatique en deux clics**, faites un **clic droit sur l’engrenage** de la case, puis un **clic gauche sur son nom**. Les membres du groupe apparaissent en premier, avec leur nom complet et leur rôle manuel. Les personnages qui ont quitté le groupe restent accessibles en dessous. Si vous avez plus de vingt autres personnages mémorisés, le menu **Autres personnages** permet de rejoindre la page voulue par son premier nom. En combat, votre choix prend effet à la fin du combat.

## Régler la case, la langue et les repères

Faites un **clic gauche sur l’engrenage** en haut à droite de la case pour ouvrir les options de FollowTank. En combat, ce clic ouvre les options à la fin du combat. Elles sont également accessibles via **Échap → Options → AddOns → FollowTank**.

- **Déplacer et redimensionner** ferme les options et affiche les poignées, même en solo. Faites glisser la barre du haut pour déplacer la case ou le coin inférieur droit pour la redimensionner. Relâchez, puis cliquez sur **Verrouiller**. **Réinitialiser** restaure la position et la taille de départ. Le placement est mémorisé pour le compte et l’édition se suspend pendant le combat.
- **Langue** utilise par défaut la langue du client et indique celle qui a été détectée. Vous pouvez choisir l’une des 12 variantes régionales. Les textes de FollowTank changent immédiatement et le choix est mémorisé pour ce personnage. Si aucune langue prise en charge n’est détectée, l’addon utilise l’anglais américain.
- **Taille des repères du tank et du heal** propose **Petit**, **Moyen** et **Grand**. Le diamètre de l’anneau est respectivement de 24, 32 et 44 unités d’interface. L’icône suit les mêmes proportions. Le choix s’applique immédiatement aux plaques alliées accessibles et se mémorise par personnage. **Moyen** conserve la taille des versions précédentes.

Le raccourci **`/ft`** ouvre ou ferme les poignées. **`/ft réinitialiser`** restaure le placement.

## En groupe

Le nom du tank suivi figure à côté de l’engrenage. Le nom de son ennemi et sa vie apparaissent en dessous. En JcJ, la case affiche aussi le nom de famille de l’adversaire quand le client le fournit et permet de le lire. **Un clic gauche sur la case, en dehors de l’engrenage, sélectionne cet ennemi**, y compris en combat. Si le tank perd sa cible ou vise un allié, le clic conserve votre sélection.

En mode automatique, FollowTank suit le premier tank admissible dans l’ordre du groupe ou du raid. En groupe de cinq, votre personnage passe en premier s’il est tank. **Aucun tank à suivre** signifie que personne n’est admissible, y compris si tous les tanks déclarés sont marqués DPS ou Heal. Quand seul un prénom est connu et qu’il correspond à une exclusion, FollowTank attend le nom complet pour départager les homonymes.

En mode automatique, la case relit les rôles environ toutes les 200 ms, y compris en combat. Elle se met aussi à jour dès une notification de rôle, au survol et après le clic. Si elle indique **Vérification du tank…**, le clic reste actif et sélectionne l’ennemi du tank que le jeu vient de vérifier. La case affiche ensuite le résultat que le client lui permet de présenter.

| Bordure | Votre menace sur cet ennemi |
| --- | --- |
| Verte | Menace basse selon le client |
| Orange | Vous approchez de la reprise d’aggro |
| Rouge | Vous détenez l’aggro |
| Grise | État de menace indisponible |

Le chiffre **Menace** est le pourcentage natif ajusté au seuil de reprise. Un tiret signale que le chiffre est indisponible. La couleur et le pourcentage peuvent être fournis indépendamment.

Activez les plaques de noms alliées dans les options de WoW pour voir les repères. Le **bouclier à anneau vert** indique la vie du tank. La **croix à anneau bleu** indique la mana du soigneur. L’icône apparaît seule quand la ressource est indisponible. Le cadre reste cliquable dans les instances où Forever protège les plaques alliées.

## Vérifications

Les API ont été vérifiées sur l’export Blizzard correspondant au client local **1.60.1.71139**, interface **16001**. Les simulations Lua couvrent le ciblage, les raids à plusieurs tanks, la menace, le recyclage des plaques et la zone de clic après redimensionnement. Le test de ciblage fourni dans le dépôt se rejoue depuis sa racine avec Lua 5.1 et un export de l’interface du jeu. [Cadre sécurisé Blizzard](https://github.com/Gethe/wow-ui-source/blob/d9c22e32cb240afb82bb2ecefbb78ef935333f59/Interface/AddOns/Blizzard_RestrictedAddOnEnvironment/SecureGroupHeaders.lua) · [API des unités](https://github.com/Gethe/wow-ui-source/blob/d9c22e32cb240afb82bb2ecefbb78ef935333f59/Interface/AddOns/Blizzard_APIDocumentationGenerated/UnitDocumentation.lua) · [API des plaques](https://github.com/Gethe/wow-ui-source/blob/d9c22e32cb240afb82bb2ecefbb78ef935333f59/Interface/AddOns/Blizzard_APIDocumentationGenerated/NamePlateDocumentation.lua)

```text
lua tests/targeting.lua "<export>/Interface/AddOns"
lua tests/settings.lua
lua tests/card.lua
lua tests/plates.lua
lua tests/roles.lua "<export>/Interface/AddOns"
lua tests/unitmenu.lua
lua audit/firstclick.lua "<export>/Interface/AddOns"
```

Après un rechargement de l’interface en combat, les plaques alliées accessibles reprennent les choix de rôles et la taille enregistrés dès la connexion. La case sécurisée est créée à la fin du combat.

**À confirmer dans Forever**

- En combat, comparer l’ennemi affiché et la cible du premier clic après une réattribution de rôle. Refaire l’essai avec la souris déjà posée sur la case, puis en la survolant juste avant le clic. Un changement silencieux peut se produire entre le dernier affichage et le geste.
- En groupe de cinq, se désigner Tank, puis essayer le mode automatique avec un homonyme marqué DPS. En raid, faire revenir ce membre pendant le chargement des noms.
- Survoler la case et vérifier l’unité que le jeu expose à une macro `@mouseover`. Après un rechargement en combat, observer la taille et le rôle des repères sur les plaques accessibles.
- En JcJ, vérifier le nom de l’adversaire, la vie et la menace lorsque le client restreint ces données, ainsi que l’absence d’erreur d’action protégée au survol et au clic.
