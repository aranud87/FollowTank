local _, ns = ...
local action = ns.targetBinding
local dialog = "FOLLOWTANK_REPLACE_BINDING"
local modifierChoices = { "NONE", "ALT", "CTRL", "SHIFT" }

-- A hyphen can itself be the base key, as in "CTRL--".
local function splitChord(key)
    if not key then return "NONE", nil end
    local start = 1
    while true do
        local dash = key:find("-", start, true)
        if not dash or dash == #key or not IsMetaKey(key:sub(start, dash - 1)) then break end
        start = dash + 1
    end
    return start == 1 and "NONE" or key:sub(1, start - 2), key:sub(start)
end

local function modifierLabel(modifier)
    if modifier == "NONE" then return ns.T("BIND_NO_MODIFIER") end
    local parts = {}
    for part in modifier:gmatch("[^-]+") do
        parts[#parts + 1] = _G[part .. "_KEY"] or GetBindingText(part)
    end
    return table.concat(parts, " + ")
end

local function restoreOrder(command, keys, context)
    -- Never clear keys that are already in place. A second rejected write
    -- during rollback could otherwise drop an unrelated shortcut.
    local current = { GetBindingKey(command, nil, context) }
    local first = 1
    while keys[first] and keys[first] == current[first] do first = first + 1 end
    local reorder = true
    for i = first, #keys do
        local key = keys[i]
        if GetBindingAction(key, false, context) ~= command then
            if not SetBinding(key, command, context) then reorder = false end
        elseif reorder then
            -- After any refusal, only recover missing keys. Leave all
            -- surviving bindings alone even if their order has changed.
            reorder = SetBinding(key, nil, context) and SetBinding(key, command, context)
        end
    end
end

-- The panel edits the primary shortcut. Keep other WoW bindings in their original order.
local function replaceKey(key, context, previousAction)
    local keys = { GetBindingKey(action, nil, context) }
    local primary = keys[1]
    if not key then return primary and SetBinding(primary, nil, context) end
    local displacedKeys
    if previousAction ~= "" and previousAction ~= action and primary then
        -- Reject a locked primary before taking anything from another
        -- action. Its remaining keys must not need a rewrite in this case.
        displacedKeys = { GetBindingKey(previousAction, nil, context) }
        if not SetBinding(primary, nil, context) then return false end
    end
    if previousAction ~= action and not SetBinding(key, action, context) then
        if displacedKeys then restoreOrder(action, keys, context) end
        return false
    end
    if not primary then return true end

    local function restore()
        if previousAction ~= action then SetBinding(key, nil, context) end
        restoreOrder(action, keys, context)
        if displacedKeys then restoreOrder(previousAction, displacedKeys, context) end
        return false
    end
    if not displacedKeys and not SetBinding(primary, nil, context) then return restore() end
    for i = 2, #keys do
        local other = keys[i]
        if other ~= key and (not SetBinding(other, nil, context) or not SetBinding(other, action, context)) then
            return restore()
        end
    end
    return true
end

StaticPopupDialogs[dialog] = {
    text = "%s", button1 = YES, button2 = CANCEL, timeout = 0, whileDead = true, hideOnEscape = true,
    OnAccept = function(_, request) request.accept() end,
    OnCancel = function(_, request) request.cancel() end,
}

function ns.CreateBindingOptions(panel, above)
    local row = CreateFrame("Frame", nil, panel)
    row:SetPoint("TOPLEFT", above, "BOTTOMLEFT", 0, -14)
    row:SetSize(350, 50)
    local label = row:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    label:SetPoint("TOPLEFT")

    local menu = CreateFrame("DropdownButton", nil, row, "WowStyle1DropdownTemplate")
    menu:SetPoint("BOTTOMLEFT")
    menu:SetWidth(125)
    local plus = row:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    plus:SetPoint("LEFT", menu, "RIGHT", 7, 0)
    plus:SetText("+")

    local button = CreateFrame("Button", nil, row, "UIPanelButtonTemplate")
    button:SetPoint("BOTTOMLEFT", menu, "BOTTOMRIGHT", 26, 0)
    button:SetPoint("BOTTOMRIGHT")
    button:SetHeight(28)
    button:RegisterForClicks("LeftButtonUp", "RightButtonUp")

    local capture = CreateFrame("Button", nil, button, "UIPanelButtonTemplate")
    capture:Hide()
    capture:SetAllPoints(button)
    capture:SetText("…")
    capture:RegisterForClicks("AnyUp")
    capture:EnableKeyboard(true)
    capture:SetPropagateKeyboardInput(false)
    capture:EnableMouseWheel(true)
    local pending
    local selectedModifier = "NONE"

    local function refresh(message)
        local context = C_KeyBindings.GetBindingContextForAction(action)
        local key = GetBindingKey(action, nil, context)
        local savedModifier, base = splitChord(key)
        selectedModifier = pending and pending.modifier or savedModifier
        menu:OverrideText(modifierLabel(selectedModifier))
        menu:SetEnabled(not InCombatLockdown())
        label:SetText(message or ns.T("TARGET_TANK_ENEMY"))
        button:SetText(base and not pending and GetBindingText(base) or ns.T("BIND_CHOOSE_KEY"))
        button:SetEnabled(not InCombatLockdown())
    end

    local function stop()
        local closeDialog = pending and pending.accept
        pending = nil
        capture:Hide()
        if closeDialog then StaticPopup_Hide(dialog) end
        refresh()
    end

    local function stillCurrent(request)
        return pending == request and row:IsVisible() and not InCombatLockdown()
            and GetCurrentBindingSet() == request.bindingSet
            and C_KeyBindings.GetBindingContextForAction(action) == request.context
            and GetBindingKey(action, nil, request.context) == request.oldKey
    end

    local function newRequest()
        local context = C_KeyBindings.GetBindingContextForAction(action)
        local oldKey = GetBindingKey(action, nil, context)
        return { context = context, bindingSet = GetCurrentBindingSet(), oldKey = oldKey,
            modifier = splitChord(oldKey) }
    end

    local function chooseModifier(choice)
        stop()
        if InCombatLockdown() then return end
        pending = newRequest()
        pending.modifier = choice
        refresh()
    end

    menu:SetupMenu(function(_, root)
        local function selected(choice) return choice == selectedModifier end
        for _, choice in ipairs(modifierChoices) do
            root:CreateRadio(modifierLabel(choice), selected, chooseModifier, choice)
        end
    end)

    local function save(request, key, owner)
        pending = nil -- SetBinding can fire UPDATE_BINDINGS synchronously.
        capture:Hide()
        if replaceKey(key, request.context, owner) then
            SaveBindings(request.bindingSet)
            refresh()
        else
            refresh(ns.T("BIND_UNAVAILABLE"))
        end
    end

    local function propose(input)
        local request = pending
        if not request or not stillCurrent(request) or input == "ESCAPE" then stop() return end
        local inputKey = GetConvertedKeyOrButton(input)
        if IsKeyPressIgnoredForBinding(inputKey) then return end
        local key = request.modifier == "NONE" and inputKey or request.modifier .. "-" .. inputKey
        local held = CreateKeyChordStringUsingMetaKeyState(inputKey)
        if held ~= inputKey and held ~= key then
            refresh(ns.T("BIND_RELEASE_MODIFIERS"))
            return
        end
        local function owner(override) return GetBindingAction(key, override, request.context) or "" end
        local assigned, effective = owner(false), owner(true)
        capture:Hide()
        if effective ~= "" and effective ~= assigned then
            pending = nil
            refresh(ns.T("BIND_OVERRIDE"):format(GetBindingName(effective)))
        elseif key == request.oldKey then
            stop()
        elseif assigned == "" or assigned == action then
            save(request, key, assigned)
        else
            refresh()
            request.accept = function()
                if stillCurrent(request) and owner(false) == assigned and owner(true) == effective then
                    save(request, key, assigned)
                elseif pending == request then
                    pending = nil
                    refresh(ns.T("BIND_UNAVAILABLE"))
                end
            end
            request.cancel = function()
                if pending == request then
                    pending = nil
                    refresh()
                end
            end
            local prompt = ns.T("BIND_CONFLICT"):format(GetBindingText(key), GetBindingName(assigned))
            if not StaticPopup_Show(dialog, prompt, nil, request) then stop() end
        end
    end

    capture:SetScript("OnKeyDown", function(_, key) propose(key) end)
    capture:SetScript("OnGamePadButtonDown", function(_, key) propose(key) end)
    capture:SetScript("OnMouseWheel", function(_, delta) propose(delta > 0 and "MOUSEWHEELUP" or "MOUSEWHEELDOWN") end)
    capture:SetScript("OnClick", function(_, button)
        if button == "LeftButton" or button == "RightButton" then stop() else propose(button) end
    end)
    capture:SetScript("OnShow", function(self) self:RegisterEvent("GLOBAL_MOUSE_DOWN") end)
    capture:SetScript("OnHide", function(self) self:UnregisterEvent("GLOBAL_MOUSE_DOWN") end)
    capture:SetScript("OnEvent", function(self)
        if not self:IsMouseOver() then stop() end
    end)

    button:SetScript("OnEnter", function()
        GameTooltip:SetOwner(button, "ANCHOR_TOP")
        GameTooltip:SetText(ns.T("BIND_HINT"))
        GameTooltip:Show()
    end)
    button:SetScript("OnLeave", function() GameTooltip:Hide() end)
    button:SetScript("OnClick", function(_, mouseButton)
        if InCombatLockdown() then stop() return end
        if pending and (pending.accept or not stillCurrent(pending)) then stop() return end
        local request = pending or newRequest()
        if mouseButton == "RightButton" then
            if pending then stop() elseif request.oldKey then save(request, nil) end
            return
        end
        pending = request
        GameTooltip:Hide()
        capture:Show()
        refresh(ns.T("BIND_CAPTURE"))
    end)
    row:RegisterEvent("UPDATE_BINDINGS")
    row:RegisterEvent("PLAYER_REGEN_DISABLED")
    row:RegisterEvent("PLAYER_REGEN_ENABLED")
    row:SetScript("OnEvent", stop)
    row:SetScript("OnShow", function() refresh() end)
    row:SetScript("OnHide", stop)
    ns.OnLanguageChanged(stop)
    refresh()
    return row
end
