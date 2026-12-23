local _, ns = ...

local MAX_REPAIRS = 200

local merchantCost, merchantMoney -- repair bill and balance seen at the vendor
local atMerchant, usedGuild = false, false

local function Money(copper)
    local g = math.floor(copper / 10000)
    local s = math.floor(copper % 10000 / 100)
    local c = copper % 100
    local text = "|cffeda55f" .. c .. "c|r"
    if g > 0 or s > 0 then text = "|cffc7c7cf" .. s .. "s|r " .. text end
    if g > 0 then text = "|cffffd700" .. g .. "g|r " .. text end
    return text
end

-- The repair bill going down without money coming in means we just repaired
-- (selling a damaged item also lowers the bill, but it brings money in)
local function CheckRepair()
    if not atMerchant then return end
    local cost, money = GetRepairAllCost(), GetMoney()
    if merchantCost and cost < merchantCost and money <= merchantMoney then
        local paid = merchantCost - cost
        local guild = usedGuild and money == merchantMoney
        table.insert(DidYouRepairDB.repairs, 1, { time = time(), cost = paid, guild = guild })
        DidYouRepairDB.repairs[MAX_REPAIRS + 1] = nil
        if not guild then
            DidYouRepairDB.totalSpent = DidYouRepairDB.totalSpent + paid
        end
    end
    merchantCost, merchantMoney = cost, money
end

---------------------------------------------------------------- Window

local window, content, body

-- Own gold spent since a given timestamp (guild repairs cost you nothing)
local function SpentSince(since)
    local sum = 0
    for _, r in ipairs(DidYouRepairDB.repairs) do
        if r.time >= since and not r.guild then sum = sum + r.cost end
    end
    return sum
end

local function BuildText()
    local now = date("*t")
    local midnight = time() - (now.hour * 3600 + now.min * 60 + now.sec)
    local lines = {
        "Today:  " .. Money(SpentSince(midnight)),
        "Last 7 days:  " .. Money(SpentSince(time() - 7 * 86400)),
        "All time:  " .. Money(DidYouRepairDB.totalSpent),
        " ",
        "|cffffd100Last repairs|r",
    }
    if #DidYouRepairDB.repairs == 0 then
        lines[#lines + 1] = "No repair recorded yet."
    end
    for _, r in ipairs(DidYouRepairDB.repairs) do
        lines[#lines + 1] = date("%d/%m %H:%M", r.time) .. "   " .. Money(r.cost)
            .. (r.guild and "  |cff40ff40(guild)|r" or "")
    end
    return table.concat(lines, "\n")
end

local function CreateWindow()
    window = CreateFrame("Frame", "DidYouRepairHistory", UIParent, "BackdropTemplate")
    window:SetSize(360, 400)
    window:SetPoint("CENTER")
    window:SetFrameStrata("DIALOG")
    window:SetBackdrop({
        bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background-Dark",
        edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
        tile = true, tileSize = 32, edgeSize = 32,
        insets = { left = 8, right = 8, top = 8, bottom = 8 },
    })
    window:SetMovable(true)
    window:EnableMouse(true)
    window:RegisterForDrag("LeftButton")
    window:SetScript("OnDragStart", window.StartMoving)
    window:SetScript("OnDragStop", window.StopMovingOrSizing)

    local title = window:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    title:SetPoint("TOP", 0, -16)
    title:SetText("Repair costs")

    CreateFrame("Button", nil, window, "UIPanelCloseButton"):SetPoint("TOPRIGHT", -4, -4)

    local scroll = CreateFrame("ScrollFrame", nil, window, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", 18, -44)
    scroll:SetPoint("BOTTOMRIGHT", -36, 16)

    content = CreateFrame("Frame", nil, scroll)
    content:SetSize(300, 10)
    scroll:SetScrollChild(content)

    body = content:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    body:SetPoint("TOPLEFT")
    body:SetWidth(300)
    body:SetJustifyH("LEFT")
    body:SetSpacing(3)

    table.insert(UISpecialFrames, "DidYouRepairHistory") -- Escape closes it
    window:Hide()
end

local function InitDB()
    DidYouRepairDB.repairs = DidYouRepairDB.repairs or {}
    DidYouRepairDB.totalSpent = DidYouRepairDB.totalSpent or 0
end

function ns.ToggleHistory()
    InitDB()
    if not window then CreateWindow() end
    if window:IsShown() then
        window:Hide()
        return
    end
    body:SetText(BuildText())
    content:SetHeight(body:GetStringHeight() + 10)
    window:Show()
end

---------------------------------------------------------------- Events

local events = CreateFrame("Frame")
for _, event in ipairs({ "PLAYER_MONEY", "MERCHANT_SHOW", "MERCHANT_UPDATE",
    "MERCHANT_CLOSED", "UPDATE_INVENTORY_DURABILITY" }) do
    events:RegisterEvent(event)
end

events:SetScript("OnEvent", function(_, event)
    if not DidYouRepairDB then return end
    InitDB()

    if event == "MERCHANT_SHOW" then
        atMerchant, usedGuild = true, false
        merchantCost, merchantMoney = GetRepairAllCost(), GetMoney()
    elseif event == "MERCHANT_CLOSED" then
        atMerchant, merchantCost = false, nil
    else
        CheckRepair()
    end
end)

hooksecurefunc("RepairAllItems", function(guildBank)
    if guildBank then usedGuild = true end
end)
