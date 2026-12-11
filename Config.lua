-- Options window, minimap button and addon compartment entry. Built on first use.

local OAH = OpcowsAbilityHistory
local ICON = "Interface\\Icons\\INV_Misc_PocketWatch_01"
local ROW = 22
local WIDTH = 380

local config

local function Label(parent, text, font)
    local fs = parent:CreateFontString(nil, "ARTWORK", font or "GameFontNormal")
    fs:SetText(text)
    fs:SetJustifyH("LEFT")
    return fs
end

local function Tip(widget, title, text)
    widget:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(title)
        GameTooltip:AddLine(text, 1, 1, 1, true)
        GameTooltip:Show()
    end)
    widget:SetScript("OnLeave", function() GameTooltip:Hide() end)
end

local function Check(parent, text, onClick)
    local c = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
    c:SetSize(24, 24)
    c.label = Label(c, text, "GameFontHighlightSmall")
    c.label:SetPoint("LEFT", c, "RIGHT", 0, 1)
    c:SetHitRectInsets(0, -(c.label:GetStringWidth() + 4), 0, 0)
    c:SetScript("OnClick", function(self) onClick(self:GetChecked() and true or false) end)
    return c
end

local function Button(parent, text, width, onClick)
    local b = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    b:SetSize(width, 22)
    b:SetText(text)
    b:SetScript("OnClick", onClick)
    return b
end

-- a whole number box: set(n) with n in [lo, hi] on Enter or leaving it
local function Number(parent, text, lo, hi, set)
    local box = CreateFrame("EditBox", nil, parent, "InputBoxTemplate")
    box:SetSize(40, 20)
    box:SetAutoFocus(false)
    box:SetNumeric(true)
    box:SetMaxLetters(3)
    box:SetJustifyH("CENTER")
    box.label = Label(parent, text, "GameFontHighlightSmall")
    box.label:SetPoint("RIGHT", box, "LEFT", -8, 0)
    local function Apply(self)
        local n = tonumber(self:GetText())
        if n then
            set(math.max(lo, math.min(hi, math.floor(n))))
            OAH.Layout()
        end
        if config then config:Refresh() end
    end
    box:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
    box:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    box:SetScript("OnEditFocusLost", Apply)
    return box
end

-- a row of choices, one checked: set(value) on a click
local function Radios(parent, title, set)
    local row = CreateFrame("Frame", nil, parent)
    row:SetSize(WIDTH - 30, 18 + ROW)
    row.title = Label(row, title)
    row.title:SetPoint("TOPLEFT", 0, 0)
    row.buttons = {}
    function row:Fill(items, current)
        for i, item in ipairs(items) do
            local b = self.buttons[i]
            if not b then
                b = Check(self, "", function()
                    set(self.buttons[i].value)
                    OAH.Layout()
                    config:Refresh()
                end)
                b:SetPoint("TOPLEFT", (i - 1) * 80, -18)
                b:SetHitRectInsets(0, -50, 0, 0)
                self.buttons[i] = b
            end
            b.value = item[1]
            b.label:SetText(item[2])
            b:SetChecked(item[1] == current)
            b:Show()
        end
        for i = #items + 1, #self.buttons do self.buttons[i]:Hide() end
    end
    return row
end

local NAMES = { left = "Left", right = "Right", up = "Up", down = "Down" }

local function CreateConfig()
    local f = CreateFrame("Frame", "OpcowsAbilityHistoryConfig", UIParent, "BasicFrameTemplateWithInset")
    f:SetSize(WIDTH, 440)
    f:SetPoint("CENTER")
    f:SetFrameStrata("HIGH")
    f:SetToplevel(true)
    f:SetMovable(true)
    f:SetClampedToScreen(true)
    f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", f.StopMovingOrSizing)
    f:Hide()
    table.insert(UISpecialFrames, "OpcowsAbilityHistoryConfig")

    local title = f.TitleText
    if not title then
        title = f:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        title:SetPoint("TOP", 0, -5)
    end
    title:SetText("Opcow's Ability History")

    local lock = Button(f, "Unlock", 100, function() OAH.SetLocked(not OAH.DB().locked) end)
    lock:SetPoint("TOPLEFT", 16, -32)
    Tip(lock, "Unlock", "Unlocked, the spots are drawn: drag the gold one (where the newest ability "
        .. "shows) to move them all, right-click an icon to ignore its spell. Shift-click the minimap "
        .. "button does the same.")
    local test = Button(f, "Test", 100, function() OAH.Test() end)
    test:SetPoint("LEFT", lock, "RIGHT", 8, 0)
    Tip(test, "Test", "Made-up casts, one every third of a second, enough to fill every spot and push "
        .. "some off the end.")
    local clear = Button(f, "Clear", 100, function() OAH.Clear() end)
    clear:SetPoint("LEFT", test, "RIGHT", 8, 0)

    local size = Number(f, "Icon size", 12, 128, function(n) OAH.DB().size = n end)
    size:SetPoint("TOPLEFT", lock, "BOTTOMLEFT", 70, -14)
    local spacing = Number(f, "Spacing", 0, 50, function(n) OAH.DB().spacing = n end)
    spacing:SetPoint("LEFT", size, "RIGHT", 120, 0)

    local grow = Radios(f, "Grow from the anchor", function(v) OAH.DB().grow = v end)
    grow:SetPoint("TOPLEFT", lock, "BOTTOMLEFT", 0, -46)
    local wrap = Radios(f, "Next row", function(v) OAH.DB().wrap = v end)
    wrap:SetPoint("TOPLEFT", grow, "BOTTOMLEFT", 0, -8)

    local perRow = Number(f, "Per row", 1, 40, function(n) OAH.DB().perRow = n end)
    perRow:SetPoint("TOPLEFT", wrap, "BOTTOMLEFT", 70, -12)
    local rows = Number(f, "Rows", 1, 40, function(n) OAH.DB().rows = n end)
    rows:SetPoint("LEFT", perRow, "RIGHT", 120, 0)
    local total = Label(f, "", "GameFontDisableSmall")
    total:SetPoint("TOPLEFT", wrap, "BOTTOMLEFT", 0, -38)
    total:SetWidth(WIDTH - 30)
    total:SetWordWrap(true)

    local skipAuto = Check(f, "Leave out Auto Attack, Auto Shot and Shoot", function(v)
        OAH.DB().skipAuto = v
    end)
    skipAuto:SetPoint("TOPLEFT", total, "BOTTOMLEFT", -4, -10)
    local bookOnly = Check(f, "Only abilities from your spellbook", function(v)
        OAH.DB().bookOnly = v
        f:Refresh()
    end)
    bookOnly:SetPoint("TOPLEFT", skipAuto, "BOTTOMLEFT", 0, -2)
    Tip(bookOnly, "Only abilities from your spellbook", "Leaves out items you use (potions, "
        .. "food, Hearthstone, trinkets, bandages), the recipes you craft and the hidden spells the "
        .. "game casts, as at login. Profession spells in your spellbook (opening Tailoring, "
        .. "Herb Gathering, Smelting ...) still show; ignore them if you don't want them. Potions, "
        .. "trinkets and the Always show list below still show.")
    local showPotions = Check(f, "But show the potions you drink", function(v)
        OAH.DB().showPotions = v
    end)
    showPotions:SetPoint("TOPLEFT", bookOnly, "BOTTOMLEFT", 20, -2)
    local showTrinkets = Check(f, "And your trinkets' uses", function(v)
        OAH.DB().showTrinkets = v
    end)
    showTrinkets:SetPoint("TOPLEFT", showPotions, "BOTTOMLEFT", 0, -2)
    Tip(showTrinkets, "Trinkets", "The trinkets you wear (or have worn this session). Their icon "
        .. "shows, not the spell's.")
    local minimap = Check(f, "Minimap button", function(v)
        OAH.DB().minimap.hide = not v
        OAH.UpdateMinimap()
    end)
    minimap:SetPoint("TOPLEFT", showTrinkets, "BOTTOMLEFT", -20, -2)

    local clearOnCombat = Check(f, "Clear the icons when a fight starts", function(v)
        OAH.DB().clearOnCombat = v
    end)
    clearOnCombat:SetPoint("TOPLEFT", minimap, "BOTTOMLEFT", 0, -2)
    Tip(clearOnCombat, "Clear the icons when a fight starts", "The icons from before the fight fade "
        .. "out as it starts. Abilities used in the last 1.5 seconds stay, so the one you pulled with "
        .. "still shows.")

    local fadeAfter = Number(f, "Fade out after (seconds, 0 = never)", 0, 999, function(n)
        OAH.DB().fadeAfter = n
    end)
    fadeAfter:SetPoint("TOPLEFT", clearOnCombat, "BOTTOMLEFT", 214, -6)
    Tip(fadeAfter, "Fade out after", "An icon fades out this many seconds after you used the "
        .. "ability, but keeps its spot until newer ones push it off the end. Unlocked, the faded "
        .. "ones show again (dimmed), so you can right-click to ignore them. 0: never fades.")

    -- a list of names: a box to type one in, add and remove buttons, and the list below
    local function List(title, addText, removeText, removeTip, add, remove)
        local l = {}
        l.title = Label(f, title)
        l.box = CreateFrame("EditBox", nil, f, "InputBoxTemplate")
        l.box:SetSize(200, 20)
        l.box:SetAutoFocus(false)
        l.box:SetPoint("TOPLEFT", l.title, "BOTTOMLEFT", 6, -6)
        l.box:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
        local function Do(fn)
            local text = strtrim(l.box:GetText() or "")
            if text ~= "" then fn(text) end
            l.box:SetText("")
            l.box:ClearFocus()
            f:Refresh()
        end
        l.box:SetScript("OnEnterPressed", function() Do(add) end)
        local addButton = Button(f, addText, 70, function() Do(add) end)
        addButton:SetPoint("LEFT", l.box, "RIGHT", 6, 0)
        local removeButton = Button(f, removeText, 70, function() Do(remove) end)
        removeButton:SetPoint("LEFT", addButton, "RIGHT", 4, 0)
        Tip(removeButton, removeText, removeTip)
        l.text = Label(f, "", "GameFontHighlightSmall")
        l.text:SetPoint("TOPLEFT", l.box, "BOTTOMLEFT", -6, -6)
        l.text:SetWidth(WIDTH - 30)
        l.text:SetWordWrap(true)
        function l:Fill(list, empty)
            self.text:SetText(#list == 0 and ("|cff808080" .. empty .. "|r") or table.concat(list, ", "))
            return math.max(0, self.text:GetStringHeight() - 14)
        end
        return l
    end

    local ignoreList = List("Ignored spells", "Ignore", "Show", "Stop ignoring the spell typed in the box.",
        OAH.Ignore, OAH.Unignore)
    ignoreList.title:SetPoint("TOPLEFT", clearOnCombat, "BOTTOMLEFT", 4, -40)
    local alwaysList = List("Always show", "Add", "Remove", "Take the name typed in the box off the "
        .. "list.", OAH.Always, OAH.Unalways)
    Tip(alwaysList.box, "Always show", "A spell or item name (as in its tooltip) that shows even "
        .. "though it isn't in your spellbook: Healthstone, Hearthstone, Linen Bandage ...")

    function f:Refresh()
        local db = OAH.DB()
        lock:SetText(db.locked and "Unlock" or "Lock")
        for _, box in ipairs({ size, spacing, perRow, rows, fadeAfter }) do box:ClearFocus() end
        fadeAfter:SetText(db.fadeAfter)
        clearOnCombat:SetChecked(db.clearOnCombat)
        size:SetText(db.size)
        spacing:SetText(db.spacing)
        perRow:SetText(db.perRow)
        rows:SetText(db.rows)
        local across = db.grow == "left" or db.grow == "right"
        perRow.label:SetText(across and "Per row" or "Per column")
        rows.label:SetText(across and "Rows" or "Columns")
        wrap.title:SetText(across and "Next row" or "Next column")
        grow:Fill({ { "left", "Left" }, { "right", "Right" }, { "up", "Up" }, { "down", "Down" } }, db.grow)
        local w = OAH.WrapChoices(db.grow)
        wrap:Fill({ { w[1], NAMES[w[1]] }, { w[2], NAMES[w[2]] } }, db.wrap)
        total:SetText(("Up to %d icons. The newest shows at the anchor, the older ones move %s; a full "
            .. "%s goes on to the next, and past the last the oldest goes away."):format(
            OAH.Max(), db.grow, across and "row" or "column"))
        skipAuto:SetChecked(db.skipAuto)
        bookOnly:SetChecked(db.bookOnly)
        minimap:SetChecked(not db.minimap.hide)
        showPotions:SetChecked(db.showPotions)
        showTrinkets:SetChecked(db.showTrinkets)
        showPotions:SetEnabled(db.bookOnly)
        showTrinkets:SetEnabled(db.bookOnly)
        local extra = ignoreList:Fill(OAH.IgnoredList(), "None. Right-click an icon while unlocked, "
            .. "or type a spell name.")
        alwaysList.title:ClearAllPoints()
        alwaysList.title:SetPoint("TOPLEFT", ignoreList.text, "BOTTOMLEFT", 0, -12)
        extra = extra + alwaysList:Fill(OAH.AlwaysList(), "None. Type a spell or item name.")
        self:SetHeight(650 + extra)
    end

    f:SetScript("OnShow", function(self) self:Refresh() end)
    return f
end

function OAH.RefreshConfig()
    if config and config:IsShown() then
        config:Refresh()
    end
end

function OAH.ToggleConfig()
    config = config or CreateConfig()
    config:SetShown(not config:IsShown())
end

-- addon compartment (the addons button by the minimap) -------------------------------------------

local function Clicked(button)
    if IsShiftKeyDown() then
        OAH.SetLocked(not OAH.DB().locked)
    else
        OAH.ToggleConfig()
    end
end

function OpcowsAbilityHistory_OnAddonCompartmentClick()
    Clicked()
end

function OpcowsAbilityHistory_OnAddonCompartmentEnter(_, button)
    local db = OAH.DB()
    GameTooltip:SetOwner(button, "ANCHOR_LEFT")
    GameTooltip:SetText("Opcow's Ability History")
    GameTooltip:AddLine("Click: options", 1, 1, 1)
    GameTooltip:AddLine("Shift-click: " .. (db.locked and "unlock" or "lock"), 1, 1, 1)
    GameTooltip:Show()
end

function OpcowsAbilityHistory_OnAddonCompartmentLeave()
    GameTooltip:Hide()
end

-- minimap button, drag to move it around the minimap ---------------------------------------------

local minimapButton

local function PlaceMinimapButton()
    local angle = math.rad(OAH.DB().minimap.angle or 220)
    local w, h = Minimap:GetWidth() / 2 + 5, Minimap:GetHeight() / 2 + 5
    minimapButton:ClearAllPoints()
    minimapButton:SetPoint("CENTER", Minimap, "CENTER", math.cos(angle) * w, math.sin(angle) * h)
end

local function CreateMinimapButton()
    local b = CreateFrame("Button", "OpcowsAbilityHistoryMinimapButton", Minimap)
    -- same layout as LibDBIcon so it matches other addons' buttons
    b:SetSize(31, 31)
    b:SetFrameStrata("MEDIUM")
    b:SetFrameLevel(8)
    b:RegisterForClicks("AnyUp")
    b:RegisterForDrag("LeftButton")
    b:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
    local bg = b:CreateTexture(nil, "BACKGROUND")
    bg:SetSize(24, 24)
    bg:SetTexture("Interface\\Minimap\\UI-Minimap-Background")
    bg:SetPoint("CENTER")
    local icon = b:CreateTexture(nil, "ARTWORK")
    icon:SetSize(18, 18)
    icon:SetTexture(ICON)
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    icon:SetPoint("CENTER")
    if b.CreateMaskTexture then
        local mask = b:CreateMaskTexture()
        mask:SetTexture("Interface\\CharacterFrame\\TempPortraitAlphaMask", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
        mask:SetAllPoints(icon)
        icon:AddMaskTexture(mask)
    end
    local border = b:CreateTexture(nil, "OVERLAY")
    border:SetSize(50, 50)
    border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
    border:SetPoint("TOPLEFT")

    b:SetScript("OnClick", function() Clicked() end)
    b:SetScript("OnEnter", function(self) OpcowsAbilityHistory_OnAddonCompartmentEnter(nil, self) end)
    b:SetScript("OnLeave", OpcowsAbilityHistory_OnAddonCompartmentLeave)
    b:SetScript("OnDragStart", function(self)
        GameTooltip:Hide()
        self:SetScript("OnUpdate", function()
            local mx, my = Minimap:GetCenter()
            local cx, cy = GetCursorPosition()
            local scale = Minimap:GetEffectiveScale()
            OAH.DB().minimap.angle = math.deg(math.atan2(cy / scale - my, cx / scale - mx))
            PlaceMinimapButton()
        end)
    end)
    b:SetScript("OnDragStop", function(self) self:SetScript("OnUpdate", nil) end)
    return b
end

function OAH.UpdateMinimap()
    if not Minimap then return end
    local hide = OAH.DB().minimap.hide
    if hide and not minimapButton then return end
    minimapButton = minimapButton or CreateMinimapButton()
    PlaceMinimapButton()
    minimapButton:SetShown(not hide)
end
