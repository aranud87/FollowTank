local _, ns = ...

local roles = { "TANK", "HEALER" }
local slots = { "player", "party1", "party2", "party3", "party4" }

local function inParty()
    return not InCombatLockdown() and IsInGroup() and not IsInRaid()
end

local function candidate(role, index)
    if not index or not ns.CanOfferGroupMarks(role) then return end
    for _, unit in ipairs(slots) do
        if ns.GetDisplayRole(unit) == role then
            local key = ns.GetMemberKey(unit)
            if not key then return end
            local allowed = CanBeRaidTarget(unit)
            if not canaccessvalue(allowed) or not allowed then return end
            -- The client searches its marker assignments, including enemies
            -- outside our nameplate set. This test takes priority even when
            -- the intended recipient is already wearing a different mark.
            local free = GetNextAvailableRaidTargetMarkerIndex(index, false, false, false)
            if not canaccessvalue(free) or type(free) ~= "number" then return end
            if free ~= index then return nil, key, "symbol" end
            local current = GetRaidTargetIndex(unit)
            if not canaccessvalue(current) then return end
            if current == index then return nil, key, "symbol" end
            if type(current) == "number" and current > 0 then return nil, key, "member" end
            if current ~= nil then return end
            local skips = ns.GetGroupMarkSkips()
            if not skips or skips.members[key] then return end
            if skips.roles[role] and ns.GetRoleChoice(key) ~= role then return end
            return unit, key
        end
    end
end

local function recordConflict(role, key, conflict)
    if not ns.CanOfferGroupMarks(role) then return end
    if conflict == "symbol" then
        ns.FinishGroupMarks(role)
    else
        local skips = ns.GetGroupMarkSkips()
        if skips then
            skips.members[key] = true
            skips.roles[role] = true
        end
    end
end

local function label(parent, font)
    local text = parent:CreateFontString(nil, "OVERLAY", font)
    text:SetJustifyH("LEFT")
    text:SetWordWrap(false)
    return text
end

local function hideTooltip(owner)
    if GameTooltip and GameTooltip:IsOwned(owner) then GameTooltip:Hide() end
end

function ns.CreateGroupMarks(card)
    local panel = CreateFrame("Frame", nil, card)
    panel:SetWidth(244)
    -- Each mark keeps its slot and the panel its height: finishing one row
    -- never slides the other row under the cursor or flips the panel.
    panel:SetHeight(26 + #roles * 38)
    panel:SetClampedToScreen(true)
    -- An emptied slot must not let a quick second click reach the world.
    panel:EnableMouse(true)
    panel:Hide()
    local background = panel:CreateTexture(nil, "BACKGROUND")
    background:SetAllPoints()
    background:SetColorTexture(0.045, 0.073, 0.095, 0.98)
    local title = label(panel, "GameFontNormalSmall")
    title:SetPoint("TOPLEFT", 8, -6)
    local close = CreateFrame("Button", nil, panel, "UIPanelCloseButton")
    close:SetSize(22, 22)
    close:SetPoint("TOPRIGHT", 0, 0)
    local refresh
    close:SetScript("OnClick", function()
        if inParty() and ns.CanOfferGroupMarks() and ns.FinishGroupMarks() then return end
        refresh() -- The offer is gone (combat, raid...): drop the stale panel.
    end)
    close:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(ns.T("GROUP_MARKS_CLOSE"))
        GameTooltip:Show()
    end)
    close:SetScript("OnLeave", hideTooltip)

    local above
    local function place()
        local bottom = card:GetBottom()
        if not bottom then return end
        local needsAbove = bottom < panel:GetHeight() + 16
        if needsAbove == above then return end
        above = needsAbove
        panel:ClearAllPoints()
        if above then
            panel:SetPoint("BOTTOM", card, "TOP", 0, 30) -- clear the editor's move/lock buttons
        else
            panel:SetPoint("TOP", card, "BOTTOM", 0, -16) -- clear its resize handle
        end
    end
    panel:SetScript("OnUpdate", place)

    local rows = {}
    function refresh()
        local count = 0
        local conflicts = {}
        if inParty() and ns.CanOfferGroupMarks() then
            title:SetText(ns.T("GROUP_MARKS_TITLE"))
            for i, role in ipairs(roles) do
                local row = rows[i]
                local index = ns.GetGroupMarkIndex(role)
                local unit, key, conflict = candidate(role, index)
                if conflict then
                    conflicts[#conflicts + 1] = { role = role, key = key, kind = conflict }
                end
                local offered = unit and key
                if offered and offered ~= row.offered and GameTooltip and GameTooltip:IsOwned(row) then
                    GameTooltip:SetText(offered)
                end
                if row.offered ~= offered or row.index ~= index then row.pressed = nil end
                row.offered, row.index = offered, index
                row:SetShown(unit ~= nil)
                if unit then
                    row.icon:SetTexture("Interface\\TargetingFrame\\UI-RaidTargetingIcon_" .. index)
                    row.caption:SetText(ns.T("GROUP_MARK_" .. role))
                    row.member:SetText(key)
                    count = count + 1
                end
            end
        end
        if count == 0 then
            panel:Hide()
        else
            place()
            panel:Show()
        end
        -- Finishing a role can synchronously refresh the panel and finish
        -- the other role. Publish only after rendering and only once.
        for _, conflict in ipairs(conflicts) do
            recordConflict(conflict.role, conflict.key, conflict.kind)
        end
    end

    for i, role in ipairs(roles) do
        -- Blizzard's template runs SecureActionButton_OnClick only outside
        -- combat. Its native "set-unmarked" action also checks the ally's
        -- current mark. No stale unit or action is armed between clicks.
        local row = CreateFrame("Button", nil, panel, "InsecureActionButtonTemplate")
        rows[i] = row
        row:SetSize(236, 36)
        row:SetPoint("TOPLEFT", panel, "TOPLEFT", 4, -22 - 38 * (i - 1))
        row:SetPropagateMouseClicks(false)
        row:RegisterForClicks("LeftButtonUp")
        row:SetAttribute("useOnKeyDown", false)
        row:SetAttribute("action", "set-unmarked")
        local highlight = row:CreateTexture(nil, "HIGHLIGHT")
        highlight:SetAllPoints()
        highlight:SetColorTexture(0.20, 0.35, 0.40, 0.55)
        row.icon = row:CreateTexture(nil, "ARTWORK")
        row.icon:SetSize(23, 23)
        row.icon:SetPoint("LEFT", 5, 0)
        row.caption = label(row, "GameFontHighlightSmall")
        row.caption:SetPoint("TOPLEFT", 34, -3)
        row.caption:SetPoint("TOPRIGHT", -4, -3)
        row.member = label(row, "GameFontNormal")
        row.member:SetPoint("BOTTOMLEFT", 34, 3)
        row.member:SetPoint("BOTTOMRIGHT", -4, 3)
        row:SetScript("OnEnter", function(self)
            if self.offered then
                GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                GameTooltip:SetText(self.offered)
                GameTooltip:Show()
            end
        end)
        row:SetScript("OnLeave", hideTooltip)
        row:SetScript("OnMouseDown", function(self, button)
            self.pressed = button == "LeftButton" and self.offered or nil
        end)
        row:SetScript("OnHide", function(self)
            self.pressed = nil
            hideTooltip(self)
        end)
        row:SetScript("PreClick", function(self, button, down)
            self:SetAttribute("*type1", nil)
            self:SetAttribute("unit", nil)
            self.attempted, self.skipped = nil, nil
            if down or button ~= "LeftButton" or not self:IsVisible() or not self.pressed then return end
            local index = ns.GetGroupMarkIndex(role)
            if not inParty() or index ~= self.index then return end
            local unit, key, conflict = candidate(role, index)
            if conflict ~= "symbol" and (key ~= self.pressed or key ~= self.offered) then return end
            if conflict then
                self.skipped = { key = key, kind = conflict }
                return
            end
            if not unit then return end
            self.attempted = true
            -- This is a last-moment check, not an atomic server reservation
            -- against a simultaneous mark from another player.
            self:SetAttribute("unit", unit)
            self:SetAttribute("marker", index)
            self:SetAttribute("*type1", "raidtarget")
        end)
        row:SetScript("PostClick", function(self)
            self:SetAttribute("*type1", nil)
            self:SetAttribute("unit", nil)
            self:SetAttribute("marker", nil)
            self.pressed = nil
            -- The native dispatcher skips the action if combat began after
            -- PreClick. A symbol already in use was a terminal decision.
            if self.attempted and not InCombatLockdown() then
                ns.FinishGroupMarks(role)
            elseif self.skipped then
                recordConflict(role, self.skipped.key, self.skipped.kind)
            end
            self.attempted, self.skipped = nil, nil
            refresh()
        end)
    end

    for _, event in ipairs({ "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED", "GROUP_ROSTER_UPDATE",
        "RAID_TARGET_UPDATE", "PLAYER_ROLES_ASSIGNED", "ROLE_CHANGED_INFORM", "UNIT_NAME_UPDATE",
        "ADDON_RESTRICTION_STATE_CHANGED", "PLAYER_ENTERING_WORLD" }) do
        panel:RegisterEvent(event)
    end
    panel:SetScript("OnEvent", function(_, event)
        if event == "PLAYER_REGEN_DISABLED" then
            -- Lockdown starts after this event: InCombatLockdown() is still false.
            panel:Hide()
        elseif event == "ADDON_RESTRICTION_STATE_CHANGED" or event == "PLAYER_ROLES_ASSIGNED"
            or event == "ROLE_CHANGED_INFORM" then
            -- Role data and restrictions can change after the event returns.
            C_Timer.After(0, refresh)
        else
            refresh()
        end
    end)
    ns.OnRolesChanged(refresh)
    ns.OnLanguageChanged(refresh)
    ns.OnMarkerOfferChanged(refresh)
    refresh()
end
