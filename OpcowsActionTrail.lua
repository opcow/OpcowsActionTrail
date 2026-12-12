-- Opcow's Action Trail: the abilities you use, as icons at an anchor you place. The newest shows
-- at the anchor and pushes the older ones along. A full row wraps into the next one, and past the
-- last row the oldest icon goes away.

OpcowsActionTrail = OpcowsActionTrail or {}
local OAT = OpcowsActionTrail
local PREFIX = "|cff33ff99Opcow's Action Trail:|r "

-- seconds an icon takes to slide to its new spot, and to fade in or out
local SLIDE = 0.2
local FADE = 0.15
-- the attacks that repeat by themselves, skipped with skipAuto
local AUTO = { [75] = true, [5019] = true, [6603] = true }
local AUTO_NAMES = { ["auto shot"] = true, ["shoot"] = true, ["attack"] = true, ["auto attack"] = true }

-- the way each direction goes on screen
local DIRS = { left = { -1, 0 }, right = { 1, 0 }, up = { 0, 1 }, down = { 0, -1 } }
OAT.DIRS = DIRS

-- db.grow: the way a row runs from the anchor. db.wrap: where the next row goes, across it.
-- db.perRow icons in a row, db.rows rows: past perRow * rows the oldest goes away.
local DEFAULTS = {
    size = 36, spacing = 2, grow = "left", wrap = "down", perRow = 8, rows = 1,
    locked = true, skipAuto = true,
    -- only spells in your spellbook: no items, crafted recipes or hidden spells the game casts
    bookOnly = true,
    -- shown even with bookOnly: the potions you drink, your trinkets' uses
    showPotions = true, showTrinkets = true,
    -- seconds an icon stays before it fades out, 0 for until it's pushed off the end
    fadeAfter = 10,
    -- a fight starting fades out the icons from before it
    clearOnCombat = false,
}

local issecret = issecretvalue or function() return false end

local db

function OAT.DB()
    return db
end

function OAT.Print(msg)
    print(PREFIX .. msg)
end

-- the two ways a row can wrap for a grow direction: across it
function OAT.WrapChoices(grow)
    if grow == "left" or grow == "right" then
        return { "down", "up" }
    end
    return { "right", "left" }
end

local function FixWrap()
    local choices = OAT.WrapChoices(db.grow)
    if db.wrap ~= choices[1] and db.wrap ~= choices[2] then
        db.wrap = choices[1]
    end
end

-- the most icons shown
function OAT.Max()
    return db.perRow * db.rows
end

-- where icon i (1 is the newest) sits, from the anchor's centre
function OAT.SlotPos(i)
    local p, s = DIRS[db.grow], DIRS[db.wrap]
    local c = (i - 1) % db.perRow
    local r = math.floor((i - 1) / db.perRow)
    local step = db.size + db.spacing
    return (c * p[1] + r * s[1]) * step, (c * p[2] + r * s[2]) * step
end

-- spells ----------------------------------------------------------------------------------------

local function SpellName(id)
    if not (C_Spell and C_Spell.GetSpellName) then return nil end
    local ok, n = pcall(C_Spell.GetSpellName, id)
    if ok and type(n) == "string" and not issecret(n) then return n end
end

-- the spell's icon: a number or path, a secret value the game can still draw, or nil
local function SpellTexture(id)
    local get = C_Spell and C_Spell.GetSpellTexture or GetSpellTexture
    if not get then return nil end
    local ok, tex = pcall(get, id)
    if ok then return tex end
end

local function AutoRepeat(name)
    if not (name and IsAutoRepeatSpell) then return false end
    local ok, v = pcall(IsAutoRepeatSpell, name)
    return ok and not issecret(v) and v and true or false
end

-- your spellbook: [id] and [lower case name] = true. Read again when it changes (SPELLS_CHANGED).
local book

function OAT.Book()
    if book then return book end
    book = {}
    if not (C_SpellBook and C_SpellBook.GetNumSpellBookSkillLines) then return book end
    pcall(function()
        local bank = Enum and Enum.SpellBookSpellBank and Enum.SpellBookSpellBank.Player or 0
        local future = Enum and Enum.SpellBookItemType and Enum.SpellBookItemType.FutureSpell
        for line = 1, C_SpellBook.GetNumSpellBookSkillLines() do
            local info = C_SpellBook.GetSpellBookSkillLineInfo(line)
            if info then
                for i = info.itemIndexOffset + 1, info.itemIndexOffset + info.numSpellBookItems do
                    local item = C_SpellBook.GetSpellBookItemInfo(i, bank)
                    if item and not (future and item.itemType == future) then
                        local id, n = item.spellID, item.name
                        if type(id) == "number" and not issecret(id) then book[id] = true end
                        if type(n) == "string" and not issecret(n) then book[n:lower()] = true end
                    end
                end
            end
        end
    end)
    return book
end

function OAT.ForgetBook()
    book = nil
end

-- whether a cast is from your spellbook (any rank, matched by name too). Nil when the spell id is
-- secret and the game won't say which spell it was: those are shown.
function OAT.InBook(id, name)
    if issecret(id) then return nil end
    local b = OAT.Book()
    if not next(b) then return nil end -- the spellbook couldn't be read: show everything
    return (b[id] or (name and b[name:lower()])) and true or false
end

-- items you can use: [spell id the item casts] = { kind = "potion" | "trinket" | "item",
-- name = lower case item name, display = as written, icon = the item's icon }. Learned from your
-- bags and trinket slots, and kept for the session (the last potion is gone from the bag once you've drunk it).
local items = {}
local POTION_CLASS, POTION_SUBCLASS = 0, 1   -- Consumable: Potion
local TRINKET_SLOTS = { 13, 14 }

local function LearnItem(itemID, kind)
    if not (itemID and C_Item and C_Item.GetItemSpell) then return end
    local ok, _, spellID = pcall(C_Item.GetItemSpell, itemID)
    if not ok or type(spellID) ~= "number" or issecret(spellID) then return end
    local name, icon, classID, subClassID
    if C_Item.GetItemInfoInstant then
        local ok2, _, _, _, _, ic, cls, sub = pcall(C_Item.GetItemInfoInstant, itemID)
        if ok2 then icon, classID, subClassID = ic, cls, sub end
    end
    if C_Item.GetItemNameByID then
        local ok3, n = pcall(C_Item.GetItemNameByID, itemID)
        if ok3 and type(n) == "string" and not issecret(n) then name = n end
    end
    if not kind then
        kind = (classID == POTION_CLASS and subClassID == POTION_SUBCLASS) and "potion" or "item"
    end
    items[spellID] = { kind = kind, name = name and name:lower(), display = name, icon = icon }
end

function OAT.ScanItems()
    if C_Container and C_Container.GetContainerNumSlots then
        for bag = 0, (NUM_BAG_SLOTS or 4) do
            local ok, n = pcall(C_Container.GetContainerNumSlots, bag)
            for slot = 1, (ok and n or 0) do
                LearnItem(C_Container.GetContainerItemID(bag, slot))
            end
        end
    end
    if GetInventoryItemID then
        for _, slot in ipairs(TRINKET_SLOTS) do
            LearnItem(GetInventoryItemID("player", slot), "trinket")
        end
    end
end

-- the item a spell comes from, if it's one of yours
function OAT.ItemOf(id)
    if issecret(id) then return nil end
    return items[id]
end

-- whether a cast not in your spellbook still shows: a potion or trinket (when those are on), or
-- named in the Always show list (by spell name, item name or spell id)
function OAT.AlwaysShown(id, name)
    if not issecret(id) then
        if db.always[tostring(id)] then return true end
        local it = items[id]
        if it then
            if it.kind == "potion" and db.showPotions then return true end
            if it.kind == "trinket" and db.showTrinkets then return true end
            if it.name and db.always[it.name] then return true end
        end
    end
    return name and db.always[name:lower()] and true or false
end

-- whether a cast is left out: an auto attack, a spell you ignore, or not from your spellbook
-- (unless it's always shown)
function OAT.Skipped(id, name)
    if not issecret(id) then
        if db.skipAuto and AUTO[id] then return true end
        if db.ignore[tostring(id)] then return true end
        local it = items[id]
        if it and it.name and db.ignore[it.name] then return true end
    end
    if name then
        local low = name:lower()
        if db.skipAuto and (AUTO_NAMES[low] or AutoRepeat(name)) then return true end
        if db.ignore[low] then return true end
    end
    if db.bookOnly and OAT.InBook(id, name) == false then
        -- a use of an item not seen yet (bags not read, or names not loaded then): look again
        if not issecret(id) and not items[id] then OAT.ScanItems() end
        if not OAT.AlwaysShown(id, name) then return true end
    end
    return false
end

-- icons ------------------------------------------------------------------------------------------

local holder
local shown = {}    -- the icons up, newest first
local going = {}    -- [icon] = true while one pushed off the end fades out
local free = {}     -- icons to reuse
local grid = {}     -- the empty spots drawn while unlocked
local animating = false

local function Place(f, x, y)
    f.x, f.y = x, y
    f:ClearAllPoints()
    f:SetPoint("CENTER", holder, "CENTER", x, y)
end

-- an icon past db.fadeAfter (f.timedOut) keeps its spot until it's pushed off the end: hidden while
-- locked, half seen while unlocked so its spell can still be right-clicked away
local TIMED_OUT_UNLOCKED = 0.5

local function RestAlpha(f)
    if f.timedOut then
        return db.locked and 0 or TIMED_OUT_UNLOCKED
    end
    return 1
end

local function Release(f)
    f:Hide()
    f.anim, f.fadeAt, f.goneAt, f.timedOut, f.hideAt = nil, nil, nil, nil, nil
    going[f] = nil
    table.insert(free, f)
end

local function MakeIcon()
    local f = CreateFrame("Frame", nil, holder)
    -- a thin black border
    f.bg = f:CreateTexture(nil, "BACKGROUND")
    f.bg:SetAllPoints()
    f.bg:SetColorTexture(0, 0, 0, 1)
    f.tex = f:CreateTexture(nil, "ARTWORK")
    f.tex:SetPoint("TOPLEFT", 1, -1)
    f.tex:SetPoint("BOTTOMRIGHT", -1, 1)
    f.tex:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    -- unlocked: the spell's name, and a right click ignores it
    f:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(self.name or "Unknown spell")
        if self.name or self.spell then
            GameTooltip:AddLine("Right-click: ignore this spell", 1, 1, 1)
        end
        if self.timedOut then
            GameTooltip:AddLine("Timed out: hidden while locked", 0.6, 0.6, 0.6)
        end
        GameTooltip:AddLine("Drag to move them all", 0.6, 0.6, 0.6)
        GameTooltip:Show()
    end)
    f:SetScript("OnLeave", function() GameTooltip:Hide() end)
    -- dragging an icon moves them all, as dragging the anchor does
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", function() holder:GetScript("OnDragStart")(holder) end)
    f:SetScript("OnDragStop", function() holder:GetScript("OnDragStop")(holder) end)
    f:SetScript("OnMouseUp", function(self, button)
        if button == "RightButton" then
            OAT.Ignore(self.name or self.spell)
        end
    end)
    return f
end

-- an icon that goes (past the last spot, a fight started) fades out where it is, under the icons
-- that stay
local function Drop(f, now)
    f.anim, f.fadeAt, f.hideAt = nil, nil, nil
    f.goneAt = now
    -- fades from how it looks now: a hidden timed-out icon stays hidden
    f.goneFrom = RestAlpha(f)
    f:SetFrameLevel(holder:GetFrameLevel() + 1)
    f:EnableMouse(false)
    going[f] = true
end

local function OnUpdate()
    local now = GetTime()
    local busy = false
    -- timed out: fades out but keeps its spot (see RestAlpha)
    if db.fadeAfter > 0 then
        for _, f in ipairs(shown) do
            if not f.timedOut then
                if now - f.born >= db.fadeAfter then
                    f.timedOut, f.fadeAt = true, nil
                    if db.locked then
                        f.hideAt = now
                    else
                        f:SetAlpha(RestAlpha(f))
                    end
                else
                    busy = true
                end
            end
        end
    end
    for _, f in ipairs(shown) do
        if f.hideAt then
            local t = math.min(1, (now - f.hideAt) / SLIDE)
            f:SetAlpha(1 - t)
            if t >= 1 then f.hideAt = nil else busy = true end
        end
        if f.anim then
            local a = f.anim
            local t = math.min(1, (now - a.t0) / SLIDE)
            local e = 1 - (1 - t) * (1 - t)
            Place(f, a.x0 + (a.x1 - a.x0) * e, a.y0 + (a.y1 - a.y0) * e)
            if t >= 1 then f.anim = nil else busy = true end
        end
        if f.fadeAt then
            local t = math.min(1, (now - f.fadeAt) / FADE)
            f:SetAlpha(t)
            if t >= 1 then f.fadeAt = nil else busy = true end
        end
    end
    for f in pairs(going) do
        local t = math.min(1, (now - f.goneAt) / SLIDE)
        f:SetAlpha(f.goneFrom * (1 - t))
        if t >= 1 then Release(f) else busy = true end
    end
    if not busy then
        holder:SetScript("OnUpdate", nil)
        animating = false
    end
end

local function Animate()
    if not animating then
        animating = true
        holder:SetScript("OnUpdate", OnUpdate)
    end
end

-- the icon f heads for spot i: slides from where it is, or jumps there
local function MoveTo(f, i, now, slide)
    local x, y = OAT.SlotPos(i)
    if slide and f.x then
        f.anim = { x0 = f.x, y0 = f.y, x1 = x, y1 = y, t0 = now }
    else
        f.anim = nil
        Place(f, x, y)
    end
    f:SetFrameLevel(holder:GetFrameLevel() + 2)
end

-- a new icon at the anchor, the others move along one spot
function OAT.Push(tex, name, spell)
    if not holder then return end
    local now = GetTime()
    local f = table.remove(free) or MakeIcon()
    f:SetSize(db.size, db.size)
    if not pcall(f.tex.SetTexture, f.tex, tex) then
        f.tex:SetTexture(134400)
    end
    f.name, f.spell = name, spell
    f.born = now
    f:EnableMouse(not db.locked)
    table.insert(shown, 1, f)
    while #shown > OAT.Max() do
        Drop(table.remove(shown), now)
    end
    MoveTo(f, 1, now, false)
    f:SetFrameLevel(holder:GetFrameLevel() + 3)
    f:SetAlpha(0)
    f.fadeAt = now
    f:Show()
    for i = 2, #shown do
        MoveTo(shown[i], i, now, true)
    end
    Animate()
end

function OAT.Clear()
    for _, f in ipairs(shown) do Release(f) end
    for f in pairs(going) do Release(f) end
    shown = {}
end

-- a fight starts: the icons from before it fade out. The cast that started it often comes a moment
-- before the game says you're in combat (a bolt still flying), so the last PULL seconds stay.
local PULL = 1.5
function OAT.CombatStarted()
    if not (holder and db.clearOnCombat) then return end
    local now = GetTime()
    while #shown > 0 and now - shown[#shown].born > PULL do
        Drop(table.remove(shown), now)
    end
    Animate()
end

-- the empty spots and the anchor, drawn while unlocked
local function DrawGrid()
    local n = db.locked and 0 or OAT.Max()
    for i = 1, n do
        local g = grid[i]
        if not g then
            g = CreateFrame("Frame", nil, holder)
            g.bg = g:CreateTexture(nil, "BACKGROUND")
            g.bg:SetAllPoints()
            g.num = g:CreateFontString(nil, "OVERLAY", "NumberFontNormal")
            g.num:SetPoint("CENTER")
            grid[i] = g
        end
        g:SetSize(db.size, db.size)
        g:ClearAllPoints()
        g:SetPoint("CENTER", holder, "CENTER", OAT.SlotPos(i))
        g:SetFrameLevel(holder:GetFrameLevel())
        if i == 1 then
            g.bg:SetColorTexture(1, 0.82, 0, 0.45)
        else
            g.bg:SetColorTexture(0, 0, 0, 0.45)
        end
        g.num:SetText(i)
        g:Show()
    end
    for i = n + 1, #grid do grid[i]:Hide() end
end

-- after a setting changes: sizes, spots and the grid, without sliding
function OAT.Layout()
    if not holder then return end
    FixWrap()
    holder:SetSize(db.size, db.size)
    holder:EnableMouse(not db.locked)
    while #shown > OAT.Max() do
        Release(table.remove(shown))
    end
    local now = GetTime()
    for i, f in ipairs(shown) do
        f:SetSize(db.size, db.size)
        f:EnableMouse(not db.locked)
        MoveTo(f, i, 0, false)
        -- the timeout may have changed, and locking hides the timed-out ones, unlocking shows them
        f.timedOut = db.fadeAfter > 0 and now - f.born >= db.fadeAfter or nil
        f.fadeAt, f.hideAt = nil, nil
        f:SetAlpha(RestAlpha(f))
    end
    DrawGrid()
    -- the timeout may have changed: the clock checks again
    if #shown > 0 then Animate() end
    if OAT.RefreshConfig then OAT.RefreshConfig() end
end

function OAT.SetLocked(locked)
    db.locked = locked and true or false
    OAT.Layout()
    OAT.Print(db.locked and "icons locked." or "icons unlocked: drag the gold spot to move them, "
        .. "right-click an icon to ignore its spell.")
end

local function SavePosition()
    local point, _, relPoint, x, y = holder:GetPoint(1)
    db.pos = { point = point, relPoint = relPoint, x = x, y = y }
end

local function PlaceHolder()
    local p = db.pos
    holder:ClearAllPoints()
    holder:SetPoint(p.point or "CENTER", UIParent, p.relPoint or p.point or "CENTER", p.x or 0, p.y or 0)
end

local function CreateHolder()
    holder = CreateFrame("Frame", "OpcowsActionTrailAnchor", UIParent)
    holder:SetFrameStrata("MEDIUM")
    holder:SetMovable(true)
    holder:SetClampedToScreen(true)
    holder:RegisterForDrag("LeftButton")
    holder:SetScript("OnDragStart", function(self)
        if not db.locked then self:StartMoving() end
    end)
    holder:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        SavePosition()
    end)
    holder:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText("Opcow's Action Trail")
        GameTooltip:AddLine("Drag to move. The newest ability shows here.", 1, 1, 1)
        GameTooltip:AddLine("Shift-click the minimap button to lock.", 0.6, 0.6, 0.6)
        GameTooltip:Show()
    end)
    holder:SetScript("OnLeave", function() GameTooltip:Hide() end)
    PlaceHolder()
end

function OAT.ResetPosition()
    db.pos = { point = "CENTER", x = 0, y = -150 }
    PlaceHolder()
end

-- ignoring ----------------------------------------------------------------------------------------

-- name or id: ignored from now on (by name, so every rank is)
function OAT.Ignore(what)
    if not what then return end
    local key = tostring(what):lower()
    db.ignore[key] = true
    -- the icons of it already up go
    for i = #shown, 1, -1 do
        local f = shown[i]
        if (f.name and f.name:lower() == key) or (f.spell and tostring(f.spell) == key) then
            Release(table.remove(shown, i))
        end
    end
    OAT.Layout()
    OAT.Print(("ignoring %s. /oat unignore %s brings it back."):format(tostring(what), tostring(what)))
end

function OAT.Unignore(what)
    local key = tostring(what):lower()
    if not db.ignore[key] then
        OAT.Print(("%s isn't ignored."):format(tostring(what)))
        return
    end
    db.ignore[key] = nil
    if OAT.RefreshConfig then OAT.RefreshConfig() end
    OAT.Print(("%s shows again."):format(tostring(what)))
end

-- the ignored spells, sorted, as written in the list
function OAT.IgnoredList()
    local list = {}
    for k in pairs(db.ignore) do table.insert(list, k) end
    table.sort(list)
    return list
end

-- name (spell or item) or id: shown even when it isn't in your spellbook
function OAT.Always(what)
    if not what then return end
    local key = tostring(what):lower()
    db.always[key] = true
    if OAT.RefreshConfig then OAT.RefreshConfig() end
    OAT.Print(("always showing %s. /oat unalways %s takes it off."):format(tostring(what), tostring(what)))
end

function OAT.Unalways(what)
    local key = tostring(what):lower()
    if not db.always[key] then
        OAT.Print(("%s isn't on the Always show list."):format(tostring(what)))
        return
    end
    db.always[key] = nil
    if OAT.RefreshConfig then OAT.RefreshConfig() end
    OAT.Print(("%s is off the Always show list."):format(tostring(what)))
end

function OAT.AlwaysList()
    local list = {}
    for k in pairs(db.always) do table.insert(list, k) end
    table.sort(list)
    return list
end

-- test --------------------------------------------------------------------------------------------

local TEST_ICONS = {
    "Interface\\Icons\\Spell_Fire_FlameBolt", "Interface\\Icons\\Spell_Frost_FrostBolt02",
    "Interface\\Icons\\Spell_Holy_HolyBolt", "Interface\\Icons\\Ability_Warrior_Charge",
    "Interface\\Icons\\Spell_Nature_Lightning", "Interface\\Icons\\Ability_Rogue_SliceDice",
    "Interface\\Icons\\Spell_Shadow_ShadowWordPain", "Interface\\Icons\\Ability_Marksmanship",
}
local testRun = 0

-- a few made-up casts, so the slide and wrap can be seen
function OAT.Test(count)
    count = count or OAT.Max() + 3
    testRun = testRun + 1
    local run = testRun
    for i = 1, count do
        C_Timer.After((i - 1) * 0.35, function()
            if run ~= testRun then return end
            OAT.Push(TEST_ICONS[(i - 1) % #TEST_ICONS + 1], "Test " .. i)
        end)
    end
end

-- events ------------------------------------------------------------------------------------------

local function OnCast(id)
    local name = not issecret(id) and SpellName(id) or nil
    if OAT.Skipped(id, name) then return end
    -- an item's use shows the item (the potion, the trinket), not its spell
    local it = OAT.ItemOf(id)
    local tex = it and it.icon or SpellTexture(id)
    if not issecret(tex) and not tex then return end
    OAT.Push(tex, it and it.display or name, not issecret(id) and id or nil)
end

local function CopyDefaults(t, d)
    for k, v in pairs(d) do
        if t[k] == nil then t[k] = v end
    end
end

local frame = CreateFrame("Frame")
frame:RegisterEvent("ADDON_LOADED")
frame:RegisterEvent("PLAYER_LOGIN")
frame:RegisterEvent("PLAYER_REGEN_DISABLED")
frame:RegisterEvent("SPELLS_CHANGED")
frame:RegisterEvent("BAG_UPDATE_DELAYED")
frame:RegisterEvent("PLAYER_EQUIPMENT_CHANGED")
frame:RegisterEvent("PLAYER_ENTERING_WORLD")
frame:SetScript("OnEvent", function(self, event, arg, _, spellID)
    if event == "ADDON_LOADED" then
        if arg ~= "OpcowsActionTrail" then return end
        OpcowsActionTrailDB = OpcowsActionTrailDB or {}
        db = OpcowsActionTrailDB
        CopyDefaults(db, DEFAULTS)
        if type(db.ignore) ~= "table" then db.ignore = {} end
        if type(db.always) ~= "table" then db.always = {} end
        if type(db.minimap) ~= "table" then db.minimap = { angle = 220 } end
        if type(db.pos) ~= "table" then db.pos = { point = "CENTER", x = 0, y = -150 } end
        if not DIRS[db.grow] then db.grow = DEFAULTS.grow end
        db.perRow = math.max(1, math.floor(tonumber(db.perRow) or DEFAULTS.perRow))
        db.rows = math.max(1, math.floor(tonumber(db.rows) or DEFAULTS.rows))
        -- the first builds saved 0 as the default: once, that becomes the new default of 10
        if not db.fadeDefault10 and db.fadeAfter == 0 then db.fadeAfter = DEFAULTS.fadeAfter end
        db.fadeDefault10 = true
        -- the default was 8 x 2 before 0.2: once, a layout still on it becomes the new 8 x 1
        if not db.rowsDefault1 and db.perRow == 8 and db.rows == 2 then db.rows = DEFAULTS.rows end
        db.rowsDefault1 = true
        db.fadeAfter = math.max(0, tonumber(db.fadeAfter) or DEFAULTS.fadeAfter)
        self:UnregisterEvent("ADDON_LOADED")
        CreateHolder()
        OAT.Layout()
        if self.RegisterUnitEvent then
            self:RegisterUnitEvent("UNIT_SPELLCAST_SUCCEEDED", "player")
        else
            self:RegisterEvent("UNIT_SPELLCAST_SUCCEEDED")
        end
    elseif not db then
        return
    elseif event == "PLAYER_LOGIN" then
        if OAT.UpdateMinimap then OAT.UpdateMinimap() end
    elseif event == "PLAYER_REGEN_DISABLED" then
        OAT.CombatStarted()
    elseif event == "SPELLS_CHANGED" then
        OAT.ForgetBook()
    elseif event == "BAG_UPDATE_DELAYED" or event == "PLAYER_EQUIPMENT_CHANGED"
        or event == "PLAYER_ENTERING_WORLD" then
        OAT.ScanItems()
    elseif event == "UNIT_SPELLCAST_SUCCEEDED" then
        if arg == "player" then OnCast(spellID) end
    end
end)

-- slash command -------------------------------------------------------------------------------------

local HELP = "/oat opens the options. /oat lock | unlock | test | clear | reset | ignore <spell> | "
    .. "unignore <spell> | ignored | always <spell or item> | unalways <spell or item>"

SLASH_OPCOWSACTIONTRAIL1 = "/oat"
SlashCmdList.OPCOWSACTIONTRAIL = function(msg)
    msg = strtrim(msg or "")
    local cmd, rest = msg:match("^(%S*)%s*(.-)$")
    cmd = (cmd or ""):lower()
    if cmd == "" then
        OAT.ToggleConfig()
    elseif cmd == "lock" or cmd == "unlock" then
        OAT.SetLocked(cmd == "lock")
    elseif cmd == "test" then
        OAT.Test()
    elseif cmd == "clear" then
        OAT.Clear()
    elseif cmd == "reset" then
        OAT.ResetPosition()
        OAT.Print("moved back to the middle of the screen.")
    elseif cmd == "ignore" and rest ~= "" then
        OAT.Ignore(rest)
    elseif cmd == "unignore" and rest ~= "" then
        OAT.Unignore(rest)
    elseif cmd == "always" and rest ~= "" then
        OAT.Always(rest)
    elseif cmd == "unalways" and rest ~= "" then
        OAT.Unalways(rest)
    elseif cmd == "ignored" then
        local list = OAT.IgnoredList()
        OAT.Print(#list == 0 and "nothing ignored." or ("ignored: " .. table.concat(list, ", ")))
    else
        OAT.Print(HELP)
    end
end
