# Changelog

Player-facing changes for each Dyre's Buff Reminders release, newest first.
The release builder copies the section for the TOC version into the GitHub
release notes and the CurseForge changelog, and fails if that section is
missing.

## 1.31.0
### Features
- Mages: you can now tell your **Heating Up** stacks apart. One stack is a faint left arc, two is a bright one, and three is both arcs. This needs the latest Dyre's Toolkit. Thanks to user_kknnzo4ewmlh406z on CurseForge for the idea!
- Mages: new **Fire Blast arc**, a small arc of flames with your other arcs while Fire Blast is ready. It only shows in a fight, and it's on by default. Under **Procs** in `/dbr` you can put it at the top or the bottom, or turn it off. This also needs the latest Dyre's Toolkit. This one came from user_kknnzo4ewmlh406z too!

## 1.30.0
### Features
- **A softer sound for stacks:** combo points and Arcane Blast stacks now play a quiet little bell on new installs, instead of the bassoon. It still rises as you build. Heating Up and Fingers of Frost ring the same bell at each stack. If you already use Dyre's Buff Reminders, your sounds stay as they are. To switch, open `/dbr` and set **Note set** to **Soft bell**. For the two procs, pick **Dyre's Soft Bell** in their sound menus. This needs the latest Dyre's Sounds. Thanks to the player who said it sounded like a circus orchestra!
- The combo point sounds are now in the **Combo point counter** section of `/dbr`, right with the counter, for Rogues and Druids. They used to be at the bottom of the page. Pick a **Note set** and you'll hear it.

## 1.29.1
### Fixes
- The **Weapon stone**, **Weapon oil**, and **Well Fed** icons now glow while something's missing, like your other reminders, and turn yellow when it's about to run out. If you picked **Red border** under **Missing buff** in `/dbr`, they follow that too.

## 1.29.0
### Features
- Priests: new **Power Word: Shield** reminder, one icon you can put anywhere. In a group with a tank, it watches the tank, and a click shields them. Solo, or with no tank in reach, it watches you. It stays quiet while **Weakened Soul** is up, then comes back when you can shield again. In a fight the game doesn't let AddOns see the tank's buffs, so there it goes by your own casts. It's on by default. If you don't want it, turn it off under **Reminders** in `/dbr`. Thanks to RyleyD on CurseForge for the idea!

### Fixes
- Druids: clicking the **Thorns** icon in a fight now restarts its time even when the tank isn't your target.

## 1.28.0
### Features
- Click the **Weapon oil** or **Weapon stone** icon to put one on. It uses the best one in your bags that fits. If both your weapons need a stone, the first click does your main hand and the next one does your off hand. In a fight the icons still show, but you can't click them, because the game doesn't let AddOns change buttons in combat.

## 1.27.0
### Features
- Warlocks: when the **Soulstone** you put on someone has 1 minute left, you now see a message on screen and hear a sound, even in a fight. That gives you time to make a new stone and get near your healer. Turn it off, or pick another sound, at **Warn: Soulstone ending** under **Reminders** in `/dbr`. Thanks to edwin_isme619 on CurseForge for the idea!
- New **Weapon oil** reminder in the **Consumables** bar. If you carry a wizard or mana oil and your weapon has none on, or it's about to run out, a red icon shows, in and out of combat. No oil in your bags? No reminder. It's on by default, and greyed out for Warriors and Rogues.
- New **Weapon stone** reminder, the same idea for melee. If your weapon has no sharpening stone or weightstone on it, a red icon shows when you carry one that fits, or when you're a Blacksmith with the recipe and materials to make one. It checks both hands. It's on by default, and greyed out for Mages, Priests, and Warlocks.
- New **Well Fed** reminder in the same bar, for every class. It shows a red icon while you have no food buff, and it comes back after you die, even in a battleground. It's off by default, so turn it on under **Consumables** in `/dbr`. You can't click these icons to eat or treat your weapon. Thanks to the CurseForge player who asked for food and oil!

### Fixes
- With the **Reagent Economy** Legacy talent, the **Consumables** bar no longer flashes red for reagents you don't need, like Arcane Powder. Their icons hide, and a click on a group buff's icon casts the group version even with no reagents in your bags. Thanks to BilboSwaggeens on CurseForge for the report!
- Turning off **Reminders** no longer turns off the **Arcane Blast counter**, the **Combo point counter**, or the combo point chimes. Each one follows only its own switch now. Before, the bar, the arcs, and the sounds could all go away while the counter still looked like it was on. Thanks to the CurseForge player who reported it.

## 1.26.0
### Features
- New **Only with a tank** setting for Thorns and the Imp's Fire Shield. Turn it on, and the reminder shows only while your group has a tank. Solo, or with no tank in reach, it stays quiet. If you're the group's tank, it still reminds you to buff yourself. It's off by default. Thanks to odintge on CurseForge for the idea!
- Wield **Headmaster's Charge**? DBR now reminds you when its Intellect buff is missing, and a click on the icon uses the staff. While the staff is on cooldown, the icon shows the time left instead of glowing. It's on for every class that can use a staff, and it only shows while the staff is equipped.

## 1.25.0
### Features
- Right-click a group buff's icon to cast the group version, like Arcane Brilliance, Gift of the Wild, or Prayer of Fortitude, however many people are missing the buff. Left-click works as before. If you'd rather left-click always cast the single-target buff, turn off the new **Smart group buff** setting under the buff's **also your group** switch in `/dbr`. It's greyed out until you learn the group version. Thanks to meitran on CurseForge for the idea!

## 1.24.2
### Features
- Group buffs save your reagents now. A click casts the group version, like Arcane Brilliance, Gift of the Wild, or Prayer of Fortitude, only once three or more people, you included, are missing the buff. Before, it took just two. For a smaller group you get the single-target buff, one click per person. Set your own number, from 2 to 10, under each buff's **also your group** switch in `/dbr`.

## 1.24.1
### Fixes
- The **Arcane Blast counter** and the **Combo point counter** are on now, as they should have been from the start. If you'd rather not see one, turn it off under its name in `/dbr`.

## 1.24.0
### Features
- **Stack counters** for Mages, Rogues, and Druids. Pick a stack target, and a row of cells shows your stacks: blue under your target, green at it, and red past it. Mages on Forever get an **Arcane Blast counter** with an 18-second timer from your first cast, and a note for each stack that rises as they build, if you want one. Rogues, and Druids in Cat Form, get a **Combo point counter** in combat or while you target an enemy. If you have Dyre's Threat and Combat Tools, the combo point bar starts right on top of your swing timer and moves with it until you drag it somewhere else. Choose a bar you can snap to other frames, like a swing timer, or an arc on the left, right, or both sides of your character, then set its size and opacity. Both are off until you turn them on under Arcane Blast counter or Combo point counter in `/dbr`. They need the newest Dyre's Toolkit.
- **One ring for every arc.** With the newest Dyre's Toolkit, the proc arcs and an arc counter sit in one ring around your character, each in its own lane, so they never overlap. You move and size them together as one Arcs box with `/dbr unlock`, and **Arc size** replaces Proc arc size. A counter you turn off makes room for the rest.

## 1.23.0
### Features
- Mage: **Heating Up** is now a proc, with Fire arcs and a sound. The left arc shows from your first stack, and both arcs show at three, when your next Pyroblast is fastest. The sound plays as each stack goes on, and the arcs drain with the time left. It has its own switches, sound, and look under Procs. Thanks to brainsenhh on CurseForge for the idea.
- **Low mana warning**, for every class with mana. Turn it on under Low mana warning in `/dbr`, and "Low mana" pulses on screen while your mana is at or below 33%, so you notice it before the next pull, not halfway through it. Start a fight that low, and you hear it too. Set your own percent, turn the warning or the sound off, and drag the warning anywhere with `/dbr unlock`. On Forever the sound is always the game's voice saying "Low mana", because the game hides your mana from AddOns. On Classic Era you can pick any sound. Needs Dyre's Sounds for the sound. Thanks to FreedomIsntFree on CurseForge for the idea.
- **Low health warning**, for every class. It works like the low mana warning: turn it on under Low health warning in `/dbr`, and "Low health" pulses red on screen while your health is at or below 30%. Start a fight that low, and you hear it too.

### Fixes
- Mage, on a Portuguese client: the Arcane Intellect button now casts your highest rank. The game gives rank 1 the same name as Arcane Brilliance there, so a click could cast the wrong one. Thanks to the CurseForge player who reported it.

## 1.22.2
### Fixes
- "Warn: pet taunt on in a group" works from this AddOn's settings again when you also have Dyre's Threat and Combat Tools. Before, it was greyed out and you had to change it there. It's one switch now, and you can flip it in either place.
- Hunter: with the aspect bar's Show set to "When missing", the bar now stays hidden in a fight when you start it with Hawk, Monkey, or another combat aspect up. Before, it popped up in every fight. Start one with no aspect, or with Cheetah or Pack up, and the bar is there to swap.

### Other changes
- The same as 1.22.1, which never made it to CurseForge.

## 1.22.1
### Fixes
- "Warn: pet taunt on in a group" works from this AddOn's settings again when you also have Dyre's Threat and Combat Tools. Before, it was greyed out and you had to change it there. It's one switch now, and you can flip it in either place.
- Hunter: with the aspect bar's Show set to "When missing", the bar now stays hidden in a fight when you start it with Hawk, Monkey, or another combat aspect up. Before, it popped up in every fight. Start one with no aspect, or with Cheetah or Pack up, and the bar is there to swap.

## 1.22.0
### Other changes
- The Aspect bar and Consumables settings can now show up in a class AddOn's settings too, so you can change them there or here.

## 1.21.1
### Fixes
- If you played before 1.21.0, the Mage Clearcasting and Nature's Grace arcs stayed off after the update, because your old setting was kept. They're on now, once. If you'd rather not see them, turn them off under Procs and they'll stay off.

## 1.21.0
### Features
- Proc arcs now come in six looks: Arcane (a storm of crackling lightning, with more bolts than before), Fire, Frost, Shadow, Steel, a sharp steel blade for melee procs, and Nature, braided vines with lush leaves. Fingers of Frost starts on Frost, Nightfall on Shadow, a Druid's Clearcasting and Nature's Grace on Nature, Decimation and Flurry on Fire, and Overpower, Revenge, Mongoose Bite, Counterattack, Riposte, and Quick Strikes on Steel. Pick a look for each proc under Procs, and give the Arcane or Steel look any color you like. A change shows the arcs on screen right away, so you can see it, and `/dbr show fire` (or arcane, frost, shadow, steel, nature) shows a look even when none of your procs uses it. Needs Dyre's Toolkit 2.25.0 or later. Thanks to invalidcommand on CurseForge for the idea.
- Rogue: Riposte gets arcs and a sound the moment it's usable after you parry, the same as a Warrior's Overpower. It starts on the Steel look, and the arcs dim while you're short on energy.
- Hunter: Counterattack gets the same, after you parry, on the Steel look. Quick Strikes moves to Steel too.
- Mage Clearcasting and Nature's Grace now show their arcs from the start. Before, they were sound only unless you turned the arcs on.
- The proc arcs are taller and sit a little farther out, drawn with more detail, not just stretched.
- Mage: Clearcasting's arcs are purple now, so you can tell them apart from Missile Barrage's light blue.
- Each proc's sound switch and its sound now share one row under Procs, and the long proc names are short now: Clearcasting, Nightfall, Quick Shots, and Quick Strikes. The talent behind each one is in its tooltip.

## 1.20.0
### Features
- New `/dbr show <proc>` command. It puts that proc's arcs on screen, so you can see what they look like before the proc ever fires, or take a screenshot. Part of the name is enough, such as `/dbr show nightfall`, and it works for procs you haven't learned yet. Type `/dbr show` to hide them; a fight hides them too. Needs Dyre's Toolkit 2.24.0 or later.
- Hunter: new green proc arcs for Deadly Aspects. Quick Shots shows when your Auto Shot speeds up with Aspect of the Hawk, and Quick Strikes when your melee swings speed up with Aspect of the Beast. They can proc every few shots, so their sound starts off; turn it on under Procs. Thanks to a player on CurseForge for the idea.
- Warlock: I added a Drain Life flash. While you channel Drain Life with your health full, the Drain Life icon flashes, so you know the heal is going to waste. You can set the health it watches for, and turn on Only when mana is low so it flashes only when you'd rather Life Tap. It's on by default once you know Drain Life; find it under Drain Life flash in the settings, and drag it where you want it while the AddOns are unlocked. Thanks to ShadowTech87 on CurseForge.

## 1.19.0
### Features
- Warlock: new Fire Shield reminder for your Imp, and it works like the Druid's Thorns reminder. In a group with a tank, it watches the tank, and a click has your Imp cast Fire Shield on them. Solo, or with no tank in reach, it watches you. It shows only while your Imp is out and knows Fire Shield, and your Imp always casts its highest rank. Turn it off under Reminders if you don't want it.

## 1.18.0
### Features
- New "Only when low" setting for the Consumables bar. Turn it on and an icon shows only when you are down to its Warn at or fewer, so 20 Arcane Powder or a full quiver no longer sits on your screen. It's off at first. Thanks to spacedogscrym and Neoila on CurseForge for asking.
- New "Show" setting for the Aspect bar: "Always" or "When missing". With "When missing", the bar hides while you have an aspect up and comes back when you don't. The game doesn't let AddOns show or hide these buttons in combat, so the bar shows for every fight. Thanks to Neoila on CurseForge for the idea.

## 1.17.2
### Fixes

- The Aspect bar now stays where you put it. Before, it moved to the right every time you logged in, so you had to drag it back. The Consumables bar and the Warlock demon bar had the same problem, and they stay put now too. Thanks to the player on CurseForge who reported it.

## 1.17.0
### Features

- **Ice Lance chime** (Mage): a chime just before Ice Lance is ready again, off at first, under Chimes. Turn it on and pick Text to Speech to hear it said. Thanks to FlagsForEveryoneBeFairNow on CurseForge for the idea.
- **Spoken text**: you can now type what Text to Speech says for each chime, like "Lance" instead of "Ice Lance ready". Open **Spoken text** under Chimes in `/dbr`, type your words, and press Enter. Click **Play** to hear them first. Leave a box empty to hear the spell's name and "ready". Thanks again to FlagsForEveryoneBeFairNow on CurseForge.
- **Demonic Sacrifice reminder** (Warlock): once you have the talent, a red icon shows while your demon is out and none of Demonic Sacrifice's effects is on you. Click it to sacrifice your demon. It stays away while Soul Link is up, unless you also have Demonic Pact. It has its own switch under Reminders, greyed out until you learn the talent. Thanks to hiddenlol on CurseForge for the idea.
- **Soul Link reminder** (Warlock): once you have the talent, a red icon shows while your demon is out and Soul Link isn't up. Click it to cast Soul Link. While you don't have the mana for it, the icon is grey with no red. With a demon out, you see Soul Link and Demonic Sacrifice together: pick one and the other goes away, unless you have Demonic Pact. In a fight or a battleground, where the game hides your buffs from AddOns, the icon you no longer need turns dim and grey instead, so you still see it if you click there. After your own Demonic Sacrifice there, the Sacrifice icon stays dim until its effect ends. It has its own switch under Reminders, greyed out until you learn the talent.
- **Demon bar** (Warlock): the Pet reminder is now a bar with a button for each demon you know, so one click summons the demon you want. The last demon you summoned has a gold border. It shows when the Pet reminder did, and it can be a row or a column, with its own size, under Demon bar in `/dbr`. If you had moved the Pet icon, the bar starts there.
- **Demonic Pact**: after a sacrifice, the demon bar now shows too, and the demon you sacrificed has a red highlight, because summoning it again ends the effect. You can still click it. Without Demonic Pact, the bar stays away after a sacrifice, as before.

### Fixes

- The Aspect bar's and the demon bar's "Opacity in combat" now stays as you set it after a reload or a relog. Before, it went back to the bar's other opacity every time. Thanks to the player on CurseForge who reported it.
- The Demon Armor icon now always casts Demon Armor once you know it, whatever its rank. Before, if you'd used Demon Skin while leveling, a click kept casting Demon Skin until you cast Demon Armor yourself once. Once you have Demon Armor, there's no reason to go back.
- In a battleground, a buff you cast now clears its reminder right away, as it does in a fight. The game hides your buffs from AddOns for the whole match, also out of combat, so before this Demon Armor stayed red after you cast it, until the match ended. A Demonic Sacrifice now also hides the demon bar until you summon a demon (with Demonic Pact, the bar shows and the demon you sacrificed gets its red highlight). Thanks to hiddenlol on CurseForge for the report.

### Other changes

- **Mage armor**: until you cast an armor yourself, clicking the Armor icon now casts Ice Armor, then Frost Armor, and Mage Armor only if you know neither. Before, a Mage who knew Mage Armor got it first, and it's the weaker one. The icon still recasts the last armor you used. Thanks to the player on CurseForge who asked.
- **Tooltips**: the Armor and Dampen or Amplify Magic icons (Mage) now say under "Click" that they recast the one you used last, and that casting a different one changes it. Thanks to the player on CurseForge who asked how the Mage armor icon picks its spell.

## 1.16.1

### Fixes

- When you cast a missing buff on yourself in combat, its reminder now goes away right away, instead of waiting until the fight ends. Thanks to Neoila for the report. In a group where someone else still lacks the buff, the reminder stays until the fight ends, because the game doesn't let AddOns check their buffs in combat.

## 1.16.0

### Features

- The Aspect bar can now have one opacity out of combat and another in combat, like every Dyre's button bar. While your mouse is over it, it shows at 80% or more, so you can always see what you click. Both start at the opacity you have now. This needs Dyre's Toolkit 2.19 or later. Its two sliders take the old Opacity slider's place, so you see opacity there only once.

## 1.15.1

### Fixes

- A cooldown chime for a spell you haven't learned yet is now greyed out on the Chimes page, its name and checkbox included, so it no longer looks like you can turn it on. You see the same on Warlock Tools Forever's and Mage Tools Forever's Chimes pages. Learn the spell and its row lights up. Your choices for it stay as you set them.

## 1.15.0

### Features

- **Aspect bar: Layout, Horizontal or Vertical.** With Dyre's Toolkit 2.18.0 or later, the aspect bar's **Vertical** checkbox is now a **Layout** dropdown, the same one every Dyre's button bar has. Your choice is kept. With an older toolkit, the **Vertical** checkbox stays.

### Fixes

- **Aspect bar**: an aspect or rank you learn during a fight now shows on the bar when the fight ends. Before, it waited for the next change.

## 1.14.0

### Features

- **Your Buff Reminders settings on Mage Tools Forever's and Warlock Tools Forever's pages.** With Dyre's Toolkit 2.17.0 or later, those AddOns can show DBR's own switches for your class on their settings pages: the Reminders, the Chimes, and the Procs, all of your class's. They are the same settings as on DBR's page: a change on one page is the change on the other. Sizes, the aspect bar, consumables, and the cast and combo point chimes stay on DBR's page. With an older toolkit or class AddOn, nothing changes: those pages keep their button that opens DBR's page. Where the class AddOn supports it, each section's switch (**Reminders**, **Chimes**, **Procs**) can sit on the class AddOn's top page, and the rest on its sub-page, greyed while that Enable is off.

- **Procs: one switch for every proc arc and sound.** With Dyre's Toolkit 2.17.0 or later, the Procs section starts with **Enable**: off, every proc arc and sound stops; each proc's own switches keep their choices for when you turn it on again. On a class AddOn's top page it is named **Procs**. Every proc of your class is listed, greyed until you learn its talent.

### Fixes

- **One name for each section**: Reminders, Chimes, and Procs, the same on DBR's page and on the class AddOns' pages. The proc sounds section ("Proc Chimes") is now **Procs**.
- **Pet taunt warning only once**: with Dyre's Threat and Combat Tools installed, Hunters and Warlocks got the pet taunt warning twice, from it and from DBR. DBR now stays quiet whenever another Dyre's AddOn gives that warning, and its switch is greyed out, naming that AddOn. In layout mode, DBR's empty "Warning messages" frame no longer shows while it has no warning to give, and its sample shows your class's own warning (a Paladin's Righteous Fury), not always the pet taunt.
- **Shorter setting tooltips**: each one now says in one plain sentence what the setting does. The details are in the README.
- **Settings under a switch that is off are now greyed, all the way down.** Before, with Reminders' Enable off, the buffs were greyed but the rows under them (such as "also your group" and "Show only when needed") stayed bright. The sizes are greyed with their feature off too.

## 1.13.4

### Features

- Hunter: **Mongoose Bite** is now a proc cue, as a Warrior's Overpower and Revenge: arcs while it is usable after your target dodges (dimmed while you lack the mana), and a sound the moment it becomes usable. On by default, once you know the spell. With a Dyre's Toolkit before 2.12, the sound only.
- Warrior: **Show only in combat**, a new switch under Battle Shout, just beneath **Show only when needed**. On, Battle Shout shows nothing out of combat, also when it is missing or about to run out; in combat it shows as before. Off by default.

### Fixes

- **Cooldown chimes for spells you cast only in combat** (such as Counterspell) no longer come early. DBR could read a cooldown only after a cast out of combat, so these spells kept DBR's built-in length. Counterspell's was wrong (24 seconds; it is 30 in Classic and on Forever), so it chimed about 6 seconds early. Now DBR reads a cooldown that is still running when combat ends, learns its real length, and moves the chime to it.
- **Cooldown chime lengths** now match Forever: Counterspell 30 seconds, Fear Ward 3 minutes, Lay on Hands 20 minutes, Holy Shock 10 seconds, Shield Wall 15 minutes, Last Stand 3 minutes, Retaliation 15 minutes, Freezing Trap 30 seconds, Multi-Shot 6 seconds, Stormstrike 8 seconds.
- Warrior: the **Death Wish** chime now follows Death Wish. Before, it followed Sweeping Strikes, so a Sweeping Strikes cast played "Death Wish ready".
- Shaman: the chime for Elemental Mastery is now named **Lightning Mastery**, Forever's name. Your setting stays.
- **Joining a group**: the pet taunt and Righteous Fury warnings, the Righteous Fury reminder for the tank, and the Thorns tank choice now check again 2 seconds after a group, role, or zone change. Before, the game could give its group, role, or pet bar data after the first check, and the warning stayed silent until something else changed.

## 1.13.3

### Other changes

- Mage, Classic Era: the **Winter's Chill Chimes** are removed. Winter's Chill is a debuff on your target, so it moves to Dyre's Debuff Tracker. Your saved Winter's Chill settings stay, so Dyre's Debuff Tracker can use them.
- Mage, WoW: Forever: `/dbr probe on` no longer tests Winter's Chill on your target.
- The login message follows Dyre's Toolkit's "Welcome messages at login" switch (Toolkit 2.14.0 or later). Errors still show.

## 1.13.2

### Fixes

- **Boss fights**: buff reminders no longer show buffs that are up as missing during and just after a boss fight. The game hides your buffs from AddOns during a boss encounter, so Dyre's Buff Reminders now waits for the encounter to end before it checks again. A buff that really drops still shows.

### Other changes

- The "Chime early (seconds)" and ammo "Warn at" sliders now show the gold mark at their default value, as the other sliders do.

## 1.13.1

### Features

- **Missing buff**: a buff reminder now shows the action bars' proc glow instead of the red border while its buff is gone (a player's request). Prefer the red border? Choose it under Missing buff in the settings. A buff about to run out keeps its yellow, flashing border and countdown.

## 1.13.0

### Features

- **Procs**: an arc each side of your character while a proc is up, and its sound the moment it appears, also in combat, each with its own switch. Dyre's Buff Reminders is now the home of every proc: Missile Barrage, Fingers of Frost, Nightfall, Decimation, and Clearcasting come over from Dyre's Shields Up with their art, and Nature's Grace, Mage Clearcasting, and Flurry keep their sounds (arcs off at first). A Warrior's Overpower and Revenge get arcs while usable and one sound, in one row. Needs Dyre's Toolkit 2.12 or later.
- On the first login, your proc choices from Dyre's Shields Up (arcs, sounds, the arcs' place and size) and your Proc Chimes sounds carry over once.
- The Missile Barrage macro in its tooltip names Arcane Missiles in your client's language.
- With SpellActivationOverlay loaded, DBR's arcs stay off and the sounds still play, unless you turn on "Show proc arcs with SpellActivationOverlay".

### Other changes

- **What moved:** from Dyre's Shields Up into Dyre's Buff Reminders: the arcs and sounds for Missile Barrage, Fingers of Frost, Nightfall, Decimation, Druid and Shaman Clearcasting, Overpower, and Revenge, with their art and your settings. Inside Dyre's Buff Reminders, with Dyre's Toolkit 2.12 or later, the Procs section of the settings page takes the place of the Proc Chimes section.
- With a Dyre's Toolkit older than 2.12, Proc Chimes stay as in 1.12 (the sounds only).
- New art files: restart the game fully after this update so the arcs load.

## 1.12.2

### Fixes

- Proc Chimes now work on clients in every language, not only English (a French player report).
- The Hunter Aspect reminder's sound preview now says Aspect of the Cheetah's name in your client's language.

## 1.12.1

### Fixes

- **Show only when needed** is off again for long buffs (Arcane Intellect, Mark of the Wild, armors, and the like), and on for Battle Shout. With it on, a buff that is dispelled or cancelled in a fight stays hidden until its warning time or the end of the fight: in combat the game does not tell AddOns which buff went. Off, the icon shows the moment the buff goes, also in combat. 1.12.0 turned it on for every buff, so this update turns it off once for long buffs; turn it on again for any buff you want hidden while it is up.

## 1.12.0

### Features

- **Show only when needed** is now a switch under each buff, on for every buff at first (it replaces the one **Show buffs only when needed** switch). Turn it off for a buff to always see its icon in full; Battle Shout can be turned off too.
- **Visibility when not needed** (replaces **Faint look in combat**): one slider, 0% (hidden, the default) to 80%, for how a buff that is up looks, the same in and out of combat. If you had 15% (1.11.0's default), it changes to 0% once; 25% stays.

### Fixes

- A buff that is up is hidden again, in and out of combat, until it is about to run out, as Battle Shout was before 1.11.0. Missing or about to run out, it shows in full. A hidden icon still takes clicks in combat: a click on its place casts the buff.
- A proc that another Dyre's AddOn now shows with its own proc arcs and sound (for example Nightfall in Dyre's Shields Up) no longer plays DBR's sound too: you hear one sound per proc. Its row under **Proc Chimes** is greyed, and its tooltip names that AddOn. With an older Dyre's Toolkit nothing changes.

## 1.11.0

### Features

- **Show buffs only when needed** (off at first): a buff that is up hides out of combat and is faint in combat, until it is about to run out; then it shows in full with the yellow flashing border, and a missing buff in full with the red border, as before. In combat DBR cannot see a buff that drops early (dispelled or cancelled): it shows at its warning time.
- **Faint look in combat**, 15% (default) or 25%, your choice. Battle Shout uses it too, with **Show buffs only when needed** on or off; a Warrior can choose it with the switch off.

### Fixes

- Battle Shout is faint in combat while it is up, not invisible, so its button is never clickable while you cannot see it.

## 1.10.0

### Features

- Your DBR settings, frame places and sizes, and sounds are now part of your Dyre's Toolkit profile: on the Toolkit's settings page you can copy them from another character, or the Defaults, and export or import them as a line of text. A copy applies at once, with no reload. Each character keeps its own last-cast spells (what each button casts) and the cooldown lengths and buff IDs DBR read in game. This needs Dyre's Toolkit 2.10.0 or newer; with an older Toolkit nothing changes.

## 1.9.1

### Other changes

- Cast chimes (Druid forms, travel spells, and the others) now play 0.2 seconds after the cast or shift, not 0.75 seconds. A powershift still chimes once, for the form you settle in.

## 1.9.0

### Features

- Mage, Classic Era: **Winter's Chill Chimes**, a note as each stack of your Winter's Chill goes on your target: rising from 1 to 4, and the held high note at 5, as the combo point chimes play (Bassoon or Sax). A stack that drops, or the debuff ending, plays nothing. Another mage's Winter's Chill does not chime. On by default, in its own section of the settings.
  Not yet checked in game: if you play Frost on Classic Era, please tell us on CurseForge whether it chimes, with the `last=` line from `/dbr debug`.
- Mage, WoW: Forever: `/dbr probe on` now also tests Winter's Chill on your target, for a later Forever chime.

## 1.8.0

### Features

- Hunter: an aspect bar, a button for each aspect you know (Hawk, Monkey, Viper where the game has it, Beast, Wild, Cheetah, and Pack). One click swaps to that aspect, and a click never turns an aspect off. The aspect that is up has a gold border, also in combat. New aspects and ranks show after combat. It hides while you are dead or on a flight path and shows while mounted. It is on at first for Hunters; under **Aspect bar** in `/dbr` you can turn it off, stack it vertically, and set its size and opacity. Move it with the other frames (`/dbr unlock`).
- Hunter: the Aspect reminder shows only when there is a problem, with a red outline: no aspect up, in or out of combat, or a fight with Aspect of the Cheetah or the Pack up. Otherwise nothing shows. It shows your last combat aspect, and a click casts it, with the aspect bar on or off. A click on the reminder or on an aspect bar button in combat hides it at once; a combat aspect cast from your action bar dims it until the fight ends.
- Hunter: an Aspect mode in place of the Aspect switch: **Normal** (default), **Speed-Running** (Cheetah is fine in a fight; no aspect or Pack still shows the reminder), or **Disabled**. If you had turned the Aspect reminder off, it is Disabled.
- Hunter: the Aspect reminder has its own size (50-200%) and opacity under **Reminders**; **Reminder icons: size** no longer changes it. It keeps the size and place it had.

### Fixes

- Ammo: with no ammo equipped, or none left, the tooltip says whether you have ammunition in your inventory and reminds you to equip it. When you use up your arrows or bullets and buy the next tier, the game does not fire the new ammo until you put it in the ammo slot.

### Other changes

- Hunter: the combat aspect icon is now part of the Aspect reminder, so its "Combat aspect reminder" switch is gone. Its sound at combat start stays, under the Aspect mode, and plays only when a fight starts with an aspect problem.

## 1.7.1

### Other changes

- Hunter and Warlock: with Dyre's Toolkit 2.9.0 or later, the Pet Taunt warning comes from the toolkit only, so it never shows twice. DBR's own warning stays quiet, also when you turn the toolkit's warning off, and its "Warn: pet taunt on in a group" switch is greyed out. Set the warning on the toolkit's page, under Group Warnings. With an older toolkit, DBR warns as before.

## 1.7.0

### Features

- Combo Point Chimes: a new note set, "Dyre's Bassoon", a quick comic climb to a held F, is the new default. "Dyre's Sax" stays as the second set. The "Point notes" switch is now a "Note set" dropdown: Bassoon, Sax, or Same as Full (each point plays the Full sound). The Full and Spend sounds follow the set unless you chose your own. Players on 1.6.0's defaults move to Bassoon; with your own Full or Spend sound, you keep the Sax. Bassoon needs Dyre's Sounds 1.4.0; an older one plays the Sax notes.

## 1.6.0

### Features

- Combo Point Chimes for Rogues and Druids in Cat Form: a rising note as you earn each combo point, the held high note when you reach the most, and a sound when you spend them, also in combat. The notes are Dyre's Sounds 1.3.0's "Dyre's Sax" (update Dyre's Sounds; an older one plays its default chime). One point fading out of combat is silent, and so is a new target. Under the new "Combo Point Chimes" section in `/dbr`: Enable, Full and Spend (each with its sound), "Only when full", and "Point notes: Dyre's Sax scale".

## 1.5.0

### Features

- Warnings on screen: in a group or raid where you aren't the tank, a short message near the top of the screen (and in chat) when Righteous Fury is on (Paladin), or when your pet's taunt is on autocast (Hunter: Growl; Warlock: the Voidwalker's Torment and Suffering). It shows when that starts and once more as combat starts, at most every 30 seconds, and fades on its own. Each has its own switch under Reminders, on at first; "Warning messages: size" there sizes it, and it moves with the other frames.
- Warrior Cast Chimes: a sound when you cast Charge, Intercept, or Execute (on at first), and, once you switch them on, Whirlwind, Battle Shout, Demoralizing Shout, Challenging Shout, Intimidating Shout, Taunt, or Rend, also in combat. Each has its own switch and sound under "Cast Chimes" in `/dbr`; at first they use the new "Dyre's Aggression" sounds from Dyre's Sounds 1.2.0 (update it; with an older Dyre's Sounds they play its default chime). Every rank counts.
- Hunter and Warlock: a Pet reminder, on at first. It shows with a red border while you have no pet (or, for a Hunter, a dead one), also in combat, and hides while you are mounted, dead, or on a flight path. A Hunter's click calls the pet, or revives it when it is dead (a right-click always revives); a Warlock's summons the last demon you summoned, else the Imp. It stays away after a Demonic Sacrifice, and before you can have a pet. Turn it off under Reminders in `/dbr`.
- Druid Cast Chimes in the same style: Feral Charge (once you have the talent) and Enrage (on at first), and Demoralizing Roar, Challenging Roar, Bash, and Frenzied Regeneration (off at first), with Dyre's Aggression sounds. Your form chimes still come after you shift.

### Fixes

- On WoW Classic Era (and Anniversary), buff reminders now work in combat as on Forever: a buff cast in combat (such as Battle Shout) covers its reminder at once, and one that runs out or is dispelled shows its red reminder at once, with a click that recasts it. Before, they changed only after the fight.
- Paladin: Righteous Fury now reminds you solo, or in a group or raid when you are the tank (the Tank role, or the raid's main tank). Improved Righteous Fury no longer matters, which also fixes the reminder not showing solo with that talent.
- On WoW Classic Era (and Anniversary), the Paladin seal timer now shows: the seal with its time left, in and out of combat, and in combat with no seal up, your last seal to click. It works as on Forever.
- Your armor's click recasts the armor that was up on you last (for a Mage, Frost, Ice, Mage, or Molten Armor; for a Warlock, Demon Skin or Demon Armor), also one you cast before DBR saw it; before that, your best. Any of them counts as up.

- Every cast chime now plays 0.75 seconds after the cast, as the Druid form chimes already did, so it follows the game's own spell sound instead of playing over it. There is no need to turn the game's sounds off.
- While frames are locked, a Ctrl-drag now moves the Consumables bar and the seal timer, as it does every other Dyre's frame. Before, they let every click through, so the drag never started.

## 1.4.0

### Features

- Cast Chimes: a sound the moment you cast a travel spell or shift into a Druid form, also in combat. Druid: shifting into Travel Form ("Meep meep"), Bear or Dire Bear Form ("Rawr"), Cat Form ("Meow"), Aquatic Form ("Splash"), or Moonkin Form ("Hoot hoot"), 0.75 seconds after you shift and only if you are still in that form, so powershifting chimes once and never when you leave a form; Dash (off at first). Hunter: Aspect of the Cheetah (on) and Aspect of the Pack (off at first). Rogue: Sprint (on). At first Text to Speech says the words above ("Meep meep" for the travel spells); each has its own switch and sound under the new "Cast Chimes" section in `/dbr`. Every rank counts.

## 1.3.0

### Features

- Mage: a Dampen or Amplify Magic reminder, off at first (turn it on under Reminders in `/dbr`). Either one counts, and a click recasts the one you cast last, else Dampen Magic. It works as every buff does: always shown, red when it is missing, yellow before it runs out.
- Mage: an Arcane Powder counter for Arcane Brilliance on the Consumables bar, red at 5 or fewer at first (0-40). Warlock: Infernal Stone for Inferno and Demonic Figurine for Ritual of Doom, red at 1 or fewer at first (0-10). Each shows once you know its spell, also in combat.
- Coming from Mage Tools Forever or Warlock Tools Forever: the first time DBR runs on a character, it copies that AddOn's buff reminder settings (which reminders are on, Arcane Intellect for your group, and the armor you cast last), and says so in chat. Icon places start fresh. If DBR already has settings on the character, nothing is copied.

### Other changes

- A Mage's or Warlock's armor icon recasts the armor you cast last, else your best, as Mage Tools Forever's and Warlock Tools Forever's did; DBR's also does this in combat.

## 1.2.0

### Features

- Buff warnings in combat. Each buff is now its own icon, always shown, in a place you choose that never moves: while the buff is on you, the game draws it there with its time left, in and out of combat. If it expires, is dispelled, or is cancelled, the reminder shows at once with a red border, also in combat, and a click recasts it on you. Out of combat the reminders work as before: group members, Thorns on the tank, the group versions, and the warning before a buff runs out.
- The border tells you where each buff stands: red while it is missing, yellow and flashing while it is about to run out, none while it is up. The yellow warning works in combat too: DBR times it from when the buff runs out, and your own recast resets it.
- Druid: while your tank has Thorns, its icon shows the tank's time left, turns yellow before it runs out and red when it does, also in combat (timed from before the fight; recasting it on the tank while you target them restarts it). A click casts on the tank, or on you when you are solo or the tank; that is set before a fight and stays through it. The README explains the details.
- "Remind before a buff runs out" is now a share of each buff's own length: 0-20%, 10% at first, so a 30-minute buff warns 3 minutes before it ends and a 10-minute one 1 minute before. 0% warns only once the buff is gone. Your old setting in seconds starts again at 10%. Battle Shout keeps its own time in seconds.
- One "Reminder icons" size and opacity for all buff icons, at the end of the Reminders section in `/dbr`.
- Warrior: a Battle Shout reminder (it reaches your party); a click casts it. It shows a full minute before Battle Shout runs out, so you can plan your rage for it; set that time under the Battle Shout switch ("Remind before it runs out", 5-120 seconds). Unlike your long buffs, it shows only when needed: missing, or within that minute, out of combat and in it (in combat DBR counts from your own casts). It needs rage, so cast it while you still have some after a fight.
- Paladin: Righteous Fury shows only when you tank: with the Tank role in your group, with Improved Righteous Fury, or with the new "Always show Righteous Fury" switch under it in `/dbr`. Otherwise it no longer reminds you.
- Druid: a Rebirth reagent counter on the Consumables bar: how many seeds you carry for your highest rank of Rebirth (Maple Seed up to Ironwood Seed), also in combat. At or below "Warn at" (2 at first, 0-10) the count and border turn red and pulse; with none left it shows as missing. Gift of the Wild's reagents (Wild Berries, Wild Thornroot) count the same way once you know it. Without Rebirth nothing shows. Set each under "Consumables" in `/dbr`.
- Warrior: Overpower and Revenge sounds. The moment either becomes usable, also in combat, a sound plays (at most once per 3 seconds each), with its own switch and sound choice under "Proc Chimes" in `/dbr`. On at first.

### Fixes

- A buff that is still on but about to run out now shows its time left on the icon (a countdown), so it no longer looks as if the buff were already gone.

### Other changes

- Settings are grouped by what they change: each size and opacity sits at the end of its own section (the reminder icons and the seal timer under Reminders, the Consumables bar under Consumables), and the "Size and Opacity" section is gone. "Procs" is now "Proc Chimes".
- Ammo is now only for Hunters, Warriors, and Rogues, the classes that can equip a bow, gun, or crossbow. Other classes no longer see the ammo sample while frames are unlocked, nor its settings; a class with nothing to count has no Consumables bar or section at all.
- The two buff bars are gone: each buff icon starts where its bar was, and you can now place each one on its own. Snapped icons still move together with Shift-drag.

## 1.1.0

### Features

- Druid: Thorns follows your group's tank. With a member set to the Tank role, it reminds you when the tank lacks Thorns, and a click casts it on them. Solo, with no tank, as the tank yourself, or when the tank is dead, offline, or out of range, it watches you and a click casts it on you; it switches back to you as the tank's party frame greys out. The tooltip says whom it watches.
- Hunter: an Aspect reminder in My buffs. Any aspect counts as up; with none up, a click recasts the last combat aspect you cast (Hawk, Monkey, Wild, or Beast), else Hawk, else Monkey. Cheetah and Pack are never recast, since they daze you when you are hit, and a click never takes down an aspect that is already up.
- Hunter: a combat aspect reminder. Start a fight with Aspect of the Cheetah or the Pack up, and an icon with your combat aspect appears the moment combat starts; one click puts it up and the icon goes away. Cast a combat aspect yourself and the icon dims. It sits on the Aspect slot of My buffs, with an optional sound at combat start (its own switch and sound choice). Turn it off with "Combat aspect reminder" under Aspect in `/dbr`.
- Ammo for any bow, gun, or crossbow, Warriors and Rogues too: a new Consumables bar shows your equipped arrows or bullets and how many are left, also in combat. At or below "Warn at" (200 at first) the count and the icon's border turn red and pulse; out of ammo, or with none equipped, it shows as missing, and its tooltip says to equip the ones in your bags. Turn it off under "Consumables" in `/dbr`.
- Two buff bars: Group buffs, for buffs that can go on another player (Arcane Intellect, Mark of the Wild, Thorns, Fortitude, Divine Spirit, Shadow Protection), and My buffs, for buffs only you can have (armors, aspects, Inner Fire, Righteous Fury). Each shows only the buffs you are missing, side by side from its left edge, and a click on its empty part goes through to the world. Unlocked, a bar shows all of its buffs, those already on dimmed.
- Each bar, the ammo bar, and the Paladin seal timer has its own Size (50-200%) and Opacity, with Reset size, under "Size and Opacity" in `/dbr`.

### Fixes

- No buff reminders show on a flight path, where you cannot cast them; they come back when you land.
- A reminder's icon now always shows the spell a click casts, as its tooltip says: your armor shows the armor you cast last, and a group buff shows Arcane Brilliance, Gift of the Wild, or a Prayer when a click casts it. Before, it showed your highest-ranked spell of the reminder.

### Other changes

- DBR now needs Dyre's Toolkit 2.0 or later, which places, drags, snaps, and sizes its bars for all Dyre's AddOns alike. The CurseForge app installs it with DBR; without it, DBR stays off and says where to get it.
- The seal timer keeps its place and size. The buff icons' own places from 1.0.0 cannot carry over to a bar: the bars start in their default places, once.
- Scrolling over an icon no longer resizes it: use Size in the settings. `/dbr reset` puts the bars back in place; Reset size puts back their size.
- In the settings, the sections are now "Reminders", "Chimes", and "Procs", and each one's on/off switch is "Enable". Your settings stay as they were.
- Dampen and Amplify Magic are no longer reminded: you cast them on chosen members when a fight needs them, as with Paladin Blessings.
- DBR's own grid and "Unlock to move them" switch are gone: the toolkit's grid and "Unlock frames" are the ones for every Dyre's AddOn.

## 1.0.0

The first full release for WoW: Forever, no longer marked beta: it was play tested on the Forever beta client 1.60.1, build 70450. CurseForge now offers it as a release, so the app updates it and installs what it needs for every player.

- The CurseForge app installs Dyre's Toolkit and Dyre's Sounds with it.

## 0.3.1-beta

- Works with Dyre's Toolkit: one layout mode for all Dyre's AddOns (unlocking DBR unlocks them all, and their frames snap to each other and to the toolkit's grid), and DBR's settings sit under "Dyre's AddOns" in Options > AddOns and in the AddOn list. Without the toolkit DBR works as before and says once where to get it (CurseForge).
- With Dyre's Toolkit, DBR's settings page no longer has its own "Unlock to move them" switch: use "Unlock frames" on the Dyre's AddOns page, the minimap button, `/dyre unlock`, or `/dbr unlock`. Without the toolkit the switch stays.

## 0.3.0-beta

- New: proc sounds. A sound the moment a proc appears on you, also in combat: a Warlock's Nightfall (Shadow Trance), Clearcasting for Mages, Druids, and Shamans, a Druid's Nature's Grace, and a Warrior's Flurry. Each has its own switch and sound (only sounds the game can play for a buff); turn them all on or off under "Proc Sounds" in `/dbr`.
- On at first: Nature's Grace. Off at first: Nightfall (as in Warlock Tools Forever), Clearcasting (on a Mage the game already plays a sound for it), and Flurry.
- On a Warlock, your Nightfall sound setting carries over from Warlock Tools Forever. With a Warlock Tools Forever older than 0.3.3-beta that still plays Nightfall, DBR says so once, so you can turn one off or update it.
- DBR checks each proc's spell ID in game the first time the buff is on you out of combat, so a proc Forever changed still sounds.
- A test aid, off by default: `/dbr probe on` says in chat when a Warrior's, Rogue's, or Hunter's reactive abilities (Overpower, Revenge, Execute, Riposte, Mongoose Bite, Counterattack) become usable, for a planned tracker bar. `/dbr probe off` stops it.

## 0.2.0-beta

- New: cooldown chimes, from Dyre's Cooldown Chimes, which is now part of Dyre's Buff Reminders. A sound just before your chosen spells are ready again, also in combat, for every class. Every rank of a spell counts. Each spell has its own switch and sound; turn them all on or off under "Cooldown Chimes" in `/dbr`.
- In the settings, each chime spell takes one row: its switch and its sound side by side (with Dyre's Sounds 0.1.2-beta; with an older Dyre's Sounds the sound sits under the switch).
- The chime sounds come from Dyre's Sounds. Without it, the chimes play nothing and DBR says once to install it; the buff reminders work as usual.
- Your chime settings carry over from Dyre's Cooldown Chimes, or else from Mage Tools Forever or Warlock Tools Forever. While Dyre's Cooldown Chimes is still installed, it plays the chimes and DBR plays none: remove it.

## 0.1.2-beta

- Paladin seal timer: Seal of Fury now counts. Before, a Seal of Fury on you showed no timer, and the "no seal" reminder stayed up in combat.
- Any other seal in your spellbook counts too, and the reminder now shows the seal you cast last, whichever it is.
- The seal reminder has a gold bar under it, where the timer's bar drains, so it no longer looks like the Righteous Fury reminder (the two share a picture).

## 0.1.1-beta

- First release on CurseForge (0.1.0-beta reached GitHub only).
- Buff reminders for Mages, Warlocks, Druids, Priests, and Paladins, on their own: an icon with a pulsing gold border for each of your class buffs you lack, out of combat. Click it to cast the buff.
- The icon also shows 5 seconds before a buff on you or your group runs out, so you can recast it in time. Choose the seconds in the settings (0 waits until it is gone).
- Mage: Arcane Intellect (also for group members who use mana), your armor, and Dampen or Amplify Magic (off at first). Warlock: Demon Armor (Demon Skin counts). Druid: Mark of the Wild (also for your group) and Thorns. Priest: Power Word: Fortitude (also for your group) and Inner Fire, with Divine Spirit and Shadow Protection as options. Paladin: Righteous Fury.
- Druids in a form: a click leaves the form, then casts the buff.
- Paladin seal timer: while a seal is up, its icon counts down its time left, also in combat. In combat with no seal, your last seal pulses; click it to cast it.
- Group buffs show how many lack the buff, and the tooltip says who. A click buffs you first, then the next group member in range; with two or more missing, it casts the group version (Arcane Brilliance, Gift of the Wild, Prayer of Fortitude, and so on) if you know it and carry its reagent.
- Every rank counts, and only buffs you know show. Your armor icon recasts the armor you used last.
- Unlock to drag each icon, scroll to resize it; icons snap beside each other, with a grid to line them up. `/dbr reset` puts them back.
- Settings are saved per character.

## 0.1.0-beta

- First release, on GitHub only; the same as 0.1.1-beta.
