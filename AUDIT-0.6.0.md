# Audit de FollowTank 0.6.0

26 novembre 2026 · World of Warcraft: Forever 1.60.1.71139 · interface 16001

La taille des repères passe les essais locaux pour les deux rôles. **Deux écarts de ciblage méritent une correction avant diffusion**. Ils concernent une identité temporairement incomplète et un changement de rôle en combat. Ces chemins de code existent déjà dans la 0.5. Le client installé reste en 0.5.0.

## Traductions

Les 12 variantes régionales ont chacune **36 clés utilisées**, soit **432 libellés effectifs**. Les catalogues anglais américain et britannique sont partagés, comme les catalogues espagnol d’Espagne et du Mexique. La liste des variantes correspond aux fichiers de langues des sources locales de CraftAutoBuy 1.5.0-beta.

La relecture couvre les rôles, les trois tailles, les états de la case, les messages de combat, les commandes et les descriptions du manifeste. Le contrôle automatique vérifie l’UTF-8, la couverture des appels de traduction et les formats de nom et de pourcentage. Les tests vérifient aussi la détection, le repli anglais et le changement de langue avec un choix de taille déjà enregistré.

| Point relevé | Cause et correction proposée |
| --- | --- |
| **Message trompeur dans les 12 variantes** | Marquer DPS le seul tank déclaré. La case affiche « Aucun tank assigné », alors qu’un tank est bien déclaré dans WoW. Employer « Aucun tank à suivre » et adapter ses équivalents. La même formulation couvre le groupe dépourvu de tank. [Core.lua, ligne 87](Core.lua#L87) · [Translations.lua, ligne 52](Translations.lua#L52) |
| **Harmonisation éditoriale** | En allemand, « Warten auf eine Gruppe » rend plus explicite l’état d’attente. La note du manifeste coréen et son menu emploient deux termes corrects pour le tank. Dans la note chinoise traditionnelle, « 隊伍職責標記 » préciserait qu’il s’agit du rôle de groupe. [Translations.lua](Translations.lua) · [FollowTank.toc](FollowTank.toc) |

Les commandes françaises et anglaises affichées dans l’aide correspondent aux commandes reconnues. La lecture à l’écran des alphabets cyrillique, coréen et chinois, notamment quand la langue de l’addon diffère de celle du client, demande un essai avec les polices de WoW.

## Constats techniques

| Priorité | Scénario et conséquence | Suite proposée |
| --- | --- | --- |
| **Haute pour le ciblage** | En raid, un premier tank natif est marqué DPS ou Heal et un deuxième tank est admissible. Si le registre du raid fournit momentanément le seul prénom du premier, le filtre de rôle le retient et la liste d’exclusion par nom complet le manque. Le bouton peut alors sélectionner son ennemi. Le nom complet reçu ensuite rétablit le bon suivi. Reproduit avec le code des cadres de Forever. [Targeting.lua, ligne 24](Targeting.lua#L24) | Écarter provisoirement les identités partielles compatibles avec une exclusion. Tester aussi deux homonymes dont les noms complets sont disponibles, pour préserver le choix légitime. |
| **Moyenne pour le ciblage en combat** | En automatique, transférer le rôle Tank de A à B pendant le combat et n’émettre qu’une notification de rôle. Le bouton garde A, tandis que les plaques peuvent déjà refléter B. Le prochain événement de composition ou de nom, ou la sortie de combat, rafraîchit le bouton. Reproduit en simulation. La séquence et la fréquence réelles des événements restent à mesurer en jeu. [Core.lua, ligne 177](Core.lua#L177) · [Événements du cadre sécurisé Blizzard](https://github.com/Gethe/wow-ui-source/blob/d9c22e32cb240afb82bb2ecefbb78ef935333f59/Interface/AddOns/Blizzard_RestrictedAddOnEnvironment/SecureGroupHeaders.lua) | Enregistrer la séquence émise par un groupe réel. Évaluer une actualisation autorisée en combat et garder le nom affiché synchronisé avec l’unité effectivement cliquée. |
| **Mineure, affichage JcJ** | Deux ennemis joueurs peuvent s’appeler « Jade Lune » et « Jade Soleil ». La case affiche « Jade » dans les deux cas, car elle n’utilise que le premier résultat de `UnitName`. Le clic utilise bien le jeton de la cible. Reproduit avec ces deux noms. [Core.lua, ligne 82](Core.lua#L82) · [Format des noms dans Forever](https://github.com/Gethe/wow-ui-source/blob/d9c22e32cb240afb82bb2ecefbb78ef935333f59/Interface/AddOns/Blizzard_FrameXMLUtil/Camelot/NameUtil.lua) | Présenter le nom complet du joueur quand le client le permet. Vérifier aussi un ennemi PNJ et une identité restreinte. |
| **Performance, grandes compositions** | Chaque événement de nom concernant un membre déclenche une reconstruction de tous les repères visibles. Avec 40 plaques et 40 notifications simulées, cela provoque 40 parcours complets. [Plates.lua, ligne 162](Plates.lua#L162) | Regrouper les notifications rapprochées en une seule actualisation des plaques, puis mesurer le gain en raid. |
| **Performance, longues listes de préférences** | Les filtres sécurisés réintègrent les noms mémorisés de joueurs absents. Chaque personnage peut ajouter trois graphies à la liste que le cadre natif traite à ses rafraîchissements. L’effort croît avec l’historique du personnage. Aucun seuil de panne natif n’a été établi. [Targeting.lua, ligne 115](Targeting.lua#L115) | Profiler un historique représentatif en client avant tout changement. Préserver les choix lors d’une arrivée en combat. |

## Contrôles réalisés

| Périmètre | Vérifications locales |
| --- | --- |
| Chargement et livraison | Les 11 modules Lua compilent et figurent une seule fois dans le manifeste. Les 13 entrées de l’archive locale correspondent aux sources, manifeste et notice compris. La copie installée a été comparée, en lecture seule, à l’archive 0.5.0. |
| Ciblage et rôles | Une seule case et un seul bouton de ciblage. Groupe sans tank, cible perdue ou amicale, raid de 40, priorités et relève, retour en groupe de cinq, exclusion DPS/Heal, homonymes complets, départ et retour. Le menu revérifie l’identité au clic. Les choix demandés en combat sont appliqués à sa fin. |
| Menace et vie | 125 combinaisons de statut natif, statut détaillé de repli et pourcentage. Le résultat distingue gris, vert, orange et rouge et conserve le pourcentage lorsqu’il est la seule donnée disponible. Les valeurs de vie et de menace passent aux widgets natifs. Les vraies restrictions de la machine Lua du jeu restent à exercer. [API Blizzard des unités](https://github.com/Gethe/wow-ui-source/blob/d9c22e32cb240afb82bb2ecefbb78ef935333f59/Interface/AddOns/Blizzard_APIDocumentationGenerated/UnitDocumentation.lua) |
| Repères | Petit, Moyen et Grand donnent des diamètres de 24, 32 et 44 unités d’interface. Les anneaux et les icônes conservent leurs proportions. Vie du tank, mana absente ou présente, plaques nouvelles, déjà affichées, recyclées et retour sur un DPS ou en solo ont été essayés. Le banc distingue les plaques publiques et interdites. [API Blizzard des plaques](https://github.com/Gethe/wow-ui-source/blob/d9c22e32cb240afb82bb2ecefbb78ef935333f59/Interface/AddOns/Blizzard_APIDocumentationGenerated/NamePlateDocumentation.lua) |
| Case et options | Veille en solo, ouverture de la catégorie depuis l’engrenage, ouverture unique après combat, déplacement, verrouillage et redimensionnement. Les zones de clic simulées ont été vérifiées aux tailles minimale, initiale et maximale. 960 combinaisons de dimensions, positions et valeurs périmées sur cinq formats d’écran ont conservé les marges prévues. |
| Préférences | 35 chargements simulés couvrent deux personnages partageant le placement du compte, des sauvegardes anciennes, la restauration des rôles et de la taille, trois valeurs de taille invalides et une connexion différée pendant le combat. Un nouveau choix de tank ou de heal en groupe de cinq remplace toute la liste manuelle de ce rôle, y compris les anciens suppléants de raid. |

Les **six tests du dépôt passent sous Lua 5.1**. Les commandes figurent dans la notice. Le banc d’intégration complémentaire a également exécuté les scripts de cadres sécurisés issus de l’export du client local. Les appels matériels, l’ordonnancement du client et le moteur graphique sont simulés. [Tests](tests) · [Notice](README.md)

## Essais en jeu à prioriser

1. Marquer DPS le premier de deux tanks et faire entrer ou revenir ce joueur dans le raid. Vérifier le nom du tank suivi et l’ennemi réellement sélectionné dès les premiers instants.
2. Changer le rôle de tank en combat, lorsque le jeu le permet. Relever les événements de rôle et de groupe, puis comparer le bouclier, le nom sur la case et le clic.
3. En extérieur, essayer les trois tailles sur un tank blessé et un soigneur qui consomme sa mana. En instance à plaques alliées protégées, vérifier le clic sur la case, les couleurs de menace et l’absence d’erreur de l’interface.
4. Tester une langue à alphabet différent de celui du client, la largeur minimale de la case et un long nom de personnage.

**Instantané audité** · Archive locale `dist/FollowTank-0.6.0.zip` · SHA-256 `20d0247a35dde47c942b403c0e25769faa17a2eee1dea37fec64a4dc422324a8`.

## Suivi en version 0.7.0

- Le filtre DPS/Heal écarte un prénom partiel compatible avec une exclusion, puis distingue les homonymes dès que leurs noms complets sont fournis. Le ciblage manuel continue d’exiger le nom complet.
- Une notification de rôle isolée en combat actualise l’affichage. Le cadre sécurisé de Blizzard réévalue les rôles au survol et avant le clic. Si l’identité ou le rôle nécessaires à l’affichage sont masqués, la case indique « Vérification du tank… ».
- Les ennemis joueurs affichent leur nom de famille lorsqu’il est lisible. Les 12 variantes décrivent désormais correctement l’absence de tank admissible. Les messages d’attente allemands et les notes coréenne et chinoise traditionnelle ont été harmonisés.
- Le test de rafale de 40 notifications de noms mesure un parcours de plaques. Les filtres de noms limitent chaque liste native à 128 graphies et gardent les préférences des absents. Le test de ciblage couvre des historiques de 3 000 exclusions et de 3 000 tanks classés.

Les régressions se rejouent avec les tests de la notice. Le clic physique, les restrictions réelles de combat et le coût des rafraîchissements dans le moteur du jeu restent à valider dans Forever. [Notice](README.md) · [Tests de ciblage](tests/targeting.lua) · [Tests de la case](tests/card.lua) · [Tests des plaques](tests/plates.lua)
