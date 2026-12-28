local _, DBR = ...

-- The buffs each class is reminded of (author-approved for v1: Mage, Warlock,
-- Druid, Priest, and Paladin self buffs). Classic spell IDs; a buff counts by
-- name, so every rank does. Left out as situational, cast on chosen members
-- (author): Dampen and Amplify Magic, and Paladin Blessings.
--
-- key: saved per character, unique across classes. spells: the ranks you can
-- cast yourself, lowest first. A click casts your highest known rank's
-- name (a language can name ranks apart), unless prefer is given: then a click
-- recasts the one you used last, else the first of prefer you know (for buffs
-- with several spells, such as a Mage's armors); with best, always the first
-- of prefer you know, never the last one (Demon Armor). group: the buff also goes on
-- your party or raid (a setting, on by default); mana means only members who
-- use mana count. group.spells are the group-wide versions, best last, each
-- with its reagent; they count as the buff, and a click casts the best one
-- you know and carry the reagent for when two or more members lack it.
-- cancelForm: a click while shapeshifted leaves the form first. others: the
-- spell can go on another player, though DBR watches one unit only; with
-- group, it puts the reminder in the Group buffs bar (author: a buff that can
-- go on another player is a group buff). tank: that unit is your group's
-- tank (the Tank role), else you. forget: spells that count as the buff but
-- are never remembered for the click (a Hunter's Cheetah and Pack, which
-- daze you when you are hit). bang: the click casts with "!" ("/use !Name"),
-- which never takes the buff down when it is already up (a Hunter's
-- aspects toggle). combatAspect: the combat aspect button watches for
-- the forget spells (travel aspects) when combat starts. lead: the buff's
-- own "remind before it runs out" setting, {min, max, step, default} in
-- seconds, instead of the shared one (author: Battle Shout, "I usually don't
-- let BS get below 1 min"). combatWindow: a short or situational buff
-- (author's rule), shown only when needed: missing or within its lead, out
-- of combat and in it (DBR's own timing in combat); every other buff is
-- always shown. duration is its length when no out-of-combat read gave one.
-- castOnYou: its cast always lands on you too (Battle Shout), so any cast of
-- it in combat restarts its time.
-- pet: "hunter" or "warlock" (author, 1.5.0: "a 'no pet up' warning"): not
-- an aura; shown, also in combat, while you have no living pet (the game's
-- own [nopet] and [@pet,dead], so no reads), hidden while mounted, and, for a
-- Warlock, after a Demonic Sacrifice (sacrifice: its buffs). revive: the
-- Hunter's Revive Pet, for a dead pet.
-- pact: the Demonic Pact talent (a Warlock's Pet reminder): with it, a
-- Demonic Sacrifice no longer hides the Pet reminder, and the sacrificed demon
-- is marked red. demonBar: the Pet reminder is a bar of summon buttons, one
-- per demon you know (Reminders.lua's demon bar).
-- sacrificeCast (hiddenlol on CurseForge, 2026-11-29): not an aura; shown,
-- also in combat, while a demon is out (the game's own [nopet] and
-- [@pet,dead]) and none of the sacrifice buffs is on you; a click casts the
-- spell. soulLink: its buff, which hides it unless you know pact.
-- sacrificeLasts: how long the sacrifice buffs last (120 minutes on
-- Forever, Dyre, 2026-12-01), for your own sacrifice while auras cannot be read.
-- linkCast (Dyre, 2026-11-29): Soul Link, not an aura; shown, also in
-- combat, while a demon is out and its buff (linkBuff) is not on you; a click
-- casts it. Subdued (grey, no red) while you lack the mana for it.
-- tooltip: the switch's tooltip, instead of the usual one.
-- tankOnly: shown only solo, or as your group's designated tank (the Tank
-- role, or a raid's main tank), or with the player's "Always show" switch.
-- knownBy: the spells that make it apply, instead of spells.
-- lockout: a debuff the cast leaves that stops the next one (Weakened Soul),
-- {spell, seconds}: while it is up on the watched unit the reminder counts it
-- down and is not red. late: its default place is after the row's others,
-- which keep theirs.
-- petSpell: your pet casts it, not you. It applies only while a living pet
-- of yours has it on its pet bar (any rank: one name for all of them).
-- Demonic Sacrifice's buffs, each with the Summon spell of the demon it came
-- from (Good-to-Go's Camelot and TBC Buff-Duty-Spells data): Burning Wish
-- (Imp), Fel Stamina (Voidwalker), Touch of Shadow (Succubus; 35701, TBC's
-- Felguard), Fel Energy (Felhunter).
DBR.SACRIFICE_DEMONS = {[18789] = 688, [18790] = 697, [18791] = 712, [18792] = 691, [35701] = 30146}
local SACRIFICE_BUFFS = {18789, 18790, 18791, 18792, 35701}
-- Demonic Pact, a Forever Demonology talent (TalentsForeverBook Data.lua,
-- beta build 1.60.1.70755: spell 425464, passive): "Your Demonic Sacrifice
-- effect is no longer cancelled by summoning a different Demon pet.
-- Resummoning the sacrificed pet will still cancel the effect." (Dyre's
-- in-game tooltip, 2026-11-29).
local DEMONIC_PACT = 425464
-- Soul Link: spell 19028 (TalentsForeverBook Data.lua, Demonology row 5; it
-- needs a point in Demonic Sacrifice, req = 10, as in Classic), buff 25228
-- (Good-to-Go's Camelot data).
local SOUL_LINK, SOUL_LINK_BUFF = 19028, 25228

DBR.BUFFS = {
    MAGE = {
        {key = "arcaneIntellect", label = "Arcane Intellect", on = true,
            spells = {1459, 1460, 1461, 10156, 10157},
            group = {mana = true, spells = {{spell = 23028, reagent = 17020}}}},
        {key = "mageArmor", label = "Armor (Frost, Ice, or Mage Armor)", on = true,
            spells = {168, 7300, 7301, 7302, 7320, 10219, 10220, 6117, 22782, 22783, 27124, 27125, 30482},
            -- Ice, then Frost, then Mage Armor (Dyre, 2026-11-30: "Mage Armor is
            -- notably weaker than Ice/Frost"), so a Mage new to DBR gets the stronger one.
            prefer = {7302, 168, 6117}, recasts = "armor"},
        -- Off at first (author, 1.3.0: "add to DBR, off by default"). One
        -- reminder, as MTF's: the two cannot be on you together, so either
        -- counts; a click recasts the one you cast last, else Dampen.
        -- recasts: the tooltip says a click recasts the armor or spell you
        -- used last (an MTF player on CurseForge, 2026-12-01; Dyre: "let's
        -- add a clear tooltip"). Not on Demon Armor (Dyre: "once you get it,
        -- you never go back to Demon Skin").
        {key = "dampen", label = "Dampen or Amplify Magic", on = false,
            spells = {604, 8450, 8451, 10173, 10174, 1008, 8455, 10169, 10170}, prefer = {604, 1008},
            recasts = "spell"},
    },
    -- Any aspect counts as up (author); a click recasts the last combat aspect
    -- you cast (Hawk, Monkey, Viper, Wild, Beast), else Hawk, else Monkey.
    -- combatAspect (Dyre, 1.8.0): shown only when there is a problem (no
    -- aspect; in combat, Pack, or Cheetah unless speedOk in Speed-Running),
    -- with its own size (Reminders.lua). TBC's Hawk 27044, Viper 34074, and
    -- Wild 27045 count too.
    HUNTER = {
        {key = "aspect", label = "Aspect", on = true,
            spells = {13165, 14318, 14319, 14320, 14321, 14322, 25296, 27044, 13163, 34074, 20043, 20190, 27045,
                13161, 5118, 13159},
            prefer = {13165, 13163}, forget = {5118, 13159}, bang = true, combatAspect = true,
            speedOk = {5118}},
        -- Call Pet; a click calls it, or revives it when it is dead (a
        -- right-click always revives).
        {key = "hunterPet", label = "Pet", on = true, pet = "hunter", spells = {883}, revive = 982},

    },
    -- Battle Shout reaches your party, so it sits in Group buffs (author: a
    -- buff that can go on another player); DBR watches it on you. It needs
    -- rage, which runs out soon after a fight.
    WARRIOR = {
        {key = "battleShout", label = "Battle Shout", on = true, others = true,
            spells = {6673, 5242, 6192, 11549, 11550, 11551, 25289},
            lead = {min = 5, max = 120, step = 5, default = 60}, combatWindow = true, duration = 120,
            castOnYou = true},
    },
    WARLOCK = {
        -- Demon Skin counts as Demon Armor before you learn it.
        {key = "demonArmor", label = "Demon Armor", on = true,
            spells = {687, 696, 706, 1086, 11733, 11734, 11735}, prefer = {706, 687},
            -- best: a click always casts the best known, never the last one
            -- (Dyre, 2026-12-01: "once you get it, you never go back to Demon
            -- Skin"; "Yes, best known").
            best = true},
        -- Summon Imp, Voidwalker, Succubus, Felhunter, Felguard (TBC); a click
        -- demonBar (Dyre, 2026-11-29): a bar of one summon button per demon
        -- you know, the last one you summoned with a gold border. After a
        -- Demonic Sacrifice no pet is wanted, unless you know Demonic Pact:
        -- then the bar shows and the sacrificed demon has a red highlight
        -- (summoning it again cancels the effect; Dyre: "Let the warlock
        -- decide").
        {key = "warlockPet", label = "Pet (your demon)", on = true, pet = "warlock", demonBar = true,
            spells = {688, 697, 712, 691, 30146}, prefer = {688, 697, 712, 691, 30146},
            sacrifice = SACRIFICE_BUFFS, pact = DEMONIC_PACT},
        -- Demonic Sacrifice (hiddenlol on CurseForge, 2026-11-29: "if I have
        -- the talent applied and have not got a buff from it, show the
        -- sacrifice current pet button to click"). Tooltip: Dyre's words.
        -- Soul Link (its buff 25228, Good-to-Go's Camelot data) keeps a demon
        -- out, so it hides this reminder, unless you know Demonic Pact, which
        -- wants both.
        {key = "demonicSacrifice", label = "Demonic Sacrifice", on = true, sacrificeCast = true,
            spells = {18788}, sacrifice = SACRIFICE_BUFFS, soulLink = SOUL_LINK_BUFF, pact = DEMONIC_PACT,
            sacrificeLasts = 7200, tooltip = "Sacrifice a demon to gain more power."},
        -- Soul Link (Dyre, 2026-11-29). Without Demonic Pact, a demon out
        -- shows both this and Demonic Sacrifice: that is the moment you
        -- choose. Link, and the Sacrifice reminder goes; sacrifice, and the
        -- demon goes, so this goes too. Choose neither, and both stay.
        {key = "soulLink", label = "Soul Link", on = true, linkCast = true,
            spells = {SOUL_LINK}, linkBuff = SOUL_LINK_BUFF, pact = DEMONIC_PACT,
            tooltip = "Show an icon while your demon is out and Soul Link is not up; click it to cast it."},
        -- The Imp's Fire Shield (Dyre, 2026-12-04: "something similar to the
        -- Druid Thorns reminder"): on your group's tank, else on you, with
        -- Thorns' settings. Only while your Imp is out and knows it, any rank
        -- (petSpell: read from its pet bar). A click casts it by name, so the
        -- Imp uses its highest rank.
        {key = "fireShield", label = "Fire Shield", on = true, others = true, tank = true, petSpell = true,
            spells = {2947, 8316, 8317, 11770, 11771, 27269}},

    },
    DRUID = {
        {key = "markOfTheWild", label = "Mark of the Wild", on = true, cancelForm = true,
            spells = {1126, 5232, 6756, 5234, 8907, 9884, 9885},
            group = {spells = {{spell = 21849, reagent = 17021}, {spell = 21850, reagent = 17026}}}},
        -- On the tank (author, a Druid player): solo or with no tank, on you.
        {key = "thorns", label = "Thorns", on = true, cancelForm = true, others = true, tank = true,
            spells = {467, 782, 1075, 8914, 9756, 9910}},
    },
    -- Self buffs only (author-approved): blessings are per member and
    -- situational, and PallyPower covers them.
    PALADIN = {
        -- Only when you may tank (author, 1.5.0: "only come up if I'm a
        -- designated Tank in Group/Raid, or, if solo"), or with the player's
        -- "Always show" switch.
        {key = "righteousFury", label = "Righteous Fury", on = true, spells = {25780}, tankOnly = true},
    },
    PRIEST = {
        {key = "fortitude", label = "Power Word: Fortitude", on = true,
            spells = {1243, 1244, 1245, 2791, 10937, 10938},
            group = {spells = {{spell = 21562, reagent = 17028}, {spell = 21564, reagent = 17029}}}},
        {key = "innerFire", label = "Inner Fire", on = true,
            spells = {588, 7128, 602, 1006, 10951, 10952}},
        {key = "divineSpirit", label = "Divine Spirit", on = false,
            spells = {14752, 14818, 14819, 27841},
            group = {mana = true, spells = {{spell = 27681, reagent = 17029}}}},
        {key = "shadowProtection", label = "Shadow Protection", on = false,
            spells = {976, 10957, 10958},
            group = {spells = {{spell = 27683, reagent = 17029}}}},
        -- RyleyD on CurseForge; Dyre, 2026-12-27: "one icon in both scenarios
        -- that casts on the tank if there is one, or me otherwise"; "make it
        -- on by default, it works well and is helpful".
        {key = "powerWordShield", label = "Power Word: Shield", on = true, others = true, tank = true,
            spells = {17, 592, 600, 3747, 6065, 6066, 10898, 10899, 10900, 10901},
            combatWindow = true, duration = 30, lockout = {spell = 6788, seconds = 15}, late = true,
            tooltip = "Show an icon when your group's tank, or you with no tank, can get a new Power Word: Shield; "
                .. "click it to cast it."},
    },
}

-- Headmaster's Charge (Dyre, 2026-12-23: "a popular staff click-effect";
-- Wowhead forever item=13937: "Use: Gives 20 additional intellect to party
-- members within 30 yards. (10 Min Cooldown)"; spell=18264, a 15-minute
-- buff). item: known only while that item is in that slot, and a click uses
-- the slot ("/use 16"). Your own buff only, no count (Dyre). The buff's ID is
-- Wowhead's spell 18264, not checked in client (Dyre: "go with the published
-- wowhead spell id"). Every class that can use a staff.
local HEADMASTERS_CHARGE = {key = "headmastersCharge", label = "Headmaster's Charge", on = true,
    spells = {18264}, item = {id = 13937, slot = 16},
    tooltip = "Show an icon while you have Headmaster's Charge equipped and lack its buff; click it to use the staff."}
for _, class in ipairs({"DRUID", "HUNTER", "MAGE", "PRIEST", "SHAMAN", "WARLOCK", "WARRIOR"}) do
    DBR.BUFFS[class] = DBR.BUFFS[class] or {}
    table.insert(DBR.BUFFS[class], HEADMASTERS_CHARGE)
end

-- Warnings, on-screen messages rather than icons (author, 1.5.0: "use the
-- same mechanism (Message Box on-screen, like DCM) for the taunting-warnings
-- ... instead of using icons"), for a group or raid where you are not the
-- designated tank. kind: "fury" (Righteous Fury up; spells) or "petTaunt"
-- (your pet's taunt on autocast; petTaunts, every rank, by name). knownBy:
-- the spells that make it apply (a pet's spells are not yours). Each has its
-- own switch under Reminders, on at first.
-- Dyre's Toolkit 2.9.0 has the Pet Taunt warning too (DBR 1.5.0's, moved).
-- It claims this Owners kind as "DyresToolkit"; while it owns it, DBR's copy
-- stays quiet (Dyre, 2026-11-13: "Have DBR check to see if DT is installed,
-- and if so, supress it's pet taunt warning and depend on DT's").
DBR.PET_TAUNT_KIND = "warn:petTaunt"
DBR.WARNINGS = {
    PALADIN = {
        {key = "furyOff", label = "Warn: Righteous Fury on when not tanking", kind = "fury", spells = {25780},
            knownBy = {25780}},
    },
    HUNTER = {
        {key = "hunterPetTaunt", label = "Warn: pet taunt on in a group", kind = "petTaunt",
            petTaunts = {2649, 14916, 14917, 14918, 14919, 14920, 14921, 27047}, knownBy = {883}},
    },
    -- The Voidwalker's Torment and Suffering; the Felguard's Anguish (TBC).
    WARLOCK = {
        {key = "warlockPetTaunt", label = "Warn: pet taunt on in a group", kind = "petTaunt",
            petTaunts = {3716, 7809, 7810, 7811, 11774, 11775, 27270, 17735, 17750, 17751, 17752, 27271, 33701, 33698, 33699, 33700}, knownBy = {697, 30146}},
        -- Soulstone.lua times and shows it (Dyre, 2026-12-25); knownBy: Create Soulstone's ranks.
        {key = "soulstoneEnding", label = "Warn: Soulstone ending", kind = "soulstone",
            knownBy = {693, 20752, 20755, 20756, 20757}},
    },
}
