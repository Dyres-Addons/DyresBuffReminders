local addonName, DBR = ...

-- Class consumables (author-approved, Part B): ammo (author: "an ammo
-- consumable tracker for any ranged weapon equipped that takes ammo") and,
-- 1.2.0, reagents (author: a Druid's Rebirth seed). The class picks the list
-- (DBR.CONSUMABLES, data as Buffs.lua; author: "only classes that could
-- equip a ranged weapon that requires ammo should see that"); a class with
-- none has no Consumables bar or settings. Ammo also needs a Bow, Crossbow,
-- or Gun in the ranged slot; thrown weapons and wands take none.
--
-- The count is the equipped ammo slot's (GetInventoryItemCount on slot 0, the
-- total of that ammo across your bags). It and GetInventoryItemID are legacy
-- globals the generated docs do not list, so each is guarded: missing or
-- secret, the last readable count stays, and /dbr debug says so. The
-- Consumables bar is a plain frame with no secure parts, so it updates in
-- combat too (the oil's and the stone's click is a button apart, below). It is a Dyre's Toolkit widget, click-through while locked: the
-- icon then takes the mouse for its tooltip only. Unlocked, the icon is a
-- drag handle (found in client: it covers the bar, so the bar could not be
-- dragged), and a sample shows even without a ranged weapon, to place it.

DBR.AMMO_WARN_MIN, DBR.AMMO_WARN_MAX, DBR.AMMO_WARN_STEP = 0, 1000, 50
DBR.DEFAULT_AMMO_WARN = 200

-- ammo: the class can equip a bow, gun, or crossbow (Classic: Hunter,
-- Warrior, Rogue). reagents: per spell, the item each rank uses (Classic
-- IDs; /dbr debug prints each one's names to confirm them on Forever), the
-- item's name for its tooltip before the client knows it, and Warn at's
-- range (author: Rebirth "default to 2, 0-10 range").
DBR.CONSUMABLES = {
    -- Author, 1.3.0: "mage Arcane Powder, add"; "Infernal Stones and Demonic
    -- Figurine add" (portal runes stay in Mage Tools Forever).
    MAGE = {reagents = {
        {key = "arcanePowder", label = "Arcane Brilliance", warn = {min = 0, max = 40, step = 1, default = 5},
            ranks = {{spell = 23028, item = 17020, name = "Arcane Powder"}}},
    }},
    WARLOCK = {reagents = {
        {key = "infernalStone", label = "Inferno", warn = {min = 0, max = 10, step = 1, default = 1},
            ranks = {{spell = 1122, item = 5565, name = "Infernal Stone"}}},
        {key = "demonicFigurine", label = "Ritual of Doom", warn = {min = 0, max = 10, step = 1, default = 1},
            ranks = {{spell = 18540, item = 16583, name = "Demonic Figurine"}}},
    }},
    HUNTER = {ammo = true},
    WARRIOR = {ammo = true},
    ROGUE = {ammo = true},
    DRUID = {reagents = {
        {key = "rebirth", label = "Rebirth", warn = {min = 0, max = 10, step = 1, default = 2},
            ranks = {{spell = 20484, item = 17034, name = "Maple Seed"},
                {spell = 20739, item = 17035, name = "Stranglethorn Seed"},
                {spell = 20742, item = 17036, name = "Ashwood Seed"},
                {spell = 20747, item = 17037, name = "Hornbeam Seed"},
                {spell = 20748, item = 17038, name = "Ironwood Seed"}}},
        -- Not on Forever before launch (author): it shows once a rank is known.
        {key = "giftOfTheWild", label = "Gift of the Wild", warn = {min = 0, max = 40, step = 1, default = 5},
            ranks = {{spell = 21849, item = 17021, name = "Wild Berries"},
                {spell = 21850, item = 17026, name = "Wild Thornroot"}}},
    }},
}

-- Reagent Economy, a Legacy talent of every class: "Your class abilities no
-- longer require reagents purchaseable from vendors" (warcraft.wiki.gg). Every
-- reagent above is one, so with it their icons hide (Dyre, 2026-12-26, from
-- BilboSwaggeens on CurseForge) and a group buff's click needs none carried
-- (Reminders.lua). The spell and its tree: TalentsForeverBook Data.lua and
-- Wowhead Forever. Ammo is no reagent.
local REAGENT_ECONOMY = 1225503
local RESOURCEFULNESS_TREE = 1189

-- Food and weapon oil (Dyre, 2026-12-26, from a CurseForge player who wants to
-- see them missing after each resurrection in a battleground). Icons in the
-- Consumables bar that show only while something is missing or running out;
-- the food's casts nothing, the oil's and the stone's put one on (Clicks,
-- below). Food is for every class and off at first; oil shows only
-- while you carry one you can use (Dyre: "treat wizard-oil as a consumable;
-- only show the reminder if there is some in the user's inventory").
--
-- "Well Fed" by the client's own name of 19705; the other foods' buffs have
-- names of their own, so they count by ID (Good-to-Go's checked list for
-- Forever). A listed Well Fed ID the client names otherwise is left out.
local WELL_FED = 19705
local WELL_FED_IDS = {19705, 19706, 19708, 19709, 19710, 19711, 24799, 24870, 25694, 25941, 1249521}
local FOOD_BUFF_IDS = {18125, 18141, 18191, 18192, 18193, 18194, 18222, 22730, 23697, 25661, 29040}
-- Wizard and mana oils, best last, each with the level it needs. The two last
-- are The Burning Crusade's (not checked in client).
local OILS = {{item = 20744, level = 5}, {item = 20745, level = 20}, {item = 20746, level = 30},
    {item = 287979, level = 1}, {item = 20747, level = 40}, {item = 20750, level = 40}, {item = 20748, level = 45},
    {item = 20749, level = 45}, {item = 23123, level = 50}, {item = 22521, level = 52}, {item = 22522, level = 58}}
-- Stones (Dyre, 2026-12-26: "remind me if I have them (or if I can make them?)
-- and I don't have it applied to my weapon"), best last: sharpening stones for
-- edged weapons, weightstones for blunt ones, a few for any melee weapon. The
-- weapon subclasses are Good-to-Go's masks for Forever (33219, 9264, 42483).
-- `recipe` and `mats` {item, count} are Blacksmithing's (Wowhead's Classic and
-- Forever pages, 2026-12-27); Classic Era's weightstones take a `cloth` too,
-- Forever's do not. The last four are The Burning Crusade's (carried only).
local SHARP = {[0] = true, [1] = true, [6] = true, [7] = true, [8] = true, [15] = true}
local BLUNT = {[4] = true, [5] = true, [10] = true, [13] = true}
local STONES = {
    {item = 287978, level = 1, fits = {SHARP}},
    {item = 2862, level = 1, fits = {SHARP}, recipe = 2660, mats = {{2835, 1}}},
    {item = 3239, level = 1, fits = {BLUNT}, recipe = 3115, mats = {{2835, 1}}, cloth = 2589},
    {item = 2863, level = 5, fits = {SHARP}, recipe = 2665, mats = {{2836, 1}}},
    {item = 3240, level = 5, fits = {BLUNT}, recipe = 3116, mats = {{2836, 1}}, cloth = 2592},
    {item = 2871, level = 15, fits = {SHARP}, recipe = 2674, mats = {{2838, 1}}},
    {item = 3241, level = 15, fits = {BLUNT}, recipe = 3117, mats = {{2838, 1}}, cloth = 2592},
    {item = 7964, level = 25, fits = {SHARP}, recipe = 9918, mats = {{7912, 1}}},
    {item = 7965, level = 25, fits = {BLUNT}, recipe = 9921, mats = {{7912, 1}}, cloth = 4306},
    {item = 12404, level = 35, fits = {SHARP}, recipe = 16641, mats = {{12365, 1}}},
    {item = 12643, level = 35, fits = {BLUNT}, recipe = 16640, mats = {{12365, 1}}, cloth = 14047},
    {item = 23122, level = 50, fits = {SHARP, BLUNT}},
    {item = 287980, level = 1, fits = {SHARP, BLUNT}},
    {item = 18262, level = 50, fits = {SHARP, BLUNT}, recipe = 22757, mats = {{7067, 2}, {12365, 3}}},
    {item = 23528, level = 50, fits = {SHARP}}, {item = 28420, level = 50, fits = {BLUNT}},
    {item = 23529, level = 60, fits = {SHARP}}, {item = 28421, level = 60, fits = {BLUNT}},
}
-- Casters, who do not fight with their weapon.
local NO_STONE_CLASSES = {MAGE = true, PRIEST = true, WARLOCK = true}
-- An oil's and a stone's 30 minutes.
local OIL_LASTS = 30 * 60
local FOREVER_INTERFACE = 16000
local MAIN_HAND, OFF_HAND, FISHING_POLE = 16, 17, 20
-- A read a moment after a buff's end, and one for a burst of events.
local END_SLACK, UPKEEP_DELAY = 0.5, 0.2
local SLOT_LEVELS_ABOVE = 5

local ICON_SIZE = 40
-- Between the bar's icons: their borders stand 4 outside each.
local ICON_GAP = 10
local BORDER = 3
local GOLD = {1, 0.82, 0}
local RED = {1, 0.2, 0.2}
local YELLOW = {1, 1, 0}
local WHITE = {1, 1, 1}
local PULSE_SECONDS = 0.6
-- The count's font when its template gives none.
local COUNT_FONT = "Fonts\\ARIALN.TTF"
local COUNT_FONT_SIZE = 12
local PULSE_LOW_ALPHA = 0.15
local AMMO_SLOT = 0
local RANGED_SLOT = rawget(_G, "INVSLOT_RANGED") or 18
local BACKPACK, LAST_BAG = 0, rawget(_G, "NUM_BAG_SLOTS") or 4
-- Pinned ItemConstantsDocumentation.lua: Enum.ItemClass Weapon 2, Projectile
-- 6; Enum.ItemWeaponSubclass Bows 2, Guns 3, Crossbow 18 (Thrown 16 and
-- Wand 19 take no ammo).
local WEAPON_CLASS, PROJECTILE_CLASS = 2, 6
local AMMO_KINDS = {[2] = "arrow", [18] = "arrow", [3] = "bullet"}
-- Classic's projectile subclasses (the generated docs list none): Arrow 2, Bullet 3.
local PROJECTILE_KINDS = {[2] = "arrow", [3] = "bullet"}
local HINT_IN_BAGS = "You have ammunition in your inventory. Remember to equip your ammo."
local HINT_NOT_IN_BAGS = "You do not have ammunition in your inventory. Remember to equip your ammo."
local DEFAULT_ICONS = {arrow = "Interface\\Icons\\INV_Ammo_Arrow_02",
    bullet = "Interface\\Icons\\INV_Ammo_Bullet_02"}
-- Beside My buffs' default place.
local DEFAULT_POINT = {point = "CENTER", relativePoint = "CENTER", x = 150, y = 130}

local ammo = {icons = {}, reagents = {}}

function DBR.SanitizeAmmoWarn(value)
    if type(value) ~= "number" or value ~= value then
        return DBR.DEFAULT_AMMO_WARN
    end
    local stepped = math.floor(value / DBR.AMMO_WARN_STEP + 0.5) * DBR.AMMO_WARN_STEP
    return math.max(DBR.AMMO_WARN_MIN, math.min(DBR.AMMO_WARN_MAX, stepped))
end

-- A reagent's Warn at, stepped and clamped; else its default.
function DBR.SanitizeReagentWarn(reagent, value)
    local range = reagent.warn
    if type(value) ~= "number" or value ~= value then
        return range.default
    end
    local stepped = range.min + math.floor((value - range.min) / range.step + 0.5) * range.step
    return math.max(range.min, math.min(range.max, stepped))
end

-- Core calls this from SanitizeDB; the toolkit clamps the sizes. Every
-- class's reagents keep a setting, as the buffs do.
function DBR.SanitizeConsumables(saved, sanitizePosition)
    saved = type(saved) == "table" and saved or {}
    local old = type(saved.reagents) == "table" and saved.reagents or {}
    local reagents = {}
    for _, list in pairs(DBR.CONSUMABLES) do
        for _, reagent in ipairs(list.reagents or {}) do
            local entry = type(old[reagent.key]) == "table" and old[reagent.key] or {}
            reagents[reagent.key] = {on = entry.on ~= false, warn = DBR.SanitizeReagentWarn(reagent, entry.warn)}
        end
    end
    -- Only when low (Dyre, 2026-12-04, from spacedogscrym and Neoila on
    -- CurseForge): off at first; on, an icon shows only at or below its Warn at.
    return {enabled = saved.enabled ~= false, ammo = saved.ammo ~= false,
        wellFed = saved.wellFed == true, weaponOil = saved.weaponOil ~= false,
        weaponStone = saved.weaponStone ~= false, onlyLow = saved.onlyLow == true,
        ammoWarn = DBR.SanitizeAmmoWarn(saved.ammoWarn), reagents = reagents,
        position = sanitizePosition(saved.position), scale = saved.scale, opacity = saved.opacity}
end

-- Your class's ammo and reagents (empty for a class with none).
function DBR.ClassConsumables()
    return ammo.list
end

-- The highest rank of the reagent's spell you know, and its number; or nil.
function DBR.ReagentRank(reagent)
    for index = #reagent.ranks, 1, -1 do
        local rank = reagent.ranks[index]
        if C_SpellBook.IsSpellKnown(rank.spell) == true then
            return rank, index
        end
    end
end

-- Whether the Legacy tree holds a rank of the talent: for a client whose
-- IsPlayerSpell does not count a Legacy talent.
local function TreeHasTalent(treeID, spellID)
    if type(C_Traits) ~= "table" then
        return false
    end
    for _, name in ipairs({"GetConfigIDByTreeID", "GetTreeNodes", "GetNodeInfo", "GetEntryInfo", "GetDefinitionInfo"}) do
        if type(C_Traits[name]) ~= "function" then
            return false
        end
    end
    local config = C_Traits.GetConfigIDByTreeID(treeID)
    if DBR.IsSecret(config) or type(config) ~= "number" or config <= 0 then
        return false
    end
    for _, nodeID in ipairs(C_Traits.GetTreeNodes(treeID) or {}) do
        local node = C_Traits.GetNodeInfo(config, nodeID)
        local rank = node and node.activeRank
        local entryID = node and (node.activeEntry and node.activeEntry.entryID or node.entryIDs and node.entryIDs[1])
        if not DBR.IsSecret(rank) and type(rank) == "number" and rank > 0 and entryID then
            local entry = C_Traits.GetEntryInfo(config, entryID)
            local definition = entry and entry.definitionID and C_Traits.GetDefinitionInfo(entry.definitionID)
            if definition and not DBR.IsSecret(definition.spellID) and definition.spellID == spellID then
                return true
            end
        end
    end
    return false
end

-- Whether your spells need no vendor reagents.
function DBR.ReagentsFree()
    return DBR.KnowsTalent(REAGENT_ECONOMY) or TreeHasTalent(RESOURCEFULNESS_TREE, REAGENT_ECONOMY)
end

-- A readable, non-secret number, or nil.
local function Plain(value)
    if DBR.IsSecret(value) or type(value) ~= "number" then
        return nil
    end
    return value
end

local function ItemInfo(itemID)
    if not itemID or type(C_Item) ~= "table" or type(C_Item.GetItemInfoInstant) ~= "function" then
        return nil
    end
    local _, _, _, _, icon, classID, subClassID = C_Item.GetItemInfoInstant(itemID)
    return Plain(classID), Plain(subClassID), icon
end

local function InventoryItemID(slot)
    if type(GetInventoryItemID) ~= "function" then
        return nil
    end
    local itemID = GetInventoryItemID("player", slot)
    return Plain(itemID)
end

-- "arrow", "bullet", or nil: what the ranged weapon takes.
local function AmmoKind()
    local weapon = InventoryItemID(RANGED_SLOT)
    local classID, subClassID = ItemInfo(weapon)
    ammo.weapon = subClassID
    if classID ~= WEAPON_CLASS then
        return nil
    end
    return AMMO_KINDS[subClassID]
end

-- Ammo of that kind in your bags, for the "equip it" hint.
local function InBags(kind)
    if type(C_Container) ~= "table" or type(C_Container.GetContainerNumSlots) ~= "function"
            or type(C_Container.GetContainerItemID) ~= "function" then
        return false
    end
    for bag = BACKPACK, LAST_BAG do
        local slots = Plain(C_Container.GetContainerNumSlots(bag)) or 0
        for slot = 1, slots do
            local classID, subClassID = ItemInfo(Plain(C_Container.GetContainerItemID(bag, slot)))
            if classID == PROJECTILE_CLASS and PROJECTILE_KINDS[subClassID] == kind then
                return true
            end
        end
    end
    return false
end

-- The equipped ammo's count; on a missing API or a secret answer, the last
-- readable one (nil before any).
local function ReadCount()
    if type(GetInventoryItemCount) ~= "function" then
        ammo.countState = "missing"
        return ammo.count
    end
    local count = GetInventoryItemCount("player", AMMO_SLOT)
    if DBR.IsSecret(count) then
        ammo.countState = "secret"
        return ammo.count
    end
    if type(count) ~= "number" then
        ammo.countState = "missing"
        return ammo.count
    end
    ammo.countState = "ok"
    ammo.count = count
    return count
end

local function Pulse(icon, on)
    local pulse = icon.pulse
    if on and not pulse:IsPlaying() then
        pulse:Play()
    elseif not on then
        pulse:Stop()
    end
end

-- Count and border, as ammo (author): white and gold while fine; red and
-- pulsing at or below Warn at; greyed, red, and pulsing at 0.
local function ShowCount(icon, state, count)
    icon.count:SetText(count and tostring(count) or "?")
    local color = state == "ok" and WHITE or RED
    icon.count:SetTextColor(color[1], color[2], color[3])
    local border = state == "ok" and GOLD or RED
    icon.glow:SetBackdropBorderColor(border[1], border[2], border[3])
    icon.texture:SetDesaturated(state == "missing")
    Pulse(icon, state ~= "ok")
end

-- With Only when low on and the bars locked, an icon with a count above its
-- Warn at stays hidden. An unreadable count ("?") still shows, and unlocked
-- every icon shows, so you can place the bar.
local function HiddenAsPlenty(state, count)
    return DBR.db.consumables.onlyLow and DBR.db.locked and state == "ok" and type(count) == "number"
end

-- Whether the ammo icon shows.
local function RefreshAmmo()
    local saved = DBR.db.consumables
    local kind = saved.enabled and saved.ammo and AmmoKind() or nil
    ammo.kind = kind
    local icon = ammo.icon
    local unlocked = not DBR.db.locked
    if ammo.hover then
        icon:SetMouseClickEnabled(unlocked)
    end
    if not kind then
        ammo.state = nil
        if unlocked and saved.enabled and saved.ammo then
            icon.texture:SetTexture(DEFAULT_ICONS.arrow)
            icon.texture:SetDesaturated(false)
            icon.glow:SetBackdropBorderColor(GOLD[1], GOLD[2], GOLD[3])
            icon.count:SetText("")
            Pulse(icon, false)
            return true
        end
        return false
    end
    local itemID = InventoryItemID(AMMO_SLOT)
    ammo.itemID = itemID
    -- Nothing equipped counts as 0; an unreadable count (no API yet) stays nil, shown as "?".
    local count = 0
    if itemID then
        count = ReadCount()
    end
    local _, _, texture = ItemInfo(itemID)
    icon.texture:SetTexture(texture or DEFAULT_ICONS[kind])
    local state
    if not itemID or (count and count <= 0) then
        -- An empty ammo slot or none left: missing. Ammo of that kind in a
        -- bag is not fired until you put it in the ammo slot (found in client:
        -- Dyre used up his arrows, the slot was empty, and his quiver was
        -- full of the next tier). Dyre's words for the hint.
        state = "missing"
        ammo.hint = InBags(kind) and HINT_IN_BAGS or HINT_NOT_IN_BAGS
    elseif count and count <= saved.ammoWarn then
        state, ammo.hint = "low", "Running low."
    else
        state, ammo.hint = "ok", nil
    end
    ammo.state = state
    -- Low or missing: the border (the part that pulses) is red too (author).
    ShowCount(icon, state, count)
    return not HiddenAsPlenty(state, count)
end

-- Whether a reagent's icon shows: with a rank of its spell known (author:
-- nothing without Rebirth), the item that rank uses and how many you carry.
-- A missing or secret count keeps the last readable one for that item. free:
-- Reagent Economy, so there is nothing to count.
local function RefreshReagent(entry, free)
    local saved = DBR.db.consumables
    local reagent, icon = entry.reagent, entry.icon
    local wanted = saved.enabled and saved.reagents[reagent.key].on and not free
    local rank, index
    if wanted then
        rank, index = DBR.ReagentRank(reagent)
    end
    entry.rank, entry.rankIndex = rank, index
    if ammo.hover then
        icon:SetMouseClickEnabled(not DBR.db.locked)
    end
    if not rank then
        entry.state = nil
        return false
    end
    if entry.item ~= rank.item then
        entry.item, entry.count = rank.item, nil
    end
    local count = type(C_Item) == "table" and type(C_Item.GetItemCount) == "function"
        and C_Item.GetItemCount(rank.item) or nil
    if DBR.IsSecret(count) then
        entry.countState = "secret"
    elseif type(count) ~= "number" then
        entry.countState = "missing"
    else
        entry.countState, entry.count = "ok", count
    end
    count = entry.count
    local _, _, texture = ItemInfo(rank.item)
    icon.texture:SetTexture(texture or C_Spell.GetSpellTexture(rank.spell))
    local state = "ok"
    if count and count <= 0 then
        state = "missing"
    elseif count and count <= saved.reagents[reagent.key].warn then
        state = "low"
    end
    entry.state = state
    ShowCount(icon, state, count)
    return not HiddenAsPlenty(state, count)
end

-- What the last readable read said: food.known, food.up, food.expires, and
-- food.duration; the oil's the same.
-- The stone's icon answers for both hands, each with its own read.
local upkeep = {food = {}, oil = {slot = MAIN_HAND}, stone = {}, hands = {{slot = MAIN_HAND}, {slot = OFF_HAND}}, token = 0}

function DBR.SanitizeFoodIDs(saved)
    local ids = {}
    for id in pairs(type(saved) == "table" and saved or {}) do
        if type(id) == "number" and id > 0 and id == math.floor(id) then
            ids[id] = true
        end
    end
    return ids
end

-- Whether oils are for your class: one with mana.
function DBR.OilApplies()
    return DBR.NO_MANA_CLASSES[DBR.classFile or ""] ~= true
end

function DBR.StoneApplies()
    return NO_STONE_CLASSES[DBR.classFile or ""] ~= true
end

-- "on", "soon" (inside "Remind before a buff runs out"), "missing", or nil
-- while DBR does not know yet.
local function UpkeepState(entry)
    if not entry.known then
        return nil
    end
    if not entry.up then
        return "missing"
    end
    if not entry.expires then
        return "on"
    end
    local left = entry.expires - GetTime()
    if left <= 0 then
        return "missing"
    end
    return left <= entry.duration * DBR.db.leadPercent / 100 and "soon" or "on"
end

local function FoodAura()
    local name = C_Spell.GetSpellName(WELL_FED)
    if type(name) == "string" and not DBR.IsSecret(name) then
        local aura = C_UnitAuras.GetAuraDataBySpellName("player", name, "HELPFUL")
        if DBR.IsSecret(aura) or aura ~= nil then
            return aura
        end
    end
    if type(C_UnitAuras.GetPlayerAuraBySpellID) == "function" then
        for _, id in ipairs(FOOD_BUFF_IDS) do
            local aura = C_UnitAuras.GetPlayerAuraBySpellID(id)
            if DBR.IsSecret(aura) or aura ~= nil then
                return aura
            end
        end
    end
end

-- The game draws the buff over the icon, for when AddOn code cannot read it
-- (a whole battleground): eat, and the red icon is covered at once. It knows
-- a food by its spell ID, so the IDs you were seen with are kept.
local function CreateFoodSlot()
    if upkeep.layer then
        upkeep.layer:Hide()
        upkeep.layer = nil
    end
    if type(DBR.AuraEngineKind) ~= "function" or DBR.AuraEngineKind() == nil then
        return
    end
    local icon, ids = upkeep.food.icon, {}
    local name = C_Spell.GetSpellName(WELL_FED)
    for _, id in ipairs(WELL_FED_IDS) do
        local listed = C_Spell.GetSpellName(id)
        if listed ~= nil and not DBR.IsSecret(listed) and listed == name then
            ids[id] = true
        end
    end
    for _, id in ipairs(FOOD_BUFF_IDS) do
        ids[id] = true
    end
    for id in pairs(DBR.db.foodIDs) do
        ids[id] = true
    end
    local layer = CreateFrame("Frame", nil, icon)
    layer:SetAllPoints(icon)
    layer:SetFrameLevel(icon:GetFrameLevel() + SLOT_LEVELS_ABOVE)
    layer:EnableMouse(false)
    layer:SetAlpha(0)
    local container = DBR.CreateAuraContainer(layer)
    container:SetPoint("CENTER", icon, "CENTER")
    container:SetSize(1, 1)
    container:AddAuraSlot("food", "HELPFUL", {
        candidateFilters = {includeSpellIDs = ids},
        initializeFrame = function(button)
            button:EnableMouse(false)
            button:SetAllPoints(icon)
            local texture = button:CreateTexture(nil, "ARTWORK")
            texture:SetAllPoints()
            texture:SetTexCoord(0.07, 0.93, 0.07, 0.93)
            button:SetIcon(texture)
        end,
    })
    container:SetUnit("player")
    container:UpdateAllAuras()
    upkeep.layer = layer
end

-- In combat, a boss fight, or a battleground the last read stands, until its
-- end or your death (a food buff does not survive it).
local function ReadFood()
    if InCombatLockdown() or DBR.AuraRestriction() then
        return
    end
    local food = upkeep.food
    local aura = FoodAura()
    if DBR.IsSecret(aura) then
        return
    end
    food.known, food.up, food.expires, food.duration = true, aura ~= nil, nil, nil
    if aura then
        local expires, duration = Plain(aura.expirationTime), Plain(aura.duration)
        if expires and expires > 0 then
            food.expires, food.duration = expires, duration or 0
        end
        local id = Plain(aura.spellId)
        if id and not DBR.db.foodIDs[id] then
            DBR.db.foodIDs[id] = true
            CreateFoodSlot()
        end
    end
end

-- A hand's oil or stone: whether one is on and its seconds left; nil
-- when the client does not say. Forever lists an imbue (a poison, a Shaman's
-- or a Warlock's) apart from it, and a permanent enchant too; Classic Era
-- holds one of any kind. Neither is documented as hidden in combat.
local function HandEnchant(slot)
    local kinds = type(Enum) == "table" and Enum.ItemEnchantType
    local slots = type(Enum) == "table" and Enum.WeaponSlot
    if type(C_Item) == "table" and type(C_Item.GetWeaponEnchantInfo) == "function" and kinds and slots then
        local list = C_Item.GetWeaponEnchantInfo(slot == OFF_HAND and slots.OffHand or slots.MainHand)
        if DBR.IsSecret(list) or type(list) ~= "table" then
            return nil
        end
        for _, enchant in ipairs(list) do
            if DBR.IsSecret(enchant) or DBR.IsSecret(enchant.hasEnchant) or DBR.IsSecret(enchant.enchantType) then
                return nil
            end
            if enchant.hasEnchant and enchant.enchantType == kinds.Temporary then
                return true, Plain(enchant.timeLeft)
            end
        end
        return false
    end
    if type(GetWeaponEnchantInfo) ~= "function" then
        return nil
    end
    -- Four values a hand, or three on older clients.
    local count = select("#", GetWeaponEnchantInfo())
    local first = slot == OFF_HAND and (count % 4 == 0 and 5 or 4) or 1
    if count <= first then
        return nil
    end
    local has, left = select(first, GetWeaponEnchantInfo())
    if DBR.IsSecret(has) then
        return nil
    end
    return has == true or has == 1, Plain(left)
end

local function ReadHand(entry, slot)
    local on, left = HandEnchant(slot)
    if on == nil then
        return
    end
    entry.known, entry.up, entry.expires, entry.duration = true, on, nil, OIL_LASTS
    if on and left and left > 0 then
        entry.expires = GetTime() + left / 1000
    end
end

local function Carried(item)
    return Plain(C_Item.GetItemCount(item)) or 0
end

-- Whether you know its recipe and carry what it takes.
local function CanMake(stone)
    if not stone.recipe or not DBR.KnowsTalent(stone.recipe) then
        return false
    end
    for _, mat in ipairs(stone.mats) do
        if Carried(mat[1]) < mat[2] then
            return false
        end
    end
    local interface = type(GetBuildInfo) == "function" and select(4, GetBuildInfo()) or 0
    return not stone.cloth or interface >= FOREVER_INTERFACE or Carried(stone.cloth) > 0
end

-- The best stone for the weapon in a hand, carried before made: its item, and
-- whether you would have to make it.
local function StoneFor(slot)
    local classID, subClassID = ItemInfo(InventoryItemID(slot))
    if classID ~= WEAPON_CLASS or type(C_Item) ~= "table" or type(C_Item.GetItemCount) ~= "function" then
        return nil
    end
    local level = type(UnitLevel) == "function" and Plain(UnitLevel("player")) or nil
    local make
    for index = #STONES, 1, -1 do
        local stone, fits = STONES[index], false
        for _, set in ipairs(stone.fits) do
            fits = fits or set[subClassID] == true
        end
        if fits and (not level or level >= stone.level) then
            if Carried(stone.item) > 0 then
                return stone.item, false
            end
            make = make or CanMake(stone) and stone.item or nil
        end
    end
    return make, make ~= nil
end

-- The best oil in your bags that you can use.
local function CarriedOil()
    if type(C_Item) ~= "table" or type(C_Item.GetItemCount) ~= "function" then
        return nil
    end
    local level = type(UnitLevel) == "function" and Plain(UnitLevel("player")) or nil
    for index = #OILS, 1, -1 do
        local oil = OILS[index]
        if (not level or level >= oil.level) and (Plain(C_Item.GetItemCount(oil.item)) or 0) > 0 then
            return oil.item
        end
    end
end

local function HasMainHandWeapon()
    local classID, subClassID = ItemInfo(InventoryItemID(MAIN_HAND))
    return classID == WEAPON_CLASS and subClassID ~= FISHING_POLE
end

-- Dead or on a flight path you cannot act on it.
local function Away()
    local dead = UnitIsDeadOrGhost("player")
    local taxi = type(UnitOnTaxi) == "function" and UnitOnTaxi("player")
    return not DBR.IsSecret(dead) and dead == true or not DBR.IsSecret(taxi) and taxi == true
end

local function ShowUpkeep(entry, state, texture)
    local icon = entry.icon
    entry.state = state
    icon.texture:SetTexture(texture)
    if ammo.hover then
        icon:SetMouseClickEnabled(not DBR.db.locked)
    end
    local shown = (state == "missing" or state == "soon") and not Away()
    ShowCount(icon, shown and (state == "soon" and "low" or "missing") or "ok", nil)
    icon.count:SetText("")
    -- As the reminders (Dyre, 2026-12-29): missing is "Missing buff"'s glow or
    -- red border, running out is yellow. The food's glow stays inside its icon,
    -- so the game's picture of the buff covers it.
    local glowing = shown and state == "missing" and DBR.db.missingStyle == "glow" and DBR.GlowArt()
    if glowing then
        Pulse(icon, false)
        icon.glow:SetBackdropBorderColor(RED[1], RED[2], RED[3], 0)
    elseif shown and state == "soon" then
        icon.glow:SetBackdropBorderColor(YELLOW[1], YELLOW[2], YELLOW[3])
    end
    icon.underSlot = entry == upkeep.food and upkeep.layer ~= nil
    DBR.ShowAlert(icon, glowing)
    return shown or not DBR.db.locked
end

local function RefreshFood()
    local saved, food = DBR.db.consumables, upkeep.food
    if not (saved.enabled and saved.wellFed) then
        food.state = nil
        return false
    end
    ReadFood()
    local state = UpkeepState(food)
    if upkeep.layer then
        -- Never over a food that is running out, nor over the unlocked sample.
        upkeep.layer:SetAlpha(state == "missing" and DBR.db.locked and 1 or 0)
    end
    return ShowUpkeep(food, state, C_Spell.GetSpellTexture(WELL_FED))
end

local function RefreshOil()
    local saved, oil = DBR.db.consumables, upkeep.oil
    if not (saved.enabled and saved.weaponOil and DBR.OilApplies()) then
        oil.state = nil
        return false
    end
    oil.item = CarriedOil()
    ReadHand(oil, MAIN_HAND)
    local state = oil.item and HasMainHandWeapon() and UpkeepState(oil) or nil
    local _, _, texture = ItemInfo(oil.item or OILS[1].item)
    return ShowUpkeep(oil, state, texture)
end

-- One icon for both hands: missing on either wins, then running out. While the
-- oil's icon asks for the main hand, the stone's leaves it alone (a weapon
-- holds one of the two).
local function RefreshStone()
    local saved, stone = DBR.db.consumables, upkeep.stone
    local on = saved.enabled and saved.weaponStone and DBR.StoneApplies()
    local oiling = upkeep.oil.state == "missing" or upkeep.oil.state == "soon"
    stone.state, stone.item, stone.make, stone.slot = nil, nil, nil, nil
    for _, hand in ipairs(upkeep.hands) do
        hand.state = nil
        if on and not (oiling and hand.slot == MAIN_HAND) then
            local item, make = StoneFor(hand.slot)
            if item then
                ReadHand(hand, hand.slot)
                hand.state = UpkeepState(hand)
                if hand.state == "missing" and stone.state ~= "missing"
                        or hand.state == "soon" and stone.state ~= "missing" and stone.state ~= "soon"
                        or not stone.state then
                    stone.state, stone.item, stone.make, stone.slot = hand.state, item, make, hand.slot
                end
            end
        end
    end
    if not on then
        return false
    end
    stone.icon.missingText = stone.make and "Your weapon has no stone on it, and you can make one."
        or "Your weapon has no stone on it, and you carry some."
    local _, _, texture = ItemInfo(stone.item or STONES[2].item)
    return ShowUpkeep(stone, stone.state, texture)
end

-- Clicks (Dyre, 2026-12-27: "the stones and oils reminders, when you click on
-- them, should apply"): an unseen secure button over the oil's and the stone's
-- icon uses the item on that hand's weapon, by the template's own item action
-- and target-slot. A secure button makes its parent and what it is anchored to
-- protected, and the bar must keep changing in combat. So the button's parent
-- is UIParent, it is placed by numbers from the icon's place, and it is hidden
-- in combat: the icon still shows then, and a click goes through it.
local clicks = {buttons = {}}

local function PlaceClick(button)
    local icon = button.icon
    local x, y = icon:GetCenter()
    x, y = Plain(x), Plain(y)
    if not x or not y then
        return false
    end
    local ratio = icon:GetEffectiveScale() / button:GetEffectiveScale()
    button:SetSize(ICON_SIZE * ratio, ICON_SIZE * ratio)
    button:ClearAllPoints()
    button:SetPoint("CENTER", UIParent, "BOTTOMLEFT", x * ratio, y * ratio)
    return true
end

local function CreateClick(entry)
    local icon = entry.icon
    local button = CreateFrame("Button", icon:GetName() .. "Click", UIParent, "SecureActionButtonTemplate")
    button.icon, button.entry = icon, entry
    button:SetFrameLevel(icon:GetFrameLevel() + SLOT_LEVELS_ABOVE)
    button:RegisterForClicks("AnyUp", "AnyDown")
    button:SetAttribute("useOnKeyDown", false)
    button:SetAttribute("type1", "item")
    button:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
    button:SetScript("OnEnter", function() icon:GetScript("OnEnter")(icon) end)
    button:SetScript("OnLeave", function() GameTooltip:Hide() end)
    -- It covers the icon, so a Ctrl-drag that starts on it moves the bar.
    ammo.frame:AddDragHandle(button)
    button:Hide()
    entry.click = button
    clicks.buttons[#clicks.buttons + 1] = button
end

-- Out of combat, a button for each icon that shows and has an item to use.
local function RefreshClicks()
    if clicks.combat or InCombatLockdown() then
        return
    end
    if #clicks.buttons == 0 then
        CreateClick(upkeep.oil)
        CreateClick(upkeep.stone)
    end
    for _, button in ipairs(clicks.buttons) do
        local entry = button.entry
        local usable = DBR.db.locked and button.icon:IsShown() and entry.item and not entry.make
            and (entry.state == "missing" or entry.state == "soon")
        if usable and PlaceClick(button) then
            button:SetAttribute("item1", "item:" .. entry.item)
            button:SetAttribute("target-slot1", entry.slot)
            button:Show()
        else
            button:Hide()
        end
    end
end

-- PLAYER_REGEN_DISABLED comes before the lockdown, so the buttons can still
-- hide; none shows again until the fight is over.
local function ClicksInCombat()
    clicks.combat = true
    if not InCombatLockdown() then
        for _, button in ipairs(clicks.buttons) do
            button:Hide()
        end
    end
end

-- One timer for the next change: a warning's start, or an end.
local function ScheduleUpkeep()
    upkeep.token = upkeep.token + 1
    local token, now, due = upkeep.token, GetTime(), nil
    for _, entry in ipairs({upkeep.food, upkeep.oil, upkeep.hands[1], upkeep.hands[2]}) do
        if entry.state and entry.up and entry.expires then
            for _, at in ipairs({entry.expires - entry.duration * DBR.db.leadPercent / 100, entry.expires}) do
                if at > now and (not due or at < due) then
                    due = at
                end
            end
        end
    end
    if due then
        C_Timer.After(due - now + END_SLACK, function()
            if token == upkeep.token then
                DBR.RefreshConsumables()
            end
        end)
    end
end

-- The shown icons side by side from the bar's left edge; the bar as wide as
-- they are (the toolkit's SetContentSize keeps its left edge), hidden with none.
local function Layout(shown)
    local frame = ammo.frame
    for _, icon in ipairs(ammo.icons) do
        icon:Hide()
    end
    for index, icon in ipairs(shown) do
        icon:ClearAllPoints()
        icon:SetPoint("LEFT", frame, "LEFT", (index - 1) * (ICON_SIZE + ICON_GAP), 0)
        icon:Show()
    end
    if #shown > 0 and type(frame.SetContentSize) == "function" then
        frame:SetContentSize(#shown * ICON_SIZE + (#shown - 1) * ICON_GAP, ICON_SIZE, "LEFT")
    end
    frame:SetShown(#shown > 0)
end

-- Also in combat: nothing here is secure.
function DBR.RefreshConsumables()
    if not ammo.frame then
        return
    end
    local shown = {}
    if ammo.icon and RefreshAmmo() then
        shown[#shown + 1] = ammo.icon
    end
    local free = #ammo.reagents > 0 and DBR.ReagentsFree()
    for _, entry in ipairs(ammo.reagents) do
        if RefreshReagent(entry, free) then
            shown[#shown + 1] = entry.icon
        end
    end
    if RefreshFood() then
        shown[#shown + 1] = upkeep.food.icon
    end
    if RefreshOil() then
        shown[#shown + 1] = upkeep.oil.icon
    end
    if RefreshStone() then
        shown[#shown + 1] = upkeep.stone.icon
    end
    Layout(shown)
    RefreshClicks()
    ScheduleUpkeep()
end

local function ItemName(rank)
    local name = type(C_Item) == "table" and type(C_Item.GetItemNameByID) == "function"
        and C_Item.GetItemNameByID(rank.item) or nil
    return (type(name) == "string" and not DBR.IsSecret(name)) and name or rank.name
end

local function ShowReagentTooltip(icon)
    local entry = icon.entry
    local rank = entry.rank
    GameTooltip:SetOwner(icon, "ANCHOR_TOP")
    GameTooltip:SetText(rank and ItemName(rank) or entry.reagent.label, GOLD[1], GOLD[2], GOLD[3])
    if not DBR.db.locked then
        GameTooltip:AddLine("Drag to move the Consumables bar.", 1, 1, 1, true)
    elseif rank then
        local warn = DBR.db.consumables.reagents[entry.reagent.key].warn
        if entry.count then
            GameTooltip:AddLine(entry.count .. " left; warns at " .. warn .. ".", 1, 1, 1, true)
        end
        GameTooltip:AddLine("For " .. entry.reagent.label .. " (Rank " .. entry.rankIndex .. ").", 1, 1, 1, true)
    end
    GameTooltip:Show()
end

local function ShowTooltip(icon)
    GameTooltip:SetOwner(icon, "ANCHOR_TOP")
    GameTooltip:SetText(ammo.kind == "bullet" and "Bullets" or "Arrows", GOLD[1], GOLD[2], GOLD[3])
    if not DBR.db.locked then
        GameTooltip:AddLine("Drag to move the Consumables bar.", 1, 1, 1, true)
    else
        if ammo.count then
            GameTooltip:AddLine(ammo.count .. " left; warns at " .. DBR.db.consumables.ammoWarn .. ".", 1, 1, 1,
                true)
        end
        if ammo.hint then
            GameTooltip:AddLine(ammo.hint, 1, 1, 1, true)
        end
    end
    GameTooltip:Show()
end

local function ShowUpkeepTooltip(icon)
    local entry = icon.entry
    GameTooltip:SetOwner(icon, "ANCHOR_TOP")
    GameTooltip:SetText(icon.label, GOLD[1], GOLD[2], GOLD[3])
    if not DBR.db.locked then
        GameTooltip:AddLine("Drag to move the Consumables bar.", 1, 1, 1, true)
    elseif entry.state then
        GameTooltip:AddLine(entry.state == "soon" and "Running out." or icon.missingText, 1, 1, 1, true)
        if entry.click and entry.click:IsShown() then
            GameTooltip:AddLine("Click: " .. ItemName({item = entry.item, name = icon.label}) .. " on your "
                .. (entry.slot == OFF_HAND and "off hand." or "main hand."), 0.7, 0.7, 0.7, true)
        end
    end
    GameTooltip:Show()
end

local function CreateIcon(frame, name, onEnter)
    local icon = CreateFrame("Frame", name, frame)
    icon:SetSize(ICON_SIZE, ICON_SIZE)
    icon:SetPoint("LEFT", frame, "LEFT", 0, 0)
    -- Hover for the tooltip, never clicks: the bar stays click-through.
    if type(icon.SetMouseClickEnabled) == "function" and type(icon.SetMouseMotionEnabled) == "function" then
        ammo.hover = true
        icon:SetMouseMotionEnabled(true)
        icon:SetMouseClickEnabled(false)
        icon:SetScript("OnEnter", onEnter)
        icon:SetScript("OnLeave", function() GameTooltip:Hide() end)
    end
    icon.texture = icon:CreateTexture(nil, "ARTWORK")
    icon.texture:SetAllPoints()
    icon.texture:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    -- Small and outlined, held inside the icon, so four digits (1600 arrows) fit inside the icon
    -- (author); it scales with the bar, so it fits at every Size.
    icon.count = icon:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall")
    local font = icon.count:GetFont()
    icon.count:SetFont(type(font) == "string" and font or COUNT_FONT, COUNT_FONT_SIZE, "THICKOUTLINE")
    -- A thick outline and a shadow, to read on light icons (author).
    icon.count:SetShadowColor(0, 0, 0, 1)
    icon.count:SetShadowOffset(1, -1)
    icon.count:SetPoint("BOTTOMLEFT", 1, 2)
    icon.count:SetPoint("BOTTOMRIGHT", -2, 2)
    icon.count:SetJustifyH("RIGHT")
    icon.count:SetWordWrap(false)
    local glow = CreateFrame("Frame", nil, icon, "BackdropTemplate")
    glow:SetPoint("TOPLEFT", -BORDER - 1, BORDER + 1)
    glow:SetPoint("BOTTOMRIGHT", BORDER + 1, -BORDER - 1)
    glow:SetBackdrop({edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = BORDER})
    glow:SetBackdropBorderColor(GOLD[1], GOLD[2], GOLD[3])
    glow:EnableMouse(false)
    icon.glow = glow
    local pulse = glow:CreateAnimationGroup()
    pulse:SetLooping("BOUNCE")
    local fade = pulse:CreateAnimation("Alpha")
    fade:SetFromAlpha(1)
    fade:SetToAlpha(PULSE_LOW_ALPHA)
    fade:SetDuration(PULSE_SECONDS)
    icon.pulse = pulse
    return icon
end

local events = CreateFrame("Frame")
events:SetScript("OnEvent", function()
    DBR.RefreshConsumables()
end)

-- The food's and the oil's own events, a burst of them as one refresh.
local upkeepEvents = CreateFrame("Frame")
upkeepEvents:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_REGEN_DISABLED" then
        ClicksInCombat()
        return
    elseif event == "PLAYER_REGEN_ENABLED" then
        clicks.combat = nil
    end
    if event == "PLAYER_DEAD" then
        local food = upkeep.food
        food.known, food.up, food.expires = true, false, nil
    end
    if event == "UNIT_AURA" and (not DBR.db.consumables.wellFed or InCombatLockdown()) then
        return
    end
    if not upkeep.scheduled then
        upkeep.scheduled = true
        C_Timer.After(UPKEEP_DELAY, function()
            upkeep.scheduled = nil
            DBR.RefreshConsumables()
        end)
    end
end)

local function StartUpkeep()
    for _, event in ipairs({"PLAYER_DEAD", "PLAYER_ALIVE", "PLAYER_UNGHOST", "PLAYER_CONTROL_LOST",
        "PLAYER_CONTROL_GAINED", "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED", "PLAYER_LEVEL_UP",
        "UI_SCALE_CHANGED", "DISPLAY_SIZE_CHANGED"}) do
        upkeepEvents:RegisterEvent(event)
    end
    if type(C_RestrictedActions) == "table" then
        upkeepEvents:RegisterEvent("ADDON_RESTRICTION_STATE_CHANGED")
    end
    if type(C_EventUtils) == "table" and type(C_EventUtils.IsEventValid) == "function"
            and C_EventUtils.IsEventValid("WEAPON_ENCHANT_CHANGED") then
        upkeepEvents:RegisterEvent("WEAPON_ENCHANT_CHANGED")
    end
    upkeepEvents:RegisterUnitEvent("UNIT_AURA", "player")
end

-- A Legacy talent bought or removed. Also for a class with no Consumables
-- bar: its group buffs (a Priest's candles) follow it too.
local talents = CreateFrame("Frame")
talents:SetScript("OnEvent", function()
    DBR.RefreshConsumables()
    DBR.RefreshReminders()
end)

function DBR.InitializeConsumables(class)
    if type(C_EventUtils) == "table" and type(C_EventUtils.IsEventValid) == "function"
            and C_EventUtils.IsEventValid("TRAIT_CONFIG_UPDATED") then
        talents:RegisterEvent("TRAIT_CONFIG_UPDATED")
    end
    -- Food is for every class, so every class has the bar.
    local list = class and DBR.CONSUMABLES[class] or {}
    ammo.list = list
    local frame = CreateFrame("Frame", "DyresBuffRemindersConsumables", UIParent)
    ammo.frame = frame
    if list.ammo then
        ammo.icon = CreateIcon(frame, "DyresBuffRemindersAmmo", ShowTooltip)
        ammo.icons[#ammo.icons + 1] = ammo.icon
    end
    for _, reagent in ipairs(list.reagents or {}) do
        local icon = CreateIcon(frame, "DyresBuffRemindersReagent_" .. reagent.key, ShowReagentTooltip)
        local entry = {reagent = reagent, icon = icon}
        icon.entry = entry
        ammo.reagents[#ammo.reagents + 1] = entry
        ammo.icons[#ammo.icons + 1] = icon
    end
    -- Last, so the icons before them keep their places.
    for _, made in ipairs({
        {upkeep.food, "DyresBuffRemindersWellFed", "Well Fed", "You have no food buff."},
        {upkeep.oil, "DyresBuffRemindersWeaponOil", "Weapon oil", "Your weapon has no oil, and you carry some."},
        {upkeep.stone, "DyresBuffRemindersWeaponStone", "Weapon stone", ""},
    }) do
        local icon = CreateIcon(frame, made[2], ShowUpkeepTooltip)
        icon.entry, icon.label, icon.missingText = made[1], made[3], made[4]
        -- Inside the icon, so the game's food buff covers it whole.
        icon.glow:ClearAllPoints()
        icon.glow:SetAllPoints(icon)
        DBR.CreateAlert(icon)
        made[1].icon = icon
        ammo.icons[#ammo.icons + 1] = icon
    end
    CreateFoodSlot()
    DBR.toolkit.CreateWidget({
        addon = addonName, key = "consumables", title = "Consumables", frame = frame,
        store = DBR.db.consumables, width = ICON_SIZE, height = ICON_SIZE, point = DEFAULT_POINT,
        sizes = DBR.WIDGET_SIZES,
    })
    -- The icons cover the bar: a drag that starts on one moves the bar.
    -- Locked they let clicks through, so the bar itself takes a Ctrl-drag.
    for _, icon in ipairs(ammo.icons) do
        frame:AddDragHandle(icon)
    end
    DBR.AddCtrlMove(frame)
    -- The bar moved (a drop, a reset, a profile, its Size): the click buttons
    -- are placed by numbers, so they follow here.
    hooksecurefunc(frame, "SetPoint", RefreshClicks)
    -- SPELLS_CHANGED: a new rank of a reagent's spell uses another item.
    for _, event in ipairs({"BAG_UPDATE_DELAYED", "PLAYER_EQUIPMENT_CHANGED", "PLAYER_ENTERING_WORLD",
        "SPELLS_CHANGED"}) do
        events:RegisterEvent(event)
    end
    events:RegisterUnitEvent("UNIT_INVENTORY_CHANGED", "player")
    StartUpkeep()
    DBR.RefreshConsumables()
end

function DBR.ConsumablesWidget()
    return ammo.frame
end

-- /dbr debug asks the client for items it has not loaded yet (found in
-- client: an unseen seed's name is nil, not a wrong ID); the answer
-- (ITEM_DATA_LOAD_RESULT, pinned ItemDocumentation.lua) prints its name, or
-- that no such item exists.
local loading = {pending = {}}

local function CachedName(item)
    local name = type(C_Item) == "table" and type(C_Item.GetItemNameByID) == "function"
        and C_Item.GetItemNameByID(item) or nil
    return (type(name) == "string" and not DBR.IsSecret(name)) and name or nil
end

local function LoadName(item)
    if type(C_Item) ~= "table" or type(C_Item.RequestLoadItemDataByID) ~= "function" then
        return "(not cached)"
    end
    if not loading.frame then
        loading.frame = CreateFrame("Frame")
        loading.frame:SetScript("OnEvent", function(_, _, itemID, success)
            if DBR.IsSecret(itemID) or not loading.pending[itemID] then
                return
            end
            loading.pending[itemID] = nil
            if success == true then
                DBR.Report(string.format("debug reagent item=%d itemName=%s (loaded)", itemID,
                    DBR.Describe(CachedName(itemID))))
            else
                DBR.Report(string.format("debug reagent item=%d not found: the ID is wrong on this client", itemID))
            end
            if next(loading.pending) == nil then
                loading.frame:UnregisterEvent("ITEM_DATA_LOAD_RESULT")
            end
        end)
    end
    loading.pending[item] = true
    loading.frame:RegisterEvent("ITEM_DATA_LOAD_RESULT")
    C_Item.RequestLoadItemDataByID(item)
    return "(not cached, loading)"
end

-- /dbr debug, a reagent's lines: each rank's spell and item, with the
-- names the client gives, so one run confirms the IDs on Forever.
local function ReportReagent(entry)
    local reagent = entry.reagent
    for index, rank in ipairs(reagent.ranks) do
        local spellName = C_Spell.GetSpellName(rank.spell)
        local itemName = CachedName(rank.item) or LoadName(rank.item)
        local count = type(C_Item) == "table" and type(C_Item.GetItemCount) == "function"
            and C_Item.GetItemCount(rank.item) or nil
        DBR.Report(string.format("debug reagent %s r%d spell=%d spellName=%s known=%s item=%d itemName=%s count=%s",
            reagent.key, index, rank.spell, DBR.Describe(spellName),
            tostring(C_SpellBook.IsSpellKnown(rank.spell) == true), rank.item, DBR.Describe(itemName),
            DBR.Describe(count)))
    end
    local saved = DBR.db.consumables.reagents[reagent.key]
    if not entry.rankIndex then
        DBR.Report(string.format("debug reagent %s on=%s rank=not known warnAt=%s", reagent.key,
            tostring(saved.on), tostring(saved.warn)))
        return
    end
    DBR.Report(string.format("debug reagent %s on=%s rank=%s count=%s countAPI=%s warnAt=%s state=%s",
        reagent.key, tostring(DBR.db.consumables.reagents[reagent.key].on), tostring(entry.rankIndex),
        tostring(entry.count), tostring(entry.countState), tostring(DBR.db.consumables.reagents[reagent.key].warn),
        tostring(entry.state)))
end

-- /dbr debug: what Dyre needs to confirm ammo on Forever in one line.
function DBR.ReportConsumablesDebug()
    DBR.Report("debug reagentsFree=" .. tostring(DBR.ReagentsFree()) .. " talent="
        .. tostring(DBR.KnowsTalent(REAGENT_ECONOMY)))
    if not ammo.frame then
        return
    end
    local saved, food, oil = DBR.db.consumables, upkeep.food, upkeep.oil
    local ids = {}
    for id in pairs(DBR.db.foodIDs) do
        ids[#ids + 1] = id
    end
    table.sort(ids)
    local on, left = HandEnchant(MAIN_HAND)
    local carried = CarriedOil()
    DBR.Report(string.format("debug wellFed on=%s known=%s up=%s left=%s state=%s slot=%s seenIDs=%s",
        tostring(saved.wellFed), tostring(food.known), tostring(food.up),
        food.expires and tostring(math.floor(food.expires - GetTime())) or "none", tostring(food.state),
        tostring(upkeep.layer ~= nil), #ids > 0 and table.concat(ids, ",") or "none"))
    DBR.Report(string.format("debug weaponOil on=%s applies=%s carried=%s weapon=%s enchanted=%s msLeft=%s state=%s",
        tostring(saved.weaponOil), tostring(DBR.OilApplies()), tostring(carried),
        tostring(HasMainHandWeapon()), tostring(on), tostring(left), tostring(oil.state)))
    for _, hand in ipairs(upkeep.hands) do
        local item, make = StoneFor(hand.slot)
        local stoned, rest = HandEnchant(hand.slot)
        DBR.Report(string.format("debug weaponStone slot=%d on=%s applies=%s stone=%s make=%s enchanted=%s msLeft=%s state=%s",
            hand.slot, tostring(saved.weaponStone), tostring(DBR.StoneApplies()), tostring(item), tostring(make),
            tostring(stoned), tostring(rest), tostring(hand.state)))
    end
    for _, button in ipairs(clicks.buttons) do
        DBR.Report(string.format("debug consumableClick %s shown=%s item=%s slot=%s", button.icon.label,
            tostring(button:IsShown()), tostring(button:GetAttribute("item1")),
            tostring(button:GetAttribute("target-slot1"))))
    end
    for _, entry in ipairs(ammo.reagents) do
        ReportReagent(entry)
    end
    if not ammo.icon then
        return
    end
    local itemID = ammo.itemID
    local name = itemID and type(C_Item) == "table" and type(C_Item.GetItemNameByID) == "function"
        and C_Item.GetItemNameByID(itemID) or nil
    DBR.Report(string.format("debug ammo on=%s weapon=%s kind=%s ammoID=%s name=%s count=%s countAPI=%s "
        .. "warnAt=%s state=%s shown=%s",
        tostring(DBR.db.consumables.enabled and DBR.db.consumables.ammo), tostring(ammo.weapon),
        tostring(ammo.kind), tostring(itemID), DBR.Describe(name), tostring(ammo.count),
        tostring(ammo.countState), tostring(DBR.db.consumables.ammoWarn), tostring(ammo.state),
        tostring(ammo.frame and ammo.frame:IsShown())))
end
