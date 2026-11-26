-- From the repository root: lua tests/settings.lua (Lua 5.1).
local client
function GetLocale() return client end
function issecretvalue() return false end

local function start(locale, character)
    -- Each call represents a fresh addon load with this character's saved data.
    client, FollowTankCharacterDB = locale, character
    local ns = {}
    assert(loadfile("Translations.lua"))("FollowTank", ns)
    assert(loadfile("Localization.lua"))("FollowTank", ns)
    ns.InitializeLanguage()
    return ns
end

local toc = assert(io.open("FollowTank.toc"))
local metadata = toc:read("*a"):gsub("\r", "")
toc:close()
assert(metadata:find("## SavedVariables: FollowTankDB\n", 1, true))
assert(metadata:find("## SavedVariablesPerCharacter: FollowTankCharacterDB\n", 1, true))

local codes = { "enUS", "enGB", "frFR", "deDE", "itIT", "esES", "esMX",
    "ptBR", "ruRU", "koKR", "zhCN", "zhTW" }
-- A native tank excluded by the player's manual choices also reaches NO_TANK.
local noTankMeaning = {
    enUS = "to follow", enGB = "to follow", frFR = "à suivre", deDE = "verfügbar",
    itIT = "da seguire", esES = "seguir", esMX = "seguir", ptBR = "para seguir",
    ruRU = "отслеживания", koKR = "추적할", zhCN = "可追踪", zhTW = "可追蹤",
}
local signatures = { HEALTH_PERCENT = "%.0f %%", THREAT_PERCENT = "%.0f %%",
    LANG_AUTO_DETECTED = "%s", WAITING_FOR_TANK = "%s" }
local function checkFormat(value, key, code)
    local tokens = {}
    local plain = value:gsub("%%([.%d]*[%%a-zA-Z])", function(spec)
        tokens[#tokens + 1] = "%" .. spec
        return ""
    end)
    assert(not plain:find("%", 1, true) and table.concat(tokens, " ") == (signatures[key] or ""),
        code .. ": invalid format in " .. key)
end
for _, code in ipairs(codes) do
    local ns = start(code, nil)
    assert(ns.GetLanguage() == "auto")
    local pack = assert(ns.translations[code], code)
    for key in pairs(ns.translations.enUS) do
        assert(type(pack[key]) == "string" and pack[key] ~= "", code .. ": missing " .. key)
        checkFormat(pack[key], key, code)
        assert(ns.T(key) == pack[key], code .. ": auto detection failed for " .. key)
    end
    assert(pack.NO_TANK:find(noTankMeaning[code], 1, true), code .. ": ambiguous missing tank status")
    if code == "koKR" or code == "zhTW" then
        local notes = assert(metadata:match("## Notes%-" .. code .. ": ([^\n]+)"))
        assert(notes:find(pack.ROLE_TANK, 1, true) and notes:find(pack.ROLE_HEALER, 1, true),
            code .. ": role names differ between the TOC and the menu")
    end
    for _, key in ipairs({ "HEALTH_PERCENT", "THREAT_PERCENT" }) do
        local rendered = ns.T(key):format(67)
        assert(rendered:find("67", 1, true) and rendered:find("%", 1, true), code .. ": " .. key)
    end
    for _, key in ipairs({ "STANDBY_SOLO", "CHECKING_TANK", "OPEN_OPTIONS", "OPTIONS_AFTER_COMBAT",
        "SETTINGS_MARKER_SIZE", "RESET_ROLE_MENU", "RESET_ROLE_HINT", "NO_SAVED_ROLES", "SAVED_GROUP", "SAVED_OTHERS" }) do
        assert(type(pack[key]) == "string" and not pack[key]:find("%", 1, true), code .. ": " .. key)
    end
    local sizeLabels = {}
    for _, key in ipairs({ "MARKER_SIZE_SMALL", "MARKER_SIZE_MEDIUM", "MARKER_SIZE_LARGE" }) do
        local label = assert(pack[key], code .. ": " .. key)
        assert(label ~= "" and not label:find("%", 1, true) and not sizeLabels[label], code .. ": " .. key)
        sizeLabels[label] = true
    end
    assert(ns.T("LANG_AUTO_DETECTED"):format("XYZ"):find("XYZ", 1, true))
end

local ns = start("frFR", nil)
assert(ns.T("NO_TANK") == "Aucun tank à suivre")
assert(ns.T("CHECKING_TANK") == "Vérification du tank…" and ns.translations.enUS.CHECKING_TANK == "Checking tank…")
assert(ns.T("STANDBY_SOLO") == "En attente d’un groupe")
assert(ns.T("OPEN_OPTIONS") == "Options de FollowTank")
assert(ns.T("RESET_ROLE_MENU") == "Remettre en automatique")
assert(ns.T("RESET_ROLE_HINT") == "Clic droit pour remettre un personnage en automatique")
assert(ns.T("OPTIONS_AFTER_COMBAT") == "Les options s’ouvriront à la fin du combat.")
assert(ns.T("SETTINGS_MARKER_SIZE") == "Taille des repères du tank et du heal")
assert(ns.T("MARKER_SIZE_SMALL") == "Petit" and ns.T("MARKER_SIZE_MEDIUM") == "Moyen")
assert(ns.T("MARKER_SIZE_LARGE") == "Grand")
local choices = {}
assert(#ns.languageChoices == #codes + 1 and ns.languageChoices[1].value == "auto")
for _, entry in ipairs(ns.languageChoices) do
    assert(not choices[entry.value], "Repeated language option")
    choices[entry.value] = entry.label or entry.value
end
for _, code in ipairs(codes) do assert(choices[code] and choices[code] ~= code, code) end
assert(ns.GetAutoLanguageLabel():find(choices.frFR, 1, true))

local lastTitle
ns.OnLanguageChanged(function() lastTitle = ns.T("TITLE") end)
ns.SetLanguage("deDE")
assert(ns.T("STANDBY_SOLO") == "Warten auf eine Gruppe" and ns.T("WAITING_FOR_TANK"):format("Alex") == "Warten auf Alex")
assert(lastTitle == ns.translations.deDE.TITLE and ns.GetLanguage() == "deDE")
local characterA = FollowTankCharacterDB
assert(characterA.language == "deDE")
ns = start("frFR", characterA)
assert(ns.T("TITLE") == ns.translations.deDE.TITLE)
ns = start("frFR", nil) -- a second character on the same client
assert(ns.GetLanguage() == "auto" and ns.T("TITLE") == ns.translations.frFR.TITLE)
assert(characterA.language == "deDE")

ns.translations.frFR.ENEMY = nil
assert(ns.T("ENEMY") == ns.translations.enUS.ENEMY)
ns = start("unsupported", { language = "retired-code" })
assert(ns.GetLanguage() == "auto" and ns.T("TITLE") == ns.translations.enUS.TITLE)
assert(ns.GetAutoLanguageLabel() == ns.translations.enUS.LANG_AUTO_FALLBACK)
ns = start(nil, nil)
assert(ns.T("TITLE") == ns.translations.enUS.TITLE)
print("OK: 12 locale packs, format strings, automatic detection, live change, character preference and fallback")
