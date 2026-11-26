# Audit de FollowTank 0.7.0

26 novembre 2026 · World of Warcraft: Forever 1.60.1.71139 · interface 16001 · commit audité `04d5a71`

**Verdict sur le premier clic.** Le clic suit le jeu. Le survol et le PreClick réévaluent le cadre de groupe sécurisé avant que le bouton lise sa macro. Le premier clic sélectionne donc l’ennemi du tank que le jeu désigne à cet instant. **Le défaut se trouve dans l’affichage** : après une notification de rôle en combat, la case peut continuer d’annoncer l’ennemi de l’ancien tank. Le premier clic sélectionne alors un autre ennemi que celui affiché. L’écart est reproduit avec le vrai code de FollowTank et le code sécurisé de Blizzard. Un correctif d’une vingtaine de lignes dans `Core.lua` supprime les écarts qui suivent une notification, et les six suites continuent de passer avec lui.

## Constats par gravité

| # | Gravité | Constat | Essai Forever |
| --- | --- | --- | --- |
| 1 | **Élevée** | L’aperçu de rôle reste figé au moment de la notification, puis encore jusqu’à 0,2 s après un survol | Oui, pour l’ordre réel des événements |
| 2 | Moyenne | Un changement de rôle sans aucune notification laisse la case sur l’ancien tank | Oui, pour savoir si le cas existe |
| 3 | Moyenne, à confirmer | En groupe de cinq, il est peut-être impossible de se désigner soi-même ou de suivre un tank homonyme d’un joueur marqué DPS | Oui, seul le client tranche |
| 4 | Mineure | « Vérification du tank… » n’empêche pas le clic de cibler | Non (comportement déduit du code) |
| 5 | Mineure | Après un rechargement en combat, les repères ignorent les choix manuels et la taille enregistrée | Oui, sur des plaques accessibles |
| 6 | Mineure | Les choix DPS/Heal des absents ne peuvent pas être effacés et allongent les listes sécurisées | Profilage seulement |
| 7 | À vérifier | Le survol de la case ferait de `@mouseover` le tank | Oui, hypothèse sur le moteur |

### 1 · Élevée · L’aperçu de rôle reste figé alors que le clic relit les rôles

**Où.** [Core.lua, l. 141-149](Core.lua#L141-L149) relit `rolePreview.unit`, calculé une seule fois à l’événement ([l. 206-215](Core.lua#L206-L215)). Le clic relit les rôles via [Targeting.lua, l. 51-65 et 104-105](Targeting.lua#L51-L65).

**Scénario reproductible.** Mode automatique, raid ou groupe, en combat, souris immobile sur la case. A est tank et vise l’Ogre, B est DPS et vise le Troll. Le jeu émet `ROLE_CHANGED_INFORM` **avant** que `GetRaidRosterInfo` ou `UnitGroupRolesAssigned` renvoie A = DPS et B = TANK, et aucun `GROUP_ROSTER_UPDATE` ni `UNIT_NAME_UPDATE` ne suit.

**Attendu.** La case annonce le Troll et le premier clic sélectionne le Troll.

**Observé avec le banc** [audit/firstclick.lua](audit/firstclick.lua) (vrais modules + `SecureGroupHeaders`, `SecureHandlers`, `SecureTemplates`) :

| Scénario | Case | Premier clic |
| --- | --- | --- |
| S2 · rôle mis à jour après l’événement, 0,75 s de rafraîchissement | Ogre | **Troll** |
| S3 · même cas, survol puis clic avant le cycle suivant | Ogre | **Troll** |
| S3b · rôle changé juste avant le survol, clic immédiat | Ogre | **Troll** |

Si les rôles sont déjà à jour à l’événement (S1), la case et le clic concordent. C’est le seul ordre que couvre [tests/card.lua](tests/card.lua#L196-L227). La boucle de 0,2 s ne corrige pas l’écart, car elle réaffiche l’unité mémorisée. Le survol ne rafraîchit la case qu’au cycle suivant.

**Correction proposée (option A, validée).** Ne mémoriser que la séquence sécurisée et relire `GetNativeTankForDisplay` à chaque rafraîchissement. Rafraîchir aussi la case dès le survol. Avec ce correctif, S2, S3 et S3b concordent et les six suites passent. Le simulacre de [tests/card.lua](tests/card.lua) n’a besoin que d’une méthode `HookScript`.

```diff
-    local rolePreview
+    -- Secure refresh sequence at the last role-only notification in combat.
+    local previewSequence
     local function refreshDisplay()
-        if rolePreview then
-            if rolePreview.sequence == (header.button:GetAttribute("roleRefreshSequence") or 0) then
-                refresh(display, rolePreview.unit, rolePreview.checking)
+        if previewSequence then
+            if previewSequence == (header.button:GetAttribute("roleRefreshSequence") or 0) then
+                -- Re-read the native roster on every refresh: the notification
+                -- may precede the role data that the secure click will read.
+                local unit, checking = ns.GetNativeTankForDisplay(ns.GetExcludedTankSlots(header))
+                refresh(display, unit, checking)
                 return
             end
-            rolePreview = nil
+            previewSequence = nil
         end
@@
     applyRoles()
+    -- The secure OnEnter wrapper has just re-evaluated the tank: show it now.
+    header.button:HookScript("OnEnter", refreshDisplay)
@@
             elseif IsInGroup() and not ns.GetPinnedTank() then
-                local unit, checking = ns.GetNativeTankForDisplay(ns.GetExcludedTankSlots(header))
-                rolePreview = { unit = unit, checking = checking,
-                    sequence = header.button:GetAttribute("roleRefreshSequence") or 0 }
+                previewSequence = header.button:GetAttribute("roleRefreshSequence") or 0
```

Remplacer aussi les quatre autres `rolePreview = nil` par `previewSequence = nil`. Le coût est d’au plus 40 lectures de registre toutes les 0,2 s. `HookScript` n’est pas une fonction protégée dans ce build ([SimpleScriptRegionAPIDocumentation.lua, l. 365-369](https://github.com/Gethe/wow-ui-source/blob/d9c22e32cb240afb82bb2ecefbb78ef935333f59/Interface/AddOns/Blizzard_APIDocumentationGenerated/SimpleScriptRegionAPIDocumentation.lua#L365-L369)), mais son acceptation sur le bouton enveloppé reste à confirmer en jeu.

**Ce qu’exige Forever.** Relever l’ordre des événements et la valeur des rôles à chaque événement, avec le journal donné plus bas. Si `GROUP_ROSTER_UPDATE` suit toujours la notification, l’écart reste limité à l’intervalle entre les deux événements. Il existe toutefois dès que le rôle arrive après la notification.

### 2 · Moyenne · Changement de rôle sans aucune notification

**Où.** [Core.lua, l. 149](Core.lua#L149) affiche l’unité mémorisée du bouton, alors que le PreClick relit les rôles ([Targeting.lua, l. 105](Targeting.lua#L105)).

**Scénario.** Même groupe, souris immobile, le rôle passe de A à B sans `ROLE_CHANGED_INFORM`, `PLAYER_ROLES_ASSIGNED`, `GROUP_ROSTER_UPDATE` ni `UNIT_NAME_UPDATE`. **Attendu** : Troll. **Observé** (S9) : la case affiche l’Ogre et le premier clic sélectionne le Troll, avec ou sans l’option A.

**Correction proposée (option B, prototypée).** En mode automatique, le clic relit toujours les rôles natifs. La case peut donc refléter cette même lecture chaque fois qu’elle est lisible :

```lua
if IsInGroup() and not ns.GetPinnedTank() then
    local unit, checking = ns.GetNativeTankForDisplay(ns.GetExcludedTankSlots(header))
    if not checking then return refresh(display, unit) end
    if previewSequence then return refresh(display, nil, true) end
end
refresh(display, ns.GetTankUnit(header))
```

Le prototype concorde dans les huit scénarios lisibles du banc (S1 à S9, hors S4). Il demande d’adapter la boucle de [tests/card.lua, l. 221-224](tests/card.lua#L221-L224), dont le simulacre fait diverger l’aperçu et un cadre sécurisé tout juste actualisé. Ce cas est impossible quand les deux lisent les mêmes données lisibles. Les deux logiques lisent en effet les mêmes champs ([SecureGroupHeaders.lua, l. 289-316 et 438-447](https://github.com/Gethe/wow-ui-source/blob/d9c22e32cb240afb82bb2ecefbb78ef935333f59/Interface/AddOns/Blizzard_RestrictedAddOnEnvironment/SecureGroupHeaders.lua#L289-L316) · [Roles.lua, l. 110-130](Roles.lua#L110-L130)). L’option B rend la case indépendante de l’ordre des événements. Elle est recommandée si l’essai Forever montre des changements de rôle silencieux.

### 3 · Moyenne, à confirmer · Identité du joueur local dans le cadre de groupe de cinq

**Où.** Le cadre natif construit le nom d’un membre de groupe à partir des deux résultats de `UnitName`, joints par « - » seulement si le second est non vide ([SecureGroupHeaders.lua, l. 300-304](https://github.com/Gethe/wow-ui-source/blob/d9c22e32cb240afb82bb2ecefbb78ef935333f59/Interface/AddOns/Blizzard_RestrictedAddOnEnvironment/SecureGroupHeaders.lua#L300-L304)). FollowTank attend `Prénom-Nom` ([Targeting.lua, l. 139](Targeting.lua#L139)) et ajoute le prénom seul aux exclusions ([l. 146 et 153-156](Targeting.lua#L146-L156)).

**Scénario.** Si, dans Forever, `UnitName("player")` ne renvoie pas le nom de famille en second résultat, deux défauts apparaissent en groupe de cinq. Se désigner **Tank** laisse la case sur « En attente de… », car aucune graphie ne correspond au prénom seul. Marquer DPS un homonyme de son propre prénom exclut aussi le joueur du mode automatique, et la case affiche « Aucun tank à suivre » même quand le joueur est le tank.

**Observé.** Le comportement ne peut pas être établi hors du client. Les suites ne tranchent pas : [tests/targeting.lua, l. 11](tests/targeting.lua#L11) donne au joueur un prénom seul sans jamais le désigner ni l’exclure, et [tests/roles.lua, l. 54](tests/roles.lua#L54) suppose `UnitName` identique à `UnitNameUnmodified`.

**Correction si l’essai confirme.** Hors combat, lors de `ApplyTankSelection`, calculer la graphie exacte du joueur pour le cadre. Elle vaut `n` ou `n-s` selon `UnitName("player")`. L’ajouter aux graphies du tank désigné quand il s’agit du joueur, et la retirer des prénoms exclus quand le joueur n’est pas lui-même exclu.

### 4 · Mineure · « Vérification du tank… » n’empêche pas le clic

**Où.** [Core.lua, l. 94-95](Core.lua#L94-L95) et [Targeting.lua, l. 105](Targeting.lua#L105).

**Scénario** (S4). Les rôles sont masqués au code de l’addon mais lisibles par le cadre sécurisé. **Attendu par le dossier** : pas de sélection non annoncée. **Observé** : la case indique « Vérification du tank… » et le premier clic sélectionne le Troll. Ce n’est pas un mauvais ennemi : c’est celui du tank que retient le jeu. Après le clic, la case affiche ce tank. Le code non sécurisé ne peut pas neutraliser le bouton en combat.

**Correction proposée.** Documenter ce comportement dans la notice : le clic cible le tank retenu par le jeu, et la case se met à jour après le clic. Une variante consiste à remplacer le libellé par une formulation qui annonce ce comportement.

### 5 · Mineure · Rechargement en combat et repères

**Où.** `applied` reste vide tant que `ns.ApplyPendingRoles` refuse d’agir en combat ([Roles.lua, l. 5 et 136-137](Roles.lua#L136-L137)). L’initialisation est reportée à la fin du combat ([Core.lua, l. 116-119 et 231-238](Core.lua#L231-L238)), alors que `Plates.lua` réagit dès le chargement ([Plates.lua, l. 90 et 95](Plates.lua#L90-L95)) avec la taille par défaut ([Settings.lua, l. 4](Settings.lua#L4)).

**Scénario.** Marquer DPS un tank natif, choisir la taille Grand, puis `/reload` en combat en extérieur, avec les plaques alliées accessibles. **Attendu** : aucun bouclier sur ce joueur, repères de 44. **Déduit du code** : un bouclier sur ce DPS et des repères de 32 jusqu’à la fin du combat.

**Correction proposée.** Charger les rôles et la taille pour l’affichage dès `PLAYER_LOGIN`, même en combat, car ils ne touchent aucun cadre protégé. `initialize` appelle de toute façon `applyRoles()` explicitement ([Core.lua, l. 176](Core.lua#L176)) pour le bouton sécurisé.

### 6 · Mineure · Choix DPS/Heal des absents

**Où.** Seul `/ft auto` efface des choix d’absents, et seulement ceux de tank ([Roles.lua, l. 235-240](Roles.lua#L235-L240) · [Editor.lua, l. 158-159](Editor.lua#L158-L159)). Le menu exige un membre présent ([UnitMenu.lua, l. 8](UnitMenu.lua#L8)).

**Conséquence.** Chaque marque DPS ajoute environ trois graphies, plus le prénom, aux listes sécurisées ([Targeting.lua, l. 149-183](Targeting.lua#L149-L183)). Cela donne environ 3 segments pour 100 marques et 24 pour 1 000. Chaque segment est un cadre de groupe actualisé à chaque `GROUP_ROSTER_UPDATE` et `UNIT_NAME_UPDATE`. Une marque ancienne écarte aussi provisoirement tout membre au prénom identique tant que son nom est incomplet.

**Correction proposée.** Ajouter une commande, par exemple `/ft dps-reset`, ou une liste dans les options, pour retirer les choix des absents. Un plafond ou une purge des marques les plus anciennes est envisageable.

### 7 · À vérifier · Effet de bord `@mouseover`

**Où.** Le bouton sécurisé porte l’attribut `unit` = tank ([Targeting.lua, l. 37-38](Targeting.lua#L37-L38)). Dans les clients WoW, l’unité `mouseover` suit l’attribut `unit` du cadre survolé, comme pour les cadres d’unité. Si Forever fait de même, survoler la case fait du tank la cible `@mouseover`. Une macro de soin `[@mouseover,help]` déclenchée à ce moment soignerait le tank.

**Correction si l’effet est confirmé et indésirable.** Stocker le tank dans un attribut propre, par exemple `tankUnit`, aux l. 37-55 et 110-112. Le type `macro` n’utilise pas `unit`.

## Points vérifiés dans les sources du build

| Point | Référence |
| --- | --- |
| Le PreClick enveloppé exécute `refreshRoles` avant `SecureActionButton_OnClick`, qui lit ensuite `macrotext` | [SecureHandlers.lua, l. 272-290](https://github.com/Gethe/wow-ui-source/blob/d9c22e32cb240afb82bb2ecefbb78ef935333f59/Interface/AddOns/Blizzard_RestrictedAddOnEnvironment/SecureHandlers.lua#L272-L290) · [SecureTemplates.lua, l. 450-463 et 802-823](https://github.com/Gethe/wow-ui-source/blob/d9c22e32cb240afb82bb2ecefbb78ef935333f59/Interface/AddOns/Blizzard_FrameXML/SecureTemplates.lua#L802-L823) |
| Le survol ne réévalue qu’avec un vrai mouvement (`motion`). Une case apparue sous une souris immobile est couverte par le PreClick | [SecureHandlers.lua, l. 292-301](https://github.com/Gethe/wow-ui-source/blob/d9c22e32cb240afb82bb2ecefbb78ef935333f59/Interface/AddOns/Blizzard_RestrictedAddOnEnvironment/SecureHandlers.lua#L292-L301) |
| Le clic agit au relâchement (`useOnKeyDown` = false), quel que soit le réglage du joueur | [SecureTemplates.lua, l. 793-811](https://github.com/Gethe/wow-ui-source/blob/d9c22e32cb240afb82bb2ecefbb78ef935333f59/Interface/AddOns/Blizzard_FrameXML/SecureTemplates.lua#L793-L811) |
| `header:Hide(); header:Show()` hors combat actualise bien les cadres de groupe (`OnShow`) | [SecureGroupHeaders.xml, l. 9](https://github.com/Gethe/wow-ui-source/blob/d9c22e32cb240afb82bb2ecefbb78ef935333f59/Interface/AddOns/Blizzard_RestrictedAddOnEnvironment/SecureGroupHeaders.xml#L9) |
| Les méthodes restreintes employées existent. `SetAttribute` n’interdit que les noms commençant par « _ » | [RestrictedFrames.lua, l. 300-302, 522-535 et 743-766](https://github.com/Gethe/wow-ui-source/blob/d9c22e32cb240afb82bb2ecefbb78ef935333f59/Interface/AddOns/Blizzard_RestrictedAddOnEnvironment/RestrictedFrames.lua#L522-L535) |
| Les composants acceptent les valeurs secrètes depuis un addon : `SetText`, `SetFormattedText`, `SetValue`, `SetRadialProgressBarPercent` | [Textes](https://github.com/Gethe/wow-ui-source/blob/d9c22e32cb240afb82bb2ecefbb78ef935333f59/Interface/AddOns/Blizzard_APIDocumentationGenerated/SimpleFontStringAPIDocumentation.lua#L539-L546) · [Barres](https://github.com/Gethe/wow-ui-source/blob/d9c22e32cb240afb82bb2ecefbb78ef935333f59/Interface/AddOns/Blizzard_APIDocumentationGenerated/SimpleStatusBarAPIDocumentation.lua#L355-L362) · [Anneaux](https://github.com/Gethe/wow-ui-source/blob/d9c22e32cb240afb82bb2ecefbb78ef935333f59/Interface/AddOns/Blizzard_APIDocumentationGenerated/SimpleTextureBaseAPIDocumentation.lua#L493-L501) |
| `UnitHealthPercent` renvoie **toujours** une valeur secrète, et son jeton est `UnitTokenPvPRestrictedForAddOns`. L’affichage repose sur `type(percent) == "number"` | [UnitDocumentation.lua, l. 1506-1515](https://github.com/Gethe/wow-ui-source/blob/d9c22e32cb240afb82bb2ecefbb78ef935333f59/Interface/AddOns/Blizzard_APIDocumentationGenerated/UnitDocumentation.lua#L1506-L1515) |
| Traductions : 12 variantes, toutes les clés présentes et des formats `%s` et `%.0f` identiques à l’anglais | Contrôle scripté de `Translations.lua` |

## Ce qui a été exécuté

- **Les six suites passent sous Lua 5.1.5**, avec les quatre fichiers de référence pris sur le miroir Gethe à la révision `d9c22e3`. La comparaison avec l’export du client installé n’a pas pu être refaite ici.
- **Archive d’audit** (SHA-256 `77726bda…6ae8e`). Les 13 fichiers de l’addon et les 6 tests sont identiques octet par octet au dépôt. Les deux rapports `.md` diffèrent seulement par une formulation de lien. `dist/FollowTank-0.6.0.zip` correspond bien à `20d0247a…`. Le ZIP de distribution `dd84125a…` n’était pas joint et n’a donc pas pu être vérifié.
- **Banc de bout en bout** [audit/firstclick.lua](audit/firstclick.lua) : `lua audit/firstclick.lua "<export>/Interface/AddOns"`. Il donne 5 écarts sur 9 scénarios en 0.7.0 (S2, S3, S3b, S4, S9), 2 avec l’option A (S4, S9) et 1 avec l’option B (S4, par conception). Les API du moteur, les poignées restreintes et le geste physique restent simulés.

## Essais à mener dans Forever

1. **Premier clic en combat** (constats 1 et 2). Journaliser les événements de rôle pendant l’essai 1 du dossier, puis relever pour chaque clic le nom affiché et la cible obtenue :

   ```lua
   local f = CreateFrame("Frame")
   for _, e in ipairs({ "ROLE_CHANGED_INFORM", "PLAYER_ROLES_ASSIGNED", "GROUP_ROSTER_UPDATE",
       "UNIT_NAME_UPDATE", "MACRO_ACTION_BLOCKED", "ADDON_ACTION_BLOCKED" }) do f:RegisterEvent(e) end
   f:SetScript("OnEvent", function(_, event)
       local roles = {}
       for i = 1, GetNumGroupMembers() do
           local unit = IsInRaid() and ("raid" .. i) or (i == 1 and "player" or ("party" .. (i - 1)))
           local role = UnitGroupRolesAssigned(unit)
           roles[#roles + 1] = unit .. "=" .. (canaccessvalue(role) and tostring(role) or "secret")
       end
       print(format("%.3f %s %s", GetTime(), event, table.concat(roles, " ")))
   end)
   ```

2. **Identité du joueur** (constat 3). `/run print(UnitName("player"))` en groupe, puis `/run for i=1,GetNumGroupMembers() do print(i,(GetRaidRosterInfo(i))) end` en raid. Se désigner Tank en groupe de cinq, puis marquer DPS un homonyme de son prénom.
3. **Mouseover** (constat 7). `/run C_Timer.After(3,function() print(UnitName("mouseover")) end)`, puis survoler la case.
4. **Valeurs secrètes et JcJ.** En instance et en combat, vérifier que la vie s’affiche en pourcentage et non « — ». En champ de bataille, vérifier l’absence d’erreur Lua quand le tank vise un joueur ennemi.
5. **Correctif.** Après application de l’option A ou B, rejouer l’essai 1 et vérifier qu’aucune action n’est bloquée par `HookScript`.
6. **Essais 2 à 4 du dossier**, sans changement : homonymes en raid, plaques protégées et réutilisées, taille minimale, langues et rechargement en combat (constat 5).

**Recommandation pour la 1.0.0.** Appliquer l’option A, ou l’option B si l’essai 1 montre des changements de rôle silencieux. Ajouter ensuite au dépôt les scénarios S2 à S9 comme test de non-régression. Les constats 3 et 7 dépendent du client et passent après l’essai.
