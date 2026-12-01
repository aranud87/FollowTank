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

function ns.IsGroupMarkingEnabled()
    return type(FollowTankCharacterDB) == "table" and FollowTankCharacterDB.partyMarking ~= false
end

local function setGroupMarking(enabled)
    if enabled == ns.IsGroupMarkingEnabled() then return end
    FollowTankCharacterDB.partyMarking = enabled
    ns.RefreshMarkerCouncil()
end

function ns.RegisterOptions(layout, setLocked, resetLayout)
    local panel = CreateFrame("Frame")
    panel:Hide()

    local title = panel:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", 20, -20)
    title:SetText("FollowTank")

    local placement = panel:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    placement:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -28)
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

    local function addDropdown(above, buildMenu)
        local label = panel:CreateFontString(nil, "ARTWORK", "GameFontNormal")
        label:SetPoint("TOPLEFT", above, "BOTTOMLEFT", 0, -28)
        local dropdown = CreateFrame("DropdownButton", nil, panel, "WowStyle1DropdownTemplate")
        dropdown:SetPoint("TOPLEFT", label, "BOTTOMLEFT", 0, -8)
        dropdown:SetWidth(350)
        dropdown:SetupMenu(buildMenu)
        return label, dropdown
    end
    local function languageSelected(code)
        return code == ns.GetLanguage()
    end
    local language, languageMenu = addDropdown(lock, function(_, root)
        for _, choice in ipairs(ns.languageChoices) do
            local text = choice.value == "auto" and ns.GetAutoLanguageLabel() or choice.label
            root:CreateRadio(text, languageSelected, ns.SetLanguage, choice.value)
        end
    end)
    local function sizeSelected(choice)
        return choice == markerSize
    end
    local sizeLabel, sizeMenu = addDropdown(languageMenu, function(_, root)
        for _, choice in ipairs({ "small", "medium", "large" }) do
            root:CreateRadio(ns.T("MARKER_SIZE_" .. choice:upper()), sizeSelected, setMarkerSize, choice)
        end
    end)
    local function markingSelected(enabled)
        return ns.IsGroupMarkingEnabled() == enabled
    end
    local marksLabel, marksMenu = addDropdown(sizeMenu, function(_, root)
        root:CreateRadio(ns.T("GROUP_MARKS_ON"), markingSelected, setGroupMarking, true)
        root:CreateRadio(ns.T("GROUP_MARKS_OFF"), markingSelected, setGroupMarking, false)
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
        refreshLock()
        languageMenu:GenerateMenu()
        sizeMenu:GenerateMenu()
        marksMenu:GenerateMenu()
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

function ns.CreateOptionsButton(frame, targetButton, category)
    local gear = CreateFrame("Button", "FollowTankOptionsButton", frame)
    gear:SetSize(18, 18)
    gear:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -23, -2)
    gear:SetFrameLevel(targetButton:GetFrameLevel() + 1)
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
end
