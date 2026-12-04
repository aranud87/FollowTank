local _, ns = ...

local markerDiameters = { small = 24, medium = 32, large = 44 }
local markerSize = "medium"
local sizeListeners = {}

function ns.GetMarkerSize()
    return markerDiameters[markerSize]
end

function ns.OnMarkerSizeChanged(callback)
    sizeListeners[#sizeListeners + 1] = callback
end

local function setMarkerSize(choice)
    FollowTankCharacterDB.markerSize = choice
    if markerSize == choice then return end
    markerSize = choice
    for _, update in ipairs(sizeListeners) do update(markerDiameters[choice]) end
end

function ns.InitializeMarkerSize()
    local saved = FollowTankCharacterDB.markerSize
    setMarkerSize(markerDiameters[saved] and saved or "medium")
end

local otherMarkRole = { TANK = "HEALER", HEALER = "TANK" }

function ns.GetGroupMarkIndex(role)
    -- Older characters have only the beta.01 on/off switch. Neither role
    -- has a symbol until the player explicitly chooses one.
    local choices = type(FollowTankCharacterDB) == "table" and FollowTankCharacterDB.groupMarks
    if not otherMarkRole[role] or type(choices) ~= "table" then return end
    local index = choices[role]
    if type(index) ~= "number" or index < 1 or index > 8 or index % 1 ~= 0 then return end
    if role == "HEALER" and index == choices.TANK then return end
    return index
end

function ns.IsGroupMarkingEnabled()
    return ns.GetGroupMarkIndex("TANK") ~= nil or ns.GetGroupMarkIndex("HEALER") ~= nil
end

local function setGroupMark(role, index)
    local otherRole = otherMarkRole[role]
    local otherIndex = ns.GetGroupMarkIndex(otherRole)
    if index == otherIndex or index == (ns.GetGroupMarkIndex(role) or 0) then return end
    local choices = FollowTankCharacterDB.groupMarks
    if type(choices) ~= "table" then
        choices = {}
        FollowTankCharacterDB.groupMarks = choices
    end
    choices[otherRole] = otherIndex
    choices[role] = index ~= 0 and index or nil
    ns.RefreshMarkerCouncil()
end

function ns.RegisterOptions(layout, setLocked, resetLayout)
    local panel = CreateFrame("Frame")
    panel:Hide()

    local title = panel:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", 20, -20)
    title:SetText("FollowTank")

    local function addDropdown(above, buildMenu, width, offset, gap)
        local label = panel:CreateFontString(nil, "ARTWORK", "GameFontNormal")
        label:SetPoint("TOPLEFT", above, "BOTTOMLEFT", offset or 0, gap or -16)
        local dropdown = CreateFrame("DropdownButton", nil, panel, "WowStyle1DropdownTemplate")
        dropdown:SetPoint("TOPLEFT", label, "BOTTOMLEFT", 0, -8)
        dropdown:SetWidth(width or 350)
        dropdown:SetupMenu(buildMenu)
        return label, dropdown
    end
    local function languageSelected(code)
        return code == ns.GetLanguage()
    end
    local language, languageMenu = addDropdown(title, function(_, root)
        for _, choice in ipairs(ns.languageChoices) do
            local text = choice.value == "auto" and ns.GetAutoLanguageLabel() or choice.label
            root:CreateRadio(text, languageSelected, ns.SetLanguage, choice.value)
        end
    end)

    local placement = panel:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    placement:SetPoint("TOPLEFT", languageMenu, "BOTTOMLEFT", 0, -14)
    local edit = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
    edit:SetPoint("TOPLEFT", placement, "BOTTOMLEFT", 0, -10)
    edit:SetSize(350, 28)
    local lock = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
    lock:SetPoint("TOPLEFT", edit, "BOTTOMLEFT", 0, -4)
    lock:SetSize(173, 28)
    local reset = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
    reset:SetPoint("LEFT", lock, "RIGHT", 4, 0)
    reset:SetSize(173, 28)
    reset:SetScript("OnClick", resetLayout)

    local binding = ns.CreateBindingOptions(panel, lock)

    local marksLabel = panel:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    marksLabel:SetPoint("TOPLEFT", binding, "BOTTOMLEFT", 0, -16)
    local marksHint = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    local function refreshMarksHint()
        local hint = ns.T("GROUP_MARKS_UNIQUE")
        local tankEnabled = ns.GetGroupMarkIndex("TANK") ~= nil
        local healerEnabled = ns.GetGroupMarkIndex("HEALER") ~= nil
        if tankEnabled ~= healerEnabled then
            hint = hint .. "\n\n" .. ns.T("GROUP_MARKS_LAST")
        end
        marksHint:SetText(hint)
    end
    local markMenus = {}
    local function addMarkMenu(role, offset)
        local otherRole = otherMarkRole[role]
        local function selected(index)
            return (ns.GetGroupMarkIndex(role) or 0) == index
        end
        local function selectMark(index)
            setGroupMark(role, index)
            markMenus[otherRole]:GenerateMenu()
            refreshMarksHint()
        end
        local label, menu = addDropdown(marksLabel, function(_, root)
            local names = ns.T("GROUP_MARK_NAMES")
            root:CreateRadio(names[0], selected, selectMark, 0)
            local reserved = ns.GetGroupMarkIndex(otherRole)
            for index, name in ipairs(names) do
                local icon = "|TInterface\\TargetingFrame\\UI-RaidTargetingIcon_" .. index .. ":16:16|t "
                root:CreateRadio(icon .. name, selected, selectMark, index):SetEnabled(index ~= reserved)
            end
        end, 173, offset, -12)
        markMenus[role] = menu
        return label
    end
    local tankLabel = addMarkMenu("TANK", 0)
    local healerLabel = addMarkMenu("HEALER", 177)
    marksHint:SetPoint("TOPLEFT", markMenus.TANK, "BOTTOMLEFT", 0, -8)
    marksHint:SetWidth(350)
    marksHint:SetJustifyH("LEFT")

    local function sizeSelected(choice)
        return choice == markerSize
    end
    local sizeLabel, sizeMenu = addDropdown(marksHint, function(_, root)
        for _, choice in ipairs({ "small", "medium", "large" }) do
            root:CreateRadio(ns.T("MARKER_SIZE_" .. choice:upper()), sizeSelected, setMarkerSize, choice)
        end
    end)

    local function refreshLock()
        lock:SetEnabled(not layout.locked)
        if layout.locked then
            panel:UnregisterEvent("PLAYER_REGEN_ENABLED")
        end
    end
    ns.RefreshOptions = refreshLock
    local function refresh()
        placement:SetText(ns.T("SETTINGS_PLACEMENT"))
        edit:SetText(ns.T("SETTINGS_UNLOCK"))
        lock:SetText(ns.T("SETTINGS_LOCK"))
        reset:SetText(ns.T("SETTINGS_RESET"))
        language:SetText(ns.T("SETTINGS_LANGUAGE"))
        sizeLabel:SetText(ns.T("SETTINGS_MARKER_SIZE"))
        marksLabel:SetText(ns.T("SETTINGS_GROUP_MARKS"))
        tankLabel:SetText(ns.T("ROLE_TANK"))
        healerLabel:SetText(ns.T("ROLE_HEALER"))
        refreshMarksHint()
        refreshLock()
        languageMenu:GenerateMenu()
        sizeMenu:GenerateMenu()
        markMenus.TANK:GenerateMenu()
        markMenus.HEALER:GenerateMenu()
    end

    edit:SetScript("OnClick", function()
        setLocked(false)
        refreshLock()
        if InCombatLockdown() then
            panel:RegisterEvent("PLAYER_REGEN_ENABLED")
        else
            SettingsPanel:Close(true)
        end
    end)
    lock:SetScript("OnClick", function()
        setLocked(true)
        refreshLock()
    end)
    panel:SetScript("OnEvent", function(self)
        self:UnregisterEvent("PLAYER_REGEN_ENABLED")
        if self:IsVisible() and not layout.locked and not InCombatLockdown() then
            SettingsPanel:Close(true)
        end
    end)
    panel:SetScript("OnHide", function(self)
        self:UnregisterEvent("PLAYER_REGEN_ENABLED")
    end)

    panel.OnRefresh = refresh
    ns.OnLanguageChanged(refresh)
    local category = Settings.RegisterCanvasLayoutCategory(panel, "FollowTank")
    Settings.RegisterAddOnCategory(category)
    return category
end

local function openSavedRoles(gear)
    local group, others = ns.GetSavedRoleEntries()
    local pageSize = 20
    local pageCount = math.ceil(#others / pageSize)

    local function clearRole(name)
        ns.SetRoleChoice(name, "AUTO")
    end
    local function addMember(root, entry)
        root:CreateButton(entry.name .. "  ·  " .. ns.T("ROLE_" .. entry.role), clearRole, entry.name)
    end
    local function buildPage(owner, root, page)
        root:SetScrollMode(320)
        root:CreateTitle(ns.T("RESET_ROLE_MENU"))
        if #group == 0 and #others == 0 then
            root:CreateButton(ns.T("NO_SAVED_ROLES")):SetEnabled(false)
            return
        end
        if #group > 0 then
            root:CreateTitle(ns.T("SAVED_GROUP"))
            for _, entry in ipairs(group) do addMember(root, entry) end
        end
        if pageCount > 1 then
            local index = root:CreateButton(("%s (%d/%d)"):format(ns.T("SAVED_OTHERS"), page, pageCount))
            index:SetScrollMode(320)
            local function jumpToPage(number)
                MenuUtil.CreateContextMenu(owner, buildPage, number)
                return MenuResponse.Open
            end
            for number = 1, pageCount do
                local first = others[(number - 1) * pageSize + 1]
                index:CreateButton(first.name .. " …", jumpToPage, number)
            end
        elseif #others > 0 and #group > 0 then
            root:CreateTitle(ns.T("SAVED_OTHERS"))
        end
        for i = (page - 1) * pageSize + 1, math.min(page * pageSize, #others) do
            addMember(root, others[i])
        end
    end
    MenuUtil.CreateContextMenu(gear, buildPage, 1)
end

local function createOptionsButton(name, frame, level, category, isPreview)
    local gear = CreateFrame("Button", name, frame)
    gear:SetSize(18, 18)
    local function placeGear()
        if isPreview and not IsInGroup() then
            gear:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -6, -6)
        else
            -- The tank shield occupies the rightmost slot in a group.
            gear:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -23, -2)
        end
    end
    placeGear()
    if isPreview then gear:SetScript("OnShow", placeGear) end
    gear:SetFrameLevel(level)
    gear:SetNormalTexture([[Interface\WorldMap\GEAR_64GREY]])
    gear:SetHighlightTexture([[Interface\WorldMap\GEAR_64GREY]], "ADD")
    gear:SetPropagateMouseClicks(false)
    gear:RegisterForClicks("LeftButtonUp", "RightButtonUp")

    local function showTooltip()
        GameTooltip:SetOwner(gear, "ANCHOR_LEFT")
        GameTooltip:SetText(ns.T("OPEN_OPTIONS"))
        GameTooltip:AddLine(ns.T("RESET_ROLE_HINT"))
        GameTooltip:Show()
    end
    gear:SetScript("OnEnter", showTooltip)
    gear:SetScript("OnLeave", function() GameTooltip:Hide() end)
    gear:SetScript("OnHide", function()
        if GameTooltip:IsOwned(gear) then GameTooltip:Hide() end
    end)
    ns.OnLanguageChanged(function()
        if GameTooltip:IsOwned(gear) then showTooltip() end
    end)

    local pending = false
    local function openOptions()
        if InCombatLockdown() then
            if not pending then
                pending = true
                gear:RegisterEvent("PLAYER_REGEN_ENABLED")
                print("FollowTank — " .. ns.T("OPTIONS_AFTER_COMBAT"))
            end
            return
        end
        if pending then
            pending = false
            gear:UnregisterEvent("PLAYER_REGEN_ENABLED")
        end
        Settings.OpenToCategory(category:GetID())
    end
    gear:SetScript("OnClick", function(_, button)
        if button == "RightButton" then
            GameTooltip:Hide()
            openSavedRoles(gear)
        else
            openOptions()
        end
    end)
    gear:SetScript("OnEvent", openOptions)
    return gear
end

function ns.CreateOptionsButton(frame, targetButton, category, preview)
    createOptionsButton("FollowTankOptionsButton", frame, targetButton:GetFrameLevel() + 1, category)
    if preview then
        local previewGear = createOptionsButton("FollowTankPreviewOptionsButton", preview, preview:GetFrameLevel() + 1, category, true)
        -- During a drag, the preview can be visible alongside the real card.
        local function updatePreviewGear()
            previewGear:SetShown(not frame:IsVisible())
        end
        frame:HookScript("OnShow", updatePreviewGear)
        frame:HookScript("OnHide", updatePreviewGear)
        updatePreviewGear()
    end
end
