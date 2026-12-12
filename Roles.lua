local _, ns = ...

-- The applied choices stay in sync with the protected button. A choice made
-- in combat is saved separately until PLAYER_REGEN_ENABLED.
local applied, effectiveTank, otherWaits, groupMode
local listeners = {}
local partyUnits = { "player", "party1", "party2", "party3", "party4" }
local roleList = { TANK = "tanks", HEALER = "healers" }

local function isFullName(key)
    if not canaccessvalue(key) or type(key) ~= "string" or key:find("[,%c|]") then return false end
    local first, last = NameUtil.SplitPlayerNameIntoParts(key)
    return first ~= nil and last ~= nil and last ~= ""
end

function ns.IsGroupPlayer(unit)
    if not canaccessvalue(unit) or type(unit) ~= "string" or not IsInGroup() then return false end
    if not UnitIsPlayer(unit) then return false end
    if unit == "player" then return true end
    if IsInRaid() then
        local index = UnitInRaid(unit)
        return canaccessvalue(index) and index ~= nil
    end
    return UnitInParty(unit)
end

local function fullName(unit)
    -- On Forever the second return is the surname, including for the local
    -- player. A partial first name is not a safe identity for a saved choice.
    local first, last = UnitNameUnmodified(unit)
    if not canaccessvalue(first) or not canaccessvalue(last) then return end
    if not first or first == UNKNOWNOBJECT or first == UNKNOWN then return end
    local key = NameUtil.GetFullNameWithoutRealm(first, last)
    if isFullName(key) then return key end
end

function ns.GetMemberKey(unit)
    if ns.IsGroupPlayer(unit) then return fullName(unit) end
end

local function tankParties()
    if type(FollowTankCharacterDB) ~= "table" then FollowTankCharacterDB = {} end
    if type(FollowTankCharacterDB.tankParties) ~= "table" then FollowTankCharacterDB.tankParties = {} end
    return FollowTankCharacterDB.tankParties
end

local function tankParty(key)
    local parties = tankParties()
    local party = parties[key]
    if type(party) ~= "table" or type(party.seen) ~= "table" then
        party = { seen = {} }
        parties[key] = party
    end
    return party
end

local function resolvePartyTank()
    local pin = applied.tanks[1]
    if not IsInGroup() then return pin end
    local requested = FollowTankCharacterDB.roles.tanks[1]
    if not pin and not requested then return end
    -- partyN/raidN refer to the active group. A premade party retains its
    -- own history while its members visit a finder group or battleground.
    local key = IsInGroup(LE_PARTY_CATEGORY_INSTANCE) and "instance" or "home"
    local seen = tankParty(key).seen
    for name in pairs(seen) do
        if name ~= pin and name ~= requested then seen[name] = nil end
    end
    if (not pin or seen[pin] == true) and (not requested or seen[requested] == true) then return pin end
    local raid, readable, members = IsInRaid(), 0, {}
    local count = GetNumGroupMembers()
    if not canaccessvalue(count) or type(count) ~= "number" then return pin end
    for i = 1, (raid and count or #partyUnits) do
        local name = ns.GetMemberKey(raid and ("raid" .. i) or partyUnits[i])
        if name and not members[name] then
            members[name] = true
            readable = readable + 1
            -- A choice queued during combat can leave before it is applied.
            if name == pin or name == requested then seen[name] = true end
        end
    end
    -- Only a complete, distinct roster can establish that a never-seen pin is
    -- absent. Once identified in this formation, it reserves its role again.
    if raid or count < 2 or readable ~= count or seen[pin] == true then return pin end
end

local function notifyRoles()
    for _, callback in ipairs(listeners) do callback() end
end

function ns.OtherPartyWaitsForTank()
    local pin = applied and applied.tanks[1]
    if not pin or not IsInGroup(LE_PARTY_CATEGORY_INSTANCE) or not IsInGroup(LE_PARTY_CATEGORY_HOME) then
        return false
    end
    -- While both groups exist, the instance supplies the visible roster.
    -- Its native tank may be ineligible if the secure button returns home.
    local home = tankParties().home
    return type(home) == "table" and type(home.seen) == "table" and home.seen[pin] == true
end

local function updatePartyTank()
    local pin = resolvePartyTank()
    local other = ns.OtherPartyWaitsForTank()
    local mode = not IsInGroup() and "solo" or (IsInRaid() and "raid" or "party")
    local changed = pin ~= effectiveTank or other ~= otherWaits or mode ~= groupMode
    effectiveTank, otherWaits, groupMode = pin, other, mode
    return changed
end

local function refreshPartyTank()
    if applied and updatePartyTank() then notifyRoles() end
end

function ns.RegisterPartyTankEvents()
    local frame = CreateFrame("Frame")
    local queued, departed = false, {}
    local categories = { home = LE_PARTY_CATEGORY_HOME, instance = LE_PARTY_CATEGORY_INSTANCE }
    for _, event in ipairs({ "GROUP_FORMED", "GROUP_JOINED", "GROUP_LEFT", "GROUP_ROSTER_UPDATE",
        "UNIT_NAME_UPDATE", "PLAYER_ENTERING_WORLD", "PLAYER_REGEN_ENABLED", "ADDON_RESTRICTION_STATE_CHANGED" }) do
        frame:RegisterEvent(event)
    end
    frame:SetScript("OnEvent", function(_, event, category, guid)
        if event == "GROUP_FORMED" or event == "GROUP_JOINED" or event == "GROUP_LEFT" then
            if not canaccessvalue(category) then return end
            local key
            if category == LE_PARTY_CATEGORY_HOME then key = "home"
            elseif category == LE_PARTY_CATEGORY_INSTANCE then key = "instance" end
            if not key then return end
            local parties = tankParties()
            local party = parties[key]
            local previous = type(party) == "table" and party.guid
            local id = canaccessvalue(guid) and type(guid) == "string" and guid ~= "" and guid
            if event == "GROUP_LEFT" then
                if (id and (not previous or id == previous)) or (not id and not IsInGroup(category)) then
                    parties[key] = nil
                    -- The previous roster may still be readable after GROUP_LEFT
                    -- and recreate a record before the next group is identified.
                    departed[key] = true
                end
            elseif id then
                -- Preserve a late first GUID for a party already observed, but
                -- never inherit anonymous history from a previous solo login.
                if departed[key] or (previous and previous ~= id) or (not previous and groupMode == "solo") then
                    parties[key] = nil
                end
                departed[key] = nil
                tankParty(key).guid = id
            end
        elseif event == "UNIT_NAME_UPDATE" and (not canaccessvalue(category) or type(category) ~= "string"
            or not (category == "player" or category:match("^party[1-4]$") or category:match("^raid%d+$"))) then
            return
        end
        if queued then return end
        queued = true
        C_Timer.After(0, function()
            queued = false
            -- A new roster may precede GROUP_JOINED. An empty interval ends
            -- anonymous history, while a known GUID can survive a reload.
            local parties = tankParties()
            for key, id in pairs(categories) do
                if not IsInGroup(id) then
                    if type(parties[key]) == "table" and not parties[key].guid then parties[key] = nil end
                    departed[key] = nil
                end
            end
            refreshPartyTank()
        end)
    end)
end

local function groupMemberKeys()
    local present = {}
    if IsInGroup() then
        local raid = IsInRaid()
        for i = 1, raid and 40 or #partyUnits do
            local key = ns.GetMemberKey(raid and ("raid" .. i) or partyUnits[i])
            if key then present[key] = true end
        end
    end
    return present
end

-- The menu shows saved choices, including a change waiting for combat to end.
function ns.GetSavedRoleEntries()
    local roles = FollowTankCharacterDB.roles
    local group, others = {}, {}
    local present = groupMemberKeys()
    local function add(name, role)
        local section = present[name] and group or others
        section[#section + 1] = { name = name, role = role }
    end
    for _, name in ipairs(roles.tanks) do add(name, "TANK") end
    for _, name in ipairs(roles.healers) do add(name, "HEALER") end
    local groupDps = {}
    for name in pairs(roles.dps) do
        if present[name] then
            groupDps[#groupDps + 1] = name
        else
            add(name, "DAMAGER")
        end
    end
    table.sort(groupDps)
    for _, name in ipairs(groupDps) do add(name, "DAMAGER") end
    table.sort(others, function(a, b) return a.name < b.name end)
    return group, others
end

local function containsName(names, key, raid)
    if not key then return false end
    if not raid then return names[1] == key end
    for _, name in ipairs(names) do
        if name == key then return true end
    end
    return false
end

local function choiceFor(roles, key, raid)
    if roles.dps[key] then return "DAMAGER" end
    if containsName(roles.tanks, key, raid) then return "TANK" end
    if containsName(roles.healers, key, raid) then return "HEALER" end
    return "AUTO"
end

function ns.GetRoleChoice(key)
    return choiceFor(FollowTankCharacterDB.roles, key, IsInRaid())
end

-- A party/raid slot may already refer to someone else before the secure
-- header receives its roster update. Use applied choices, not queued edits.
function ns.MatchesTankChoice(key, automatic)
    local tanks, raid = applied.tanks, IsInRaid()
    if key == tanks[1] then return true end
    if automatic then
        if choiceFor(applied, key, raid) ~= "AUTO" then return false end
        -- The saved tank may already have joined a party using a fallback.
        return not tanks[1] or raid or not groupMemberKeys()[tanks[1]]
    end
    if not raid or not tanks[2] then return false end
    -- Check priority only for a potential raid alternate. A slot swap
    -- between two eligible tanks must not advertise the lower priority.
    local present = groupMemberKeys()
    for _, name in ipairs(tanks) do
        if name == key then return true end
        if present[name] then return false end
    end
    return false
end

local function rosterSlotForPlate(unit, raid)
    if raid then
        local index = UnitInRaid(unit)
        if canaccessvalue(index) and index then return "raid" .. index end
        return
    end
    for _, slot in ipairs(partyUnits) do
        if UnitExists(slot) and C_Secrets.CanCompareUnitTokens(slot, unit) then
            local same = UnitIsUnit(slot, unit)
            if canaccessvalue(same) and same then return slot end
        end
    end
end

function ns.GetDisplayRole(unit)
    if not applied or not ns.IsGroupPlayer(unit) then return end
    local raid, key = IsInRaid(), fullName(unit)
    -- A public nameplate can have only a first name while its party/raid
    -- slot already has a usable identity. Never match on the first name.
    if not key and unit:match("^nameplate%d+$") then
        local slot = rosterSlotForPlate(unit, raid)
        if slot then unit, key = slot, fullName(slot) end
    end
    local choice = choiceFor(applied, key, raid)
    if choice ~= "AUTO" then return choice end
    local native = UnitGroupRolesAssigned(unit)
    if not canaccessvalue(native) then return end
    local list = roleList[native]
    if not list then return native end
    -- A plate can arrive before its owner's full name. Wait for the name
    -- update if we cannot yet tell whether a manual choice overrides it.
    if not key and (applied.tanks[1] or applied.healers[1] or next(applied.dps)) then return end
    if raid then return native end
    if (native == "TANK" and ns.GetPinnedTank()) or (native == "HEALER" and applied.healers[1]) then return end
    for _, slot in ipairs(partyUnits) do
        if UnitIsPlayer(slot) then
            local slotRole = UnitGroupRolesAssigned(slot)
            local readable = canaccessvalue(slotRole)
            if not readable or slotRole == native then
                local slotKey = fullName(slot)
                if choiceFor(applied, slotKey, false) == "AUTO" then
                    -- Like the target preview, do not promote a later slot
                    -- over an earlier member whose role is still unknown.
                    if not readable then return end
                    if slot == unit or (key and key == slotKey) then return native end
                    return
                end
            end
        end
    end
end

function ns.GetPinnedTank()
    local pin = applied.tanks[1]
    if not pin or not IsInGroup() or IsInRaid() then return pin end
    -- A marker click can run before the queued roster refresh. Recheck a
    -- fallback before offering the native tank if the saved tank just arrived.
    return effectiveTank or resolvePartyTank()
end

function ns.GetTankChoices()
    return applied.tanks
end

function ns.GetTankExclusions()
    local excluded, raidOnly = CopyTable(applied.dps), {}
    for i, name in ipairs(applied.healers) do
        if i == 1 then excluded[name] = true else raidOnly[name] = true end
    end
    return excluded, raidOnly
end

-- Read-only view of the current automatic tank, including in combat. Match the
-- native header's order and role fields. The secure button resolves the
-- actual click independently. Never guess across an unreadable roster slot.
function ns.GetNativeTankForDisplay(excluded)
    local raid = IsInRaid()
    local count
    if raid then count = GetNumGroupMembers() else count = GetNumSubgroupMembers() end
    if not canaccessvalue(count) or type(count) ~= "number" then return nil, true end
    if not raid then count = count + 1 end
    for i = 1, count do
        local unit = raid and ("raid" .. i) or partyUnits[i]
        if not excluded[unit] then
            local name, raidRole, assigned
            if raid then
                local _
                name, _, _, _, _, _, _, _, _, raidRole, _, assigned = GetRaidRosterInfo(i)
            elseif UnitExists(unit) then
                name = UnitName(unit)
                assigned = UnitGroupRolesAssigned(unit)
            end
            if not canaccessvalue(name) or not canaccessvalue(assigned) or not canaccessvalue(raidRole) then
                return nil, true
            end
            if name and (assigned == "TANK" or raidRole == "TANK") then return unit end
        end
    end
end

function ns.OnRolesChanged(callback)
    listeners[#listeners + 1] = callback
end

local function applyRoles(roles)
    applied = roles
    updatePartyTank()
    notifyRoles()
end

function ns.ApplyPendingRoles()
    if InCombatLockdown() or FollowTankCharacterDB.roles == applied then return end
    applyRoles(FollowTankCharacterDB.roles)
end

local function migrateHealers(healers)
    -- 0.3 saved an unordered set. Prefer someone in the current group,
    -- using the full name to break ties reproducibly across reloads.
    local names = {}
    for key, selected in pairs(healers) do
        if selected == true and isFullName(key) then names[#names + 1] = key end
    end
    if #names < 2 then return names end
    local present = groupMemberKeys()
    table.sort(names, function(a, b)
        if present[a] ~= present[b] then return present[a] == true end
        return a < b
    end)
    return names
end

function ns.InitializeRoles()
    local saved = FollowTankCharacterDB.roles
    local clean = { tanks = {}, healers = {}, dps = {} }
    local seen = {}
    if type(saved) == "table" then
        local tanks, healers = saved.tanks, saved.healers
        local function loadList(names, output)
            if type(names) ~= "table" then return end
            -- A gap in a damaged list must not discard all later priorities.
            local indices = {}
            for i in pairs(names) do
                if type(i) == "number" and i > 0 and i % 1 == 0 then indices[#indices + 1] = i end
            end
            table.sort(indices)
            for _, i in ipairs(indices) do
                local key = names[i]
                if isFullName(key) and not seen[key] then
                    seen[key] = true
                    output[#output + 1] = key
                end
            end
        end
        loadList(tanks or { saved.tank }, clean.tanks)
        loadList(healers, clean.healers)
        if tanks == nil and type(healers) == "table" then
            loadList(migrateHealers(healers), clean.healers)
        end
        if type(saved.dps) == "table" then
            for key, selected in pairs(saved.dps) do
                if selected == true and isFullName(key) and not seen[key] then clean.dps[key] = true end
            end
        end
    end
    FollowTankCharacterDB.roles = clean
    -- At login only the public plates are listening. The protected card
    -- subscribes after combat, once it has applied this same initial snapshot.
    applyRoles(clean)
end

local function save(roles)
    FollowTankCharacterDB.roles = roles
    if InCombatLockdown() then
        refreshPartyTank()
        print("FollowTank — " .. ns.T("ROLE_AFTER_COMBAT"))
    else
        ns.ApplyPendingRoles()
    end
end

local function removeName(names, key)
    for i, name in ipairs(names) do
        if name == key then
            table.remove(names, i)
            return
        end
    end
end

function ns.SetRoleChoice(key, choice)
    if not isFullName(key) then return end
    local list = roleList[choice]
    if not list and choice ~= "AUTO" and choice ~= "DAMAGER" then return end
    local previous = FollowTankCharacterDB.roles
    if list then
        if previous[list][1] == key then return end
    elseif choiceFor(previous, key, true) == choice then
        return
    end
    local roles = CopyTable(previous)
    removeName(roles.tanks, key)
    removeName(roles.healers, key)
    roles.dps[key] = choice == "DAMAGER" or nil
    if list then
        if not IsInRaid() then roles[list] = {} end
        table.insert(roles[list], 1, key)
    end
    save(roles)
    return true
end

-- Also works when no designated tank has a portrait in the current group.
function ns.ClearTankChoice()
    if not FollowTankCharacterDB.roles.tanks[1] then return end
    local roles = CopyTable(FollowTankCharacterDB.roles)
    roles.tanks = {}
    save(roles)
end
