local _, ns = ...

ns.languageChoices = {
    { value = "auto" },
    { value = "enUS", label = "English (US)" },
    { value = "enGB", label = "English (UK)" },
    { value = "frFR", label = "Français" },
    { value = "deDE", label = "Deutsch" },
    { value = "itIT", label = "Italiano" },
    { value = "esES", label = "Español (España)" },
    { value = "esMX", label = "Español (Latinoamérica)" },
    { value = "ptBR", label = "Português (Brasil)" },
    { value = "ruRU", label = "Русский" },
    { value = "koKR", label = "한국어" },
    { value = "zhCN", label = "简体中文" },
    { value = "zhTW", label = "繁體中文" },
}

local packs = ns.translations
local active
local ok, locale = pcall(GetLocale)
local detected = ok and not issecretvalue(locale) and type(locale) == "string" and packs[locale] and locale
local listeners = {}
ns.targetBinding = "CLICK FollowTankTargetButton:LeftButton"
BINDING_HEADER_FOLLOWTANK = "FollowTank"

function ns.T(key)
    return active[key] or packs.enUS[key]
end

function ns.GetLanguage()
    return FollowTankCharacterDB.language
end

local function selectPack(choice)
    if choice == "auto" then choice = detected end
    active = packs[choice] or packs.enUS
    _G["BINDING_NAME_" .. ns.targetBinding] = ns.T("TARGET_TANK_ENEMY")
end
-- WoW can index addon bindings before PLAYER_LOGIN loads our language preference.
selectPack("auto")

function ns.InitializeLanguage()
    -- SavedVariables are available at PLAYER_LOGIN. Upgrades start in auto
    -- mode and keep the existing account-wide frame geometry.
    if type(FollowTankCharacterDB) ~= "table" then FollowTankCharacterDB = {} end
    local choice = FollowTankCharacterDB.language
    if type(choice) ~= "string" or (choice ~= "auto" and not packs[choice]) then
        choice = "auto"
    end
    FollowTankCharacterDB.language = choice
    selectPack(choice)
end

function ns.GetAutoLanguageLabel()
    for _, entry in ipairs(ns.languageChoices) do
        if entry.value == detected then
            return string.format(ns.T("LANG_AUTO_DETECTED"), entry.label)
        end
    end
    return ns.T("LANG_AUTO_FALLBACK")
end

function ns.OnLanguageChanged(callback)
    listeners[#listeners + 1] = callback
end

function ns.SetLanguage(choice)
    if type(choice) ~= "string" or (choice ~= "auto" and not packs[choice]) then return end
    if choice == ns.GetLanguage() then return end
    FollowTankCharacterDB.language = choice
    selectPack(choice)
    for _, update in ipairs(listeners) do update() end
end
