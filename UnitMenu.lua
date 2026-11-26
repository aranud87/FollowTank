local _, ns = ...

local function addRoleMenu(_, root, context)
    if type(context) ~= "table" or not canaccesstable(context) then return end
    local unit = context.unit
    if type(unit) ~= "string" or issecretvalue(unit) or unit == "" then return end

    local key = ns.GetMemberKey(unit)
    if not key then return end

    local function isSelected(choice)
        return ns.GetRoleChoice(key) == choice
    end
    local function selectRole(choice)
        -- A target, focus or roster slot may change while the menu is open.
        if ns.GetMemberKey(unit) == key then
            ns.SetRoleChoice(key, choice)
        end
    end

    root:QueueDivider()
    local submenu = root:CreateButton("FollowTank")
    submenu:CreateRadio(ns.T("ROLE_AUTO"), isSelected, selectRole, "AUTO")
    submenu:CreateRadio(ns.T("ROLE_TANK"), isSelected, selectRole, "TANK")
    submenu:CreateRadio(ns.T("ROLE_HEALER"), isSelected, selectRole, "HEALER")
    submenu:CreateRadio(ns.T("ROLE_DAMAGER"), isSelected, selectRole, "DAMAGER")
end

function ns.RegisterUnitMenus()
    for _, menu in ipairs({ "SELF", "PARTY", "RAID_PLAYER", "RAID", "PLAYER", "FOCUS" }) do
        Menu.ModifyMenu("MENU_UNIT_" .. menu, addRoleMenu)
    end
end
