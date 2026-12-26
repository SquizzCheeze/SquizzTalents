-- Minimap button (V1.5, Xeptor's suggestion; written from scratch, no library):
--   left-click   open/close the loadout window
--   right-click  open the settings
--   drag         move it around the minimap edge (angle saved account-wide)
--   tooltip      the build that is active right now
-- The icon is the active build's icon, else the spec's. Hidden with the
-- `minimapButton` setting (Settings.lua).
local _, ns = ...
local L = ns.L

local Minimap_ = {}
ns.Minimap = Minimap_

local RADIUS = 80
local button

local function Place(angle)
    local r = math.rad(angle)
    button:ClearAllPoints()
    button:SetPoint("CENTER", Minimap, "CENTER", math.cos(r) * RADIUS, math.sin(r) * RADIUS)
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

function Minimap_.Refresh()
    if not button then return end
    local e = ActiveEntry()
    ns.Style.SetIcon(button.icon, (e and e.icon) or ns.Sources.GetSpecIcon(ns.Sources.GetCurrentSpecID()))
end

local function ShowTooltip(self)
    GameTooltip:SetOwner(self, "ANCHOR_LEFT")
    GameTooltip:AddLine("Squizz" .. ns.Style.AccentCode() .. "Talents|r")
    local specID = ns.Sources.GetCurrentSpecID()
    local specName = specID and select(2, GetSpecializationInfoForSpecID(specID))
    local e = ActiveEntry()
    if e then
        GameTooltip:AddDoubleLine(L["Active build:"], e.name, 0.8, 0.8, 0.8, 1, 1, 1)
    else
        GameTooltip:AddDoubleLine(L["Active build:"], L["not saved"], 0.8, 0.8, 0.8, 0.6, 0.6, 0.6)
    end
    if specName then
        GameTooltip:AddDoubleLine(L["Specialization:"], specName, 0.8, 0.8, 0.8, 1, 1, 1)
    end
    GameTooltip:AddLine(" ")
    GameTooltip:AddLine(L["|cffccccccLeft-click:|r open or close the loadout window"], 0.8, 0.8, 0.8)
    GameTooltip:AddLine(L["|cffccccccRight-click:|r settings"], 0.8, 0.8, 0.8)
    GameTooltip:AddLine(L["|cffccccccDrag:|r move this button"], 0.8, 0.8, 0.8)
    GameTooltip:Show()
end

local function Create()
    button = CreateFrame("Button", "SquizzTalentsMinimapButton", Minimap)
    button:SetSize(31, 31)
    button:SetFrameStrata("MEDIUM")
    button:SetFrameLevel(8)
    button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    button:RegisterForDrag("LeftButton")
    button:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")

    local bg = button:CreateTexture(nil, "BACKGROUND")
    bg:SetSize(26, 26)
    bg:SetPoint("CENTER")
    bg:SetColorTexture(0, 0, 0, 0.6)

    local icon = button:CreateTexture(nil, "ARTWORK")
    icon:SetSize(18, 18)
    icon:SetPoint("CENTER")
    button.icon = icon

    local border = button:CreateTexture(nil, "OVERLAY")
    border:SetSize(53, 53)
    border:SetPoint("TOPLEFT")
    border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")

    local mask = button:CreateMaskTexture()
    mask:SetTexture("Interface\\CHARACTERFRAME\\TempPortraitAlphaMask")
    mask:SetSize(18, 18)
    mask:SetPoint("CENTER", icon)
    icon:AddMaskTexture(mask)
    bg:AddMaskTexture(mask)

    button:SetScript("OnDragStart", function(self)
        self:SetScript("OnUpdate", function()
            local mx, my = Minimap:GetCenter()
            local cx, cy = GetCursorPosition()
            local scale = Minimap:GetEffectiveScale()
            local angle = math.deg(math.atan2(cy / scale - my, cx / scale - mx))
            ns.Store.SetSetting("minimapAngle", angle)
            Place(angle)
        end)
    end)
    button:SetScript("OnDragStop", function(self) self:SetScript("OnUpdate", nil) end)

    button:SetScript("OnClick", function(_, which)
        if which == "RightButton" then ns.Settings.Open() else ns.UI.Toggle() end
    end)
    button:SetScript("OnEnter", ShowTooltip)
    button:SetScript("OnLeave", function() GameTooltip:Hide() end)

    Place(ns.Store.Setting("minimapAngle") or 200)
    Minimap_.Refresh()
end

function Minimap_.SetShown(on)
    ns.Store.SetSetting("minimapButton", on)
    if on and not button then Create() end
    if button then button:SetShown(on) end
end

ns.On("PLAYER_LOGIN", function()
    if ns.Store.Setting("minimapButton") ~= false then Create() end
end)

-- The icon follows the active build. A commit can land in combat, so the
-- refresh waits until it is over (the build list reads talent data).
local function Soon() ns.RunOutOfCombat("minimapIcon", Minimap_.Refresh) end
ns.On("TRAIT_CONFIG_UPDATED", Soon)
ns.On("ACTIVE_PLAYER_SPECIALIZATION_CHANGED", Soon)
ns.On("TRAIT_CONFIG_LIST_UPDATED", Soon)
