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
local active = packs.enUS
local detected
local listeners = {}

function ns.T(key)
    return active[key] or packs.enUS[key]
end

function ns.GetLanguage()
    return FollowTankCharacterDB.language
end

local function selectPack(choice)
    if choice == "auto" then choice = detected end
    active = packs[choice] or packs.enUS
end

function ns.InitializeLanguage()
    -- SavedVariables are available at PLAYER_LOGIN. Upgrades start in auto
    -- mode and keep the existing account-wide frame geometry.
    if type(FollowTankCharacterDB) ~= "table" then FollowTankCharacterDB = {} end
    local ok, locale = pcall(GetLocale)
    detected = nil
    if ok and not issecretvalue(locale) and type(locale) == "string" and packs[locale] then
        detected = locale
    end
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
