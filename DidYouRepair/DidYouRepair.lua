local ADDON_NAME, ns = ...

local TEXTURE = "Interface\\Durability\\UI-Durability-Icons"
local ALERT_COOLDOWN = 60 -- seconds between two alerts
local DEFAULTS = {
    showArmor = true,        -- armor window (also toggled by the minimap button)
    hideBlizzard = true,     -- hide the default yellow/red figure
    locked = false,
    showMinimap = true,
    minimapAngle = 200,
    alertRaidGroup = true,   -- when you join a raid group
    alertRaidInstance = true,-- when you enter a raid instance
    alertDungeon = false,    -- when you enter a dungeon
    alertReadyCheck = false, -- on ready check
    alertSound = true,
    threshold = 50,          -- alert only if durability is BELOW this percentage
}

-- Green -> red gradient: { percentage, r, g, b }
local STOPS = {
    { 0.00, 0.93, 0.07, 0.07 },
    { 0.20, 1.00, 0.35, 0.05 },
    { 0.40, 1.00, 0.60, 0.05 },
    { 0.60, 1.00, 0.85, 0.10 },
    { 0.80, 0.65, 0.95, 0.10 },
    { 1.00, 0.10, 0.90, 0.20 },
}

local function ColorFor(pct)
    pct = math.max(0, math.min(1, pct))
    for i = 2, #STOPS do
        local a, b = STOPS[i - 1], STOPS[i]
        if pct <= b[1] then
            local t = (pct - a[1]) / (b[1] - a[1])
            return a[2] + (b[2] - a[2]) * t, a[3] + (b[3] - a[3]) * t, a[4] + (b[4] - a[4]) * t
        end
    end
end

local function Hex(pct)
    local r, g, b = ColorFor(pct)
    return string.format("|cff%02x%02x%02x", r * 255, g * 255, b * 255)
end

local function Print(msg)
    print("|cff33ff99Did you repair ?|r " .. msg)
end

---------------------------------------------------------------- Durability

local snapshot = {} -- [slot] = { guid, current }, used to detect repairs

local function ItemGUID(slot)
    local location = ItemLocation:CreateFromEquipmentSlot(slot)
    if C_Item.DoesItemExist(location) then
        return C_Item.GetItemGUID(location)
    end
end

-- Returns: total (0-1 or nil), worst piece (0-1 or nil), per-slot detail
local function ReadDurability()
    local sumCur, sumMax, worst, slots = 0, 0, nil, {}
    local repaired = false
    for slot = 1, 19 do
        local cur, max = GetInventoryItemDurability(slot)
        if cur and max and max > 0 then
            local pct = cur / max
            slots[slot] = pct
            sumCur, sumMax = sumCur + cur, sumMax + max
            if not worst or pct < worst then worst = pct end

            -- Same item with more durability = it was repaired
            local guid, old = ItemGUID(slot), snapshot[slot]
            if old and guid and old.guid == guid and cur > old.current then
                repaired = true
            end
            snapshot[slot] = { guid = guid, current = cur }
        end
    end
    if repaired then DidYouRepairDB.lastRepair = time() end
    return sumMax > 0 and sumCur / sumMax or nil, worst, slots
end

-- Round down: 99.6% must not show as 100%
local function Percent(pct)
    return math.floor(pct * 100 + 0.0001)
end

local function Elapsed()
    local last = DidYouRepairDB.lastRepair
    if not last then return nil end
    local minutes = math.floor((time() - last) / 60)
    if minutes < 60 then
        return minutes .. " min"
    elseif minutes < 1440 then
        return string.format("%dh%02d", math.floor(minutes / 60), minutes % 60)
    end
    return string.format("%dd %dh", math.floor(minutes / 1440), math.floor(minutes % 1440 / 60))
end

---------------------------------------------------------------- Armor figure

local panel = CreateFrame("Frame", "DidYouRepairFrame", UIParent)
panel:SetSize(150, 148)
panel:SetPoint("RIGHT", UIParent, "RIGHT", -120, 0)
panel:SetMovable(true)
panel:SetClampedToScreen(true)
panel:EnableMouse(true)
panel:RegisterForDrag("LeftButton")
panel:SetScript("OnDragStart", function(self)
    if not DidYouRepairDB.locked then self:StartMoving() end
end)
panel:SetScript("OnDragStop", function(self)
    self:StopMovingOrSizing()
    local point, _, relativePoint, x, y = self:GetPoint()
    DidYouRepairDB.position = { point, relativePoint, x, y }
end)

local pieces = {}

-- Same textures and crops as Blizzard's durability figure
local function Piece(slot, w, h, left, right, top, bottom, point, relativeTo, relativePoint, x, y)
    local tex = panel:CreateTexture(nil, "ARTWORK")
    tex:SetTexture(TEXTURE)
    tex:SetSize(w, h)
    tex:SetTexCoord(left, right, top, bottom)
    tex:SetPoint(point, relativeTo, relativePoint, x, y)
    pieces[slot] = tex
    return tex
end

local head      = Piece(1,  18, 22, 0, 0.140625, 0, 0.171875, "TOP", panel, "TOP", 0, 0)
local shoulders = Piece(3,  48, 22, 0.140625, 0.515625, 0, 0.171875, "TOP", head, "BOTTOM", 0, 16)
local chest     = Piece(5,  20, 22, 0.515625, 0.6640625, 0, 0.171875, "TOP", shoulders, "TOP", 0, -7)
local wrists    = Piece(9,  44, 22, 0.6640625, 1, 0, 0.171875, "TOP", shoulders, "BOTTOM", 0, 7)
Piece(10, 42, 18, 0, 0.328125, 0.171875, 0.3046875, "TOP", wrists, "BOTTOM", 0, 15)
local waist     = Piece(6,  16, 5, 0.328125, 0.46875, 0.171875, 0.203125, "TOP", chest, "BOTTOM", 0, 6)
local legs      = Piece(7,  29, 20, 0.46875, 0.6875, 0.171875, 0.3203125, "TOP", waist, "BOTTOM", 0, 2)
Piece(8,  41, 32, 0.6875, 1, 0.171875, 0.4140625, "TOP", legs, "BOTTOM", 0, 8)
Piece(16, 20, 45, 0, 0.140625, 0.3203125, 0.6640625, "RIGHT", wrists, "LEFT", 0, -6)
local offhand   = Piece(17, 25, 31, 0.1875, 0.375, 0.3203125, 0.5546875, "LEFT", wrists, "RIGHT", 0, 10)

-- WoW Forever still has the ranged slot (bow, gun, wand)
Piece(18, 28, 38, 0.1875, 0.3984375, 0.5546875, 0.84375, "TOP", offhand, "BOTTOM", 0, 5)

local totalText = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlightLarge")
totalText:SetPoint("TOP", panel, "TOP", 0, -96)
local timeText = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
timeText:SetPoint("TOP", totalText, "BOTTOM", 0, -4)

-- The off hand can be a shield or a second weapon
local function UpdateOffhandShape()
    offhand:ClearAllPoints()
    if C_PaperDollInfo.OffhandHasWeapon() then
        offhand:SetSize(20, 45)
        offhand:SetTexCoord(0, 0.140625, 0.3203125, 0.6640625)
        offhand:SetPoint("LEFT", wrists, "RIGHT", 0, -6)
    else
        offhand:SetSize(25, 31)
        offhand:SetTexCoord(0.1875, 0.375, 0.3203125, 0.5546875)
        offhand:SetPoint("LEFT", wrists, "RIGHT", 0, 10)
    end
end

local function Refresh()
    local total, _, slots = ReadDurability()
    UpdateOffhandShape()
    for slot, tex in pairs(pieces) do
        if slots[slot] then
            local r, g, b = ColorFor(slots[slot])
            tex:SetVertexColor(r, g, b, 1)
        else
            tex:SetVertexColor(0.5, 0.5, 0.5, 0.35) -- empty or indestructible
        end
    end
    totalText:SetText(total and (Hex(total) .. Percent(total) .. "%|r") or "--")
    local elapsed = Elapsed()
    timeText:SetText(elapsed and ("Repaired " .. elapsed .. " ago") or "No repair seen yet")
end

local function ApplyBlizzardVisibility()
    if not DurabilityFrame then return end
    -- Alpha instead of Hide(): does not interfere with Edit Mode
    DurabilityFrame:SetAlpha(DidYouRepairDB.hideBlizzard and 0 or 1)
    DurabilityFrame:EnableMouse(not DidYouRepairDB.hideBlizzard)
end

---------------------------------------------------------------- Alert

local alert = CreateFrame("Frame", nil, UIParent)
alert:SetSize(900, 90)
alert:SetPoint("TOP", UIParent, "TOP", 0, -180)
alert:SetFrameStrata("HIGH")
alert:Hide()

local title = alert:CreateFontString(nil, "OVERLAY", "GameFontNormalHuge")
title:SetPoint("TOP")
title:SetFont(STANDARD_TEXT_FONT, 40, "THICKOUTLINE")
title:SetText("Did you repair ?")

local subtitle = alert:CreateFontString(nil, "OVERLAY", "GameFontHighlightLarge")
subtitle:SetPoint("TOP", title, "BOTTOM", 0, -10)
subtitle:SetFont(STANDARD_TEXT_FONT, 20, "OUTLINE")

local lastAlert = 0
local alertId = 0

local function ShowAlert(force)
    local total = ReadDurability()
    if not total then return end
    if not force then
        if Percent(total) >= DidYouRepairDB.threshold then return end
        if time() - lastAlert < ALERT_COOLDOWN then return end
        lastAlert = time()
    end

    local value = Hex(total) .. Percent(total) .. "%|r"
    local elapsed = Elapsed()
    if elapsed then
        subtitle:SetText("You didn't repair since " .. elapsed .. ", your stuff is at " .. value .. " durability")
    else
        subtitle:SetText("Your stuff is at " .. value .. " durability")
    end
    title:SetTextColor(ColorFor(total))
    alert:Show()
    if DidYouRepairDB.alertSound then PlaySound(SOUNDKIT.RAID_WARNING, "Master") end

    alertId = alertId + 1
    local id = alertId
    C_Timer.After(6, function()
        if id == alertId then alert:Hide() end
    end)
end

---------------------------------------------------------------- Minimap button

local Set, OpenOptions -- defined below

local button = CreateFrame("Button", "DidYouRepairMinimapButton", Minimap)
button:SetSize(31, 31)
button:SetFrameStrata("MEDIUM")
button:SetFrameLevel(8)
button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
button:RegisterForDrag("LeftButton")
button:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")

local icon = button:CreateTexture(nil, "BACKGROUND")
icon:SetTexture("Interface\\Icons\\Trade_BlackSmithing")
icon:SetSize(20, 20)
icon:SetPoint("TOPLEFT", 7, -5)
icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)

local border = button:CreateTexture(nil, "OVERLAY")
border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
border:SetSize(53, 53)
border:SetPoint("TOPLEFT")

local function PlaceButton()
    local angle = math.rad(DidYouRepairDB.minimapAngle)
    local radius = Minimap:GetWidth() / 2 + 6
    button:ClearAllPoints()
    button:SetPoint("CENTER", Minimap, "CENTER", math.cos(angle) * radius, math.sin(angle) * radius)
end

local function FollowCursor()
    local mx, my = Minimap:GetCenter()
    local cx, cy = GetCursorPosition()
    local scale = Minimap:GetEffectiveScale()
    DidYouRepairDB.minimapAngle = math.deg(math.atan2(cy / scale - my, cx / scale - mx))
    PlaceButton()
end

button:SetScript("OnDragStart", function(self) self:SetScript("OnUpdate", FollowCursor) end)
button:SetScript("OnDragStop", function(self) self:SetScript("OnUpdate", nil) end)
button:SetScript("OnClick", function(_, mouse)
    if IsShiftKeyDown() then
        ns.ToggleHistory()
    elseif mouse == "RightButton" then
        OpenOptions()
    else
        Set("showArmor", not DidYouRepairDB.showArmor)
    end
end)
button:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_LEFT")
    GameTooltip:AddLine("Did you repair ?")
    local total = ReadDurability()
    if total then
        GameTooltip:AddLine("Durability: " .. Hex(total) .. Percent(total) .. "%|r", 1, 1, 1)
    end
    GameTooltip:AddLine("Left-click: show / hide armor", 0.7, 0.7, 0.7)
    GameTooltip:AddLine("Right-click: options", 0.7, 0.7, 0.7)
    GameTooltip:AddLine("Shift-click: repair costs", 0.7, 0.7, 0.7)
    GameTooltip:Show()
end)
button:SetScript("OnLeave", function() GameTooltip:Hide() end)

---------------------------------------------------------------- Settings

local function ResetPosition()
    DidYouRepairDB.position = nil
    panel:ClearAllPoints()
    panel:SetPoint("RIGHT", UIParent, "RIGHT", -120, 0)
end

local function ApplySettings()
    panel:SetShown(DidYouRepairDB.showArmor)
    button:SetShown(DidYouRepairDB.showMinimap)
    PlaceButton()
    ApplyBlizzardVisibility()
end

local settings = {} -- [key] = Blizzard setting object
local category

-- Single entry point so the options window, minimap and commands stay in sync
function Set(key, value)
    if settings[key] then
        settings[key]:SetValue(value)
    else
        DidYouRepairDB[key] = value
        ApplySettings()
    end
end

function OpenOptions()
    if not category then return end
    if InCombatLockdown() then
        Print("Options can't be opened in combat.")
        return
    end
    Settings.OpenToCategory(category:GetID())
end

local function RegisterOptions()
    local layout
    category, layout = Settings.RegisterVerticalLayoutCategory("Did you repair ?")

    local function Header(text)
        layout:AddInitializer(CreateSettingsListSectionHeaderInitializer(text))
    end

    local function Proxy(key, kind, name)
        local setting = Settings.RegisterProxySetting(category, "DIDYOUREPAIR_" .. key:upper(),
            kind, name, DEFAULTS[key],
            function() return DidYouRepairDB[key] end,
            function(value) DidYouRepairDB[key] = value; ApplySettings() end)
        settings[key] = setting
        return setting
    end

    local function Checkbox(key, name, tooltip)
        Settings.CreateCheckbox(category, Proxy(key, Settings.VarType.Boolean, name), tooltip)
    end

    Header("Display")
    Checkbox("showArmor", "Show armor window", "Armor figure, total durability and time since last repair.")
    Checkbox("hideBlizzard", "Hide default armor figure", "Hides the game's own yellow/red figure.")
    Checkbox("locked", "Lock armor window", "Prevents dragging the window.")
    Checkbox("showMinimap", "Show minimap button", "Left-click shows or hides the armor, right-click opens options.")

    Header("When should the alert trigger?")
    Checkbox("alertRaidGroup", "When joining a raid group", "Your group becomes a raid, or you join one.")
    Checkbox("alertRaidInstance", "When entering a raid instance", "After the loading screen.")
    Checkbox("alertDungeon", "When entering a dungeon", "After the loading screen.")
    Checkbox("alertReadyCheck", "On ready check", "Whenever a ready check starts.")

    Header("Alert")
    local slider = Settings.CreateSliderOptions(10, 100, 5)
    slider:SetLabelFormatter(MinimalSliderWithSteppersMixin.Label.Right,
        function(value) return value .. "%" end)
    Settings.CreateSlider(category, Proxy("threshold", Settings.VarType.Number, "Alert below durability"),
        slider, "No alert if your durability is at or above this value.")
    Checkbox("alertSound", "Play a sound", "Raid warning sound.")
    layout:AddInitializer(CreateSettingsButtonInitializer("Preview", "Test alert",
        function() ShowAlert(true) end, "Shows the alert now.", true))
    layout:AddInitializer(CreateSettingsButtonInitializer("Armor window", "Reset position",
        ResetPosition, "Puts the window back to its default place.", true))

    layout:AddInitializer(CreateSettingsButtonInitializer("Repair costs", "Open history",
        function() ns.ToggleHistory() end, "What each repair cost you, with totals.", true))

    Settings.RegisterAddOnCategory(category)
end

---------------------------------------------------------------- Events

local wasInRaid = false

panel:RegisterEvent("ADDON_LOADED")
panel:RegisterEvent("PLAYER_ENTERING_WORLD")
panel:RegisterEvent("GROUP_ROSTER_UPDATE")
panel:RegisterEvent("READY_CHECK")
panel:RegisterEvent("UPDATE_INVENTORY_DURABILITY")
panel:RegisterEvent("UPDATE_INVENTORY_ALERTS")
panel:RegisterEvent("PLAYER_EQUIPMENT_CHANGED")

panel:SetScript("OnEvent", function(self, event, arg1, arg2)
    if event == "ADDON_LOADED" then
        if arg1 ~= ADDON_NAME then return end
        DidYouRepairDB = DidYouRepairDB or {}
        -- 1.1.1: the default went from 100 to 50; move players still on the old default
        if not DidYouRepairDB.thresholdMigrated then
            if DidYouRepairDB.threshold == 100 then DidYouRepairDB.threshold = nil end
            DidYouRepairDB.thresholdMigrated = true
        end
        for key, value in pairs(DEFAULTS) do
            if DidYouRepairDB[key] == nil then DidYouRepairDB[key] = value end
        end
        DidYouRepairDB.threshold = math.max(10, math.min(100, DidYouRepairDB.threshold))
        local p = DidYouRepairDB.position
        if p then
            self:ClearAllPoints()
            self:SetPoint(p[1], UIParent, p[2], p[3], p[4])
        end
        RegisterOptions()
        ApplySettings()
        C_Timer.NewTicker(15, Refresh) -- keeps the timer moving
        return
    end

    if not DidYouRepairDB then return end

    if event == "PLAYER_ENTERING_WORLD" then
        local isLogin, isReload = arg1, arg2
        if isLogin or isReload then wasInRaid = IsInRaid() end
        ApplyBlizzardVisibility()
        Refresh()
        local _, instanceType = IsInInstance()
        local wanted = (instanceType == "raid" and DidYouRepairDB.alertRaidInstance)
            or (instanceType == "party" and DidYouRepairDB.alertDungeon)
        if wanted and not isReload then
            -- Short delay: the loading screen has just ended
            C_Timer.After(3, function() ShowAlert() end)
        end
    elseif event == "GROUP_ROSTER_UPDATE" then
        local inRaid = IsInRaid()
        if inRaid and not wasInRaid and DidYouRepairDB.alertRaidGroup then ShowAlert() end
        wasInRaid = inRaid
    elseif event == "READY_CHECK" then
        if DidYouRepairDB.alertReadyCheck then ShowAlert() end
    else
        Refresh()
    end
end)

---------------------------------------------------------------- Commands

SLASH_DIDYOUREPAIR1 = "/dyr"
SlashCmdList.DIDYOUREPAIR = function(input)
    local command, value = strsplit(" ", strtrim(input or ""):lower(), 2)
    if command == "" or command == "options" then
        OpenOptions()
    elseif command == "history" then
        ns.ToggleHistory()
    elseif command == "test" then
        ShowAlert(true)
    elseif command == "toggle" then
        Set("showArmor", not DidYouRepairDB.showArmor)
    elseif command == "lock" then
        Set("locked", not DidYouRepairDB.locked)
    elseif command == "blizz" then
        Set("hideBlizzard", not DidYouRepairDB.hideBlizzard)
    elseif command == "minimap" then
        Set("showMinimap", not DidYouRepairDB.showMinimap)
    elseif command == "reset" then
        ResetPosition()
    elseif command == "threshold" and tonumber(value) then
        Set("threshold", math.max(10, math.min(100, tonumber(value))))
        Print("Alert below " .. DidYouRepairDB.threshold .. "% durability.")
    else
        Print("/dyr (options) | history | test | toggle | lock | reset | blizz | minimap | threshold <10-100>")
    end
end
