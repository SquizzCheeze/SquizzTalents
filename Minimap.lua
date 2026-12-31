-- Minimap button (V1.5, Xeptor's suggestion), on LibDBIcon-1.0 (Libs/) since
-- 2026-12-31: a hand-made button showed in Leatrix Plus's minimap bag as a
-- blank "custom button", and LibDBIcon is what every minimap button bag
-- collects.
--   left-click   open/close the loadout window
--   right-click  open the settings
--   drag         move it around the minimap edge (LibDBIcon saves it)
--   tooltip      the build that is active right now
-- The icon is the active build's icon, else the spec's. Hidden with the
-- `minimapButton` setting (Settings.lua). LibDBIcon keeps its own table,
-- settings.minimapIcon = { hide, minimapPos }; the hand-made button's
-- minimapAngle carries over into it once.
local _, ns = ...
local L = ns.L

local Minimap_ = {}
ns.Minimap = Minimap_

local NAME = "SquizzTalents"
local LDB = LibStub and LibStub("LibDataBroker-1.1", true)
local DBIcon = LibStub and LibStub("LibDBIcon-1.0", true)
local launcher
local registered = false

local function IconDB()
    local t = ns.Store.Setting("minimapIcon")
    if type(t) ~= "table" then
        t = { minimapPos = ns.Store.Setting("minimapAngle") or 200 }
        ns.Store.SetSetting("minimapIcon", t)
    end
    t.hide = ns.Store.Setting("minimapButton") == false
    return t
end

-- The active entry for the current spec, or nil (an unsaved build).
local function ActiveEntry()
    local list = ns.Sources.GetList()
    local ok = pcall(ns.Sources.Annotate, list)
    if not ok then return nil end
    for _, e in ipairs(list) do
        if e.isActive then return e end
    end
    return nil
end

-- A broker icon is a texture path or file ID; an atlas icon (an "atlas:"
-- build icon) cannot be one, so those show the spec's icon instead.
function Minimap_.Refresh()
    if not launcher then return end
    local e = ActiveEntry()
    local icon = e and e.icon
    if type(icon) == "string" and icon:sub(1, 6) == "atlas:" then icon = nil end
    launcher.icon = icon or ns.Sources.GetSpecIcon(ns.Sources.GetCurrentSpecID()) or 134400
end

local function FillTooltip(tt)
    tt:AddLine("Squizz" .. ns.Style.AccentCode() .. "Talents|r")
    local specID = ns.Sources.GetCurrentSpecID()
    local specName = specID and select(2, GetSpecializationInfoForSpecID(specID))
    local e = ActiveEntry()
    if e then
        tt:AddDoubleLine(L["Active build:"], e.name, 0.8, 0.8, 0.8, 1, 1, 1)
    else
        tt:AddDoubleLine(L["Active build:"], L["not saved"], 0.8, 0.8, 0.8, 0.6, 0.6, 0.6)
    end
    if specName then
        tt:AddDoubleLine(L["Specialization:"], specName, 0.8, 0.8, 0.8, 1, 1, 1)
    end
    tt:AddLine(" ")
    tt:AddLine(L["|cffccccccLeft-click:|r open or close the loadout window"], 0.8, 0.8, 0.8)
    tt:AddLine(L["|cffccccccRight-click:|r settings"], 0.8, 0.8, 0.8)
    tt:AddLine(L["|cffccccccDrag:|r move this button"], 0.8, 0.8, 0.8)
end

local function Register()
    if registered or not (LDB and DBIcon) then return end
    launcher = LDB:NewDataObject(NAME, {
        type = "launcher",
        label = "SquizzTalents",
        icon = 134400,
        iconCoords = { 0.08, 0.92, 0.08, 0.92 },
        OnClick = function(_, which)
            if which == "RightButton" then ns.Settings.Open() else ns.UI.Toggle() end
        end,
        OnTooltipShow = FillTooltip,
    })
    if not launcher then return end
    registered = true
    DBIcon:Register(NAME, launcher, IconDB())
    Minimap_.Refresh()
end

function Minimap_.SetShown(on)
    ns.Store.SetSetting("minimapButton", on)
    if not registered then Register() end
    if not DBIcon then return end
    IconDB().hide = not on
    if on then DBIcon:Show(NAME) else DBIcon:Hide(NAME) end
end

ns.On("PLAYER_LOGIN", Register)

-- The icon follows the active build. A commit can land in combat, so the
-- refresh waits until it is over (the build list reads talent data).
local function Soon() ns.RunOutOfCombat("minimapIcon", Minimap_.Refresh) end
ns.On("TRAIT_CONFIG_UPDATED", Soon)
ns.On("ACTIVE_PLAYER_SPECIALIZATION_CHANGED", Soon)
ns.On("TRAIT_CONFIG_LIST_UPDATED", Soon)
