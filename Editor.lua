local _, ns = ...
local T = ns.T

local function place(editor, rect)
    editor:SetSize(rect.width, rect.height)
    editor:ClearAllPoints()
    editor:SetPoint("CENTER", UIParent, "CENTER", rect.x, rect.y)
end

local function cursor()
    local x, y = GetCursorPosition()
    local scale = UIParent:GetEffectiveScale()
    return x / scale, y / scale
end

function ns.CreateEditor(layout, applyLayout, card)
    -- This sibling never owns, or anchors, the protected targeting button.
    local editor = CreateFrame("Frame", nil, UIParent)
    editor:SetFrameStrata("HIGH")
    editor:EnableMouse(false)

    local preview = CreateFrame("Frame", nil, editor, "BackdropTemplate")
    preview:SetAllPoints()
    preview:EnableMouse(false)
    preview:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = 12,
        insets = { left = 3, right = 3, top = 3, bottom = 3 },
    })
    preview:SetBackdropColor(0.08, 0.14, 0.18, 0.45)
    preview:SetBackdropBorderColor(0.53, 0.77, 0.79)
    local caption = preview:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    caption:SetPoint("CENTER")

    local move = CreateFrame("Button", nil, editor, "UIPanelButtonTemplate")
    move:SetPoint("BOTTOMLEFT", editor, "TOPLEFT", 0, 3)
    move:SetHeight(24)
    local lock = CreateFrame("Button", nil, editor, "UIPanelButtonTemplate")
    lock:SetPoint("BOTTOMRIGHT", editor, "TOPRIGHT", 0, 3)
    lock:SetHeight(24)
    move:SetPoint("BOTTOMRIGHT", lock, "BOTTOMLEFT", -2, 0)
    local grip = CreateFrame("Button", nil, editor)
    grip:SetPoint("TOPRIGHT", editor, "BOTTOMRIGHT")
    grip:SetSize(30, 12)
    grip:SetNormalTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
    grip:SetHighlightTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Highlight")
    grip:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:SetText(T("RESIZE"))
        GameTooltip:Show()
    end)
    grip:SetScript("OnLeave", function() GameTooltip:Hide() end)

    local function refreshLabels()
        caption:SetText(T("TITLE"))
        move:SetText(T("MOVE"))
        lock:SetText(T("LOCK"))
        lock:SetWidth(math.max(36, lock:GetFontString():GetUnboundedStringWidth() + 12))
        if GameTooltip:IsOwned(grip) then GameTooltip:SetText(T("RESIZE")) end
    end
    for _, control in ipairs({ move, lock }) do
        control:SetNormalFontObject(GameFontNormalSmall)
        control:SetHighlightFontObject(GameFontHighlightSmall)
    end
    refreshLabels()
    ns.OnLanguageChanged(refreshLabels)

    local drag
    local rect = {}
    local grouped = IsInGroup()
    local editHidden = false
    local function cardVisible()
        return grouped and (not card or card:IsVisible())
    end
    local function editingRequested()
        return not layout.locked and (editHidden or cardVisible())
    end
    local function refreshPreview()
        preview:SetShown(editor:IsShown() and (drag ~= nil or not card or not card:IsVisible()))
    end
    local function refreshEditor(enteringCombat)
        drag = nil
        editor:SetScript("OnUpdate", nil)
        place(editor, layout)
        editor:SetShown(editingRequested() and not enteringCombat and not InCombatLockdown())
        refreshPreview()
    end
    if card then
        local function cardVisibilityChanged()
            editHidden = false
            refreshEditor()
        end
        card:HookScript("OnShow", cardVisibilityChanged)
        card:HookScript("OnHide", cardVisibilityChanged)
    end

    local function sampleDrag()
        local x, y = cursor()
        local dx, dy = x - drag.x, y - drag.y
        if drag.resize then
            rect.width, rect.height = layout.width + dx, layout.height - dy
            ns.ClampLayout(rect, layout)
            -- Preserve the upper-left corner while expanding down and right.
            rect.x = layout.x + (rect.width - layout.width) / 2
            rect.y = layout.y - (rect.height - layout.height) / 2
        else
            rect.x, rect.y = layout.x + dx, layout.y + dy
        end
        ns.ClampLayout(rect)
    end

    local function finishDrag()
        if not drag then return end
        if not InCombatLockdown() then
            sampleDrag()
            layout.x, layout.y = rect.x, rect.y
            layout.width, layout.height = rect.width, rect.height
            applyLayout()
        end
        refreshEditor()
    end

    local function beginDrag(control, button)
        if button ~= "LeftButton" or layout.locked or InCombatLockdown() then return end
        local x, y = cursor()
        drag = { x = x, y = y, resize = control == grip }
        rect.x, rect.y = layout.x, layout.y
        rect.width, rect.height = layout.width, layout.height
        preview:Show()
        editor:SetScript("OnUpdate", function()
            if InCombatLockdown() then
                refreshEditor()
            elseif not IsMouseButtonDown("LeftButton") then
                finishDrag()
            else
                sampleDrag()
                place(editor, rect)
            end
        end)
    end
    local function release(_, button)
        if button == "LeftButton" then finishDrag() end
    end
    move:HookScript("OnMouseDown", beginDrag)
    move:HookScript("OnMouseUp", release)
    grip:SetScript("OnMouseDown", beginDrag)
    grip:SetScript("OnMouseUp", release)

    local function setLocked(locked)
        layout.locked = locked
        editHidden = not locked and not cardVisible()
        refreshEditor()
        if ns.RefreshOptions then ns.RefreshOptions() end
        if not locked and InCombatLockdown() then
            print("FollowTank — " .. T("EDIT_AFTER_COMBAT"))
        end
    end
    lock:SetScript("OnClick", function() setLocked(true) end)

    local function reset()
        layout.x, layout.y, layout.width, layout.height = nil, nil, nil, nil
        ns.ClampLayout(layout)
        if InCombatLockdown() then
            -- Core reapplies the saved layout when combat ends.
            print("FollowTank — " .. T("RESET_AFTER_COMBAT"))
        else
            applyLayout()
        end
        refreshEditor()
    end
    SLASH_FOLLOWTANK1, SLASH_FOLLOWTANK2 = "/ft", "/followtank"
    SlashCmdList.FOLLOWTANK = function(text)
        local input = strtrim(text)
        local verb, name = input:match("^(%S+)%s+(.+)$")
        if verb and verb:lower() == "auto" then
            -- Saved full names are case-sensitive and keep their accents.
            if not ns.SetRoleChoice(name, "AUTO") then
                print("FollowTank — " .. T("COMMAND_HELP"))
            end
            return
        end
        local command = input:gsub("é", "e"):gsub("É", "e"):lower()
        if command == "" then
            setLocked(editingRequested())
        elseif command == "verrouiller" or command == "lock" then
            setLocked(true)
        elseif command == "deverrouiller" or command == "unlock" then
            setLocked(false)
        elseif command == "reinitialiser" or command == "reset" then
            reset()
        elseif command == "auto" then
            ns.ClearTankChoice()
        else
            print("FollowTank — " .. T("COMMAND_HELP"))
        end
    end

    editor:RegisterEvent("PLAYER_REGEN_DISABLED")
    editor:RegisterEvent("PLAYER_REGEN_ENABLED")
    editor:RegisterEvent("GROUP_ROSTER_UPDATE")
    editor:RegisterEvent("UI_SCALE_CHANGED")
    editor:RegisterEvent("DISPLAY_SIZE_CHANGED")
    editor:SetScript("OnEvent", function(_, event)
        if event == "GROUP_ROSTER_UPDATE" then
            if grouped == IsInGroup() then return end
            grouped = IsInGroup()
            editHidden = false
        elseif event == "UI_SCALE_CHANGED" or event == "DISPLAY_SIZE_CHANGED" then
            ns.ClampLayout(layout)
        end
        -- Lockdown starts after PLAYER_REGEN_DISABLED: InCombatLockdown() is still false.
        refreshEditor(event == "PLAYER_REGEN_DISABLED")
    end)
    refreshEditor()
    return setLocked, reset, preview
end
