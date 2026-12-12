local _, ns = ...

-- Only members running this protocol participate. All clients rank candidates
-- by the native role reported by that candidate, then by their full name.
local prefix = "FollowTankM1"
local slots = { "player", "party1", "party2", "party3", "party4" }
local bits = { TANK = 1, HEALER = 2 }
local ranks = { TANK = 1, HEALER = 2 }
local listeners = {}
local session, round, members, aliases, me, channel, signature
local loggedIn, registered, open, initialRoster = false, false, false, true
local lastOffer, generation, retryPending, retryDelay = 0, 0, false, 0
-- The session table for which this client broadcast its commit ("O"). It is
-- never persisted: after a reload the client no longer holds a commit.
local claimed
local groupIDs, departed = {}, {}
local refresh

local function merged(a, b)
    if b == 0 or a == b then return a end
    return a == 0 and b or 3
end

local function restricted()
    return C_ChatInfo.InChatMessagingLockdown()
        or C_RestrictedActions.IsAddOnRestrictionActive(Enum.AddOnRestrictionType.Chat)
end

local function groupChannel()
    if not IsInGroup() or IsInRaid() or IsInRaid(LE_PARTY_CATEGORY_HOME)
        or IsInRaid(LE_PARTY_CATEGORY_INSTANCE) then return end
    local instance = IsInGroup(LE_PARTY_CATEGORY_INSTANCE)
    if instance and IsInGroup(LE_PARTY_CATEGORY_HOME) then return end
    local size = GetNumGroupMembers()
    if canaccessvalue(size) and type(size) == "number" and size >= 2 and size <= 5 then
        return instance and "INSTANCE_CHAT" or "PARTY", size
    end
end

local function pending(role)
    return session.done ~= bits[role] and ns.GetGroupMarkIndex(role) ~= nil
end

local function available()
    -- Keep an open offer across a roster change. On a failed channel the
    -- buttons must not flash on each retry before a valid echo arrives.
    return open and round and not round.failed and session and not session.raid
        and (not round.retry or round.echo)
        and session.owner == me and session.done ~= 3 and (pending("TANK") or pending("HEALER"))
        and groupChannel() == channel and not restricted()
end

function ns.CanOfferGroupMarks(role)
    if not available() then return false end
    return role == nil or (bits[role] ~= nil and pending(role))
end

-- Recipient exclusions belong to this formation and its single elected
-- player. A different client never inherits the offer (departure, reload or
-- conflicting ownership closes it), so only terminal role decisions travel
-- on the shared channel. Full character names survive party-slot changes.
function ns.GetGroupMarkSkips()
    if not available() then return end
    if not session.markSkips then session.markSkips = { members = {}, roles = {} } end
    return session.markSkips
end

local function notify()
    local value = available() and (session.done + 1) or 0
    if value == lastOffer then return end
    lastOffer = value
    for _, callback in ipairs(listeners) do callback() end
end

function ns.OnMarkerOfferChanged(callback)
    listeners[#listeners + 1] = callback
end

local function stopRound(keepOpen)
    round, signature = nil, nil
    if not keepOpen then open = false end
    notify()
end

local function saveNew()
    session = { done = 0, serial = 0 }
    FollowTankCharacterDB.markerCouncil = session
end

local send

-- A failure suspends this client; it never spends the offer. With withdraw,
-- first tell peers that this copy no longer competes, so that the next
-- candidate is not blocked by a silent better rank. The round retries later.
local function fail(withdraw)
    local r = round
    if not r or r.failed then return end
    if withdraw and r.rank > 0 then
        r.rank = 0
        send("P")
        if r.failed then return end
    end
    r.failed = true
    notify()
    retryDelay = math.min(retryDelay > 0 and retryDelay * 2 or 10, 300)
    C_Timer.After(retryDelay, function()
        if r == round and r.failed then refresh(true) end
    end)
end

-- H asks existing clients for their status. P replies (coalesced for a burst
-- of joins). C claims after discovery, O commits after a second quiet period.
-- D distributes decisions; every later H/P also carries the saved decisions.
function send(kind, owner)
    if not round or round.failed then return false end
    if restricted() then fail(); return false end
    local payload = table.concat({ kind, round.serial, round.rank, session.done, round.guid, owner or session.owner or "" }, "|")
    if C_ChatInfo.SendAddonMessage(prefix, payload, channel) ~= Enum.SendAddonMessageResult.Success then
        fail()
        return false
    end
    return true
end

local function close()
    if session.done == 3 then return end
    session.done = 3
    open = false
    notify()
    send("D")
end

function ns.FinishGroupMarks(role)
    if not ns.CanOfferGroupMarks(role) then return false end
    session.done = merged(session.done, role and bits[role] or 3)
    if session.done == 3 then open = false end
    notify()
    send("D")
    return true
end

-- Lua's native string order can use the current locale. Use byte order so
-- that ties involving accented names resolve identically on every client.
local function precedes(first, second)
    for i = 1, math.min(#first, #second) do
        local a, b = first:byte(i), second:byte(i)
        if a ~= b then return a < b end
    end
    return #first < #second
end

local function canClaim(r)
    if r ~= round or r.failed or not r.echo or r.rank == 0 or session.owner
        or session.done == 3 or restricted() then return false end
    for name, rank in pairs(r.peers) do
        if rank > 0 and (rank < r.rank or (rank == r.rank and precedes(name, me))) then return false end
    end
    -- Roster and role events refresh on the next frame. Before claiming or
    -- committing, publish any change already visible to the game and let
    -- the replacement round settle before anyone relies on our old rank.
    refresh()
    return r == round
end

local function observe(r)
    r.revision = r.revision + 1
    r.claiming, r.confirmed, r.committing = false, false, false
    local revision = r.revision
    C_Timer.After(2.5, function()
        if revision ~= r.revision or not canClaim(r) then return end
        r.claiming = true
        if not send("C") then return end
        C_Timer.After(1.5, function()
            if revision ~= r.revision or not canClaim(r) then return end
            if not r.confirmed then fail(true); return end
            r.committing = true
            if send("O", me) then
                claimed = session
                C_Timer.After(2, function()
                    if r == round and r.committing and not open and not session.owner and session.done ~= 3 then fail(true) end
                end)
            end
        end)
    end)
end

-- Before closure, a rank-zero namesake without a unique Q echo probes when
-- both symbols are off or a departure has barred its candidacy. It can still
-- relay missing state in a P, which suspends beta.01 if the sender is ambiguous.
local function listening(r)
    return r.rank == 0 and not r.uniqueSender and session.done ~= 3
        and (session.passiveDiscovery == "memberLeft" or not ns.IsGroupMarkingEnabled())
        and aliases[NameUtil.SplitPlayerNameIntoParts(me)] == false
end

local function reply(r, peerNeedsState)
    if r.replyQueued or (listening(r) and not peerNeedsState) then return end
    r.replyQueued = true
    C_Timer.After(0.15, function()
        if r ~= round then return end
        r.replyQueued = false
        send("P")
    end)
end

local function receive(receivedPrefix, payload, distribution, sender)
    local r = round
    if not r or r.failed or not canaccessvalue(receivedPrefix) or receivedPrefix ~= prefix then return end
    if restricted() or not canaccessvalue(distribution) or distribution ~= channel then return end
    if not canaccessvalue(payload) or not canaccessvalue(sender) then fail(); return end
    if type(payload) ~= "string" or type(sender) ~= "string" or #payload > 255 then return end
    local kind, serial, rank, done, guid, owner = payload:match("^([QHPCOD])|(%d+)|([0-3])|([0-3])|([%w%-]*)|([^|]*)$")
    if not kind or (owner ~= "" and not members[owner]) then return end
    local rawSender = sender
    sender = aliases[sender]
    if kind == "Q" then
        -- A query has no vote or decision. Beta.01 ignores this extra verb.
        if sender == nil or rank ~= "0" or (guid ~= "" and r.guid ~= "" and guid ~= r.guid) then return end
        if sender == me then
            if r.probing and tonumber(serial) == r.serial and not r.uniqueSender then
                r.uniqueSender = true
                if session.passiveDiscovery == "pending" then session.passiveDiscovery = nil end
                send("H") -- Safe for old peers, including one still waiting for our withdrawal.
            end
        else
            reply(r, session.done ~= tonumber(done) or (session.owner and session.owner ~= owner))
        end
        return
    end
    if sender == false then
        -- A peer repeating the known owner cannot compete, even if its rank
        -- changed. Never excuse a possible echo of our own ownership, or
        -- credit a vote, withdrawal or decision to an ambiguous sender.
        local first = NameUtil.SplitPlayerNameIntoParts(me)
        local maybeOwn = session.owner == me and first
            and (rawSender == first or rawSender:sub(1, #first + 1) == first .. "-")
        local redundant = (kind == "H" or kind == "P")
            and ((rank == "0" and owner == "") or (owner == session.owner and not maybeOwn))
            and merged(session.done, tonumber(done)) == session.done
        if guid == r.guid and not redundant then fail() end
        return
    end
    if not sender then return end
    if guid ~= r.guid then
        if guid == "" then
            if kind == "H" then reply(r, session.owner or session.done ~= 0) end
            return
        elseif r.guid == "" and (kind == "H" or kind == "P") then
            -- A client first loaded mid-party might have missed GROUP_JOINED.
            -- Confirm presence afresh using the epoch advertised by a member.
            groupIDs[session.category] = guid
            if session.guid and session.guid ~= guid then
                -- The saved session was another group of the same players
                -- (a snapshot from before a crash): start a new formation.
                stopRound()
                saveNew()
                refresh()
                return
            end
            session.guid, r.guid = guid, guid
            -- This round's key ends with the empty GUID it was created with.
            signature = signature .. guid
            -- Reconfirm the state for this epoch, even for an observer that
            -- cannot send a normal H on the beta.01 channel.
            send(listening(r) and "Q" or "H")
            return
        end
        return
    end
    rank, done = tonumber(rank), tonumber(done)
    if sender == me then
        -- Peers adopt a commit as soon as it arrives. Honour its echo even if a
        -- roster or rank change has started another round in the meantime.
        if kind == "O" then
            if owner == me and claimed == session and not open and session.done ~= 3
                and (not session.owner or session.owner == me) then
                session.owner, open, retryDelay = me, true, 0
                notify()
            end
            return
        end
        if tonumber(serial) ~= r.serial then return end
        if kind == "H" and not r.echo then
            r.echo = true
            observe(r)
            notify()
            -- Double the delay only for consecutive failures: a round that
            -- stays healthy for the current delay starts the backoff afresh.
            if retryDelay > 0 then
                C_Timer.After(retryDelay, function()
                    if r == round and not r.failed then retryDelay = 0 end
                end)
            end
        elseif kind == "C" and r.claiming then r.confirmed = true
        end
        return
    end
    serial = tonumber(serial)
    -- A client restarted without saved state (crash) counts again from 1.
    if kind == "H" then r.versions[sender] = nil end
    if r.versions[sender] and serial < r.versions[sender] then return end
    r.versions[sender] = serial
    if kind == "O" and owner ~= sender then return end
    if owner ~= "" then
        if session.owner and session.owner ~= owner then
            session.owner = nil
            close()
            return
        end
        if session.done ~= 3 then
            session.owner = owner
            session.passiveDiscovery = nil
        end
    end
    session.done = merged(session.done, done)
    if session.done == 3 then
        open = false
    elseif session.owner == me and not open then
        -- Peers report our own commit before its echo reached us. Without a
        -- commit of this formation (e.g. a reload in between), end it for all.
        if claimed == session then open = true else close() end
    end
    if r.peers[sender] ~= rank then
        r.peers[sender] = rank
        observe(r)
    end
    if kind == "H" or kind == "C" then
        reply(r, session.done ~= done or (session.owner and session.owner ~= owner))
    end
    notify()
end

local function addAlias(map, alias, name)
    if map[alias] == nil then map[alias] = name
    elseif map[alias] ~= name then map[alias] = false end
end

local function addAliases(map, unit, name)
    local linkName = C_NameUtil.ReplaceSurnameSeparatorWithLinkSeparator(name)
    local firstName = NameUtil.SplitPlayerNameIntoParts(name)
    local guid = UnitGUID(unit)
    local realm
    if canaccessvalue(guid) and guid then
        realm = select(7, GetPlayerInfoByGUID(guid))
        if not canaccessvalue(realm) then realm = nil end
    end
    if not realm or realm == "" then realm = GetNormalizedRealmName() end
    if canaccessvalue(realm) and type(realm) == "string" then realm = realm:gsub("%s", "")
    else realm = nil end
    for _, alias in ipairs({ name, linkName, firstName }) do
        addAlias(map, alias, name)
        if realm and realm ~= "" then addAlias(map, alias .. "-" .. realm, name) end
    end
end

function refresh(retry)
    if not loggedIn then return end
    if not IsInGroup() then
        stopRound(true)
        return
    end
    if not session then saveNew() end
    if IsInRaid() or IsInRaid(LE_PARTY_CATEGORY_HOME) or IsInRaid(LE_PARTY_CATEGORY_INSTANCE) then
        if not IsInRaid(LE_PARTY_CATEGORY_HOME) and IsInGroup(LE_PARTY_CATEGORY_HOME)
            and IsInGroup(LE_PARTY_CATEGORY_INSTANCE) then
            -- A battleground or raid finder joined from a party only suspends
            -- that party's offer.
            stopRound(true)
            return
        end
        -- Remember which formation was closed, including when login was
        -- already in a raid. A new party can follow it with no solo frame.
        local category = IsInGroup(LE_PARTY_CATEGORY_HOME) and LE_PARTY_CATEGORY_HOME or LE_PARTY_CATEGORY_INSTANCE
        if session.category and session.category ~= category then saveNew() end
        session.category, session.guid = category, groupIDs[category] or session.guid
        session.raid, session.done = true, 3
        initialRoster = false
        stopRound()
        return
    end
    local distribution, size = groupChannel()
    if not registered or not distribution or restricted() then
        -- Lost or blocked channel (lockdown, dual membership): suspend only.
        stopRound(true)
        return
    end
    local names, roster, senderNames, player, hasRole = {}, {}, {}, nil, false
    for _, unit in ipairs(slots) do
        local name = ns.GetMemberKey(unit)
        if name then
            if roster[name] then stopRound(true); return end
            roster[name] = true
            addAliases(senderNames, unit, name)
            names[#names + 1] = name
            if unit == "player" then player = name end
            local role = ns.GetDisplayRole(unit)
            if canaccessvalue(role) and bits[role] and ns.GetGroupMarkIndex(role) then hasRole = true end
        end
    end
    if not player or #names ~= size then stopRound(true); return end
    table.sort(names)
    local category = distribution == "PARTY" and LE_PARTY_CATEGORY_HOME or LE_PARTY_CATEGORY_INSTANCE
    if session.category and session.category ~= category then
        -- A suspended party offer never moves into a dungeon-finder group,
        -- nor the reverse: the other category is another formation.
        stopRound()
        saveNew()
    end
    if initialRoster then
        -- Joining another party while logged out may produce no GROUP_LEFT.
        -- Use a native group GUID when both are known, or overlap with a
        -- former teammate. The player's own name cannot establish continuity.
        if session.members then
            local same = false
            for name in pairs(roster) do
                if name ~= player and session.members[name] then same = true; break end
            end
            if session.category == category and session.guid and groupIDs[category] then
                same = session.guid == groupIDs[category]
            end
            if not same then saveNew() end
        end
        if session.owner == player then session.done = 3 end
        initialRoster = false
    end
    -- Announce only a group id seen by this Lua state. A saved id can belong
    -- to an earlier group of the same players (a snapshot from before a crash).
    local guid = groupIDs[category] or ""
    session.guid = groupIDs[category] or (session.category == category and session.guid) or nil
    session.category = category
    if session.passiveDiscovery == "pending" and session.members and not session.owner then
        -- Any member missing from the previous roster triggers local abstention
        -- while discovery is pending and the owner is unknown. An identified
        -- owner or a new formation clears it.
        for formerMember in pairs(session.members) do
            if not roster[formerMember] then session.passiveDiscovery = "memberLeft"; break end
        end
    end
    session.members = roster
    local role = UnitGroupRolesAssigned("player")
    -- A candidate needs a configured role present here. A recorded departure
    -- can force rank zero even then. Rank-zero discovery can use H or Q.
    -- Beta.01 ignores Q.
    local rank = hasRole and session.passiveDiscovery ~= "memberLeft"
        and (canaccessvalue(role) and ranks[role] or 3) or 0
    local key = table.concat(names, "|") .. ":" .. distribution .. ":" .. rank .. ":" .. guid
    aliases = senderNames
    if key == signature and not (retry and round and round.failed) then return end
    if key ~= signature then retryDelay = 0 end
    signature, members, me, channel = key, roster, player, distribution
    -- Large saved numbers can stringify as exponents, which M1 rejects.
    -- H already handles a restarted counter without losing role decisions.
    session.serial = session.serial >= 2147483647 and 1 or session.serial + 1
    round = { serial = session.serial, rank = rank, peers = {}, versions = {}, revision = 0, guid = guid,
        retry = round and round.failed }
    local r = round
    if session.raid then
        -- After a raid, never compete, but state on every round that this
        -- formation is closed (done = 3) so that a newcomer cannot reopen it.
        -- A message naming a departed owner would be dropped by the newcomer.
        if session.owner and not members[session.owner] then session.owner = nil end
        send("H")
        notify()
        return
    end
    if session.owner and not members[session.owner] then
        session.owner = nil
        close()
    elseif session.owner == me and not ns.IsGroupMarkingEnabled() then
        close()
    end
    if listening(r) then
        if not session.owner and not session.passiveDiscovery then session.passiveDiscovery = "pending" end
        r.probing = true
        if send("Q") then
            -- One lost probe echo used to leave peers waiting forever for
            -- our old rank. Retry once, keeping the observer able to listen
            -- even on channels that only ever deliver ambiguous names.
            C_Timer.After(5, function()
                if r == round and not r.uniqueSender and not session.owner and session.done ~= 3 then send("Q") end
            end)
        end
        notify()
        return
    end
    if not send("H") then return end
    observe(r)
    -- If the server accepts but doesn't deliver messages to this client,
    -- don't assume everyone else lacks FollowTank.
    C_Timer.After(5, function()
        if r == round and not r.echo then fail(true) end
    end)
    notify()
end

function ns.RefreshMarkerCouncil()
    -- Changing a symbol while an offer is open can leave both the election
    -- rank and the completed roles unchanged. Refresh the buttons as well.
    lastOffer = nil
    refresh(true)
    -- A commit already sent is binding on peers, even before its echo.
    -- Disabling during that interval also ends the designated player's offer.
    if claimed and claimed == session and not ns.IsGroupMarkingEnabled() then close() end
    notify()
end

local events = CreateFrame("Frame")
for _, event in ipairs({ "PLAYER_LOGIN", "PLAYER_ENTERING_WORLD", "GROUP_ROSTER_UPDATE", "GROUP_FORMED",
    "GROUP_JOINED", "GROUP_LEFT", "UNIT_NAME_UPDATE", "PLAYER_ROLES_ASSIGNED", "ROLE_CHANGED_INFORM",
    "PLAYER_REGEN_ENABLED", "ADDON_RESTRICTION_STATE_CHANGED", "CHAT_MSG_ADDON" }) do
    events:RegisterEvent(event)
end
events:SetScript("OnEvent", function(_, event, ...)
    if event == "CHAT_MSG_ADDON" then receive(...); return end
    if event == "PLAYER_LOGIN" then
        loggedIn = true
        if type(FollowTankCharacterDB) ~= "table" then FollowTankCharacterDB = {} end
        session = FollowTankCharacterDB.markerCouncil
        if type(session) ~= "table" or type(session.done) ~= "number" or session.done % 1 ~= 0
            or session.done < 0 or session.done > 3 or type(session.serial) ~= "number"
            or session.serial < 0 or session.serial % 1 ~= 0
            or (session.members ~= nil and type(session.members) ~= "table")
            or (session.owner ~= nil and type(session.owner) ~= "string")
            or (session.raid ~= nil and type(session.raid) ~= "boolean")
            or (session.guid ~= nil and type(session.guid) ~= "string") then saveNew() end
        if session.passiveDiscovery ~= "pending" and session.passiveDiscovery ~= "memberLeft" then
            session.passiveDiscovery = nil
        end
        local skips = session.markSkips
        if skips ~= nil and (type(skips) ~= "table" or type(skips.members) ~= "table"
            or type(skips.roles) ~= "table") then
            session.markSkips, session.done = nil, 3
        end
        local result = C_ChatInfo.RegisterAddonMessagePrefix(prefix)
        registered = result == Enum.RegisterAddonMessagePrefixResult.Success
            or result == Enum.RegisterAddonMessagePrefixResult.DuplicatePrefix
    end
    local category, guid = ...
    if (event == "GROUP_JOINED" or event == "GROUP_FORMED") and canaccessvalue(category) and canaccessvalue(guid)
        and category and guid then
        local previous = groupIDs[category] or departed[category] or (session and session.category == category and session.guid)
        if loggedIn and previous and previous ~= guid and session and session.category == category
            and (departed[category] or (not IsInRaid() and not session.raid)) then
            stopRound()
            saveNew()
        end
        groupIDs[category], departed[category] = guid, nil
    end
    if event == "GROUP_LEFT" and canaccessvalue(category) and category then
        if not groupIDs[category] or not canaccessvalue(guid) or not guid or groupIDs[category] == guid then
            departed[category] = canaccessvalue(guid) and guid or groupIDs[category]
            groupIDs[category] = nil
        end
        if loggedIn and not IsInGroup() then
            stopRound()
            session, initialRoster = nil, true
            FollowTankCharacterDB.markerCouncil = nil
        end
    end
    if event == "UNIT_NAME_UPDATE" and (not canaccessvalue(category) or type(category) ~= "string"
        or not (category == "player" or category:match("^party[1-4]$"))) then return end
    generation = generation + 1
    local current = generation
    -- Coalescing keeps only the last refresh of a frame. Keep a retry request
    -- even if another event follows it before the refresh runs.
    if event == "PLAYER_REGEN_ENABLED" or event == "ADDON_RESTRICTION_STATE_CHANGED" then
        retryPending = true
    end
    C_Timer.After(0, function()
        if not loggedIn then return end
        if not IsInGroup() and event == "GROUP_LEFT" then
            stopRound()
            session, initialRoster, groupIDs, departed = nil, true, {}, {}
            FollowTankCharacterDB.markerCouncil = nil
        elseif not IsInGroup() and event == "PLAYER_ENTERING_WORLD" then
            C_Timer.After(1.5, function()
                if IsInGroup() then return end
                stopRound()
                session, initialRoster, groupIDs, departed = nil, true, {}, {}
                FollowTankCharacterDB.markerCouncil = nil
            end)
        elseif current == generation then
            local retry = retryPending
            retryPending = false
            refresh(retry)
        end
    end)
end)
if ns.OnRolesChanged then ns.OnRolesChanged(function() refresh(false) end) end
