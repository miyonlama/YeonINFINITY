--[[ BGSI | YeonINFINITY v117 - admin panel
     Floating button toggles a draggable panel. Tabs: Onboarding, Main, Event,
     Hatch, Rewards, Webhook. The panel scales up on small screens.

     Gifts:  Remote "GiveGifts", house name. Cooldown from the pad label.
     Eggs:   Remote "HatchEgg", eggName, count. Cooldown = LocalPlayer
             attribute "NextEggOpenAt".
     Onb.:   Quests "tutorial-1".."tutorial-7". Progress lives in LocalData
             (Quests / QuestsCompleted). Steps are done by real actions:
             BlowBubble, SellBubble, HatchEgg, GumShopPurchase, and a walk
             onto the island of an AreaUnlock task.
             A gum or flavor costs more than d.Coins? Blow and sell bubbles
             until the balance covers it, then buy once.
             When tutorial-7 is complete the engine stops by itself.
     Self-test (v106, Debug tab): forward declarations added so
             the report reads the real egg finder, list, teleport
             target and Pickups. One tap runs the checks and
             auto-copies the report. v104 put the report function
             after its button, so the tap failed; v105 declares
             it before the Debug tab. Checks hatch
             travel, egg list/costs, the exact egg finder, payload
             counting, pickups and remotes. One report block copies
             to the clipboard; offline fake-game tests cover cost
             parsing, the finder and teleport targets.
     Pickups: Remotes.Pickups.CollectPickup (FireServer with one
             uuid id). The bot collects announced and ground
             uuid pickups by remote, strips the ghost model, and
             drops the id from the game pickup table. If the remote
             is missing or a send fails, it walks to the nearest
             uuid pickup (within PickupRange) and lets the game
             client collect it. Gifts are never sent.
     Rwds:   Prizes tab of Quests. Remote "ClaimPrize", row number. Milestone
             rewards arrive on rank up by themselves; the tab only watches.
             Daily:    remote "DailyRewardClaimStars" (one login gift per day).
             Playtime: function "ClaimPlaytime", gift index; ready when
                       now - d.PlaytimeRewards.Start >= Gifts[i].Time.
     Chests: Remote "ClaimChest", chest name, true. World chests ride
             their cooldowns; key chests (Golden/Royal/Super/Dice/Season/
             Obby) have none and spend a key, so each key needs its own
             count check before any send. Peppermint (Christmas event,
             15m) sits under an EVENT header in the Chests tab, separate
             from the always-on world chests. The user sets how many
             keys of each kind to spend; 0 means never spend.
             Chest confirm uses chest-only fields in LocalData (a
             cooldown/opened field for that chest, or a spent key);
             Coins/Bubbles are not used, farming moves them. Confirm
             runs in the background so one chest never blocks the next.
             Cooldown gate reads LocalData.Cooldowns[name] (ready-at
             time, game clock) - never a local-only timer. Keys read
             LocalData.Powerups[powerup name]. Send only when ready.
             Season Chest costs Season Key (EventChests). Each obby
             chest has its own key (Easy/Medium/Hard Obby Key, Obbys).
             Halloween Chest removed in v51: the Halloween event is
             over, the chest has no data entry and every send went
             unconfirmed, so its toggle, label and sends are gone.
             Rift chests spawn per world in workspace.Rendered.Rifts;
             key sends fire only for a rift actually present there
             (children read live, World attribute vs player world).
             The rift gate fails closed: unknown world = no send.
             Open calls match game code by path: world chests use
             the World Map remote call ClaimChest(name, true);
             rift/season chests use the prompt call
             ClaimChest(name) after walking to the model; obby
             chests send ClaimObbyChest(multi) at the chest.
             KeyNoLimit ignores the KEYS TO SPEND caps (spends when
             keys > 0). Timers read the Cooldowns ready-at time
             first; an unconfirmed send retries in 60s, never the
             full guessed cooldown.
             v72 (Studio ClientScript, updateRift -> openChest):
             rift chests never use ClaimChest. The game requires
             the root within 10 studs of the renamed Prompt part,
             a key that covers the cost, then sends
             UnlockRiftChest(<rift key>, multi).
             v73: one UnlockRiftChest call spends one key. ChestFast
             walks once, then sends the calls back to back and reads
             the key count between sends. A spent key proves the send
             before it. 20 keys per pass, then 3s to the next pass.
             v74: the multi probe sends UnlockRiftChest(key, true)
             ONCE, only when the hard cap is exactly 2 keys, and
             logs how many keys one call spends. Chest logs also
             carry a keys/min figure (60s window) plus session
             average, so the real speed is visible.
             v75: the chest refuses a new open while the last one
             runs, so the burst now learns the gap. A refused send
             retries (4 in a row stops the pass) and the gap grows
             +0.2s, a good open drops it 0.05s. Floor 0.15s,
             ceiling 1.5s. 20-opens goal, 3x send ceiling.
             v76 Inventory tab (bag items, not chests). Studio
             source: Powerups.Type is "Egg" or "Gift". Egg sends
             HatchPowerupEgg(name, min(12, count)) behind
             NextEggOpenAt; a box sends UseGift(name, min(count, 50))
             and drops Gift models in Rendered.Gifts, each claimed
             with ClaimGift(name). Spent count and a gone gift are
             the proofs. Two toggles only.
             v77: ClaimGift alone does nothing (v76 log: 9 gifts
             stayed). The bot now requires the game's own
             Client.Effects.PhysicalItem module, which is the same
             live table the client uses, and calls the gift's own
             Hit 8 times. Hit 8 runs Collect -> ClaimGift and
             destroys the model. A gift that leaves the live list
             is the proof. The folder count is wrong for far gifts
             (chunker unloads them), so the live list is used.
             v78: a hatch that just ran made the tick look idle (the
             egg is cooling then), so the idle stop fired after a few
             hatches, and with gifts off it looked like eggs stopped.
             A hatch now resets the idle count. The egg job never
             reads the gift toggle; CFG.Gifts only picks the houses.
             v79: three fixes. (1) A chest walk aimed at the chest
             part centre, so a big chest (Season Chest) put the player
             inside the mesh. The walk now stands in FRONT: half the
             depth along the part's look, plus 5 studs. (2) A chest
             pass holds the move lock for many seconds; with gifts off
             that starved the egg job. A pass is skipped while a hatch
             is ready and the egg model is here. (3) A lock that is
             pushed forward forever froze every move job (looked AFK);
             after 90 s it is logged and cleared. Added a chest spy:
             it logs the game's own FireServer calls for 25 s, so a
             hand click on a chest shows the exact call it uses.
             v108: a picked egg with no island in our table (Flaming Egg
             in the v107 self-test) sent travel to the Overworld
             spawn, so the model never loaded and nothing hatched.
             The island now also reads from the egg def's own
             string fields: a field that names an island folder in
             any world (or a known island) is that egg's island,
             and the spawn search covers every world. A missing
             spawn now logs and stamps lastWhy instead of silence.
             The self-test also prints the picked egg's def fields.
             v103: hatch travel now logs the teleport spawn chosen
             for the picked egg and whether the egg model was found
             after travel, so a failed travel shows where it failed.
             v102: hatch rebuilt on the reference travel path. The
             old travel client-moved to a computed stand point; if
             the egg island was not loaded there was no point at
             all, so the loop sat on 'no egg' forever. Now: if the
             egg model is missing or over 300 studs away, the script
             sends the game's Teleport to the egg island/world/
             event spawn, waits 2.5 s, clears the finder caches and
             looks again (reference goTo). Own travel clears the
             15 s portal pause. The egg picker is now a dropdown
             (Prev/Next gone); it never overwrites the saved egg,
             and an egg with an unreadable balance currency stays
             listed. Hatch counting stays strict payload-only.
             v109: event eggs travel to their event area, not the
             Overworld hub. Flaming Egg's game def carries
             Event=event-fireice and no island (v108 self-test),
             so travel fell back to the Overworld FastTravel spawn
             and the model never loaded. eggIslandName now passes
             the def's Event on; eggEventArea finds the event
             area folder in Workspace and its Spawn is the
             Teleport target. The self-test shows the event area
             and spawn it resolved.
             v113: STOP now stops work that is already waiting. Every
             send path re-checks the run number after a wait, so a
             stopped or restarted run sends nothing more, and the
             button text is set at once. CHECK INVENTORY NOW writes
             its counts to the Bag label, sums item stacks, and keeps
             the fragment row apart from the ground-gift row. The
             UPDATE SCRIPT button no longer reads a nil button.
             Failed saves are logged, fields save once, and a bad
             settings file is named in the load line. Gifts on/off
             and the default cooldown now save and load; a saved
             zero beats the old shared obby limit. The webhook queue
             is capped, one delivery runs at a time, test messages
             send apart, and a retired load drops its events. Old
             gift and rain ids expire. Worker restarts retire the
             old worker. Auto boxes, eggs and fragments need a
             fresh ON each load.
             v112: three faults from a code review fixed. STOP now stops the
             prize, pass, chest, rain and inventory background loops
             (they checked only their toggles, not Bot.running), and
             instant pickup sends from announcements queue while
             stopped. AutoBoxes and AutoEggItems now default OFF,
             so a fresh load spends nothing. CHECK INVENTORY NOW is
             read-only now: it logs counts and spends nothing (it
             used to call openInventory after logging).
             v111: auto fragment use in the Inventory tab. The
             four fragments (Blue, Green, Purple, Rainbow) are
             read from the game's Powerups data; counts come
             from LocalData.Powerups. Send is the spy-confirmed
             UseFragment(shortName, 1), so a count over zero is
             a send and a count drop is the proof. Off by
             default.
             v110: event-area lookup also checks the known event
             eggs' home areas by name, and the self-test says
             "NO AREA FOUND" when no folder matches instead of
             printing the def's event string. New "top-level
             areas" line lists the area folders loaded in
             Workspace, so the next report names the real area.
             (v109 read its own EGG_INFO table before that table
             is declared, so the home check always missed.)
             v101: one pickup release watcher (started once, not one
             thread per pass). Collected ids are also dropped from
             the game's own pickup table when it can be found
             safely (guarded, at most one search per 30 s), so that
             table stops growing. Tick stays non-blocking. Hatch
             counting stays strict payload-only.
             v100: pickup ghosts fixed. The server collects a pickup
             when CollectPickup is sent, but the model stays on the
             ground as a ghost and piles up (thousands in minutes).
             The script never created models; it sent collect for
             sweep models that were not pickups too. Now: only
             uuid-named models in pickup folders are sent, model
             names from gifts are never sent, and every sent model
             is stripped to one invisible part at once (never
             destroyed, so the Chunker Parent lock stays silent).
             The hatch hold releases when the models are stripped.
             v99: hatch eggs come from the game's own egg table
             (Shared.Data.Eggs defs), not a model scan. The live list
             is the def names that pass the island, unlock and cost
             tests. Costs read the game's cost shape only: a table
             with Type Currency, or a plain number; counts may stack
             to a total (Stacks) and the label shows the total.
             Eggs are found by exact model name only: game data
             folder Rendered.Generic first, then tagged spawns, then
             one full scan at most every 8 s. No substring matches,
             so props are never flagged as eggs. The hatch send uses
             the egg def name (CFG.EggName), never a model name.
             Travel goes island -> world spawn, like the reference.
             v98: box gifts claim fast, like a screen tap. The old way
             did one gift at a time: walk to it, 8 hits with a wait
             after each hit, then wait up to 2.5 s to prove it left.
             The screen tap does the same work to all gifts at once;
             each gift still needs its own 8 hits, sent back to back.
             The new way steps in range once, sends 8 hits to every
             ground gift with no waits between hits and no wait
             between gifts, then proves all of them with one shared
             wait. Near gifts are hit first. Far gifts still get a
             walk, unless "Gift taps need no walk" is on, where a
             far gift is hit first and walked to only if it stays.
             The click fallback also fires its clicks back to back.
             v97: pickup hold no longer blocks the main tick. The
             hold stays up in the background until the sent models
             are gone (max 5 s, checked without waiting in the tick);
             the tick returns at once. The dead empty hold call is
             gone. sentIds is pruned every 2 minutes: ids whose
             model is no longer on the ground are dropped, so the
             set cannot grow all session. Strict payload-only hatch
             counting is unchanged.
             v96: pickups use the reference collector. The server
             announces each pickup on Remotes.Pickups.SpawnPickups
             with an Id; the bot sends CollectPickup(Id) for every
             announced id, no walking needed. A sweep collects ids
             of models already on the ground (Chunker folders and
             the IcePalace/ShadowRealm Pickups roots). The hatch
             hold now lasts until the collected models are gone
             (max 5 s), not until the teleport returns. Fast hatch
             refusals back off: failure streaks wait 2 s, 5 s,
             15 s, then 30 s, and one proven batch resets the wait
             to HatchDelay. Counting stays strict payload-only.
             v95: fast hatch is strict. A batch counts only the pets
             in the HatchEgg payload the tap saw after that send.
             No cooldown fallback, no send-count fallback, no
             unproven fallback. A send with no fresh payload is
             never counted as hatched. The hatch loop also waits
             during pickup trips, and a missing egg model is cached
             for 3 s in the hatch loop instead of a full world scan
             every second.
             v94: fast hatch counts a batch only when the pet payload
             proves it (short wait for the payload after the send;
             an unproven send logs once and is not counted). The hatch
             loop waits while the main loop moves for gifts, chests,
             challenges, pickups or onboarding (move lock / hatch
             hold), so the two loops no longer teleport against each
             other. Freeze fixes from the v93 log: the live egg list
             builds its name set in one world scan per 30 s instead
             of one scan per egg def, a missing egg model is cached
             for 3 s instead of a full scan every second, the gift
             house search caches a miss for 10 s, the one-time chest
             scan no longer walks all of Workspace, and a refused
             season claim retries in 60 s instead of every 10 s.
             v93: hatch moves to its own loop, so an egg can no longer
             stall gifts, chests and challenges (the tick used to wait
             up to 4 s per try and re-teleport to the egg every hatch).
             Fast hatch fires with no wait and no cooldown proof, like
             the reference; safe mode keeps the old proof. The egg
             picker is now built live from RS.Shared.Data.Eggs keys,
             filtered to eggs the player can afford in any currency
             in the def and can reach in loaded/unlocked areas; the
             name box goes, selection is by prev/next buttons. The old
             text-ok hatch (onboarding, challenge eggs) is checked
             against the live picker or the loaded egg model before
             it fires, so the bot never fires a blind egg name.
             v92: guild claimer stops a track at its first refused tier
             (data is re-read after each send; a tier that does not land
             in Guild.Claims ends that track for the pass). Free spin,
             egg index and guild sends now log the data field right
             after the send, so the log shows what was really claimed.
             v91: Rewards tab parity with the reference free-rewards group.
             New: free wheel spin ("ClaimFreeWheelSpin"), egg index rewards
             ("EggPrizeClaim", egg, false, skipped when the egg is in
             Data.EggPrizesClaimed) and guild rewards
             ("GuildClaimReward", track, tier) for tracks Guild and Global,
             skipped when Guild.Claims[season]["track:n"] holds the tier.
             Egg names come from RS.Shared.Data.Eggs, so no list to drift.
             The code count on the Onboarding button is now the real list
             length (#REDEEM_CODES), not a typed 55.
             v90: Onboarding tab gets "USE ALL CODES (55)". It sends
             InvokeServer("RedeemCode", code) once per known code, 0.6 s
             apart, like the reference script. Used or expired codes are
             refused by the game; its own popup says which ones worked.
             v89: Onboarding tab gets "UNLOCK + VISIT WORLD 2/3". It
             goes to Zen, presses the portal prompt or Pay button, waits
             for AreasUnlocked[world], then teleports to every island of
             that world once. Costs: 1B Coins (World 2), 2.5B (World 3).
             v88: Shrine tab - Bubble Shrine, Ice Palace Shrine, Dreamer
             Shrine donations and a buff reroll that presses the game's
             own Reroll button. Calls come from the reference script.
             Every auto is off by default (a donation spends potions).
             v87: Pass tab button "DUMP CHALLENGE LABELS TO LOG" prints
             every percent label and task-like text in PlayerGui with
             its path, the counts, and the parsed tasks.
             v86: hourly/daily Season challenges are read from the
             Season window (ScreenGui.Season...Challenges), not from
             Data.Quests, which never holds them. The window is opened
             once per join through the HUD "Season!" button's own
             events when too few tasks read. Hatch/Blow/Collect coins
             run; anything else is logged as not auto.
             v85: Season claim proof also accepts ItemsReceived (the
             reference script found Season.Level unreliable); a paid
             tier no longer logs as FAILED.
             v84: mastery tree names are read from Mastery.Upgrades at
             runtime (names in MASTERY_WANT only match keys), and the
             log prints the data-module state plus every tree's level
             and next cost at load and when levels first arrive.
             v83: auto mastery. Spy proof (v82 log): the game's own
             Mastery Upgrade button sends UpgradeMastery(<tree>) with
             one string. Bot sends the same, in the default F2P order
             (Pets 15, Buffs 6, Rifts 1, Shops 9, Buffs 15, Buffs 20),
             with coin and gem reserves, and proves it by a level up.
             Falls back to the frame's own Unlock button on a reject.
             v81: spy proof from the v80 log - a hand click on the
             Season Chest sent UnlockEventChest(Season Chest, false)
             and the Season Key went 1 -> 0. ClaimChest sends are
             kept only as fallbacks for those chests.
             v114: a later spy (#6) shows the game sends
             UnlockEventChest(Season Chest, true) and the Season Key
             count changed only then; the bot now sends true first
             and keeps false as a fallback (A/B/C proof loop).
             v115: Astra v114 review - the false fallback can spend a
             second key if the count update is slow, so event chests
             send true once per step and then stop. Log words now say
             UNCONFIRMED / BALANCE DECREASED, and claimed/PROVED/REJECT
             stay only for the old rift/obby paths.
             v116: same wording on the prompt-press path for event
             chests (Season): a press that spends shows BALANCE
             DECREASED, a press that does not spend shows UNCONFIRMED
             and sends nothing more that step. One spend action per
             step stays the rule.
             v135: perf pass (Astra check). Log display is
             batched: lines are kept at once, the label
             redraws at most every 0.5s and only while its
             tab is shown; it redraws at once on open.
             The save-failed line now ends after one log
             (the old text matched its own check forever).
             MAX ANTI-LAG scans by class tag instead of
             walking the whole place, and skips work when
             all effects are already off. The Pass labels
             refresh only while the Pass tab is shown.
             Old loads now disconnect their saved links
             on update, so reloads stop piling up.
             v198: Present Rain reuse. Spy shows present drops use the
             same CollectPickup(uuid) remote as ground pickups. The
             Pickups collector now also runs for AutoPresentRain and
             scans Rendered.PresentRain; the old marker path stays as
             a fallback and the two paths skip ids the other collected.
             v197: minigame difficulty climb. Each game unlocks Easy,
             then Medium, Hard, Insane after one finish each. Auto
             climb (default on) tracks the next difficulty per game
             and advances after each start+finish. Remote formats:
             StartMinigame(game, diff), FinishMinigame(),
             SkipMinigameCooldown(game) for Super Ticket.
             v196: minigames and dice put the World 2 team on while
             they run (Bot.teamHold TeamWorld2, 20 s hold per send).
             v195: Ticket Chest uses the World 2 team. The chest
             pass sets a 20 s team hold to TeamWorld2 before the
             Ticket Chest walk/send. Hatching still wins for 8 s.
             v194: pet teams (EquipTeam). New Teams tab with 6
             dropdowns: hatching, world 1, world 2, world 3, candycane,
             ice shard. List size auto-detected from d.Teams count,
             else from Pets Mastery (7 = 2, 13 = +2, 16 = +3, 17 = +4).
             Hatching team goes on before every hatch; other teams by
             where the player stands (IcePalace, Christmas26, world
             1/2/3 via WorldUtil). AutoTeams toggle + saved settings.
             v193: auto obby added for the Seven Seas Classic Island
             obbies (was missing; only the obby chest key open was
             in the file). Sequence from the reference spy:
             StartObby(Easy/Medium/Hard), wait 13 s, CompleteObby,
             wait 1.5 s, ClaimObbyChest(false), wait 1 s. One
             difficulty per loop pass, picked via CFG.ObbyEasy /
             ObbyMedium / ObbyHard, only when a key is held. New
             toggle "Auto run obbies" on the Chests tab. The chest
             pass skips obby chests while an obby run is active.
             v192: Gem Genie toggle now uses the game remote
             StartGenieQuest (slot 1) through fire(). It sends
             when the Genie window shows no quest or a completed
             quest, at most once per 30 s; the quest text is still
             read from the Genie window, and the quest actions
             (BlowBubble, sell, target egg hatching) stay the same.
             v191: CollectPickup remote collector checked. It was
             already in the file (v96, strict uuid-only, ghost
             strip and drop). Fixed collectId: an id is marked sent
             only after pcall succeeds. Added the walk fallback:
             if the remote is missing or a send fails, the bot
             walks to the nearest uuid pickup inside PickupRange
             and lets the game client collect it.
             v190: real unlock remote found by spy:
             FireServer("UnlockWorld", "Seven Seas"). World 2 and
             World 3 buttons now send fire("UnlockWorld", <world>).
             World 2 button renamed "UNLOCK WORLD 2 + ALL ISLANDS"
             and then runs the island sweep. World 3 button renamed
             "UNLOCK WORLD 3" and only sends the remote. Old portal
             and coins code stays in Bot.worldUnlock but unused.
             v189: world 2 sweep now runs the full column, Y 0 to
             20100 (user: World 2 spans 0 m to 20,030 m). One
             sweep at the first locked island's X,Z passes all 4
             islands, then each island is checked for its Spawn
             part and logged UNLOCKED or still locked.
             v188: fly sweep is now a real jump. The body starts
             below the island, gets one upward impulse, rises in
             Jumping / Freefall through the column, and lands on
             the island top under normal gravity. User idea: the
             server wants to see the character jumping or falling.
             v187: fly sweep now climbs with a BodyVelocity and
             the Climbing humanoid state instead of PivotTo steps.
             User idea: the server rejects the unlock while the
             character looks like it is jumping or falling. After
             the climb, the body lands on the island top, the
             state is set to Running, and it waits 2.5 s.
             v186: Debug spy button renamed to SPY GAME CALLS
             (60 s), and Bot.chestSpy default raised to 60 s.
             v185: World 2 locked islands. No spy call on a gate
             click, so the user's idea: fly the character straight
             up through the island column, from below the island
             to above it, in small steps. New worldFlySweep does
             that after the Teleport paths do not unlock it. The
             log says "fly sweep <y0> to <y1> - UNLOCKED" or
             "still locked".
             v184: spy now skips the script's own FireServer calls
             with checkcaller, so the log shows only the game's
             calls. Bot sends no longer fill the 40-line limit
             before a hand click on a locked island gate shows.
             v183: World 2 islands still did not unlock from the
             client move (server pulled back). Now the button sends
             the game's own Teleport remote with the island spawn
             path even when the Spawn part is not loaded, checks if
             the body moved, and only falls back to standing on the
             island top when Teleport did not move the player.
             v182: World 2 button fixed. Locked islands have no
             Spawn part, so the old pivot+4 fallback put the body
             in empty space and the server pulled it back. Now it
             uses the reference islandTop rule (Spawn or widest
             solid part, raycast down, +4) and stands the body
             there with goTo. Known island names are a fallback
             list when the Islands folder is not found.
             v181: Hatch off no longer stops the whole bot. The
             main loop idle-stop used to set Bot.running = false
             when no gift house was found (or no egg was up), and
             every other loop (fish, pickups, chests, minigames,
             prizes) needs Bot.running. Now the idle stop only
             fires when no other job is on; otherwise the idle
             count resets and the other loops keep running.
             v180: Auto fish on the Main tab. It turns on the game's
             own auto fish module (ReplicatedStorage.Client.Gui.
             Frames.Fishing.FishingWorldAutoFish, SetEnabled - no
             gamepass check). That module sends EquipRod,
             BeginCastCharge, FinishCastCharge (2x zone) and Reel
             itself, including the green-line hold and HP taps.
             Needs the rod in the inventory and the player facing a
             fishing spot. Off with STOP or toggle. Status label.
             v179: Onboarding World 2 button now only teleports to
             every island of Minigame Paradise (Bot.worldVisit). It
             no longer checks coins, goes to Zen or presses the portal
             pay flow. worldNode/worldIslands now find the world and
             its Islands/Areas folder loosely (case/contains), and
             also look directly under Workspace. Logs each island
             Teleport sent/refused.
             v178: SPY CHEST CLICKS button moved from the Chests tab
             to the Debug tab. No logic change.
             v177: spy hook fix. Pressing SPY CHEST CLICKS again while
             a spy is still running stacked __namecall hooks; logs
             doubled and stale hooks kept logging after "spy done"
             (v176 log had spy #7/#8 after done). New spy now
             restores the previous hook first and uses one generation
             timer, so only one hook and one done line are active.
             v177 note from the royal chest spy: the third argument
             of UnlockRiftChest(key, multi) is the multi flag, not a
             result. false = single open (keybind 1), true = multi
             open (keybind 3). Both are valid opens; false opens one
             chest, so false lines that opened chests are normal.
             v176: chest delay raised from 1 s to 2 s (teleport ->
             wait 2 s -> unlock send, every chest kind). Ghost
             pickup cleanup now has a second path for when the
             game's id -> model pickup table is missing or not
             updating: a uuid pickup model in a pickup folder that
             stays within 8.5 studs of the player for 2 s is a
             leftover ghost (the game's client collects pickups
             inside 7.5 studs at once), so it is stripped. Still
             never sends CollectPickup; collects nothing. Checked
             the saved place: it has no live pickup ClientScript
             (only StarterGui ScreenGui ClientScript and a shop
             text mention), so the table path is not guaranteed.
             v175: leftover ghost pickup models on the map are
             now stripped even when AutoPickups and AutoIceShards
             are both OFF. The game's own client collects pickups
             within 7.5 studs and leaves the model behind; the
             script only stripped its own sends, so those ghosts
             piled up while the switches were off. A read-only
             cleanup now compares uuid models in the pickup folders
             with the game's live pickup table (id -> model) and
             strips the models the table no longer holds. It never
             sends CollectPickup, so it collects nothing. It runs
             only after the table is found and has matched at least
             one live model (so it cannot hide live pickups).
             v174: guild claim spam stopped. v170 refused-tier
             memory was wiped every pass when the claims count or
             the drive text moved, or when any window button was
             pressed, so an active guild or a stale "Claimed"
             button (text holds "claim") resend every locked tier
             again and again. Now the refused set is sticky for
             the season (only a new season clears it), "Claimed"
             and disabled buttons are never pressed, a window
             button round stops when the claim count did not grow,
             and each refused remote send closes its notice popup
             at once (quietly). The popup shows at most once per
             learned tier in a session.
             v173: gem genie rarity quests now switch to a fixed
             egg per rarity instead of the chosen egg / Infinity
             Egg: common -> Common Egg, unique -> Magma Egg,
             rare -> Ice Shard Egg, epic -> Spikey Egg,
             legendary -> Spikey Egg. These eggs sit in the
             Overworld egg plaza, so no Hesper/Heights trip.
             "unique" was missing from the genie rarity words, so
             a "hatch X unique pets" quest stayed a plain hatch
             quest; added. Rarities above legendary keep the old
             rule (chosen egg if its pool lists it, else Infinity
             Egg). EGG_INFO name fixed to the real "Ice Shard Egg".
             v172: chest opens waited only 0.35 s after the chest
             teleport (chestGoTo) before the prompt press or the
             remote send, and the server sometimes refused or
             missed that open. chestGoTo now waits until 1.0 s
             after the LAST teleport (the optional re-teleport
             restarts the timer) before it returns the distance,
             so every chest kind (world, event, key, obby, rift,
             season) opens at least 1 s after the jump. Prompt
             paths add their own prompt scan after this wait.
             v171: the game's own Auto button at the egg is now
             pressed while the script hatches. The egg HUD has
             Click / Click2 / Click3 (Open 1, Open 3/Multi,
             Auto; keys E, R, T). Click3 does not hatch by
             itself: it sets the game's active egg, and the
             game's HotkeyService then calls its own hatch
             (Buy3 or Buy1) every hatch cooldown while you
             stand near the egg. The script presses that Auto
             button (getconnections on the HUD button whose
             label is "Auto") and keeps its own sends, so the
             game's own hatch loop covers a missed send. New
             Hatch row "Turn on the game's Auto button at the
             egg (backup hatch)" (CFG.HatchGameAuto, default
             on; saved). If the HUD button is not on screen
             (not near the egg), the press is skipped quietly.
             v170: guild claim sends check first. The remote
             walk sent every unclaimed tier 1..50 on both
             tracks each pass, so refused sends raised the
             "not unlocked yet" popup (long-standing gaps like
             Guild:4 / Global:5 come before ready tiers, so a
             stop-at-first-refusal walk broke claims in v162).
             Now a refused tier is remembered for this season
             and skipped, and a track whose refused set passes
             the highest unclaimed tier sends nothing until
             its refused set is touched (claims grow, drive
             text changes, or a window Claim button lands).
             A ready tier above a refused one still sends once
             per pass. The window-button pass is unchanged.
             No in-game ready formula exists in our files (the
             saved place has no readable guild code), so the
             check is this proven-refusal memory, not a guess
             at the drive numbers.
             v169: dead Bot._riftAutoSaved removed (the v168
             RiftAutoMig mark does the work alone; migration
             logic unchanged). The fresh-consent force-off
             (AutoBoxes / AutoEggItems / AutoFragments /
             AutoPotions, forced OFF on every load since
             v113/v117) is gone: those rows save and now load
             the saved value, like every other toggle. They
             spend items only while switched on and while
             Bot.running, so a saved ON is safe to keep.
             AutoGuild and AntiLag keep their current load
             rules (see loadSettings).
             v168: the v167 one-time RiftAuto migration fixed.
             v167 only forced ON when no saved value existed,
             so a saved OFF (old versions wrote OFF on every
             exit) still loaded OFF. Now the first v168 load
             forces ON once regardless of the saved value and
             writes a done mark (RiftAutoMig = true) into the
             settings file, so later loads keep the saved
             value. The row can still turn it off; that off
             then saves and stays off. A quiet scan now also
             clears a picked rift whose model is gone, so
             TELEPORT TO RIFT stops aiming at a dead rift.
             v167: rift auto-jump switch no longer loads OFF.
             The v119 save line forced RiftAuto off on every
             load, so the 30 s scan and the hatch interrupt
             stayed dead after a restart and the row showed
             OFF with no warning. A saved ON now loads ON;
             the row can still turn it off. The quiet auto
             scan no longer resets the manual pick (it set
             the best-luck rift on every 30 s scan), the
             scan logs why it found nothing (no Rendered
             folder / no Rifts folder / folder has no rift
             models), and the jump log names the fail reason
             (move locked, exhausted, no character).
             v166: lag pass 2, the scans v165 missed. PlayerGui
             lookups now share one snapshot index by name and by
             class (Bot.pgByName / pgByType / pgFindName), like the
             workspace index: the season task reader, the genie
             window hunt, the guild window hunt, the world price
             button, mastery unlock button, shrine reroll and the
             chest prompt/button hunts no longer walk all of
             PlayerGui (or Rendered) on every call. Subtree reads
             use GetDescendantsOfType where only one class matters.
             The season GUI task list is cached for 60 s, not 5 s.
             The shrine reroll scans at most every 15 s (was a full
             PlayerGui walk every 2 s while on) and sets its labels
             only when the text changes. The anti-lag rescan runs
             every 30 s, not 10 s. Minigames no longer spam: the
             loop wakes every 5 s but sends one game every 15 s,
             round-robin over the games switched on (was all four
             games every 5 s), logs only failures and every fourth
             run, and the dice roll gate is 15 s (was 2.5 s).
             v165: lag pass (Astra report). The getgc pickup-table
             search now runs at most every 2 min and gives up after
             6 tries a session, instead of a full memory scan every
             30 s forever. The guild notice watcher runs only while
             the bot runs with Auto Guild on, and scans TextLabels
             only. Workspace lookups by name use a shared name index
             built once per snapshot, so pad/egg/chest searches no
             longer walk all ~46k descendants each call. Chest
             confirm snapshots skip the Pets table. The rift scan
             rebuilds its dropdown and priority rows only on a
             manual scan, not on the 30 s auto scan. The pickup
             hold watcher checks every 0.25-0.5 s instead of 0.1 s,
             and the pickup folder list is cached for 1 s. Pet
             counts are cached for 1 s (forced fresh after a hatch
             send). The ClaimPrize, ItemsReceived, SpawnPickups,
             RenderGifts and ChildAdded links now sit in the shared
             link list, so a reload disconnects them, and each
             handler checks dead() first.
             v164: the key-store gate is now stock-then-drain.
             The old reserve kept the count at the number, so
             every key past it spent at once - the chest was
             visited again and again. Now the chest holds until
             the bag reaches the trigger number, then drains to
             0 in one run, then holds again. The same fields and
             saved values are the trigger; 0 = off, old behaviour.
             v163: guild walk no longer stops at the first
             refused tier. The self-test showed gaps in the
             claimed keys (Guild:4 and Global:5 missing while
             higher tiers are claimed), so a stop at the first
             refusal blocked every tier above the gap forever.
             The walk now sends every missing tier, like the
             reference, and logs the first refused tier. The
             self-test lists the first missing tiers per track.
             v162: the v161 guild pass stayed silent in the
             log. The Guild rewards switch loads OFF by
             default and a saved OFF kept it off, so no
             call ran at all. The switch now loads ON, a
             saved OFF from before v162 is migrated to ON
             once, and the pass logs why it did nothing
             (switch off, no data, bot not live, or the
             real error) instead of hiding it behind pcall.
             The self-test gains a guild section: switch
             state, season, claims count and keys, drive
             text, window and button count. Read only.
             v161: guild rewards claim again. The pass no longer
             stops when the Guilds window is closed, the Claim
             button list is read again after every round (the game
             rebuilds the page after a claim, so a list read once
             went dead), and a hidden tab (Global) is no longer
             skipped. After the window pass it walks the tiers on
             the remote for Guild and Global, skips the tiers in
             Guild.Claims, and stops a track at its first refused
             tier, so at most one refused call goes out per track.
             The label and the log show the game's drive text,
             e.g. "Egg Drive 173B/11B".
             v156: Minigames tab (World 2). StartMinigame(game,
             difficulty), FinishMinigame(), the super ticket skip
             SkipMinigameCooldown(game), and the board game roll
             RollDice(dice) through InvokeServer, all copied from the
             reference Worlds > minigames + board-game pages.
             v155: world unlock. The world popup's buy button shows
             only the price ("1B"), so the old "unlock/pay/purchase"
             text match never clicked it. The button is now matched by
             the price inside a frame that names the world, clicked
             through its own Activated connection, and retried for 8 s
             while the popup fades in.
             v154: every shop has its own slot count and its own
             slot picks. The count comes from the shop data when it
             can be read, else the wiki number. A shop with its own
             pick list uses it; an empty one uses the default list.
             v153: the shop pass checks before it sends. Slots the
             data marks as bought and slots the wallet cannot cover
             are skipped. With no slot picks it sends Buy all once
             (BuyShopItem(id, nil, true)), compares stock and wallet,
             and only on a refusal sends Buy once per slot
             (BuyShopItem(id, slot, false)).
             v152: Shops tab. Copies the reference shop logic:
             BuyShopItem(shopId, slot, false) for the world shops,
             GumShopPurchase(item) for gum flavors and storage. The
             shop ids are the keys of Shared.Data.Shops
             (darkmarket-shop, alien-shop, dice-shop,
             traveling-merchant, shadow-shop, icepalace-shop,
             xmas26-shop, xmasgift-shop). Slots can be picked; empty
             means every slot. One pass per minute.
             v151: key chests have a store count. A chest holds
             its keys until the bag is above that count, then opens
             and keeps the stored keys. 0 = old behaviour.
             v150: the Gem Genie quest runner has a switch on
             the Rewards tab ("Auto Gem Genie quests") and a line
             under it that names the quest being worked. Saved
             with the other rewards switches.
             v149: guild rewards are checked before anything is
             sent. The bot presses only the Claim buttons the guild
             window already shows as unlocked, so no blind
             GuildClaimReward call goes out and the "not unlocked
             yet" popup stops appearing. A small loop also closes
             that popup if the game shows it for another reason.
             v148: Gem Genie quests run on the hatch loop, in this
             order: rift jump first, then the genie quest, then the
             chosen egg. The quest text is read from the game's own
             Genie window, so no quest list is typed. A "hatch a
             <rarity> pet" quest keeps the chosen egg only when its
             pool lists that rarity; otherwise it hatches the
             Infinity egg and restores the pick when the quest ends.
             The load banner is gone; only a real load error shows.
             v147: the picture header stays off in this game.
             EditableImage is a game setting the owner must turn
             on, so the art code is quiet now: no picture banner,
             no picture log line, sidebar says "text header".
             v146: the pixel write step names the exact error
             and the image size, and tries both the Vector2 zero
             and the tex.Size form of WritePixelsBuffer.
             v145: the picture header reason is shown in full
             in the banner at load, and in the Main tab log. The
             sidebar label is only 140 px wide, so it stays short.
             v144: the picture header now says why it failed.
             Each step of the atlas build names itself in the
             sidebar ("art: <reason>") and in the log. Both
             CreateEditableImage forms are tried. v143 did
             nothing wrong on screen, it just stayed text.
             v143: picture header, step 2 of the nicer UI.
             The mountain picture from Astra's atlas is drawn
             behind the hero title. Every step is pcall-wrapped
             and fails soft to the plain text header, so a
             client without EncodingService keeps v142 looks.
             v142: fix the tab letter badges. In v141 the
             badge text sat in the middle of the tab row,
             on top of the tab name ("Main"). The name
             text no longer uses UIPadding; it sits in a
             label moved right of the badge, and the
             badge sits alone at the left of the row.
             v141: nicer UI back in safe steps: colors,
             shapes and letter badges only. Hero gets an
             accent line, the brand gets a "Y" chip, each
             tab gets a two-letter badge (ON MA EV HA RW
             PA CH MY SH IN PO WH DB) that lights up when
             selected. No pictures, no image code. The
             user tests this build before any picture
             header is tried again.
             v140: plain-text panel (art loader removed)
             and an on-screen error banner built into
             the file. The whole script now runs inside
             one pcall, so any load error shows on screen
             in Delta instead of staying silent. A green
             banner shows when the load succeeds. The panel
             parent is PlayerGui only (no CoreGui fallback).
             v139: audit of the v137/v138 panel for more
             executor-only load faults. The new() helper
             now sets each property inside its own pcall,
             so one unknown property (ImageContent,
             ResampleMode on an older client) is skipped
             instead of killing the whole load. The art
             loader guards a missing buffer library, the
             hero/icon image settings run in pcall, and
             glyph creation in tabs and the logo is
             pcall-wrapped with nil guards.
             v138: fix v137 load fault. Luau string.char
             takes bytes (0-255) only; the v137 glyph text
             used code points 8734/8211, so the chunk threw
             "invalid argument to 'char'" while building
             the floating button and nothing ran. Glyph
             text is now plain ASCII: infinity button
             "Y", minimize "-", close "X".
             v137: Astra sidebar redesign (PanelPreview).
             Left sidebar holds all 13 tabs in a vertical
             list with icons, dark navy theme with lavender
             accents, pixel-art mountain header taken from
             the preview atlas (one shared texture, text
             fallback when image loading fails), minimize
             and close buttons, G key still toggles, and
             the sidebar collapses on small screens (Tabs
             button in the header). Log lines now carry a
             HH:MM:SS time stamp. All tabs, controls and
             the batched log are unchanged.
             v136: "hatch refused" split into its three real
             cases (Astra check). Not enough money now says
             that. A reply with no pets now says that. No
             reply in 2 s now says "hatch unconfirmed" and
             checks the pet count. If pets rose, the hatch
             worked and only the reply was late. The wait
             label no longer says refused.
             v134: Infinity Chest is VIP only. At load the
             script checks the 50% OFF VIP game pass
             (1110079647) once with MarketplaceService.
             Owned: Infinity Chest auto claim runs.
             Not owned: Infinity Chest is never claimed
             again this session. The check runs once
             only; a new buyer must reload to be seen.
             All other chests are unchanged.
             v133: MAX ANTI-LAG toggle on the Main tab.
             On: the 3D view is turned off (black screen,
             like Clauded's RenderOff), quality drops to
             Level01, and every pass turns off particle
             emitters, beams, trails, smoke, fire,
             sparkles, decorative lights and world-space
             billboards in the whole place; global shadows
             also go off. The game keeps running. New
             effects that spawn later are turned off on
             the next pass too. Off: everything saved is
             put back. Loads OFF each session, like the
             spend toggles. No FPS limit.
             v132: one permanent load link from now on.
             SCRIPT_URL and LOADER.txt now fetch the main
             branch, not a version tag, so the same link
             always loads the newest shipped version and
             the in-script UPDATE SCRIPT check can move up.
             Tags are still made each ship for rollback.
             YEON_VERSION still rises by 1 each ship so the
             update check can tell versions apart.
             v131: the v130 cost guess was wrong (the user
             had 11b Ice Shards). The game caps one hatch
             send at GetMaxEggHatches (StatsUtil): 1 plus
             Extra Hatch buffs, MultiEgg mastery, Triple
             Hatch pass +2, milestone Hatches, Egg buffs -
             clamped 1..12. The prompt shows Multi only
             when that cap is above 1, else Hatch (x1). Our
             blind x6 send is refused whole when the cap is
             lower. Fast hatch now reads the game's own cap
             live each send and sends min(HatchCount, cap);
             the cost clamp stays as a second guard. The
             field is now your max. Clauded sends its max
             blind (its own slider, no cap read) - the cap
             read is the honest form of the same send.
             v130: fast hatch refused in the Ice Palace even
             with the egg prompt showing, while a manual
             prompt click worked. The prompt sends x1; fast
             hatch sent the full batch blind (x6). The
             Northern Egg costs 5000 Ice Shards each, so x6
             needs 30000 and the server refuses the whole
             batch when the balance covers fewer. Fast hatch
             now clamps the send to what the readable balance
             affords, retries x1 once if a bulk send gets no
             payload, waits 2 s for the payload, and names
             the cost and balance in the refusal label.
             Counting stays payload-only.
             v129: Auto collect Ice Shards (Main tab) did
             nothing. Clauded runs its pickup collect as an
             own fast loop (0.25 s, separate from its farm
             loop); ours ran only at the end of the main
             tick, which stops early in onboarding, during
             a chest walk (move lock), and when the farm
             loop had stopped for no houses. The pickup
             collect now also runs as an own loop (see the
             pickups line at the bottom of this file), so
             coins, gems and Ice Shards collect at once
             whichever job is busy. The Ice Shards toggle
             moved to the Event tab.
             v128: the palace Northern Egg stand spot now
             checks the landing like the palace entry move.
             A server pull-back logs FAILED with the distance
             to the spot instead of a silent success.
             v127: Pass tab in Infinite no longer shows the
             standard-track count ("earned tier 27/15"); it
             shows INFINITE level only, in the panel and the
             logs. The panel also refreshes itself every 3s
             now (own loop, also while the main tick is busy),
             so CHECK PASS NOW is only for an instant try.
             Ice Palace entry and the palace Northern stand
             spot land by direct move, like the reference:
             the old park() move lifted the player onto the
             palace roof (its raycast finds the roof first).
             v126: Playtime tier 8 (and any tier) now claims via one
             ClaimAllPlaytime send - the same send the game's Claim All
             button uses (Frames.Playtime), and the one the reference
             script uses. The old per-tier InvokeServer("ClaimPlaytime")
             calls could error server-side and stop the loop, yet the
             log still counted them as claimed. Now: send once, wait,
             re-read PlaytimeRewards.Claimed; claim only tiers proven
             there. Unproven tiers log FAILED and retry in 60s.
             v125: Present Rain collection fixed. Land first, then send
             CollectPresentRain(id) once the box is down; the "got" counter
             now rises only on an ItemsReceived answer, not on the
             marker disappearing (that can be expiry). The timer label
             reads the game clock directly and says "unknown" on failure.
             v124: Infinite fallback backoff. Repeated
             fallback failures wait 60s, 120s, 300s, 600s,
             1800s, then 3600s max. A proven claim resets
             the wait. The wait blocks fallback sends only.
             v123: Infinite fallback. If the segment
             read fails in Infinite mode, the pass marks
             one tier ready and tries one ClaimSeason per
             pass with the same Level/ItemsReceived proof
             and the same FAILED log, instead of silence.
             v122: Infinite Season track claims. Studio
             SeasonUtil.GetInfiniteSegment + Frames.Season:
             after the 15 standard tiers, IsInfinite keeps
             Level counting up; each next tier has its own
             cumulative points Requirement (0 = free tier).
             The same ClaimSeason send takes one tier, so
             the claim loop now drains while the next tier
             is ready and the Pass tab shows the next
             infinite tier and its points need.
             v121: the Northern Egg stand spot now uses the copy
             found for that trip (palace or main), passed in by
             the travel code, instead of re-picking the palace
             copy inside the spot helper.
             v120: Northern Egg has two copies (Ice Palace +
             main Christmas egg area, reference spy). Travel now
             tries the Ice Palace copy first (game Teleport to a
             Spawn inside Workspace.IcePalace, else a direct move
             onto the palace floor at Pickups), then the Christmas
             egg area copy. The travel log now says where the
             player stands after the teleport, and a stop counter
             ends the repeat after 3 failed travel tries in a row
             (parked 120 s, then a fresh try).
             v117: Potions tab (reference Clauded): pick potions by
             display name ("Lucky V", elixirs), how many of each,
             drink every N minutes, DRINK NOW button, auto drink off
             by default and loads OFF. Send is UsePotion(name, level,
             amount) per reference spy ("Mythic", 5, 125); counts come
             from LocalData.Powerups and each drink is proved by the
             count drop. Fragments stay in the Inventory tab.
             v52 (Studio audit): world
             chests are Parts in workspace.Rendered.Chests and
             rift chests are Models in workspace.Rendered.Rifts;
             both open from the prompt path ClaimChest(name),
             which the game gates by distance (nearest chest,
             within 20 studs, not opened). The WorldMap call
             ClaimChest(name, true) is only for the map buttons
             (AutoClaimChest mastery / QuickCollect) and goes
             unconfirmed from anywhere now, so sends walk to the
             exact model/Part position first; logs state the
             distance at send time. v53: the send waits 0.35s
             after the move (same pattern as the working gift
             send) so the server sees the new position; v52
             fired in the same frame as the teleport and every
             send was ignored at dist 3. v54 proof loop (key
             chests): log keys+cooldown BEFORE, walk+wait, send
             ONE ClaimChest(name), re-read keys; repeat only
             after a spent key proves the open. A reject now
             names its exact point: no model / dist>20 / no key
             spent / cooldown set. v55: world chests prove the
             same way (BEFORE keys/cooldown, walk, dist gate,
             ONE send, background re-check of THIS chest's
             Cooldowns entry) in their own thread, so the proof
             wait never blocks the other chest checks. v56
             (Studio probes 23-29): rift chests are NOT
             PhysicalItem chests (Assets.Chests has no rift
             models; the spawned rift waits on a click of the
             model's "Chest" part, whose Prompt part the prompt
             helper attaches to). The send re-check now tries
             the rift key first and falls back to the display
             name, logs the exact argument in SENT, and rejects
             with the tried names. v57: rift walks aim at the
             spawned model's inner "Chest" model (it carries
             the Prompt part), not the whole-model pivot. Studio
             probe 57: the inner Chest pivot sits 7-21 studs
             off the model pivot (golden-chest 7.0, royal/super
             ~21), so every rift send was up to ~21 studs from
             the real prompt target. chestGoTo now takes a
             target instance; the rift branch passes the inner
             Chest. v58 (Studio probes 58-59, full-place search
             incl. server services): the saved place has NO
             server handler code for ClaimChest at all (zero
             ServerScriptService scripts; OnServerEvent in the
             Remote module only forwards by name to Bindable
             listeners that are not in this place), so the exact
             server-side name/distance cannot be read here. The
             only pinned rule is the client prompt path:
             nearest tracked chest within 20 studs of the ROOT
             to the chest pivot, not Opened (Cooldowns left>0),
             not Animating; Obbys frame shows the same shape
             (Prompt part within 15 studs, checked BEFORE the
             key, arg = (keybind == 3)). The chestGoTo aim now
             resolves to the Prompt part when present, and the
             dist gate stays 20 to that part. Name still tried
             key-then-display; the proof re-check decides. AFTER WALK dist now measures to that part. v59
             (Studio probe 60): the real click path is pinned.
             The prompt helper (LootPoolViewer Attach) only
             tracks a target part; UserInput fires Activated on
             MouseButton1/Touch/KeyCode; only three modules in
             the place attach it (PhysicalItem, Obbys,
             LootPoolViewer) and NONE handles rift chests, so
             no client code opens a rift chest by name at all.
             chestGoTo is simplified to the single Prompt-part
             aim. Spent-key proof unchanged (key, then display
             """name fallback, honest SENT/REJECT with dist). v60 (v59 live log): all loops moved the player at once. The chest walk teleported once, then gifts/hatches teleported away during the 0.35s wait + travel lag, so AFTER WALK read 5279/5208 studs. A move lock (Bot.moveUntil) is now set by the chest walk; park() refuses moves while it runs and the main tick skips move jobs. chestGoTo re-teleports once after the wait; if still far it logs TRAVEL FAILED. Infinity/Ticket have no Cooldowns entry, so timers now read no cooldown data instead of a fake countdown, and REJECT logs say so.""" v61 (move-lock re-read): the lock
self-expired mid key-chest proof (6s deadline vs up to ~7s of
waits per step) and a force-dead chest loop left it held for
6s. chestGoTo now renews the deadline (os.clock()+10) before
every wait; claimChests clears it on entry and on exit. The
lock still auto-expires, so a dead loop cannot wedge movement. v62 (v61 live
log): the wrapper clear killed the chest lock after every OTHER loop pass
(prize/pass loops run fn then clear). Owner field added: Bot.moveOwner. Only
the chest pass may clear, and only while it still owns the lock. chestGoTo
sets owner=chest; end-of-walk and pre-send clears check owner; the wrapper
clears only when the running fn is the chest loop and it owns the lock. Proof
waits in the key loop renew the deadline each read (os.clock()+10), so the lock
holds through the whole proof. v63 (v62 live log + Studio probe 63): the lock
HELD during the walk (gift fails show move locked) but the Golden walk landed
64 studs off twice: the spawned rift model renames its Prompt part to the
rift key (Chest.golden-chest), so FindFirstChild("Prompt") missed and the walk
aimed at the model pivot inside the island mesh; park() raycast-lifted the
player ~64 studs clear. Rift aim now also accepts a part named like the rift
key (golden-chest etc.) or the inner Chest model. Key proof now RE-ACQUIRES
the lock right after each send (deadline +10, owner chest) instead of only
renewing inside the read loop. Forge note: sent-claims work only for
Peppermint/Icy (Cooldowns entries exist); Giant/Void also have entries and
claim; Infinity/Ticket have no field at all (probe 61/63), so they can never
prove client-side - sends stand, REJECT stays honest. v64 (user request):
third rift attempt ClaimChest(name, true) after rift key and display name
(WorldMap mastery form), same spent-key proof and lock re-acquire.
Infinity/Ticket stop the one-minute retry loop: with no Cooldowns entry they
park on the full guessed cooldown after a REJECT instead of
+60s. v65 (v64 log + Studio probe 64): the 62-stud Golden offset
is the park() lift, not the race. park rays from pos+80 down
160 and lifts to the first solid top; above the rift island
that hits Workspace.Stages.Stage.Part 59 studs above the
prompt, so the player lands on a stage 62 studs away and no
HUD shows. Rift walks now teleport direct (no park raycast):
PivotTo the character at prompt + up 4 + toward-player offset
10, so the player stands beside the chest on the island. v66 (v65 log +
Studio probe 65): direct landing worked (dist=10) but the prompt sits
BEHIND the chest body: prompt localOff (-2.6, 2.9, 2.4), chest Bottom
localOff z=7.0 (4.6 in FRONT of prompt), Display at (5.0, 3.4, 1.9).
Landing toward-player*10 put the player behind/beside the body, prompt
ray blocked, no HUD, and all 3 send shapes rejected (same for Royal).
Rift walk now lands IN FRONT: prompt + modelLook*(-7) + up 3, 5 studs
from prompt, dist measured to prompt. Ticket Chest sandwich: its own
thin Part (4x0.1x2, collide) is the park ray top, so goTo lands the
player inside it; world walks now add +3 up over the chest part.
v67 (Studio probes 66-68): Present Rain. PresentRainUtil:
SPAWN_EVERY=3600, GetTimeUntilNextRain from Time.now(); markers
live in workspace.Markers.PresentRain (name=id, attrs Origin/
Target/Index/Scale/FallDuration); the game frame clones
Assets.Pickups Gift<Index> into workspace.Rendered.PresentRain
and on Touched fires CollectPresentRain(id). The event fires
hourly at top of hour. New Event-tab toggle AutoPresentRain
(default on, saved). A background loop reads the markers:
each new id gets logged with its fall time, the player is
teleported onto the falling box track (Origin->Target) and
CollectPresentRain(id) is sent, then the local counter rises.
No marker = no action. Boxes that land are left to expire.
v68 (user pre-test fix): failed markers are NOT marked seen.
rainSeen is set only after the send fires AND the marker is
gone 0.4s later; a failed or unconfirmed send retries on the
next loop pass. The teleport now intercepts the falling box:
predicted Origin->Target position matched to the nearest live
model in Rendered.PresentRain. The move lock is released
after every try (rainRelease in all paths, incl. pcall catch).
     Pass:   Season (the big pass this button opens). It reads Season.Points
             and Season.Level. Claim call: FireServer("ClaimSeason"), no args.
             ChallengePass (small Bubble Pass) stays as a fallback only.
             Points: ChallengePass.Points (20,000 total = tier 15).
             Tier comes from the game module GetTier, with the same
             formula as a fallback. Rewards: FireServer("ChallengePassClaimAll")
             when a tier is due. If fresh data shows no gain, one
             single-tier claim (ChallengePassClaimReward), and a log
             line naming the call that landed or failed.
             Premium Bubble Pass (Robux) is a paid add-on. The free
             claim path has no premium gate in the game screen.
             Challenges: quests whose id holds "challenge" (hourly-challenge-N,
             daily-challenge-N, bubble-challenge-N). They are random per hour
             and day, so the bot reads the live quest list, never a fixed set,
             and does the matching action: blow, hatch, or sell for coins.
     Order:  egg first, then gifts while the egg cooldown runs.
     Structure (v68): sectioned plain file; run-token guard, saved
     settings, shared move/sell helpers, self-restarting claim loops,
     fresh-data claim confirm. Tail wraps in __tail() so the chunk
     stays under the 200-local limit. ]]

-- v140 on-screen banner. Plain loadstring runs get no
-- loader banner, so the file carries its own: the whole
-- script below runs inside one pcall, and any error is
-- shown on screen. A green banner shows on success.
YBanner = {}
function YBanner.show(title, msg, hold, okFlag)
    pcall(function()
        local plr = game:GetService("Players").LocalPlayer
        local pg = plr and (plr:FindFirstChild("PlayerGui") or plr:WaitForChild("PlayerGui", 5))
        if not pg then
            warn("[Yeon] " .. tostring(title) .. " " .. tostring(msg))
            return
        end
        for _, c in ipairs(pg:GetChildren()) do
            if c.Name == "YeonBannerGui" then c:Destroy() end
        end
        local g = Instance.new("ScreenGui")
        g.Name = "YeonBannerGui"
        g.ResetOnSpawn = false
        g.IgnoreGuiInset = true
        g.DisplayOrder = 10000
        local b = Instance.new("Frame")
        b.Size = UDim2.new(0.92, 0, 0, 240)
        b.Position = UDim2.new(0.5, 0, 0.5, 0)
        b.AnchorPoint = Vector2.new(0.5, 0.5)
        b.BackgroundColor3 = Color3.fromRGB(20, 20, 26)
        b.BorderSizePixel = 0
        b.Parent = g
        local cor = Instance.new("UICorner")
        cor.CornerRadius = UDim.new(0, 10)
        cor.Parent = b
        local st = Instance.new("UIStroke")
        st.Thickness = 2
        st.Color = okFlag and Color3.fromRGB(90, 230, 150) or Color3.fromRGB(255, 90, 90)
        st.Parent = b
        local l = Instance.new("TextLabel")
        l.Size = UDim2.new(1, -20, 1, -20)
        l.Position = UDim2.fromOffset(10, 10)
        l.BackgroundTransparency = 1
        l.TextColor3 = Color3.fromRGB(255, 235, 235)
        l.Font = Enum.Font.Code
        l.TextSize = 15
        l.TextWrapped = true
        l.TextXAlignment = Enum.TextXAlignment.Left
        l.TextYAlignment = Enum.TextYAlignment.Top
        l.Text = tostring(title) .. "\n" .. tostring(msg or ""):sub(1, 1200)
        l.Parent = b
        local x = Instance.new("TextButton")
        x.Size = UDim2.fromOffset(44, 34)
        x.Position = UDim2.new(1, -48, 0, 6)
        x.BackgroundColor3 = Color3.fromRGB(120, 40, 40)
        x.TextColor3 = Color3.fromRGB(255, 255, 255)
        x.Text = "X"
        x.Font = Enum.Font.GothamBold
        x.TextSize = 16
        x.AutoButtonColor = false
        x.Parent = b
        local xc = Instance.new("UICorner")
        xc.CornerRadius = UDim.new(0, 8)
        xc.Parent = x
        x.MouseButton1Click:Connect(function() g:Destroy() end)
        g.Parent = pg
        if hold and hold > 0 then
            task.delay(hold, function() pcall(function() g:Destroy() end) end)
        end
    end)
end
local _yeonVer, _yeonOk, _yeonErr = nil, pcall(function()

local Players = game:GetService("Players")
local UIS     = game:GetService("UserInputService")
local RS      = game:GetService("ReplicatedStorage")
local WS      = game:GetService("Workspace")
local Http    = game:GetService("HttpService")
local Coll    = game:GetService("CollectionService")
local LP      = Players.LocalPlayer

--------------------------------------------------------------------- settings
local CFG = {
    -- gifts
    Gifts       = true,
    StandOffset = 3,
    Confirm     = 2.0,
    RetryGap    = 0.4,
    FailCD      = 6,
    DefaultCD   = 15,
    MinCD       = 3,
    Between     = 0.25,
    IdleCycles  = 15,
    ScanEvery   = 0.75,
    Hotkey      = Enum.KeyCode.G,

    -- eggs
    Hatch       = true,
    EggName     = "Hollygala Egg",
    HatchCount  = 6,
    -- v160: true = send the game's own Multi amount (the number
    -- its Hatch prompt uses), so the count field cannot make the
    -- batch smaller than the game allows.
    HatchUseCap = true,
    -- v171: press the game's own Auto button (HUD Click3) at
    -- the egg, so the game hatches on its own cooldown too.
    HatchGameAuto = true,
    HatchStand  = 4,
    HatchWait   = 2.0,
    HatchDelay  = 0.25,
    FastHatch   = true,
    HatchFailBackoff = true,
    HatchGoTo   = true,
    -- v119 rift interrupt: priority list of rift names, auto-scan
    -- on (scan every 30 s), clock-based gate on.
    RiftAuto    = true,
    RiftPrios   = {},
    RiftClockOn = true,

    -- onboarding
    Onboarding  = true,
    OnbGap      = 0.45,

    -- ground pickups: remote collector by pickup id (v96, from the
    -- reference). AutoPickups = coins/gems collector. Ice shards use
    -- the same collector; there is no separate walk.
    AutoPickups = true,
    AutoIceShards = true,
    PickupRange = 30,
    PickupEvery = 0.4,

    -- rewards
    AutoPrizes  = true,
    AutoMiles   = true,
    AutoDaily   = true,
    AutoPlay    = true,
    AutoIndex   = true,
    AutoGenie   = true,
    AutoGuild   = true,
    AutoPass    = true,
    AutoChal    = true,
    AutoChests  = true,
    AutoPresentRain = true,
    AutoPeppermint = true,
    KeyNoLimit  = false,
    -- rift chests: walk once, then send the key opens back to back
    ChestFast   = true,
    -- inventory items (bag, not chests)
    AutoBoxes   = false,
    GiftAnywhere = false,
    AutoEggItems = false,
    AutoFragments = false,
    -- key chests: spend at most this many stored keys. 0 = never.
    KeyGolden   = 0,
    KeyRoyal    = 0,
    KeySuper    = 0,
    KeyDice     = 0,
    KeySeason   = 0,
    KeyObbyEasy   = 0,
    KeyObbyMedium = 0,
    KeyObbyHard   = 0,
    -- v151/v164: stock-up amount. A chest holds while the
    -- count reaches this number, then drains to 0. 0 = no store.
    StoreGolden   = 0,
    StoreRoyal    = 0,
    StoreSuper    = 0,
    StoreDice     = 0,
    StoreSeason   = 0,
    StoreObbyEasy   = 0,
    StoreObbyMedium = 0,
    StoreObbyHard   = 0,
    -- v152: shops
    AutoShops   = false,
    BuyGum      = false,
    BuyStorage  = false,
    BuyBlack    = false,
    BuyAlien    = false,
    BuyDice     = false,
    BuyMerchant = false,
    BuyShadow   = false,
    BuyIce      = false,
    BuyCandy    = false,
    BuyPresent  = false,
    ShopPicks   = "",
    ShopPickBy  = {},
    -- v156: World 2 minigames and the board game
    AutoDarts   = false,
    AutoClaw    = false,
    AutoCart    = false,
    AutoMatch   = false,
    AutoSuperTicket = false,
    MiniDiff    = "Easy",
    MiniAuto    = true,
    MiniNext    = { AutoDarts = "Easy", AutoClaw = "Easy", AutoCart = "Easy", AutoMatch = "Easy" },
    AutoDice    = false,
    DiceType    = "Dice",
    PrizeEvery  = 3,
    SaveSettings = true,

    -- mastery (unlocks near Outer Space, ~2,640m). Buys the plan below
    -- in order and never drops below the two reserves.
    Mastery     = true,
    MasteryKeepCoins = 1000000,
    MasteryKeepGems  = 20000,

    -- shrines (v88). Donations are a real spend, so every auto stays off.
    -- A shrine takes one potion donation a day; auto tries every 4 h.
    ShrinePotion    = "Lucky V",
    ShrineAmount    = 400,
    ShrinePotionIce = "Lucky V",
    ShrineAmountIce = 400,
    DreamerAmount   = 1,
    ShrineTarget    = "",
    AutoShrineBubble = false,
    AutoShrineIce    = false,
    AutoDreamer      = false,
    AutoShrineReroll = false,

    -- potions (v117, reference Clauded). Drinking spends potions, so
    -- auto stays off by default and a saved ON loads OFF each session.
    AutoPotions  = false,
    PotionEveryMin = 120,
    PotionAmount = 1,
    Potions      = {},

    -- game AFK script: it rejoins after 12 minutes idle
    BlockAFK    = true,
    -- Roblox itself drops the client after ~20 minutes with no real input.
    -- This sends one harmless click so that timer resets. BlockAFK stays on.
    KeepAlive   = true,
    -- v133 MAX ANTI-LAG: black screen + effects off +
    -- lowest quality. Off restores all saved values.
    -- Loads OFF each session (a saved ON must not darken
    -- a fresh load until the user asks again).
    AntiLag     = false,
    -- v158: console echo of every log line. Off by default: the
    -- panel log already shows the text and print() costs work.
    PrintLog    = false,
    -- v180: game's own auto fish module, on while the bot runs.
    AutoFish    = false,
    -- v193 auto obby (Seven Seas Classic Island). Runs only on
    -- the picked difficulties and only while a key is held.
    AutoObby    = false,
    ObbyEasy    = true,
    ObbyMedium  = true,
    ObbyHard    = true,
    -- v194 pet teams (EquipTeam). AutoTeams gates the whole Teams tab.
    AutoTeams   = true,
    TeamHatch   = "Off",
    TeamWorld1  = "Off",
    TeamWorld2  = "Off",
    TeamWorld3  = "Off",
    TeamCandy   = "Off",
    TeamIce     = "Off",

    -- webhook
    WebhookURL  = "",
    Rarities    = { Common = false, Unique = false, Rare = false, Epic = true, Legendary = true, Secret = true },
}

local RARITY_ORDER = { "Common", "Unique", "Rare", "Epic", "Legendary", "Secret" }

local SCRIPT_URL = "https://raw.githubusercontent.com/miyonlama/YeonINFINITY/main/YeonINFINITY.lua"
-- Version marker. The Debug check reads this value out of the
-- fetched hosted file and compares it with the running copy. Raise
-- it by 1 for every deploy.
local YEON_VERSION = 198
-- v157: the error banner at the end of the file is outside the pcall,
-- so the version must leave the pcall too. A local made inside reads
-- as nil out there ("YEON LOAD ERROR vnil").
_yeonVer = YEON_VERSION

local Bot = { running = false, LightingSvc = game:GetService("Lighting"), RunSvc = game:GetService("RunService"), given = 0, hatched = 0, busy = {}, gen = 0, parkWhy = nil, moveUntil = 0, moveOwner = nil, moveWhy = nil,
              hatchState = { lastPos = nil, pauseUntil = 0, travelAt = 0, at = 0, failN = 0, failUntil = 0 },
              hatchHoldUntil = 0, hatchHoldWhy = nil }
local Onb = { done = false, id = nil, step = nil, detail = "idle", last = 0,
              blows = 0, hatches = 0, gums = 0, climbs = 0, climbBlows = 0, stall = 0,
              lastProg = nil, progress = nil, unlocked = false, buyAt = 0,
              hop = nil, hopAt = 0, hopTry = 0, hopY = 0, hopTried = 0,
              portalArea = nil, portalAt = 0, firstBounce = false,
              portalDone = {}, zenStall = 0, zenAt = 0 }
local Pick = { near = {}, got = 0, moved = 0, sold = 0, at = 0 }

-- Run identity (v113). Bot.genGen only grows. A pass captures
-- Bot.jobGen = Bot.gen at its start; botLive() is true only while
-- running is on and the capture still equals Bot.gen. STOP bumps
-- Bot.gen, so a captured pass goes quiet at its next check, even
-- when a wait ends after STOP. A quick START makes a new capture,
-- so the old pass stays dead.
Bot.genGen = 0
Bot.jobGen = nil
Bot.settingsStatus = "defaults (no file IO)"
Bot.settingsLoadOk = false
Bot.settingsLoadErr = nil
function Bot.botLive()
    return Bot.running and Bot.jobGen ~= nil and Bot.jobGen == Bot.gen
end

-- The Debug tab update button re-runs this whole file in place. Set a
-- fresh run token first: every background loop checks it and exits, so
-- the old load cannot keep running next to the new one. The prize loop
-- already used its own token; YeonRun now covers them all.
-- v135: the old load disconnects the links it kept, so
-- repeated updates stop piling up dead callbacks. The
-- run token still guards links whose handles were
-- never kept (drag handlers, the network tap).
-- v158: Roblox attributes cannot hold a Lua table, so the old
-- YeonConns attribute write always failed and no link was cut.
-- The list sits on the shared table now, which a reload can see.
Bot.shared = (type(getgenv) == "function" and getgenv()) or _G
local prevConns = Bot.shared.YeonConns
if type(prevConns) == "table" then
    for i = #prevConns, 1, -1 do
        local c = prevConns[i]
        if c and typeof(c) == "RBXScriptConnection" then
            pcall(function() c:Disconnect() end)
        end
        prevConns[i] = nil
    end
end
local runToken = tostring(os.clock() * 1000) .. ":" .. tostring(math.random(100000, 999999))
pcall(function() LP:SetAttribute("YeonRun", runToken) end)

-- Saved settings (Atlas pattern: config and cooldowns survive a restart).
-- Best-effort executor file IO. If the functions are absent or fail,
-- the built-in defaults above stay in use and nothing breaks.
local SAVE_PATH = "YeonINFINITY_settings.json"
-- Gift-house cooldowns saved across restarts (Atlas pattern).
-- Bot.busy at runtime holds os.clock() deadlines; the file holds
-- wall-clock deadlines (nowStamp based) so a restart keeps them.
Bot.giftCDs = {}
local function hasFileIO()
    return type(writefile) == "function" and type(readfile) == "function"
end
function Bot.saveSettings()
    if not CFG.SaveSettings or not hasFileIO() then return false end
    local ok, data = pcall(function()
        return Http:JSONEncode({
            Eggs = { EggName = CFG.EggName, HatchCount = CFG.HatchCount,
                     HatchUseCap = CFG.HatchUseCap,
                     HatchGameAuto = CFG.HatchGameAuto,
                     HatchStand = CFG.HatchStand, Hatch = CFG.Hatch,
                     HatchDelay = CFG.HatchDelay, FastHatch = CFG.FastHatch,
                     HatchGoTo = CFG.HatchGoTo,
                     RiftAuto = CFG.RiftAuto, RiftPrios = CFG.RiftPrios,
                     RiftClockOn = CFG.RiftClockOn,
                     RiftAutoMig = Bot._riftAutoMig == true },
            Gifts = { Enabled = CFG.Gifts, DefaultCD = CFG.DefaultCD, StandOffset = CFG.StandOffset, IdleCycles = CFG.IdleCycles },
            Onboarding = CFG.Onboarding, AutoPickups = CFG.AutoPickups,
            AutoIceShards = CFG.AutoIceShards, HatchFailBackoff = CFG.HatchFailBackoff,
            BlockAFK = CFG.BlockAFK, KeepAlive = CFG.KeepAlive,
            AntiLag = CFG.AntiLag,
            AutoFish = CFG.AutoFish,
            AutoObby = CFG.AutoObby,
            Obby = { Easy = CFG.ObbyEasy, Medium = CFG.ObbyMedium, Hard = CFG.ObbyHard },
            AutoTeams = CFG.AutoTeams,
            Teams = { Hatch = CFG.TeamHatch, World1 = CFG.TeamWorld1,
                      World2 = CFG.TeamWorld2, World3 = CFG.TeamWorld3,
                      Candycane = CFG.TeamCandy, IceShard = CFG.TeamIce },
            AutoPrizes = CFG.AutoPrizes,
            AutoMiles = CFG.AutoMiles, AutoDaily = CFG.AutoDaily,
            AutoPlay = CFG.AutoPlay, AutoPass = CFG.AutoPass,
            AutoIndex = CFG.AutoIndex, AutoGuild = CFG.AutoGuild,
            AutoGenie = CFG.AutoGenie,
            AutoChal = CFG.AutoChal, WebhookURL = CFG.WebhookURL,
            AutoChests = CFG.AutoChests,
            AutoPresentRain = CFG.AutoPresentRain,
            AutoPeppermint = CFG.AutoPeppermint,
            KeyNoLimit = CFG.KeyNoLimit,
            ChestFast = CFG.ChestFast,
            AutoBoxes = CFG.AutoBoxes,
            GiftAnywhere = CFG.GiftAnywhere,
            AutoEggItems = CFG.AutoEggItems,
            AutoFragments = CFG.AutoFragments,
            Mastery = CFG.Mastery,
            MasteryKeep = { Coins = CFG.MasteryKeepCoins, Gems = CFG.MasteryKeepGems },
            Shrines = { Potion = CFG.ShrinePotion, Amount = CFG.ShrineAmount,
                        PotionIce = CFG.ShrinePotionIce, AmountIce = CFG.ShrineAmountIce,
                        DreamerAmount = CFG.DreamerAmount, Target = CFG.ShrineTarget,
                        Bubble = CFG.AutoShrineBubble, Ice = CFG.AutoShrineIce,
                        Dreamer = CFG.AutoDreamer, Reroll = CFG.AutoShrineReroll },
            KeyCounts = { Golden = CFG.KeyGolden, Royal = CFG.KeyRoyal,
                          Super = CFG.KeySuper, Dice = CFG.KeyDice,
                          Season = CFG.KeySeason,
                          ObbyEasy = CFG.KeyObbyEasy, ObbyMedium = CFG.KeyObbyMedium,
                          ObbyHard = CFG.KeyObbyHard, Obby = CFG.KeyObby },
            Mini = { Darts = CFG.AutoDarts, Claw = CFG.AutoClaw,
                     Cart = CFG.AutoCart, Match = CFG.AutoMatch,
                     SuperTicket = CFG.AutoSuperTicket, Diff = CFG.MiniDiff,
                     Auto = CFG.MiniAuto, Next = CFG.MiniNext,
                     Dice = CFG.AutoDice, DiceType = CFG.DiceType },
            Shops = { Master = CFG.AutoShops, Picks = CFG.ShopPicks,
                      PicksBy = CFG.ShopPickBy,
                      Gum = CFG.BuyGum, Storage = CFG.BuyStorage,
                      Black = CFG.BuyBlack, Alien = CFG.BuyAlien,
                      Dice = CFG.BuyDice, Merchant = CFG.BuyMerchant,
                      Shadow = CFG.BuyShadow, Ice = CFG.BuyIce,
                      Candy = CFG.BuyCandy, Present = CFG.BuyPresent },
            KeyStore = { Golden = CFG.StoreGolden, Royal = CFG.StoreRoyal,
                         Super = CFG.StoreSuper, Dice = CFG.StoreDice,
                         Season = CFG.StoreSeason,
                         ObbyEasy = CFG.StoreObbyEasy, ObbyMedium = CFG.StoreObbyMedium,
                         ObbyHard = CFG.StoreObbyHard },
            Potions = { Auto = CFG.AutoPotions, EveryMin = CFG.PotionEveryMin,
                        Amount = CFG.PotionAmount, Picks = CFG.Potions },
            Rarities = CFG.Rarities,
            GiftCDs = Bot.giftCDs,
        })
    end)
    if not ok or type(data) ~= "string" then return false end
    local wrote = pcall(function() writefile(SAVE_PATH, data) end)
    if not wrote then
        Bot.settingsStatus = "settings save FAILED (file write denied)"
        return false
    end
    Bot.settingsStatus = "saved to file"
    return true
end
function Bot.loadSettings()
    if not hasFileIO() then return false end
    local ok, raw = pcall(function() return readfile(SAVE_PATH) end)
    if not ok or type(raw) ~= "string" or raw == "" then
        Bot.settingsStatus = "defaults (no saved settings file)"
        return false
    end
    local ok2, d = pcall(function() return Http:JSONDecode(raw) end)
    if not ok2 or type(d) ~= "table" then
        Bot.settingsStatus = "settings load FAILED (bad settings file - defaults in use)"
        Bot.settingsLoadErr = "bad settings file"
        return false
    end
    Bot.settingsStatus = "saved to file"
    Bot.settingsLoadOk = true
    local function num(v) local n = tonumber(v) if n then return n end end
    local function bool(v) if type(v) == "boolean" then return v end end
    if type(d.Eggs) == "table" then
        if type(d.Eggs.EggName) == "string" and d.Eggs.EggName ~= "" then CFG.EggName = d.Eggs.EggName end
        local hc = num(d.Eggs.HatchCount) if hc then CFG.HatchCount = math.clamp(math.floor(hc), 1, 99) end
        local hcu = bool(d.Eggs.HatchUseCap) if hcu ~= nil then CFG.HatchUseCap = hcu end
        local hga = bool(d.Eggs.HatchGameAuto) if hga ~= nil then CFG.HatchGameAuto = hga end
        local hs = num(d.Eggs.HatchStand) if hs then CFG.HatchStand = hs end
        local hb = bool(d.Eggs.Hatch) if hb ~= nil then CFG.Hatch = hb end
        local hd = num(d.Eggs.HatchDelay) if hd then CFG.HatchDelay = math.clamp(hd, 0.05, 3) end
        local hf = bool(d.Eggs.FastHatch) if hf ~= nil then CFG.FastHatch = hf end
        local hg = bool(d.Eggs.HatchGoTo) if hg ~= nil then CFG.HatchGoTo = hg end
    end
    if type(d.Gifts) == "table" then
        local ge = bool(d.Gifts.Enabled) if ge ~= nil then CFG.Gifts = ge end
        local dcd = num(d.Gifts.DefaultCD) if dcd and dcd >= 1 then CFG.DefaultCD = dcd end
        local so = num(d.Gifts.StandOffset) if so then CFG.StandOffset = so end
        local ic = num(d.Gifts.IdleCycles) if ic and ic >= 1 then CFG.IdleCycles = math.floor(ic) end
    end
    for _, k in ipairs({ "Onboarding", "AutoPickups", "AutoIceShards", "HatchFailBackoff", "BlockAFK", "KeepAlive", "AutoPrizes",
                         "AutoMiles", "AutoDaily", "AutoPlay", "AutoPass", "AutoChal",
                         "AutoIndex", "AutoGenie",
                         "AutoChests", "AutoPeppermint", "AutoPresentRain",
                         "KeyNoLimit", "ChestFast",
                         "AutoBoxes", "GiftAnywhere", "AutoEggItems", "AutoFragments", "Mastery", "AntiLag",
                         "PrintLog", "AutoFish", "AutoObby", "AutoTeams" }) do
        local b = bool(d[k]) if b ~= nil then CFG[k] = b end
    end
    -- v162: AutoGuild loaded OFF by default before v162 and the
    -- saved OFF kept the pass silent for good. A saved false from
    -- an older build migrates to ON once; the user toggle in the
    -- Rewards tab can still turn it off from now on.
    CFG.AutoGuild = true
    if type(d.MasteryKeep) == "table" then
        local c = num(d.MasteryKeep.Coins) if c then CFG.MasteryKeepCoins = math.max(0, c) end
        local g = num(d.MasteryKeep.Gems) if g then CFG.MasteryKeepGems = math.max(0, g) end
    end
    if type(d.Shrines) == "table" then
        local sh = d.Shrines
        if type(sh.Potion) == "string" and sh.Potion ~= "" then CFG.ShrinePotion = sh.Potion end
        if type(sh.PotionIce) == "string" and sh.PotionIce ~= "" then CFG.ShrinePotionIce = sh.PotionIce end
        if type(sh.Target) == "string" then CFG.ShrineTarget = sh.Target end
        local sa = num(sh.Amount) if sa then CFG.ShrineAmount = math.clamp(math.floor(sa), 1, 400) end
        local si = num(sh.AmountIce) if si then CFG.ShrineAmountIce = math.clamp(math.floor(si), 1, 400) end
        local sd = num(sh.DreamerAmount) if sd then CFG.DreamerAmount = math.clamp(math.floor(sd), 1, 100000) end
        for tag, cfgKey in pairs({ Bubble = "AutoShrineBubble", Ice = "AutoShrineIce",
                                   Dreamer = "AutoDreamer", Reroll = "AutoShrineReroll" }) do
            local b = bool(sh[tag]) if b ~= nil then CFG[cfgKey] = b end
        end
    end
    if type(d.Obby) == "table" then
        for k, cfgKey in pairs({ Easy = "ObbyEasy", Medium = "ObbyMedium", Hard = "ObbyHard" }) do
            local b = bool(d.Obby[k]) if b ~= nil then CFG[cfgKey] = b end
        end
    end
    if type(d.Teams) == "table" then
        for k, cfgKey in pairs({ Hatch = "TeamHatch", World1 = "TeamWorld1", World2 = "TeamWorld2",
                                 World3 = "TeamWorld3", Candycane = "TeamCandy", IceShard = "TeamIce" }) do
            local v = d.Teams[k]
            if type(v) == "string" and (v == "Off" or v:match("^Team %d+$")) then CFG[cfgKey] = v end
        end
    end
    if type(d.Mini) == "table" then
        for k, cfgKey in pairs({ Darts = "AutoDarts", Claw = "AutoClaw", Cart = "AutoCart",
                                 Match = "AutoMatch", SuperTicket = "AutoSuperTicket",
                                 Dice = "AutoDice", Auto = "MiniAuto" }) do
            local b = bool(d.Mini[k]) if b ~= nil then CFG[cfgKey] = b end
        end
        if type(d.Mini.Diff) == "string" then
            local dv = d.Mini.Diff:sub(1, 30)
            for _, okd in ipairs({ "Easy", "Medium", "Hard", "Insane" }) do
                if dv:lower() == okd:lower() then CFG.MiniDiff = okd end
            end
        end
        if type(d.Mini.Next) == "table" then
            for _, k in ipairs({ "AutoDarts", "AutoClaw", "AutoCart", "AutoMatch" }) do
                local nv = d.Mini.Next[k]
                if type(nv) == "string" then
                    for _, okd in ipairs({ "Easy", "Medium", "Hard", "Insane" }) do
                        if nv:lower() == okd:lower() then CFG.MiniNext[k] = okd end
                    end
                end
            end
        end
        if type(d.Mini.DiceType) == "string" then CFG.DiceType = d.Mini.DiceType:sub(1, 30) end
    end
    if type(d.Shops) == "table" then
        local sm = { Master = "AutoShops", Gum = "BuyGum", Storage = "BuyStorage",
                     Black = "BuyBlack", Alien = "BuyAlien", Dice = "BuyDice",
                     Merchant = "BuyMerchant", Shadow = "BuyShadow", Ice = "BuyIce",
                     Candy = "BuyCandy", Present = "BuyPresent" }
        for k, cfgKey in pairs(sm) do
            local b = bool(d.Shops[k]) if b ~= nil then CFG[cfgKey] = b end
        end
        if type(d.Shops.Picks) == "string" then
            CFG.ShopPicks = d.Shops.Picks:sub(1, 80)
        end
        CFG.ShopPickBy = {}
        if type(d.Shops.PicksBy) == "table" then
            for id, v in pairs(d.Shops.PicksBy) do
                if type(id) == "string" and type(v) == "string" then
                    CFG.ShopPickBy[id] = v:sub(1, 80)
                end
            end
        end
    end
    if type(d.KeyStore) == "table" then
        local sm = { Golden = "StoreGolden", Royal = "StoreRoyal", Super = "StoreSuper",
                     Dice = "StoreDice", Season = "StoreSeason",
                     ObbyEasy = "StoreObbyEasy", ObbyMedium = "StoreObbyMedium",
                     ObbyHard = "StoreObbyHard" }
        for tag, cfgKey in pairs(sm) do
            local n = tonumber(d.KeyStore[tag])
            if n then CFG[cfgKey] = math.clamp(math.floor(n), 0, 999) end
        end
    end
    if type(d.KeyCounts) == "table" then
        local km = { Golden = "KeyGolden", Royal = "KeyRoyal", Super = "KeySuper",
                     Dice = "KeyDice", Season = "KeySeason",
                     ObbyEasy = "KeyObbyEasy", ObbyMedium = "KeyObbyMedium",
                     ObbyHard = "KeyObbyHard" }
        for tag, cfgKey in pairs(km) do
            local n = tonumber(d.KeyCounts[tag])
            if n then CFG[cfgKey] = math.clamp(math.floor(n), 0, 999) end
        end
        -- Legacy single obby cap migrates only where the newer
        -- field is absent. An explicit 0 (never) stays 0.
        local legacyObby = tonumber(d.KeyCounts.Obby)
        if legacyObby then
            local lv = math.clamp(math.floor(legacyObby), 0, 999)
            if d.KeyCounts.ObbyEasy == nil then CFG.KeyObbyEasy = lv end
            if d.KeyCounts.ObbyMedium == nil then CFG.KeyObbyMedium = lv end
            if d.KeyCounts.ObbyHard == nil then CFG.KeyObbyHard = lv end
        end
    end
    if type(d.Potions) == "table" then
        local pa = bool(d.Potions.Auto) if pa ~= nil then CFG.AutoPotions = pa end
        local pe = num(d.Potions.EveryMin) if pe then CFG.PotionEveryMin = math.clamp(math.floor(pe), 1, 1440) end
        local pz = num(d.Potions.Amount) if pz then CFG.PotionAmount = math.clamp(math.floor(pz), 1, 1000) end
        if type(d.Potions.Picks) == "table" then
            local picks = {}
            for k, v in pairs(d.Potions.Picks) do
                if type(k) == "string" and type(v) == "boolean" then picks[k] = v end
            end
            CFG.Potions = picks
        end
    end
    if type(d.Eggs) == "table" then
        local ra = bool(d.Eggs.RiftAuto) if ra ~= nil then CFG.RiftAuto = ra end
        -- v168: the one-time migration is done once the
        -- saved file carries the mark. The mark itself is
        -- written by the first v168 load (see below).
        if bool(d.Eggs.RiftAutoMig) == true then Bot._riftAutoMig = true end
        local rc = bool(d.Eggs.RiftClockOn) if rc ~= nil then CFG.RiftClockOn = rc end
        if type(d.Eggs.RiftPrios) == "table" then
            local rp = {}
            for _, v in ipairs(d.Eggs.RiftPrios) do
                if type(v) == "string" and v ~= "" then rp[#rp + 1] = v end
            end
            CFG.RiftPrios = rp
        end
    end
    if type(d.WebhookURL) == "string" then CFG.WebhookURL = d.WebhookURL end
    if type(d.Rarities) == "table" then
        for r, v in pairs(d.Rarities) do
            if type(v) == "boolean" and CFG.Rarities[r] ~= nil then CFG.Rarities[r] = v end
        end
    end
    if type(d.GiftCDs) == "table" then
        -- Keep only unexpired deadlines. nowStamp is defined below,
        -- so expiry uses os.time(); the tick converts to os.clock().
        local nowW = os.time()
        for name, untilAt in pairs(d.GiftCDs) do
            local t = tonumber(untilAt)
            if t and t > nowW and t <= nowW + 86400 and type(name) == "string" and name ~= "" then
                Bot.giftCDs[name] = t
            end
        end
    end
    -- v169: the v113/v117 fresh-consent force-off is gone.
    -- AutoBoxes / AutoEggItems / AutoFragments / AutoPotions
    -- were forced OFF on every load, so a saved ON never
    -- survived a session (user report: Auto Fragments reset
    -- every session). They save via their rows and now load
    -- the saved value like every other toggle. Each spends
    -- only while its row is on and the bot runs, so keeping
    -- a saved ON is safe. A user who wants them off uses
    -- the row; that off saves and loads off.
    -- v167/v168: RiftAuto is NOT forced off. v119 put it in
    -- the fresh-consent list above, so a saved ON loaded as
    -- OFF on every restart and the whole rift auto-jump
    -- stayed dead (scan thread + hatch interrupt gate on
    -- RiftAuto). Old versions also wrote OFF on every exit.
    -- v167 only forced ON when no saved value existed, so a
    -- saved OFF still loaded OFF. v168 fix: the first v168
    -- load forces ON once, whatever the saved value, and
    -- sets the done flag so the next save carries the mark.
    -- Later loads keep the saved value; the row can still
    -- turn it off and that off then stays off.
    if Bot._riftAutoMig ~= true then
        CFG.RiftAuto = true
        Bot._riftAutoMig = true
        pcall(Bot.saveSettings)
    end
    -- v133: MAX ANTI-LAG also loads OFF each session. The
    -- saved value is read above only so the row can show
    -- it; a fresh load must never darken the screen by
    -- itself. Turning it on again re-saves the old values.
    CFG.AntiLag = false
    return true
end

-- Stamp a house cooldown in Bot.busy (os.clock) and in the saved
-- table (wall clock). Called right where Bot.busy is set.
function Bot.setGiftCD(name, cd)
    Bot.busy[name] = os.clock() + cd
    -- Wall-clock deadline. os.time() here: nowStamp() is not
    -- defined yet at this point of the chunk (v33 bug).
    Bot.giftCDs[name] = os.time() + cd
    Bot.saveSettings()
end
-- Convert saved wall-clock deadlines back to os.clock deadlines.
-- Call once per load after nowStamp exists; expired ones drop.
function Bot.restoreGiftCDs()
    -- Same wall-clock units as setGiftCD (os.time).
    local nowW, nowC = os.time(), os.clock()
    for name, untilAt in pairs(Bot.giftCDs) do
        local left = (tonumber(untilAt) or 0) - nowW
        if left > 0 then
            Bot.busy[name] = nowC + left
        else
            Bot.giftCDs[name] = nil
        end
    end
end
Bot.loadSettings()

local FetchSeq = 0
-- Fetch diagnostic (v19): log response length and first/last bytes on
-- EVERY fetch, so a stale-file report can be proved from the log.
-- We cannot call log() here: fetchScript is defined far above log().
-- So the diagnostic is stored in FetchDiag and flushed by the first
-- log() call after it runs (the Debug check and updateSelf both log
-- right after a fetch). Format:
--   fetch#N ok=true len=244633 first="--[[ BGSI" last="...tail" marker=19
-- Compare len with the hosted byte count in HANDOFF.txt. A smaller
-- len, or marker <= loaded version, proves the executor read an old
-- cached copy -- not a bad version read.
local FetchDiag = nil
local function diagFetch(tag, body, err)
    if type(body) == "string" and body ~= "" then
        local first = body:sub(1, 24):gsub("[\r\n\t]", " ")
        local last = body:sub(-24):gsub("[\r\n\t]", " ")
        local marker = body:match("local YEON_VERSION%s*=%s*(%d+)") or "?"
        FetchDiag = ("fetch %s len=%d first=%q last=%q marker=%s err=%s"):format(
            tag, #body, first, last, tostring(marker), tostring(err or ""))
    else
        FetchDiag = ("fetch %s EMPTY err=%s"):format(tag, tostring(err or "?"))
    end
end
local function fetchScript()
    FetchSeq += 1
    local tag = "#" .. tostring(FetchSeq)
    -- Plain URL first. The host sends Cache-Control: no-store
    -- (checked with curl), so the plain URL returns the current
    -- deploy. The old unique ?v= query is kept only as a retry.
    local ok, body = pcall(function() return game:HttpGet(SCRIPT_URL) end)
    diagFetch("plain" .. tag, ok and body or nil, ok and "" or body)
    if (not ok or type(body) ~= "string" or body == "") and FetchSeq > 1 then
        local u2 = SCRIPT_URL .. "?v=" .. tostring(os.clock())
        local ok2, body2 = pcall(function() return game:HttpGet(u2) end)
        diagFetch("query" .. tag, ok2 and body2 or nil, ok2 and "" or body2)
        if ok2 and type(body2) == "string" and body2 ~= "" then return body2 end
    end
    if not ok or type(body) ~= "string" or body == "" then return nil end
    return body
end

-- Read the version marker out of a fetched hosted file.
-- The hosted file is plain (v27+). Only accept a version line at
-- line start (the real declaration), never a pattern inside
-- code or comments. Returns nil when no marker exists, which the
-- check treats as "update ready" so an old load can still move up.
local function hostedVersion(body)
    if type(body) ~= "string" then return nil end
    for line in (body .. "\n"):gmatch("([^\n]*)\n") do
        local n = line:match("^%s*local YEON_VERSION%s*=%s*(%d+)")
        if n then return tonumber(n) end
    end
    return nil
end

local function nowStamp()
    local ok, t = pcall(function() return workspace:GetServerTimeNow() end)
    if ok and type(t) == "number" then return t end
    return os.time()
end

local TimeUtil
do
    local ok, mod = pcall(function()
        return require(RS.Shared.Framework.Utilities.Math.Time)
    end)
    if ok and mod then
        TimeUtil = mod
        if type(mod.now) == "function" then
            local ok2, t = pcall(mod.now)
            if ok2 and type(t) == "number" then
                nowStamp = function() return mod.now() end
            end
        end
    end
end

local function fmtNum(n)
    n = tonumber(n) or 0
    if n >= 1e12 then return ("%.1fT"):format(n / 1e12) end
    if n >= 1e9 then return ("%.1fB"):format(n / 1e9) end
    if n >= 1e6 then return ("%.1fM"):format(n / 1e6) end
    if n >= 1e3 then return ("%.1fK"):format(n / 1e3) end
    return tostring(math.floor(n))
end

local remoteEvent, remoteNet
do
    local shared = RS:FindFirstChild("Shared")
    local fw = shared and shared:FindFirstChild("Framework")
    local net = fw and fw:FindFirstChild("Network")
    local holder = net and net:FindFirstChild("Remote")
    remoteEvent = holder and holder:FindFirstChild("RemoteEvent")
    remoteNet = holder
end

local LD, QuestUtil
do
    local ok, m = pcall(function() return require(RS.Client.Framework.Services.LocalData) end)
    if ok and type(m) == "table" then LD = m end
    local ok2, q = pcall(function() return require(RS.Shared.Utils.Stats.QuestUtil) end)
    if ok2 and type(q) == "table" then QuestUtil = q end
end

local PrizesDef, PrizesUtil, TutorialUtil, PlayDef, netModule, PassDef, ChalDef, StatsUtil, TimeUtilNow, RiftsDef, WorldUtil
do
    local ok, d = pcall(function() return require(RS.Shared.Data.Prizes) end)
    if ok and type(d) == "table" then PrizesDef = d end
    local ok2, u = pcall(function() return require(RS.Shared.Utils.PrizesUtil) end)
    if ok2 and type(u) == "table" then PrizesUtil = u end
    local ok3, t = pcall(function() return require(RS.Shared.Utils.Stats.TutorialUtil) end)
    if ok3 and type(t) == "table" then TutorialUtil = t end
    local ok4, p = pcall(function() return require(RS.Shared.Data.Playtime) end)
    if ok4 and type(p) == "table" then PlayDef = p end
    local ok6, pass = pcall(function() return require(RS.Shared.Data.ChallengePass) end)
    if ok6 and type(pass) == "table" then PassDef = pass end
    local ok7, chal = pcall(function() return require(RS.Shared.Data.Quests.SeasonChallenges) end)
    if ok7 and type(chal) == "table" then ChalDef = chal end
    local ok8, st = pcall(function() return require(RS.Shared.Utils.Stats.StatsUtil) end)
    if ok8 and type(st) == "table" then StatsUtil = st end
    local ok9, tu = pcall(function() return require(RS.Shared.Framework.Utilities.Math.Time) end)
    if ok9 and type(tu) == "table" and type(tu.now) == "function" then TimeUtilNow = tu.now end
    local okR, rd = pcall(function() return require(RS.Shared.Data.Rifts) end)
    if okR and type(rd) == "table" then RiftsDef = rd end
    local okW, wu = pcall(function() return require(RS.Shared.Utils.WorldUtil) end)
    if okW and type(wu) == "table" and wu.GetPlayerWorld then WorldUtil = wu end
    if remoteNet then
        local ok5, n = pcall(function() return require(remoteNet) end)
        if ok5 and type(n) == "table" then netModule = n end
    end
end

local function playerData()
    if not LD then return nil end
    local ok, d = pcall(function() return LD:Get() end)
    if ok and type(d) == "table" then return d end
    return nil
end

local function petRarity(entry)
    if type(entry) ~= "table" then return nil end
    local pet = entry.Pet or entry
    if type(pet) == "table" and type(pet.Rarity) == "string" then return pet.Rarity end
    local name = type(pet) == "string" and pet or (type(pet) == "table" and pet.Name)
    if not name then return nil end
    local ok, defs = pcall(function() return require(RS.Shared.Data.Pets) end)
    if ok and type(defs) == "table" and type(defs[name]) == "table" then
        local r = defs[name].Rarity
        if type(r) == "string" then return r end
    end
    return nil
end

---------------------------------------------------------------------------- UI
local COL = {
    bg      = Color3.fromRGB(21, 23, 32),
    panel   = Color3.fromRGB(23, 25, 37),
    rail    = Color3.fromRGB(16, 18, 27),
    line    = Color3.fromRGB(42, 45, 61),
    text    = Color3.fromRGB(243, 243, 255),
    dim     = Color3.fromRGB(180, 186, 211),
    accent  = Color3.fromRGB(187, 167, 255),
    sel     = Color3.fromRGB(48, 40, 70),
    good    = Color3.fromRGB(113, 225, 189),
    bad     = Color3.fromRGB(255, 130, 130),
    btn     = Color3.fromRGB(39, 42, 59),
    hero    = Color3.fromRGB(29, 31, 48),
}

local gui = Instance.new("ScreenGui")
gui.Name = "YeonINFINITYUI"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 9999
local playerGui = LP:FindFirstChild("PlayerGui") or LP:WaitForChild("PlayerGui", 10)

-- v158: shared scan caches. One GetDescendants over this place
-- returns about 46k instances and allocates a new table each
-- time, so callers that only read names share one list for a
-- short time. ttl is the age the caller accepts.
Bot.ws = { at = -100, list = nil }
Bot.pg = { at = -100, list = nil }
function Bot.wsSnap(ttl)
    local now = os.clock()
    if Bot.ws.list and now - Bot.ws.at < (ttl or 3) then return Bot.ws.list end
    local ok, list = pcall(function() return WS:GetDescendants() end)
    -- v159: a destroyed instance cannot be a pad, an egg or a chest.
    -- Drop it here so the stale entry never reaches a caller.
    local keep = {}
    local byName = {}
    if ok and type(list) == "table" then
        for i = 1, #list do
            local d = list[i]
            if d and d.Parent ~= nil then
                keep[#keep + 1] = d
                local key = tostring(d.Name or ""):lower()
                local arr = byName[key]
                if not arr then arr = {} byName[key] = arr end
                arr[#arr + 1] = d
            end
        end
    end
    Bot.ws.byName = byName
    Bot.ws.list = keep
    Bot.ws.at = now
    return Bot.ws.list
end
function Bot.pgSnap(ttl)
    local now = os.clock()
    if Bot.pg.list and now - Bot.pg.at < (ttl or 2) then return Bot.pg.list end
    local ok, list = pcall(function() return playerGui and playerGui:GetDescendants() or {} end)
    local keep = {}
    local byName = {}
    local byClass = {}
    if ok and type(list) == "table" then
        for i = 1, #list do
            local d = list[i]
            if d and d.Parent ~= nil then
                keep[#keep + 1] = d
                local key = tostring(d.Name or ""):lower()
                local arr = byName[key]
                if not arr then arr = {} byName[key] = arr end
                arr[#arr + 1] = d
                local carr = byClass[d.ClassName]
                if not carr then carr = {} byClass[d.ClassName] = carr end
                carr[#carr + 1] = d
            end
        end
    end
    Bot.pg.byName = byName
    Bot.pg.byClass = byClass
    Bot.pg.list = keep
    Bot.pg.at = now
    return Bot.pg.list
end
-- v166: PlayerGui lookups by exact name, by class, or by a name
-- fragment, from the one shared snapshot above. A fragment search
-- walks the index keys (a few hundred names), not every instance.
function Bot.pgByName(name, ttl)
    Bot.pgSnap(ttl or 2)
    local byName = Bot.pg.byName or {}
    return byName[tostring(name or ""):lower()] or {}
end
function Bot.pgByType(className, ttl)
    Bot.pgSnap(ttl or 2)
    local byClass = Bot.pg.byClass or {}
    return byClass[className] or {}
end
function Bot.pgFindName(frag, ttl)
    Bot.pgSnap(ttl or 2)
    local byName = Bot.pg.byName or {}
    local out = {}
    local needle = tostring(frag or ""):lower()
    if needle == "" then return out end
    for key, arr in pairs(byName) do
        if key:find(needle, 1, true) then
            for i = 1, #arr do out[#out + 1] = arr[i] end
        end
    end
    return out
end
-- Descendants of one class under one instance. Falls back to a
-- filtered full walk where the class-scoped call is missing.
function Bot.descOfType(inst, className)
    if not inst then return {} end
    local ok, list = pcall(function() return inst:GetDescendantsOfType(className) end)
    if ok and type(list) == "table" then return list end
    local out = {}
    local ok2, all = pcall(function() return inst:GetDescendants() end)
    if ok2 and type(all) == "table" then
        for _, d in ipairs(all) do
            local isa = false
            pcall(function() isa = d:IsA(className) end)
            if isa then out[#out + 1] = d end
        end
    end
    return out
end
-- v165: instances in the shared snapshot that carry one name
-- (lowercase key). A name search walks only the matches, not all
-- ~46k descendants, and the index is built once per snapshot.
function Bot.wsByName(name, ttl)
    local list = Bot.wsSnap(ttl or 3)
    local byName = Bot.ws.byName
    if not byName then
        byName = {}
        for i = 1, #list do
            local d = list[i]
            local key = tostring(d.Name or ""):lower()
            local arr = byName[key]
            if not arr then arr = {} byName[key] = arr end
            arr[#arr + 1] = d
        end
        Bot.ws.byName = byName
    end
    return byName[tostring(name or ""):lower()] or {}
end
-- Remove the previous load's panel BEFORE building ours. UIS connections
-- from the old load stay live until the run check inside each handler
-- sees the new YeonRun token (they guard on it, see dead() below).

--------------------------------------------------------------------- reload
-- Update-safe shutdown: the Debug UPDATE SCRIPT button loads the newest
-- hosted file and runs it in place. The new load sets a fresh YeonRun
-- attribute token. Every task.spawn loop and every event connection
-- checks that token: loops break, handlers return at once. Roblox does
-- not kill a task.spawn thread or a :Connect handler when the loadstring
-- chunk returns, so token checks are the only way the old copy stops.
-- dead() must be checked at the TOP of every handler and loop body.
-- Disconnecting is not enough on its own: the UIS drag handlers and the
-- network event tap were created inside draggable()/the tap spawn and
-- their RBXScriptConnection handles were never kept. Guards cover them.
local function dead()
    return LP:GetAttribute("YeonRun") ~= runToken
end

local Conns = {}
if Bot.shared then Bot.shared.YeonConns = Conns end
local function link(conn)
    if conn then table.insert(Conns, conn) end
    return conn
end

if playerGui then
    for _, old in ipairs(playerGui:GetChildren()) do
        if old.Name == gui.Name then pcall(function() old:Destroy() end) end
    end
end
if playerGui then
    gui.Parent = playerGui
else
    YBanner.show("YEON LOAD ERROR v" .. tostring(YEON_VERSION), "PlayerGui not found, panel has no parent.")
    return
end
-- Kill the previous load's UI. Without this every update click leaves one
-- more panel stacked on the screen, all of them live.
for _, old in ipairs(playerGui and playerGui:GetChildren() or {}) do
    if old.Name == "YeonINFINITYUI" and old ~= gui then pcall(function() old:Destroy() end) end
end

local uiScale = Instance.new("UIScale")
uiScale.Parent = gui

local PANEL_W, PANEL_H = 680, 520

local function applyScale()
    local cam = WS.CurrentCamera
    local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
    if vp.X < 50 or vp.Y < 50 then vp = Vector2.new(1280, 720) end
    local touch = UIS.TouchEnabled and not UIS.KeyboardEnabled
    local wantedW
    if touch then
        wantedW = math.min(vp.X * 0.94, 720)
    else
        wantedW = math.min(vp.X * 0.72, 760)
    end
    local s = wantedW / PANEL_W
    s = math.min(s, (vp.Y - 20) / PANEL_H)
    uiScale.Scale = math.clamp(s, 0.42, 2.4)
    Bot.uiSmall = vp.X < 700
    if Bot.uiRelayout then pcall(Bot.uiRelayout) end
end
applyScale()

local function new(class, props, parent)
    local o = Instance.new(class)
    for k, v in pairs(props or {}) do pcall(function() o[k] = v end) end
    if parent then o.Parent = parent end
    return o
end

local function corner(o, r)
    new("UICorner", { CornerRadius = UDim.new(0, r or 6) }, o)
    return o
end

local function stroke(o, c, px)
    new("UIStroke", { Color = c or COL.line, Thickness = px or 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, o)
    return o
end

local function draggable(handle, target, onClick)
    local dragging, moved, startPos, startMouse = false, false, nil, nil
    link(handle.InputBegan:Connect(function(i)
        if dead() then return end
        if i.UserInputType ~= Enum.UserInputType.MouseButton1 and i.UserInputType ~= Enum.UserInputType.Touch then return end
        dragging, moved = true, false
        startPos = target.Position
        startMouse = Vector2.new(i.Position.X, i.Position.Y)
    end))
    link(UIS.InputChanged:Connect(function(i)
        if dead() then return end
        if not dragging then return end
        if i.UserInputType ~= Enum.UserInputType.MouseMovement and i.UserInputType ~= Enum.UserInputType.Touch then return end
        local d = Vector2.new(i.Position.X, i.Position.Y) - startMouse
        if math.abs(d.X) > 4 or math.abs(d.Y) > 4 then moved = true end
        local s = uiScale.Scale ~= 0 and uiScale.Scale or 1
        target.Position = UDim2.new(
            startPos.X.Scale, startPos.X.Offset + d.X / s,
            startPos.Y.Scale, startPos.Y.Offset + d.Y / s)
    end))
    link(UIS.InputEnded:Connect(function(i)
        if dead() then return end
        if i.UserInputType ~= Enum.UserInputType.MouseButton1 and i.UserInputType ~= Enum.UserInputType.Touch then return end
        if dragging and not moved and onClick then onClick() end
        dragging = false
    end))
end

local fab = new("TextButton", {
    Size = UDim2.fromOffset(52, 52),
    Position = UDim2.new(0, 20, 0.5, -26),
    BackgroundColor3 = COL.panel,
    Text = "Y",
    TextColor3 = COL.accent,
    Font = Enum.Font.GothamBold,
    TextSize = 16,
    AutoButtonColor = false,
    BorderSizePixel = 0,
    ZIndex = 20,
}, gui)
corner(fab, 26)
stroke(fab, COL.accent, 2)

local panel = new("Frame", {
    Size = UDim2.fromOffset(PANEL_W, PANEL_H),
    Position = UDim2.new(0.5, -PANEL_W / 2, 0.5, -PANEL_H / 2),
    BackgroundColor3 = COL.bg,
    BorderSizePixel = 0,
    Visible = false,
    ZIndex = 10,
}, gui)
corner(panel, 10)
stroke(panel, COL.line, 1)
panel.ClipsDescendants = true

Bot.sidebar = new("Frame", {
    Size = UDim2.fromOffset(168, PANEL_H - 24),
    Position = UDim2.fromOffset(0, 0),
    BackgroundColor3 = COL.rail,
    BorderSizePixel = 0,
    ZIndex = 11,
}, panel)
Bot.brandChip = new("TextLabel", {
    Size = UDim2.fromOffset(26, 26),
    Position = UDim2.fromOffset(14, 12),
    BackgroundColor3 = COL.accent,
    Text = "Y",
    TextColor3 = COL.rail,
    Font = Enum.Font.GothamBold,
    TextSize = 15,
    BorderSizePixel = 0,
    ZIndex = 12,
}, Bot.sidebar)
corner(Bot.brandChip, 7)
Bot.brand = new("TextLabel", {
    Size = UDim2.fromOffset(112, 30),
    Position = UDim2.fromOffset(48, 12),
    BackgroundTransparency = 1,
    Text = "YeonINFINITY",
    TextColor3 = COL.text,
    Font = Enum.Font.GothamBold,
    TextSize = 14,
    TextXAlignment = Enum.TextXAlignment.Left,
    ZIndex = 12,
}, Bot.sidebar)
local tabsBar = new("ScrollingFrame", {
    Size = UDim2.new(1, 0, 1, -82),
    Position = UDim2.fromOffset(0, 52),
    BackgroundTransparency = 1,
    BorderSizePixel = 0,
    ScrollBarThickness = 3,
    ScrollBarImageColor3 = COL.dim,
    ScrollingDirection = Enum.ScrollingDirection.Y,
    CanvasSize = UDim2.new(0, 0, 0, 0),
    AutomaticCanvasSize = Enum.AutomaticSize.Y,
    ZIndex = 11,
}, Bot.sidebar)
new("UIListLayout", { Padding = UDim.new(0, 3), SortOrder = Enum.SortOrder.LayoutOrder }, tabsBar)
new("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8), PaddingTop = UDim.new(0, 4) }, tabsBar)
Bot.sideVer = new("TextLabel", {
    Size = UDim2.fromOffset(140, 16),
    Position = UDim2.new(0, 14, 1, -22),
    BackgroundTransparency = 1,
    Text = "v" .. tostring(YEON_VERSION) .. " | art: trying",
    TextColor3 = COL.dim,
    Font = Enum.Font.Code,
    TextSize = 10,
    TextXAlignment = Enum.TextXAlignment.Left,
    ZIndex = 12,
}, Bot.sidebar)

-- v143: the hero mountain picture (Astra atlas, header rect
-- 340x56 at 0,0). Loaded once, in one pcall. Returns nil on
-- any client that lacks EncodingService, AssetService,
-- CreateEditableImage, Zstd or the buffer library, so the
-- plain text header is the fallback.
do
    local ART_B64 = "KLUv/aCAewQARL8ACkrMEEYA58wDsALaQODq+o50tmjf3/eGZA96BpGzU4WIpR7S7XkCOHC9gxEdtDx3LnNdLYfYQ4yirGakHgGlKNsskYQrsGr8//d2+QAFAQQBLKg1ywyjzQ0w1yOQIXpnIZHMDUEotC0WFKvAXE/mI+XrYBvG+8N44GIU9dU14q8IzPV4GLR/HN4Xrfsr3BCFQgvM9Vos6M98XdfZSTalodPVwTaIv6Jtjhnv/4/Dm/grmlLUbc3yJOJCZUJmtLk5Dm+O1cNxeEuAYAAA0Cz74p+Zr2sqVdM3dNaQuFS4IV9dI/6KKhMyjtUD7b4sVYXxwNHr6lr5zLu6OnDOUtXZSYbR8z1lFuSuUNQ0JjFGmxvafVuzBOZ6KeKv+FkcqwcHlsqELJWmsm2OxSh6Qk8YPVuzRM1OMoMAX11DmaWF03xPkZngLpzmb80y8Kjs4FTCXfA4vGU+Uhas6ATygI64QWZBrVkKd0Hir+ira0abm12PuLUgXjgBpzoOb19de2HafWUWVJLCqY7DG8KDCLqGF071uq3mjrhhdpJncIlz4q8o3AVfNEJ8dW3Bim7NksYkpsWCpoNtNKhFjsO7JDUrCNDwYTxwKxQ1XOJh0BZO89aCQHHFTiIuVCZkPIkCvrom3AWN9/fVtdYsaUxiQFDyrQXxTyIuQFAy8VcEQckdpgBw6STiQuYjxWhzQ/wVVyhqHgbNbc0y4wDpdBzexF9RuAt+4q94gHQyMDLVLzx7YRiABrXI52HQWiyIY/XAecJxePvqGjDXOw5vHgbNNsfkJQ8Hp3p1dQVByQgYWrHKw6Cl1pWAzA2l0tQ2x07o2WJBMguKOXdQM0SvcBcE5nqzkMhB5SxVrV+YQqGFUGhP8kkmIHqBuZ7MRwpO9XrRCNHBNkBQ8qjsxGoao2iMoif0HJHKziwkKnk4GaJX5iPFNsdUjlO9aExieBIFOuKGGEU5Vg+l06Tdl6WqJamZ+Cu+aIQch/eLRoht1sE2UFwx2xw7yaOyc1vNjLDQmMTwJAosnCap7KhMyHAq4S7YYkH8FUdlh1R2fgWKK/aiEeJAQ0S4C8p8pCxY0bOQ6Laaa0hcjDY3NSQuNSQuwl2wNctR2bmtUFwx4S7IADZDccUQMLTihjdk997u3vvve/e/e7J7+39v2yRp9+5Ju3fbe2/7TnbSf7v7TnbfPel7t7/33v6kbXvb25/0trc92W3/u/e9291/b9vdtr39/yft7///ZP//9/8/ieKKmUwwHrgGtQjNPy0WtLIzekWhBA/NPzT/mDwcD6fFgvbiH5KHQyo7Dio8c5OHQ8+MsKi8qyvNsu7MV5p/ZkZYZr4iYGgtnGbofPEPTvWa+bpCUV+0boUbclB1sI33TCCVnZmvwFyvxYI2M8LCStNUmsJlZ+E0Sx4OMNe7reYWC9rMCEtJaoZTaSrLMeexmgaJT6i0ebP4IBYAcxXAQiAYDggF4yY9tQcUgA8OBgQ5GgwKRA4IDDQQBgouEAgILgwAwqQgIDwGgAehUXg4KhUtiiSXAAQF4g8ubdYHcWe1g0bcM+wj+Yip9z2+V454UHFOOH8+ufKZ0VDel4awWQKo0O+cu/+vMqLRv/zlaWfVcQpjj1WhCWhUftxJnnr4br3WZkzoGLFFQKPfD/RwoaC8UJvq9TWz4Mul6oeYkSa448IHdLZV4rptWwYYEFl43qaHnSb4GYSevJFkKknpdf5+b6tePb8/6eDmJh7yu0PJfs/00V4XC9QNKBg9jd+sE4ZVnAMaJMe/bqbf+XAYOuxDbuW+vydf2Ss+Xu2nSnjFCfIP9x83NeUMa0qtIIf3tjbIJ9c4+UaGn9RqQ4Mq6PnWLjpBEeJ56wY/95FaWjit7hRTkY6hH8w4ff3bPXZyRjeal02gXOs+xuRU97gTg+BuMhnV0qEhljr/k+v2RMJ7w5nh6qPAoshUfztD3qOYf6Cxm28OOnSUrvHlQOKCQ/9UHa2aL1YmzTr7OHNNZPWpZNBQOAcuqBnvWB9eKkneoZ0DXAuzkO/KULmCu6Ty5VUeKW4x1zW7G7aUjSmldVOV+0wP025AmYjurqeH6ceXpqLmY/V5Ry9pbR5i6uFVfE2RNUBavagkZo54AAI7GaEP/z3kBU0lrQ3NXeiCahxyz8etu4EB3KiJq3LFMBQwA+kUXGOAjZnqqVssQjM8F9rkClhkpU84BHATWU6GytR/7jUw9TRTRZMHva2vqJ33cFmHqFdTZDIPU2kzEbOnzlCr++U3arpTw+ivrl6lcOB2fw6edPRPyB9565xu37amLWnnJw4fjTUaIBJDyfXSyflUAD1yVhdkSPb4EW2/gt6jzrJrTN8JVXt4lqxV/8qpnOwKYGBnnX6phXEzDLPFnrM4Oc9Gax609JdQspTY+jNS80qXzTC+UtX93cpP0T6T3+2pog18KaW9bomHP7ouaddg54wKQb4isKp4bgz40b/yyuIU/jCVo96iZGhF8aQKy2bhvHqHLQ1/+4Mh2g4XaBKGKrlbi5CyPh6CpmqM63s6+TNtpHlmNIuHLfzbqyiDG82sZyDYyvBHd136VEKUTANFgfzTIn/Zk7V6QwZietWM+yvkh/rPmJVFgZg5VY5QEM1tUJIhUDSTUWi843qurfgiasxrKNdUn3hDkgvAn6fiAZBUfBzK+L6Utx+QMRU+rgdjYxc2h0AAUA0xuBm4Nf75l5kAFF9NKPLGBHwtm8ok4p/HiYMY17HAIQQanqqPZVgIwLBOxa2Haop3OVXLpXLkr6MdGpuF3Klrd7M6FYs4LUtASbaCHoo7DsZOVRdOdH/7uJ2ZY1C/E5RTpT5deNdJHZW35AwhkYYMEJ9GyLpOlfWeWiazcxEYkuV3wPZxcZ5F+X/qMBWeDzA4FVVE3ob5Q9yMvtcIz5grGPPLDw2EaGiruRzf4H1sgAU+lFQRjXF4qq3omWGqtvON/efX+504L6OqhwrX1Yzn3iRtmyrcL8tvZ1QfvGs75GIq2ZdHjlfp339pWqeqLpyKrndQ5nFxG3f1gWYoM5QS/dkoKX8eH0jslOmu/1c4ZlArduEh+NRhAzPX21cetCJWW7ZpwIz/NrsNyVNlT72m3/dgqHD+BUlDvhEuIHaeApDxlSZr2NAM+NutsbUivpeTCzLbXgKCOvf6iqvyaYYjhDewSufjSlTvHW4ujI/ssb1nmh8R10btYZfHcTZGLgN9GH+LUN87eovRohN/mlt3+zgDcsV8za6nBJy9Ke//jIHv4H2h/ihsnRYaHxt4UnDkt344JYINF8kULQ4Qz5j0Mx8C8vlcevmcSlsr9j33FdTaviqFQC+chTbMEAAaoywtV400RhFsODz+HsEvW5vPXa6Zz2u4g0SZk13l0pvx6kZdlUOgl/wMIgutTL5sBgb7xvB3fde5f66DK+qbyuvep4hjCo/P0u+HKK829H+KKnbA2VOqIKntVeuwU5S4d7CU1p++FZwCUHjl+W9/V09F8+98LU/fGHp27DwTN+Wx558n9O8YAvww1fBrqExzsCLjD7wW3j5Uxv0pHwFbt0+VnksdqkH5yrCsnJPH31PaXnp+UeOez1PRqDnsXPP96MOBne8HPIdF429e1HqQrB1WffxbIVNp4ZsTi+xOL2/AuJT4rj5V3EM5eqrdl8o/fUynonMJoLwyUJZD2auM+Ml/7miaX7b8eKowOHutj6mk2i+3FDqfeLRT3bFYAwSyCcf6c6qu5XGAhtruVJJ4t4Oh35l2/EK71MRXfguiT8rwib4DVpXemM9UyGWFweD2Ls/FVHU5qV2qUa71bU4jf2eRv2AKDYcqcDfmlVPthQo1VIAvgU5FIzETxqH3bFfmK5lLOlrKT463AH//KNQ7VF+JDPExGup7eudtZ1M1EwGaZ6pyR5wYVR113UnHzRdxHEcFij/IaXOOs4nuP4APabyhs1f6w59l8L0w/uEe3XvDTYUFjlyXxrxn1Sx+qC/RA71/pnp/utMYE4esBNaDSrBT2+VPXdEa94CpTm8iySX44AZ4EHNVqrvxOqeqdRVoO+U1LytVmG752Xw4zbtvdL791ub+VI41lWl+/tB/p3jqUB6UBbCcStlpMPTk+LBXyiv482FQUoBpqjJrzXvXl8ynyD/ET1Ce36kufkt76WjPAP1SIIsDEF8wizp7T7Cc27v0I+lOlRe9qmpNtXuF9qdapur5msgvRbhmU6096jk/zIfql1YFBLeC6CaTxiozV0Me8CqzHJXJU9Hs2Uk2VOAupmrlV9SoKH6f4nnxm34NVfb7jjJkqk85uxKOKjRU4dspXsURAvKMMc0BPHYjsH0pZvvTvgJNRXpPT1ljEfazw2UOI9OnU8Fc77PbtC4Pj+1UnolM03h3QtDPTwHzf/fxWbu0w5/veVJVo6dq1EvHVIgsoNInLM44dhgfiKc20hDFDMcHG9hZMUk5qKDHLNjfE1HjrxT3VODy9GUawqf3XL/oVO2cv+L5Tc83tKba90XBAjNkh5OybjV9QUoV0MtOJTGoVv8/xV/81X3VK4WDU7H3CX0ATbfnKb+RhPHRdqgWV6WHfsrgTfW07+lxL/Ufp6qp8xlKvh/kThW7EjRNNlVnBe2pKtdYU7nv5uD258VJd0I31r9md6fybOVZGonongqb6pyvbyUvvWqHaX/+1YMQB7Y0GeV9Pyyof2uXf3EqyVP6VQwHvP9431FrUlsfmOCn3JCpDuKpCfZzfX15i2T1UdUj8biqSKBgrnpOBfxZMs98PqXrdLnKnooFUeqm4PMR+16+J5VUwJVaj9RIFU/1lL3P9e/L8+8FkNU/mZlhU+10O9TXuKqaGZ3SgA6VpKdK6RG8qcA6qjxnUpqBaXmSfipsnWMGwngqmWpYP4ChPAD8xio0fv+gWVPdv7TTLUG8arycgakaBx1VM+AOqA49zNmp2oWVIqoblbvz5Mq8k3KTMrRGQ9nw7fPPniqco3iES9mF7z3z+voKDa2U3m3lyLmpVmOAOeeStRNTG9t8CVsGqan6nMUs1XEAwD3/dlMeuvWpcnBL32On/421YjPvWsvjeMWcJxqKg0qw26ZInerpWzqc9VfxkadE4vY/1QWCbGiYm898TWuq9WtQbgda3SnF5+hmTfG0wCyEz0Qf2c/tVkELh3nqnE2R3lNdNSx38Re6LPZT5/DP8tp86lbeXrV6qkJftga0GhflP5XbpxpMZWKEI8286oS772wSng9mT58qMOq5fFUug0/pvkHLlNNU9Eelbp86LTylJmWkXV4/3dcotxRxkuQ3OPtw6qqbzZHGs2LzEjRCsHUn++2XuKcs2/+W8aiWeoBdIEN0sKl+8RT3U+tUQ91gOSTt4ClkKJKPc2cRtx10/Klj1bsAXNvuN1x+SpOWXzUnNxX79x79gyhTJfz6OlNxhfpK/sXURxP7Sa3sqa7MVTvvULthP9VwlOyYv8eNxd0vNRXyXZWoNq1svVy3Z6j+8k/SHafi3VchOPa52f+SzdrShcvN72IP+7cloVvd2NO31vuTwK4KrrSQqfaurtp8Pl8d+5nf9lNbw805b9Cj8k4VL19m9P6JVQTQvxcK5H/UPkx+mPFUMaei3Ub19ZvQM5WHN1Ke2pfIMzM6unwKje7Zk+tKVpMa/s0zFVjxRDkAlazvNO3+VFLs/H/a5+dUzJXfpOeJc1KW5fS7oenzw5iHtzMIcSrNUUyfCu/906fKLn/W1qEWYT5VeI7lpvpH7kw8uXr0pZ2uIvzkD5hPWXuL/k+43GZVzw1g/iMY/LrC8c4UxvI9xW0f01Sh71vZuKL8+AVt8JoT3nSZtJ9qtwI08qMXM1XBHBQu+VFmKrD7R5EbvpmeyVP9zla+6Dedugscv4Xsaqf8fqQGZewk9twRGk/YL9V94bkHbj/x+PhN+8az7EdDcBjnrvXm5aSvrJbSHZVrWRQjP6FNRR416XHjx7Tfp7QhxWeq8B3TCzUjxw14TaPKnapuQ4Hid6GIr/JIOFOlyafoIqkGSIKfP/Ortdh/lom8O136bOKxuabF2/5DNdV4B2+T3kzVI5OCuU2GkGuqyRY63l6qRnfqH3aN9lmZSi33+inmsfK+kQzp9FHdn5qsKn0U6X2KmMJ2e5W1ghWGb3GNT8GBn4/0TiJklsG6VL3pb/RUx01Cr/6essYjgz5cu//9+B9zqt2fhZ6xcdGYPFR4EwqOIK9gzJLCqSg+L41XcYX1AdK7XWd1Gie0SieUk/4BaajCw2r9BDCZCFjE9qfdoZZ+27uOggo8Rabb72cjTb9shRzFNsdSsVeKeypg15/t708sEt8UP5f2VBFhp7J971RuvBi/RZ4ZgIapElewqUYHN7kdnvE+Suc//B5wBq5fWt75zT+aD/Kbov//UJPKo/7o/34s/FO2ceNEaXx/8PWiU5b+P03V/8aWlvz8WgE6dtt1fTbM9BqZjF1JrakMMYeKfwucoaleSHSo4qfo+D5wLkox+aa+0HDbEz/hmj8V/eyscs/Ndjcg86hC/Ay29DDnMoRjOnjIDS7QR0NuwqyV4q34GZlwEaR27KaVnu+1tO3++0USjer2THm2QcX3FNCvKpGpbParxqsTxgo3ZXn6q1TboitV1l0kO5WVpOzDJn6mWuq26rdSa6qU3Scy50vZcf9MVfODM83hb9o7lLn1TPrsVP5UJEv05VenmdNane1tF/efXeQjbT9oCvlU9s9c6xdg9+Tp+dS4gPIgjpYEYzk/1ca9tm80q3z3faWD3AQ/Dv2oLP38j9bi9es/qv1tU7073fXSFPZxkvchp+7cUya68H+zXXde5eGuiq7i4YHPUgN0cauwQUSETPj4T9V7CmdMWuMNpBnvhhql3auseb+s1sB4qv7vZzVyHXzsp2z6v92k2yvmM6/aPZmd8+ks0RXG4NtRVuMpO91dzE/Ee06ulvISpLop45S0f/D1wJ9+n75tqdtRf559JsNQBP2U+WkqoGlUS6Z5zyFLXXJQmKkcdkaATa5gZElCsDylp/ZflNp9HR2Kn1I3nyrBka6VXSvHtkSdiv4tG8pxX6RcHJj4TK+71s2pwPbiGCfs7775mA9cW7pkJvryJBDyS7f3JiS0e3I6Cl8KB2Kf9lNEqqbiRvvBCGHQ/3/ASS5WR0w7UuSNr69qWXNT4FOB6m5VbEDyoaysjyqav77xVCWC9P6w1V62/WbkURPU5JMnGWJ+idYzfxfzVROEuVTvqebRtyuHkv+ZWQ0IeYUYq3vex617c5b8ZHbSNPIvye5Etf3J6FF0uJQXn6JYnipR+efEXxEX3XEVh7KpN74E3jRMqWmenmosndOJnP7Qm8r6J1F3prv1K8KngbiDvt7M+ivWv1D1ulSZcKgBmQ+W19qawqgeY9VYNj1lXgYM6Vx3JPWXDViGp4p+ml+Kcj3hPwnDXxtHYQ1SmcimhvC76yKZ9mMZabtiYe6imbQ/9UTHmepbzu8zPhX0amSl+CztrWKOllJePBX8tOAsgovztAvXxU+VkUyX2Kxi3E6sWTJ+bPsF0teRbbNfMy2wyVK3Mwr/r34UAOzruvkByiPKZ7VdJiO3hdjPO7kffI+u2/Vcif2lTX7CNdUQ3RR+p3DUGvefSsejTJYKoUsqW7SpmFpX1EKwlamSveBZ2yE/LSUZLwDTZXvjdpupwqLZL2QwWiBvRtQfJOmdBeIy0ObiwSt/tR+3jnqkqS+x6jlTvjn/UWrYiB5kb/R7kSdlYlhxipmpuRPnjzQWOxIkfZS3ZKkMrORqDZUmh9j89onwgEW9amzDIAOlT13IyGJX5bJkpvr+tLNjqkfiUarJ6nMd+kcj6g7huA9soPLT9D0SULTf8ZGr0h1waTESQNUitomjgTCUTKSiTOtqo0M7T+udas7p9mMoBt41dFEX0OY0pxLffYXU4whGw+XkIIAz5MGp/HP7B/N3Ae5x8apGc4R8COU+gPQdUy20UPvoaJ3pbg/KNNSOR9zYNrl3JvRFBKcb+e8zD8hhyU7FA7lF8XA11as2nK8Mg/c9b0VqcynzmIn9x9VMY/9UBc71Lvy4yQTH3h5s3FTXRMabNkiHybh8uH2FwdZogbSdBC/3yCBZ8p1Itr97UrLWf6UeZ5Xs7QJPPf8Tn/ve7WiqxKLVUwfOB21eGidsO/FJVJdmcRPc0veS7iqIwaV+GrCBZVvkrUTtpvJ/PFsA0ocOEcAlHf+/61pVgHioQv9BV3UHajTRphtmcPBHAP7wJ81MeERL86ImQlNMFf+kvCi7RXZ5FG7CRMzmA4REqHO+V9bjE0ASqIBIHBQYxiJdZx8TwIEggMBAEICAEAQYGAQBCgiBoIAYBCgcBAEIBoEgITgIEAmIg1N1W3bGFeDdYBRCyYesjCq10RM2HUxduju5lDXd9NsesxF/LhgKbCRBXEo0skhsdEQd7xS0w05yGsuj9UftYB7KM0tvUpHx5XQmlrZD2/cMY5A816A236AnYuItyREq+zzozyON4UzF/WDWDmUSG70MshrXz3tzia2V09ALpRl7clvchalCW+iIpSWfrN7vKUmGqcrh3rAOTpD4kdnCC3lJpqSokjK08VqVYhaGttGjlZhNj6XOKKbCC+bc36Kwx6hTAXkdUBGsRF97KEzr0StCXObCQZr56cXL85ZR5Xvstw+zaJHhCRNqudDygS21eJcEi4sRLWce62mxVDEvYbF2XMxKOOMnOoV6C80ZA9hIrXd35LO13udGL1wE4/t96JApnyi6ER8JuvCKXCAPIdPvbMrl6w6z+Bb5fQwkjsPK9lVxicPBnreBvjrLvn+IKcvtOQE1/+UbAtyAURj9iofMkydvKi9ZdnFI3YRl8+bJZiw3EDrQqB7dfr5MqqWlw+intmVKs9bMeTx72SLr+qXdG7pP2qA9VY7+I/PrgSzr4xXFnEQKo98zzOxzXkngwAofpQAyy92Xdu/cULW+P+pab/9cTSMjjHe7683J0UyqMVE8WFPBkh+/n6ARUPAF/gG1X8CMv1kX3SywK+xx2RymJFsbsNRjPWPljR51moFjvPpelt9WN6fpmUEoAlCv9wdBMMX0u2OqFPlbtG6hQ3tYJKdy0w/TX3H6lv+HeHaKxfZzH1Niprg5LW9s/T/zgQfGzg/noplilKdwU6fNK5x02xOfSB1gUkNbknncYjjr3oWTaCtqk7ob2POVWn3+Ybl8TZQRBtOvmeSrzOP+U67HbMXY/Cmu3+05NOvrj585iGGS3YFHU0+/6fi1IEJXTSWcMyWgFWs/j5KUePqNEC+U/0EA6o05BGJRUdFzZumyRPbIcYPtm1DNIX95RLb/8aqzuqSO36PdOLzTL4Vho+1CQ/vEltZvNgGw71VqjtKLeOYVELPl8Zu4W1qe6L+6GuVeeNX2pywygiu3eyLyZzAX1tqC+8E9LahxaRt3qpsG3Z/gZNXo0d5fq7BMP2SMNYmF0XvfESU4qja0X3Gl52Ddy7xE6lCElLflBf6CLnOfTnLE16+Ze74jP2kzxRjboqmCjCHixT9V41AIFfbxO28JPKaoWvxC9eKpn8pNTL/+LKlsefd++JnnFmBoy+adDdvFUHmFU3jqKzybc3MHDWleijw5tlGoK0c+Us258yn49H5K/L4+zfsfJhbRNOGSav6w+Wmizjy1SPQ8mTp/UOj0L3rMg4RhD667bCtsIIM7Fc+cLQaAZOT7CSn3abD0yKDTPue4U+cmqMSQzHEHrJ0tf5Jo9xtaMyhN6UVm07pVHW2Stumq/LOHPI37ng6M/L/83ItO0uUI5jIGuGkdzvzHeYTMlxgS/shfSgjf58EKbtwucxE8fnXHeatcfhHXtjCibSE37lZ9dD3UxBET/hf5TV310Zb2M++WlBRtjDs1FaXeXIn9NXHinoiwMBZYE1O9OuznBycTR571T+A9rbCJrQSiRjWb7y9o58b+YxWbQ9FfVZ4oVnvkj5LvWpOQ0deZq7H/of70ALkO9I10S2SkeGz3amaYJQmqwb8sesi6GMr46/j7se5XWeHM2sEmtfS/U2BrWoTb0FQsf9hN2UwX9QKIyBtHjhMnXngzhvJzZoYUk7Ij3tewZycd4i+MYfa+st4g44xjrbYP0+cDpeVwyxS9iMbXNGFUx2GJg1zaNQG7NFbmA0lw6C/3UyrzAn2yP0/EZWnYy9vKoEtHIzrE6IfGBd4/ENFkbCcTZwd+TTe8elFAXqlJqEdzU4lipjgyz3Ppu12fB9HtVh9u2kZtlE0uKEaOIKZODp0SguQEgTx5ReYeOyvfgmx2Qc3wBWmuoIq6oP8detmcGpdnhqnMjdR4Ra9WoNEdGWHXb18hrSN5qSBdmyd/RXTn9iHwza2MqTgBHNNFsodxUXYAwq7rs4xFip49KK0xU1UxjyVQrk3NKW1FIViYCk/acplwGCf9J9pg7WMEfnHSeIJx2FcgJFNZ4O1AJU83Pvv0IRUlcaqplwbIa2SIJsty+RtgWyTIer2VbhOaEsA51Gb7u98aNJcOsd89VXKmzvUQDOwmew7rH596rL/9lVMMCFAt9DwwlfbRFLHvbzbZU0zXiJunIiLw+IFy/fk0o2l2cEi+gXotrHkjECOmSuHJsxO0qZB6gcutUpW/bsetfKcGMgi+HZjL+hfmGpp+T3gqWW5JdTVEalvCNvpUUQ1LeKap7uTEjQ2VoEHroyhaZHLyrQHd6fMUBmy0RkycS9QIMU6N48MzhExV5c0lpX/aGVPR+Dela93CZ/p0aG5KOP5ALUMuN3oNYEVQvWhL1y/edT3W0ADEZEY3MamftqBdJDom4wh9qgfHWqdGmCvo9hrj4F5x+r8GM8OnF/I07hl4DnWfqekXh6jTT6NXDW5S5g/UH3kqQ6NMnUyFbT0P0iHjyEhDAgDhry4tjXxybNudrfQpmLPaViHXdsU7/eHno7FkM1nITnXBT9Iy1Zc7UuUGns6aKibTjwL5CT4hgdRz2GtNxJbxcilH+dZsx5BOhdfW4mtdTyqA4jQ7oVviM6PDjuOaA9vsMeoxmQNlDBt/qkUNf5AfoWN+Gu1Wz5jtZLQtPgIQHhwDyoLlOW5SmZekLxDZynew5yGXyu/FXkeG3e+5Rf1LNmmqJAAv5KvZTy1mXL7yy6mmmZ3hrM07w/3Rc3z15guW+oAk3MnRjauYPGgi5/yp3zCqKW45TmOBR1VTxcTzI3u1UogMMnhiqoX+vko5SgBvtlGygMnRWIQVNutq4A8ggIXEu+uBT+rFbjRd+jgR78MRuYpSvwi6R/h/1P2Xp0yc4/4pRzf5OZhpnkdu7ix0MPhQP8R/7SfZyh1YKRTvCXDPs/en00kDjrf7qDLZOYTasLxG7esSIXuvOaqCHdtp1BXyKQEQjNNj1t1wWwI2Q3MVUotYCcuR71pXlVaYhhXElh3NSR0Mrwm2rUdvBvVxnFd5CePQnr5lR3rf1zbNUO+cSgDCaPgjnCgXfanBxCjaeiduEyj9KdjOAOHn7TSzwkt59bGtdlFFTvUrTbOTfFU0jrd4unwOQ1N9k6GzBDdm4x00et90+TueBoadzebo7ed29acmHctDNqdyS9McXHfXKtILzdY1wAjBYBCIClm1b9xVNevDZzqEgxuB+ebUgc6unfLtWs/RoOJGkNYU16hUmw8vjdNaHWckyq1sMc7W63BVy5YtvKZ6ZNMvyWhzi+Fh/eljTGVTZZ2ohyB+RgiPXvcDkXEqjrH3je4KTk186V7ZpHz+x1FyU/LlvIvGKUKGCHF79tpxdTmVef1REAZEGpuz6xH2vexl/O/JB4zPTMEz7F37Vu0XBr2BLBa8GtF12RS3l9fQDV4M3CE3JhzXSjiIgDLVwVF2HCnb2CgEwfPxKhj59UXJjRsPrL3GrfTK1UPvrXcIOCQyPwzw5ODpM/7fsFI0ga7sbN0s/Tjc3y7NvSIYt6pgEhai/JtDt1qLO1Ykj3Pa/HeRbrJ44JP5jhhyiYV0JySVEUcocLgJG7A4FCYj1cQ9prJ+XDN8M0riztrBhkVdAQzIaPft9JOly9ZZu75QXaxUaP+++68xFPfJ07pX5eR+Fh/2iBbdBd0hS/5UXauOCttw2yOJ6FoUdXT0/2Khq/cXpQsAKIC/v/9AfvAlT5/UzYM329QlwT8T/7GBP1AB8E+kNBnfwEwNLIeRyXdGeTLDRf+8Yi6oqUxnKFqlleSqcWSNRf/1ronG1FQT+1ykNfpDE618p2nUJPGT3Bp00oB6TakzW1WF5NpFO7NtkaHsPbT2XU4pyN1IyRPtc4mWRbE6xM60IQ39lUwxSiuzJ0/PbeiWT0s6ubPclL3tqepvA5N5rBiK2chHLp4G85XJuUiWU5Ef71Rquh4cszJ18yKilqx8R7E+rIva02w/+cGo2uGFdX73OSkXW+kdTPoMdmMWiJg6o07KtmOGCHcTRvZAOYNVVVKDVB8jSv8uGLnRIBR21rNowlChKfNfbHnpp7rixAA/Cw8vFdE0258yI91fYYchKRBX0dkygqqpcsCFKfhT4kl0KurxiVBHJJ+sqhrsAO1h8UfxgkXP8Jemc/10FPBFO+OOl3NW+aAWNB8lR5rX8Jk4Qe9TGFnZai6F4A2OoU2owSQB"
    -- v144: every step names its own failure in Bot.heroArtWhy,
    -- so a client that cannot draw the picture says where it
    -- stopped instead of failing silently. Tries both the table
    -- form and the Vector2 form of CreateEditableImage.
    local function why(s)
        if not Bot.heroArtWhy then Bot.heroArtWhy = s end
        return nil
    end
    Bot.loadHeroArt = function()
        Bot.heroArtWhy = nil
        if buffer == nil then return why("no buffer lib") end
        local okBF, fromStr = pcall(function() return buffer.fromstring end)
        if not okBF or not fromStr then return why("no buffer.fromstring") end
        local okES, ES = pcall(function() return game:GetService("EncodingService") end)
        if not okES or not ES then return why("no EncodingService") end
        local okB, bytes = pcall(function() return ES:Base64Decode(fromStr(ART_B64)) end)
        if not okB or not bytes then return why("base64 failed") end
        local okZ, rgba = pcall(function()
            return ES:DecompressBuffer(bytes, Enum.CompressionAlgorithm.Zstd)
        end)
        if not okZ or not rgba then return why("zstd failed") end
        local okL, n = pcall(function() return buffer.len(rgba) end)
        if not okL then return why("buffer.len failed") end
        if n ~= 340 * 216 * 4 then return why("size " .. tostring(n)) end
        local okAS, AS = pcall(function() return game:GetService("AssetService") end)
        if not okAS or not AS then return why("no AssetService") end
        local sz = Vector2.new(340, 216)
        local tex
        local okT, t1 = pcall(function()
            if AS.CreateEditableImage then return AS:CreateEditableImage({ Size = sz }) end
            return nil
        end)
        if okT and t1 then tex = t1 end
        if not tex then
            local okT2, t2 = pcall(function()
                if AS.CreateEditableImageAsync then return AS:CreateEditableImageAsync(sz) end
                return nil
            end)
            if okT2 and t2 then tex = t2 end
        end
        if not tex then return why("editable image failed") end
        -- v146: the write step names its own error, so a
        -- blocked client tells us why. Two position/size forms.
        local wN, hN = 340, 216
        local okW, wErr = pcall(function()
            local imgSize = tex.Size
            if imgSize then wN, hN = imgSize.X, imgSize.Y end
            tex:WritePixelsBuffer(Vector2.zero, Vector2.new(340, 216), rgba)
        end)
        if not okW then
            local okW2, wErr2 = pcall(function()
                tex:WritePixelsBuffer(Vector2.zero, tex.Size, rgba)
            end)
            if not okW2 then
                local s = tostring(wErr2 ~= nil and wErr2 or wErr)
                return why("write pixels failed: " .. s:sub(1, 220) .. " [img " .. tostring(wN) .. "x" .. tostring(hN) .. "]")
            end
        end
        local okC, content = pcall(function() return Content.fromObject(tex) end)
        if not okC or not content then return why("Content.fromObject failed") end
        return content
    end
end

Bot.hero = new("Frame", {
    Size = UDim2.new(1, -168, 0, 64),
    Position = UDim2.fromOffset(168, 0),
    BackgroundColor3 = COL.hero,
    BorderSizePixel = 0,
    ZIndex = 11,
}, panel)
-- v143: picture + scrim on top of the hero background. The
-- image settings are set one by one in a pcall so a client
-- without ImageContent or ResampleMode keeps the text header.
do
    local okArt, heroArtContent = pcall(Bot.loadHeroArt)
    if not okArt then heroArtContent = nil end
    if heroArtContent then
    local pic = new("ImageLabel", {
        Size = UDim2.fromScale(1, 1),
        Position = UDim2.fromOffset(0, 0),
        BackgroundTransparency = 1,
        ZIndex = 11,
    }, Bot.hero)
    local okPic = pcall(function()
        pic.ImageContent = heroArtContent
        pic.ImageRectSize = Vector2.new(340, 56)
        pic.ImageRectOffset = Vector2.zero
        pic.ResampleMode = Enum.ResamplerMode.Pixelated
    end)
    if not okPic then
        pcall(function() pic:Destroy() end)
        Bot.heroArtWhy = Bot.heroArtWhy or "image property failed"
    end
    if okPic then
        Bot.heroArt = pic
        local scrim = new("Frame", {
            Size = UDim2.fromScale(1, 1),
            Position = UDim2.fromOffset(0, 0),
            BackgroundColor3 = COL.hero,
            BackgroundTransparency = 0,
            BorderSizePixel = 0,
            ZIndex = 11,
        }, Bot.hero)
        pcall(function()
            new("UIGradient", {
                Transparency = NumberSequence.new({
                    NumberSequenceKeypoint.new(0, 0.2),
                    NumberSequenceKeypoint.new(0.55, 0.6),
                    NumberSequenceKeypoint.new(1, 1),
                }),
            }, scrim)
        end)
        if Bot.sideVer then Bot.sideVer.Text = "v" .. tostring(YEON_VERSION) .. " | picture header" end
    end
    end
end
if not Bot.heroArt then
    if Bot.sideVer then
        Bot.sideVer.Text = "v" .. tostring(YEON_VERSION) .. " | text header"
    end
end
Bot.heroLine = new("Frame", {
    Size = UDim2.new(1, 0, 0, 3),
    Position = UDim2.fromOffset(0, 61),
    BackgroundColor3 = COL.accent,
    BorderSizePixel = 0,
    ZIndex = 12,
}, Bot.hero)
local title = new("TextLabel", {
    Size = UDim2.fromOffset(320, 34),
    Position = UDim2.fromOffset(16, 6),
    BackgroundTransparency = 1,
    Active = false,
    Text = "YeonINFINITY",
    TextColor3 = COL.text,
    Font = Enum.Font.GothamBold,
    TextSize = 20,
    TextXAlignment = Enum.TextXAlignment.Left,
    BorderSizePixel = 0,
    ZIndex = 12,
}, Bot.hero)
Bot.subTitle = new("TextLabel", {
    Size = UDim2.fromOffset(320, 14),
    Position = UDim2.fromOffset(16, 40),
    BackgroundTransparency = 1,
    Active = false,
    Text = "BGSI | G toggles the panel",
    TextColor3 = COL.dim,
    Font = Enum.Font.Gotham,
    TextSize = 11,
    TextXAlignment = Enum.TextXAlignment.Left,
    BorderSizePixel = 0,
    ZIndex = 12,
}, Bot.hero)

Bot.menuBtn = new("TextButton", {
    Size = UDim2.fromOffset(44, 32),
    Position = UDim2.fromOffset(16, 16),
    BackgroundColor3 = COL.btn,
    Text = "Tabs",
    TextColor3 = COL.text,
    Font = Enum.Font.GothamBold,
    TextSize = 12,
    BorderSizePixel = 0,
    Visible = false,
    ZIndex = 13,
}, Bot.hero)
corner(Bot.menuBtn, 7)
Bot.menuBtn.MouseButton1Click:Connect(function()
    if dead() then return end
    Bot.uiDrawer = not Bot.uiDrawer
    if Bot.uiRelayout then pcall(Bot.uiRelayout) end
end)

Bot.minBtn = new("TextButton", {
    Size = UDim2.fromOffset(30, 30),
    Position = UDim2.new(1, -74, 0, 10),
    BackgroundColor3 = COL.btn,
    Text = "-",
    TextColor3 = COL.text,
    Font = Enum.Font.GothamBold,
    TextSize = 14,
    BorderSizePixel = 0,
    ZIndex = 13,
}, Bot.hero)
corner(Bot.minBtn, 7)

local closeBtn = new("TextButton", {
    Size = UDim2.fromOffset(30, 30),
    Position = UDim2.new(1, -38, 0, 10),
    BackgroundColor3 = COL.btn,
    Text = "X",
    TextColor3 = COL.text,
    Font = Enum.Font.GothamBold,
    TextSize = 15,
    BorderSizePixel = 0,
    ZIndex = 13,
}, Bot.hero)
corner(closeBtn, 7)

local pages = new("Frame", {
    Size = UDim2.new(1, -168, 1, -88),
    Position = UDim2.fromOffset(168, 64),
    BackgroundColor3 = COL.bg,
    BorderSizePixel = 0,
    ZIndex = 11,
}, panel)

Bot.uiRelayout = function()
    local small = Bot.uiSmall == true
    local hx = 168
    if small and not Bot.uiDrawer then hx = 0 end
    if Bot.sidebar then
        Bot.sidebar.Visible = (not Bot.uiMini) and (hx == 168)
    end
    if Bot.hero then
        Bot.hero.Position = UDim2.fromOffset(hx, 0)
        Bot.hero.Size = UDim2.new(1, -hx, 0, 64)
    end
    pages.Position = UDim2.fromOffset(hx, 64)
    pages.Size = UDim2.new(1, -hx, 1, -88)
    pages.Visible = not Bot.uiMini
    if Bot.menuBtn then Bot.menuBtn.Visible = small and not Bot.uiMini end
    title.Position = UDim2.fromOffset(small and 68 or 16, 6)
    if Bot.subTitle then Bot.subTitle.Position = UDim2.fromOffset(small and 68 or 16, 40) end
end
Bot.toggleMini = function()
    Bot.uiMini = not Bot.uiMini
    panel.Size = UDim2.fromOffset(PANEL_W, Bot.uiMini and 52 or PANEL_H)
    if Bot.minBtn then Bot.minBtn.Text = Bot.uiMini and "+" or "-" end
    if Bot.uiRelayout then pcall(Bot.uiRelayout) end
end
Bot.minBtn.MouseButton1Click:Connect(function()
    if dead() then return end
    if Bot.toggleMini then pcall(Bot.toggleMini) end
end)
if Bot.uiRelayout then pcall(Bot.uiRelayout) end

local footer = new("TextLabel", {
    Size = UDim2.new(1, -16, 0, 20),
    Position = UDim2.new(0, 8, 1, -24),
    BackgroundTransparency = 1,
    Text = "ready",
    TextColor3 = COL.dim,
    Font = Enum.Font.Code,
    TextSize = 12,
    TextXAlignment = Enum.TextXAlignment.Left,
    ZIndex = 12,
}, panel)

local function setFooter(s, ok)
    footer.Text = s
    footer.TextColor3 = ok == nil and COL.dim or (ok and COL.good or COL.bad)
end

-- log ring (v135: the redraw is batched. Lines are kept
-- at once; the label text is built at most every 0.5s and
-- only while the Main tab is shown. Open/switch redraws
-- at once. State lives on Bot, not in chunk locals.)
local logLines = {}
local logLabel
Bot._logDirty, Bot._logAt = true, 0
local function logDraw(force)
    if not logLabel then return end
    if not force and not Bot._logDirty then return end
    if not force and os.clock() - Bot._logAt < 0.5 then return end
    logLabel.Text = table.concat(logLines, "\n")
    Bot._logDirty, Bot._logAt = false, os.clock()
end
local function log(s)
    if Bot.settingsStatus and Bot.settingsStatus:find("save FAILED", 1, true) then
        local msg = Bot.settingsStatus
        -- consumed once: the marker no longer matches
        -- the check, so the line is logged one time only.
        Bot.settingsStatus = "settings save FAILED (seen)"
        table.insert(logLines, 1, os.date("%H:%M:%S") .. "  " .. msg)
        if #logLines > 200 then table.remove(logLines) end
        Bot._logDirty = true
    end
    if FetchDiag then
        local d = FetchDiag
        FetchDiag = nil
        table.insert(logLines, 1, os.date("%H:%M:%S") .. "  " .. d)
        if #logLines > 200 then table.remove(logLines) end
        Bot._logDirty = true
    end
    table.insert(logLines, 1, os.date("%H:%M:%S") .. "  " .. s)
    while #logLines > 200 do table.remove(logLines) end
    Bot._logDirty = true
    if logLabel and panel.Visible and activeName == "Main" then
        logDraw(false)
    end
    if CFG.PrintLog then print("[YeonINFINITY] " .. s) end
end

-- pages
local Tab = {}
local tabOrder = {}
local selectRunToken = 0
local activeName

local Rw = { claimed = 0, sent = {}, tries = {}, miles = {}, mileCount = 0, check = nil,
             dailyAt = 0, playAt = 0, playGave = 0,
             passAt = 0, chalAt = 0, passGave = 0, chalDone = 0, labelAt = 0,
             passBlock = nil, passBlockAt = 0, passFbFail = 0, passFbAt = 0 }

local function makePage()
    local page = new("ScrollingFrame", {
        Size = UDim2.new(1, -16, 1, -16),
        Position = UDim2.fromOffset(8, 8),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ScrollBarThickness = 4,
        CanvasSize = UDim2.new(0, 0, 0, 0),
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        Visible = false,
        ZIndex = 11,
    }, pages)
    new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, page)
    new("UIPadding", { PaddingBottom = UDim.new(0, 12) }, page)
    return page
end

local function select(name)
    selectRunToken += 1
    local mySelect = selectRunToken
    activeName = name
    for n, t in pairs(Tab) do
        if type(t) == "table" and t.page and t.button then
            t.page.Visible = (n == name and mySelect == selectRunToken)
            local sel = (n == name) and mySelect == selectRunToken
            t.button.BackgroundColor3 = sel and COL.sel or COL.rail
            t.button.TextColor3 = sel and COL.accent or COL.dim
            if t.glyph then
                t.glyph.BackgroundColor3 = sel and COL.accent or COL.btn
                t.glyph.TextColor3 = sel and COL.rail or COL.dim
            end
            if t.nameLbl then
                t.nameLbl.TextColor3 = sel and COL.accent or COL.dim
            end
        end
    end
    -- the tab was hidden: paint its pending work now,
    -- once, instead of building it while hidden.
    if Bot.logDraw then pcall(Bot.logDraw, true) end
    if name == "Main" and Bot.logDraw then pcall(Bot.logDraw, true) end
    if name == "Pass" and Bot.passLine then pcall(Bot.passLine) end
    if title then title.Text = Bot.uiMini and "YeonINFINITY" or name end
end
Bot.logDraw = logDraw

local function addTab(name)
    Tab[name] = { page = makePage(), order = #tabOrder + 1 }
    tabOrder[#tabOrder + 1] = name
    local ord = #tabOrder
    if name == "Hatch" or name == "Inventory" or name == "Webhook" then
        local sep = new("Frame", {
            Size = UDim2.new(1, -24, 0, 1),
            BackgroundColor3 = COL.line,
            BorderSizePixel = 0,
            LayoutOrder = ord * 2 - 1,
            ZIndex = 11,
        }, tabsBar)
        sep.Position = UDim2.fromOffset(12, 0)
    end
    local btn = new("TextButton", {
        Size = UDim2.new(1, -8, 0, 32),
        BackgroundColor3 = COL.rail,
        Text = "",
        TextColor3 = COL.dim,
        Font = Enum.Font.GothamSemibold,
        TextSize = 13,
        BorderSizePixel = 0,
        LayoutOrder = ord * 2,
        ZIndex = 12,
    }, tabsBar)
    corner(btn, 7)
    local letters = { Onboarding = "ON", Main = "MA", Event = "EV", Hatch = "HA",
        Rewards = "RW", Pass = "PA", Chests = "CH", Mastery = "MY", Shrine = "SH", Teams = "TM",
        Inventory = "IN", Potions = "PO", Webhook = "WH", Debug = "DB" }
    local badge = new("TextLabel", {
        Size = UDim2.fromOffset(26, 20),
        Position = UDim2.fromOffset(8, 6),
        BackgroundColor3 = COL.btn,
        Text = letters[name] or "?",
        TextColor3 = COL.dim,
        Font = Enum.Font.GothamBold,
        TextSize = 11,
        BorderSizePixel = 0,
        ZIndex = 13,
    }, btn)
    corner(badge, 5)
    local nameLbl = new("TextLabel", {
        Size = UDim2.new(1, -50, 0, 32),
        Position = UDim2.fromOffset(42, 0),
        BackgroundTransparency = 1,
        Text = name,
        TextColor3 = COL.dim,
        Font = Enum.Font.GothamSemibold,
        TextSize = 13,
        BorderSizePixel = 0,
        TextXAlignment = Enum.TextXAlignment.Left,
        ZIndex = 13,
    }, btn)
    Tab[name].glyph = badge
    Tab[name].nameLbl = nameLbl
    Tab[name].button = btn
    btn.MouseButton1Click:Connect(function()
        if dead() then return end
        local mySelect = selectRunToken
        panel.Visible = true
        if mySelect ~= selectRunToken then return end
        if Bot.uiSmall then Bot.uiDrawer = false end
        select(name)
        if Bot.uiRelayout then pcall(Bot.uiRelayout) end
    end)
    return Tab[name]
end

-- widgets
local function card(parent, height)
    local f = new("Frame", {
        Size = UDim2.new(1, -4, 0, height or 34),
        BackgroundColor3 = COL.panel,
        BorderSizePixel = 0,
        ZIndex = 11,
    }, parent)
    corner(f, 6)
    return f
end

local function caption(parent, text, height)
    return new("TextLabel", {
        Size = UDim2.new(1, -20, 0, height or 18),
        Position = UDim2.fromOffset(4, 2),
        BackgroundTransparency = 1,
        Text = text,
        TextColor3 = COL.dim,
        Font = Enum.Font.GothamSemibold,
        TextSize = 11,
        TextXAlignment = Enum.TextXAlignment.Left,
        ZIndex = 12,
    }, parent)
end

local function row(parent, text, init, onChange)
    local f = card(parent, 34)
    new("TextLabel", {
        Size = UDim2.new(1, -70, 1, 0),
        Position = UDim2.fromOffset(10, 0),
        BackgroundTransparency = 1,
        Text = text,
        TextColor3 = COL.text,
        Font = Enum.Font.Gotham,
        TextSize = 12,
        TextXAlignment = Enum.TextXAlignment.Left,
        ZIndex = 12,
    }, f)
    local on = init
    local b = new("TextButton", {
        Size = UDim2.fromOffset(48, 22),
        Position = UDim2.new(1, -58, 0.5, -11),
        BackgroundColor3 = init and COL.good or COL.btn,
        Text = init and "ON" or "OFF",
        TextColor3 = init and Color3.new(0, 0, 0) or COL.dim,
        Font = Enum.Font.GothamBold,
        TextSize = 11,
        BorderSizePixel = 0,
        ZIndex = 12,
    }, f)
    corner(b, 5)
    local function set(v)
        on = v
        b.BackgroundColor3 = v and COL.good or COL.btn
        b.Text = v and "ON" or "OFF"
        b.TextColor3 = v and Color3.new(0, 0, 0) or COL.dim
    end
    b.MouseButton1Click:Connect(function()
        if dead() then return end
        set(not on)
        if onChange then onChange(on) end
    end)
    return { frame = f, set = set, get = function() return on end }
end

local function field(parent, text, init, onCommit)
    local f = card(parent, 46)
    new("TextLabel", {
        Size = UDim2.new(1, -20, 0, 16),
        Position = UDim2.fromOffset(10, 3),
        BackgroundTransparency = 1,
        Text = text,
        TextColor3 = COL.dim,
        Font = Enum.Font.GothamSemibold,
        TextSize = 11,
        TextXAlignment = Enum.TextXAlignment.Left,
        ZIndex = 12,
    }, f)
    local box = new("TextBox", {
        Size = UDim2.new(1, -20, 0, 20),
        Position = UDim2.fromOffset(10, 21),
        BackgroundColor3 = COL.bg,
        Text = tostring(init or ""),
        TextColor3 = COL.text,
        PlaceholderText = "empty",
        PlaceholderColor3 = COL.dim,
        Font = Enum.Font.Code,
        TextSize = 12,
        ClearTextOnFocus = false,
        TextXAlignment = Enum.TextXAlignment.Left,
        ZIndex = 12,
    }, f)
    corner(box, 4)
    new("UIPadding", { PaddingLeft = UDim.new(0, 6) }, box)
    box.FocusLost:Connect(function()
        if dead() then return end
        -- One save owner: the commit callback saves (returns its
        -- result where it must report). The field never saves too.
        if onCommit then onCommit(box.Text) end
    end)
    return box
end

local function button(parent, text, color, onClick)
    local b = new("TextButton", {
        Size = UDim2.new(1, -4, 0, 32),
        BackgroundColor3 = color or COL.btn,
        Text = text,
        TextColor3 = COL.text,
        Font = Enum.Font.GothamBold,
        TextSize = 12,
        BorderSizePixel = 0,
        ZIndex = 12,
    }, parent)
    corner(b, 6)
    b.MouseButton1Click:Connect(function(...)
        if dead() then return end
        onClick(...)
    end)
    return b
end

local function spacer(parent, h)
    new("Frame", {
        Size = UDim2.new(1, 0, 0, h or 4),
        BackgroundTransparency = 1,
        ZIndex = 11,
    }, parent)
end

local function infoLabel(parent, text, height)
    return new("TextLabel", {
        Size = UDim2.new(1, -8, 0, height or 18),
        BackgroundTransparency = 1,
        Text = text,
        TextColor3 = COL.dim,
        Font = Enum.Font.Code,
        TextSize = 11,
        TextWrapped = true,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Top,
        ZIndex = 12,
    }, parent)
end

------------------------------------------------------------------ AFK guard
-- Two different idle systems are at work here.
--   1) The game runs a LocalScript named "AFK" in PlayerScripts. After 12
--      minutes idle it fires "AutoRejoinTeleport" and teleports the player
--      out. BlockAFK stops it before it starts, and a watchdog keeps it off.
--   2) Roblox itself drops the client after ~20 minutes with no real
--      keyboard or mouse input. No game code controls that. This is the
--      kick the user sees. KeepAlive sends one harmless click every 4
--      minutes, at the bottom-right corner of the screen, so the engine
--      counts fresh input. BlockAFK stays on the whole time.
local afkLabel
local aliveAt, aliveN = 0, 0
local VU = game:GetService("VirtualUser")
local function afkNode()
    local ps = LP:FindFirstChild("PlayerScripts")
    return ps and ps:FindFirstChild("AFK")
end

local function afkState()
    local node = afkNode()
    if not node then return "afk script: not here (live game only)" end
    if CFG.BlockAFK then return "afk auto-rejoin: blocked" end
    return "afk auto-rejoin: game default"
end

local function applyAFK()
    local node = afkNode()
    if node and node:IsA("LocalScript") then
        node.Disabled = CFG.BlockAFK == true
    end
    if afkLabel then afkLabel.Text = afkState() end
end

local function aliveState()
    if not CFG.KeepAlive then return "keep alive: off | 20 min idle kick can hit" end
    if aliveN == 0 then return "keep alive: on | no ping yet" end
    return string.format("keep alive: on | %d pings | %ds ago", aliveN,
        math.floor(os.clock() - aliveAt))
end

local function alivePing()
    if not CFG.KeepAlive then return end
    if not Bot.running then return end
    if os.clock() - aliveAt < 240 then return end
    aliveAt = os.clock()
    local ok = pcall(function()
        local cam = WS.CurrentCamera
        local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
        VU:CaptureController()
        VU:ClickButton1(Vector2.new(math.max(vp.X - 8, 2), math.max(vp.Y - 8, 2)))
    end)
    if ok then aliveN = aliveN + 1 end
end

task.spawn(function()
    while true do
        if dead() then break end
        -- PlayerScripts fills up after start, so look again every pass
        if CFG.BlockAFK then
            local node = afkNode()
            if node and node:IsA("LocalScript") and not node.Disabled then
                node.Disabled = true
            end
        end
        local text = afkState()
        if afkLabel and afkLabel.Text ~= text then afkLabel.Text = text end
        pcall(alivePing)
        local atext = aliveState()
        if Bot.aliveLbl and Bot.aliveLbl.Text ~= atext then Bot.aliveLbl.Text = atext end
        task.wait(2)
    end
end)

-- v90 codes, kept here so the UI can read the real count. One
-- InvokeServer("RedeemCode", code) per entry, 0.6 s apart (see Bot.useCodes).
local REDEEM_CODES = {
    "Halloween2026", "600M", "summer", "anniversary", "spring", "flowers", "valentine", "hell", "heaven", "circus",
    "2xinfinity", "elf", "christmas", "jolly", "sorryshutdown", "ogbgs", "maidnert", "ripsoulofplant", "adminabuse",
    "obby", "fishfix", "halloween", "cornmaze", "superpuff", "autumn", "retroslop", "bugfix", "plasma", "season6",
    "milestones", "season7", "update16", "onemorebonus", "update15", "world3", "fishe", "update13", "update12",
    "update11", "update10", "update9", "update8", "update7", "update6", "update5", "update4", "update3",
    "sylentlyssorry", "update2", "easter", "lucky", "release", "throwback", "7egg7", "update19",
}

--------------------------------------------------------------------- pages
-- Onboarding (highest priority)
addTab("Onboarding")
local onbPage = Tab.Onboarding.page
onbToggle = row(onbPage, "Auto complete onboarding (top priority)", CFG.Onboarding, function(v) CFG.Onboarding = v; Bot.saveSettings() end)
spacer(onbPage, 2)
caption(onbPage, "STEP")
local onbStepLbl = infoLabel(onbPage, "reading data", 34)
caption(onbPage, "PROGRESS")
local onbProgLbl = infoLabel(onbPage, "-", 34)
spacer(onbPage, 2)
resyncBtn = button(onbPage, "RESYNC DATA", COL.btn, function() end)
spacer(onbPage, 2)
caption(onbPage, "WORLDS (ZEN PORTALS)")
local worldLbl = infoLabel(onbPage, "worlds: not tried", 34)
worldTwoBtn = button(onbPage, "UNLOCK WORLD 2 + ALL ISLANDS", COL.btn, function()
    if dead() then return end
    task.spawn(function()
        local ok, err = pcall(Bot.worldUnlockNow, "Minigame Paradise", true)
        if not ok then log("worlds: unlock error " .. tostring(err):sub(1, 140)) end
    end)
end)
worldThreeBtn = button(onbPage, "UNLOCK WORLD 3", COL.btn, function()
    if dead() then return end
    task.spawn(function()
        local ok, err = pcall(Bot.worldUnlockNow, "Seven Seas", false)
        if not ok then log("worlds: unlock error " .. tostring(err):sub(1, 140)) end
    end)
end)
Bot.worldLbl = worldLbl
spacer(onbPage, 2)
caption(onbPage, ("CODES (%d)"):format(#REDEEM_CODES))
local codesLbl = infoLabel(onbPage, ("codes: %d known - not tried"):format(#REDEEM_CODES), 34)
codesBtn = button(onbPage, ("USE ALL CODES (%d)"):format(#REDEEM_CODES), COL.btn, function()
    if dead() then return end
    task.spawn(function()
        pcall(Bot.useCodes, function(text)
            if codesLbl then codesLbl.Text = text end
        end)
        if codesLbl and Bot.codes and Bot.codes.note then codesLbl.Text = Bot.codes.note end
    end)
end)
Bot.codesLbl = codesLbl
local onbLogBtn = button(onbPage, "SHOW STATE IN LOG", COL.btn, function() end)

-- Main
addTab("Main")
local mainPage = Tab.Main.page
local startBtn = button(mainPage, "START", COL.good, function() end)
local statsLbl = new("TextLabel", {
    Size = UDim2.new(1, -4, 0, 22),
    BackgroundTransparency = 1,
    Text = "gifts 0 | hatches 0",
    TextColor3 = COL.accent,
    Font = Enum.Font.Code,
    TextSize = 12,
    TextXAlignment = Enum.TextXAlignment.Left,
    ZIndex = 12,
}, mainPage)
local pickLabel
pickToggle = row(mainPage, "Collect ground pickups (coins/gems, no walk)", CFG.AutoPickups, function(v)
    CFG.AutoPickups = v
    Bot.saveSettings()
    if pickLabel then pickLabel.Text = v and "pickups: scanning" or "pickups: off" end
end)
pickLabel = infoLabel(mainPage, "pickups: scanning", 16)
afkToggle = row(mainPage, "Block AFK auto-rejoin", CFG.BlockAFK, function(v)
    CFG.BlockAFK = v
    Bot.saveSettings()
    applyAFK()
end)
afkLabel = infoLabel(mainPage, "afk script: scanning", 16)
aliveToggle = row(mainPage, "Keep alive (stops Roblox 20 min idle kick)", CFG.KeepAlive, function(v)
    CFG.KeepAlive = v
    Bot.saveSettings()
    aliveAt = 0
    if Bot.aliveLbl then Bot.aliveLbl.Text = aliveState() end
end)
Bot.aliveLbl = infoLabel(mainPage, "keep alive: on | no ping yet", 16)
spacer(mainPage, 2)
caption(mainPage, "FISHING (SEVEN SEAS / FISHER'S ISLAND)")
fishToggle = row(mainPage, "Auto fish (game auto fish: 2x cast + reel)", CFG.AutoFish, function(v)
    CFG.AutoFish = v
    Bot.saveSettings()
    pcall(Bot.fishTick)
end)
Bot.fishLbl = infoLabel(mainPage, "auto fish: off", 32)
-- v133 MAX ANTI-LAG. On: 3D view off (black screen, the
-- biggest saver - Clauded's RenderOff), graphics quality
-- to Level01, and one pass over the whole place turns off
-- particle emitters, beams, trails, smoke, fire,
-- sparkles, decorative lights and world-space billboards;
-- global shadows off too. Every saved value (quality,
-- each effect, each light, global shadows) is put back
-- when the toggle goes off. The apply runs right away
-- and then on an own 10 s loop (like Clauded's perf
-- rescan), so effects that spawn later get turned off
-- too. The loop only ever turns things off while the
-- toggle is on; the restore runs once, on toggle-off.
local antiLagSaved = Bot.antiLagSaved or { fx = {}, lights = {} }
Bot.antiLagSaved = antiLagSaved
function Bot.antiLagApply()
    if CFG.AntiLag then
        pcall(function() Bot.RunSvc:Set3dRenderingEnabled(false) end)
        if antiLagSaved.quality == nil then
            local okQ, q = pcall(function() return settings().Rendering.QualityLevel end)
            if okQ then antiLagSaved.quality = q end
        end
        pcall(function() settings().Rendering.QualityLevel = Enum.QualityLevel.Level01 end)
        if antiLagSaved.shadows == nil then
            local okS, sh = pcall(function() return Bot.LightingSvc.GlobalShadows end)
            if okS and type(sh) == "boolean" then antiLagSaved.shadows = sh end
        end
        pcall(function() Bot.LightingSvc.GlobalShadows = false end)
        local nFx, nLi = 0, 0
        -- v135: tagged lists only, no full-place walk.
        -- A pass whose effects are all off does no work
        -- and says so in the label counts.
        local fxCls = { "ParticleEmitter", "Beam", "Trail", "Smoke", "Fire", "Sparkles", "BillboardGui" }
        for _, cn in ipairs(fxCls) do
            local list
            local okC, got = pcall(function() return Coll:GetTagged(cn) end)
            if okC and type(got) == "table" then list = got end
            if not list then
                list = {}
                local okW, ws = pcall(function() return WS:GetDescendantsOfType(cn) end)
                if okW and type(ws) == "table" then
                    for _, d in ipairs(ws) do list[#list + 1] = d end
                end
            end
            for _, d in ipairs(list) do
                if d and d.Enabled then
                    antiLagSaved.fx[d] = true
                    pcall(function() d.Enabled = false end)
                    nFx += 1
                end
            end
        end
        for _, cn in ipairs({ "PointLight", "SpotLight", "SurfaceLight" }) do
            local list
            local okC, got = pcall(function() return Coll:GetTagged(cn) end)
            if okC and type(got) == "table" then list = got end
            if not list then
                list = {}
                local okW, ws = pcall(function() return WS:GetDescendantsOfType(cn) end)
                if okW and type(ws) == "table" then
                    for _, d in ipairs(ws) do list[#list + 1] = d end
                end
            end
            for _, d in ipairs(list) do
                if d and d.Enabled then
                    antiLagSaved.lights[d] = true
                    pcall(function() d.Enabled = false end)
                    nLi += 1
                end
            end
        end
        if Bot.antiLagLbl then
            Bot.antiLagLbl.Text = ("anti-lag: ON (3D off, lowest quality) | turned off this pass: %d effects, %d lights"):format(nFx, nLi)
        end
    else
        pcall(function() Bot.RunSvc:Set3dRenderingEnabled(true) end)
        if antiLagSaved.quality ~= nil then
            local q0 = antiLagSaved.quality
            pcall(function() settings().Rendering.QualityLevel = q0 end)
            antiLagSaved.quality = nil
        end
        if antiLagSaved.shadows ~= nil then
            local sh0 = antiLagSaved.shadows
            pcall(function() Bot.LightingSvc.GlobalShadows = sh0 end)
            antiLagSaved.shadows = nil
        end
        local nFx, nLi = 0, 0
        for d in pairs(antiLagSaved.fx) do
            if d.Parent then pcall(function() d.Enabled = true end) nFx += 1 end
        end
        for d in pairs(antiLagSaved.lights) do
            if d.Parent then pcall(function() d.Enabled = true end) nLi += 1 end
        end
        antiLagSaved.fx, antiLagSaved.lights = {}, {}
        if Bot.antiLagLbl then
            Bot.antiLagLbl.Text = ("anti-lag: OFF (restored %d effects, %d lights)"):format(nFx, nLi)
        end
    end
end
row(mainPage, "MAX ANTI-LAG (3D off, effects off, lowest quality)", CFG.AntiLag, function(v)
    CFG.AntiLag = v
    Bot.saveSettings()
    task.spawn(function() pcall(Bot.antiLagApply) end)
end)
Bot.antiLagLbl = infoLabel(mainPage, "anti-lag: off", 16)
task.spawn(function()
    while not dead() do
        task.wait(30)
        if not dead() and CFG.AntiLag then pcall(Bot.antiLagApply) end
    end
end)
applyAFK()
spacer(mainPage, 2)
caption(mainPage, "LOG")
Bot.logFrame = new("ScrollingFrame", {
    Size = UDim2.new(1, -4, 0, 150),
    BackgroundColor3 = COL.panel,
    BorderSizePixel = 0,
    ScrollBarThickness = 4,
    CanvasSize = UDim2.new(0, 0, 0, 0),
    AutomaticCanvasSize = Enum.AutomaticSize.Y,
    ZIndex = 11,
}, mainPage)
corner(Bot.logFrame, 6)
logLabel = new("TextLabel", {
    Size = UDim2.new(1, -18, 0, 0),
    Position = UDim2.fromOffset(6, 6),
    BackgroundTransparency = 1,
    AutomaticSize = Enum.AutomaticSize.Y,
    Text = "",
    TextColor3 = COL.dim,
    Font = Enum.Font.Code,
    TextSize = 11,
    TextWrapped = true,
    TextXAlignment = Enum.TextXAlignment.Left,
    TextYAlignment = Enum.TextYAlignment.Top,
    ZIndex = 12,
}, Bot.logFrame)

-- Event
addTab("Event")
local eventPage = Tab.Event.page
giftToggle = row(eventPage, "Claim give gifts", CFG.Gifts, function(v) CFG.Gifts = v; Bot.saveSettings() end)
spacer(eventPage, 4)
field(eventPage, "Default cooldown (seconds, when pad text is unreadable)", CFG.DefaultCD, function(s)
    local n = tonumber(s)
    if n and n >= 1 then CFG.DefaultCD = n Bot.saveSettings() end
end)
field(eventPage, "Stand height above pad (studs)", CFG.StandOffset, function(s)
    local n = tonumber(s)
    if n then CFG.StandOffset = n Bot.saveSettings() end
end)
iceShardToggle = row(eventPage, "Auto collect Ice Shards", CFG.AutoIceShards, function(v)
    CFG.AutoIceShards = v
    Bot.saveSettings()
end)
rainToggle = row(eventPage, "Auto collect Present Rain giftboxes", CFG.AutoPresentRain, function(v) CFG.AutoPresentRain = v; Bot.saveSettings() end)
rainLbl = infoLabel(eventPage, "present rain: -", 18)
infoLabel(eventPage, "v198: present rain drops use the same CollectPickup(uuid) remote as ground pickups. While Auto collect Present Rain giftboxes is ON, the Pickups collector also collects announced and uuid-named pickups, from any world. The old marker + CollectPresentRain path stays as fallback; each path skips ids the other path already sent. Server world and range checks are not known until a live test.", 120)
spacer(eventPage, 4)
field(eventPage, "Idle stop after N scans", CFG.IdleCycles, function(s)
    local n = tonumber(s)
    if n and n >= 1 then CFG.IdleCycles = math.floor(n) Bot.saveSettings() end
end)

-- Hatch
addTab("Hatch")
local hatchPage = Tab.Hatch.page
hatchToggle = row(hatchPage, "Hatch eggs", CFG.Hatch, function(v) CFG.Hatch = v; Bot.saveSettings() end)
spacer(hatchPage, 4)
caption(hatchPage, "EGG (DROPDOWN - LIVE LIST)")
-- v102 dropdown: header button shows the picked egg; tapping it opens
-- the live list under it. Picking saves the egg and closes the list.
local eggDropFrame = card(hatchPage, 34)
local eggDropBtn = new("TextButton", {
    Size = UDim2.new(1, -8, 0, 30),
    Position = UDim2.fromOffset(4, 2),
    BackgroundColor3 = COL.btn,
    Text = "Egg: reading game data...",
    TextColor3 = COL.text,
    Font = Enum.Font.GothamBold,
    TextSize = 12,
    BorderSizePixel = 0,
    ZIndex = 13,
    AutoButtonColor = false,
}, eggDropFrame)
corner(eggDropBtn, 6)
local eggDropList = new("ScrollingFrame", {
    Size = UDim2.new(1, -8, 0, 150),
    Position = UDim2.fromOffset(4, 36),
    BackgroundColor3 = COL.bg,
    BorderSizePixel = 0,
    ScrollBarThickness = 4,
    CanvasSize = UDim2.new(0, 0, 0, 0),
    AutomaticCanvasSize = Enum.AutomaticSize.Y,
    Visible = false,
    ZIndex = 13,
}, eggDropFrame)
new("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, eggDropList)
new("UIPadding", { PaddingBottom = UDim.new(0, 6) }, eggDropList)
local eggPickLbl = infoLabel(hatchPage, "egg list: reading game data...", 30)
Bot.eggPickLbl = eggPickLbl
Bot.eggDropBtn = eggDropBtn
Bot.eggDropFrame = eggDropFrame
Bot.eggDropList = eggDropList
Bot.eggDropOpen = false
eggDropBtn.MouseButton1Click:Connect(function()
    if dead() then return end
    Bot.eggDropOpen = not Bot.eggDropOpen
    eggDropList.Visible = Bot.eggDropOpen
    eggDropFrame.Size = UDim2.new(1, -4, 0, Bot.eggDropOpen and 192 or 34)
end)
row(hatchPage, "Go to egg (off = hatch only when already at the egg)", CFG.HatchGoTo, function(v)
    CFG.HatchGoTo = v; Bot.saveSettings()
end)
row(hatchPage, "Fast hatch (fire blind, count only payload pets)", CFG.FastHatch, function(v)
    CFG.FastHatch = v; Bot.saveSettings()
end)
row(hatchPage, "Refused fast hatch backoff (2s/5s/15s/30s)", CFG.HatchFailBackoff, function(v)
    CFG.HatchFailBackoff = v; Bot.saveSettings()
end)
-- v160: hatch the same number the game's own Multi button uses. The
-- cap moves with buffs, so it is read live on every send.
row(hatchPage, "Hatch the game's Multi amount (off = use the field above)", CFG.HatchUseCap, function(v)
    CFG.HatchUseCap = v; Bot.saveSettings()
end)
-- v171: press the game's own Auto button at the egg. The game
-- then hatches by itself on its cooldown, so a missed script
-- send is covered. The script keeps its own sends as well.
row(hatchPage, "Turn on the game's Auto button at the egg (backup hatch)", CFG.HatchGameAuto, function(v)
    CFG.HatchGameAuto = v; Bot.saveSettings()
end)
Bot._capLbl = infoLabel(hatchPage, "game Multi amount: press READ MULTI AMOUNT", 18)
button(hatchPage, "READ MULTI AMOUNT", COL.btn, function()
    if dead() then return end
    local cap, why = Bot.multiCap()
    if cap then
        Bot._capLbl.Text = ("game Multi: x%d%s"):format(cap, CFG.HatchUseCap and "  (we send this)" or "  (the count field caps it)")
    else
        Bot._capLbl.Text = "game Multi: " .. tostring(why or "not readable")
    end
end)
field(hatchPage, "Time between hatches (fast mode, seconds)", CFG.HatchDelay, function(s)
    local n = tonumber(s)
    if n and n > 0 then CFG.HatchDelay = math.clamp(n, 0.05, 3) Bot.saveSettings() end
end)
field(hatchPage, "Eggs per hatch (only used when game Multi amount is off)", CFG.HatchCount, function(s)
    local n = tonumber(s)
    if n and n >= 1 then CFG.HatchCount = math.clamp(math.floor(n), 1, 99) Bot.saveSettings() end
end)
field(hatchPage, "Stand height above egg (studs)", CFG.HatchStand, function(s)
    local n = tonumber(s)
    if n then CFG.HatchStand = n Bot.saveSettings() end
end)
local eggLbl = infoLabel(hatchPage, "egg: scanning", 18)

-- v118 rifts (from reference): SCAN RIFTS reads Workspace.Rendered.Rifts,
-- best luck first; TELEPORT TO RIFT sends you 8 studs above the picked rift.
caption(hatchPage, "RIFTS (BEST LUCK FIRST)")
row(hatchPage, "Auto jump to rift (30s scan, lowest priority wins)", CFG.RiftAuto, function(v)
    CFG.RiftAuto = v; Bot.saveSettings()
end)
row(hatchPage, "Only when timer shows (clock gate)", CFG.RiftClockOn, function(v)
    CFG.RiftClockOn = v; Bot.saveSettings()
end)
caption(hatchPage, "RIFT PRIORITY (tap a row to cycle: 1 > 2 > 3 > off)")
Bot._riftLbl = infoLabel(hatchPage, "Press SCAN RIFTS.", 18)
Bot._riftDropFrame = card(hatchPage, 34)
Bot._riftDropBtn = new("TextButton", {
    Size = UDim2.new(1, -8, 0, 30),
    Position = UDim2.fromOffset(4, 2),
    BackgroundColor3 = COL.btn,
    Text = "Rift: scan first   v",
    TextColor3 = COL.text,
    Font = Enum.Font.GothamBold,
    TextSize = 12,
    BorderSizePixel = 0,
    ZIndex = 13,
    AutoButtonColor = false,
}, Bot._riftDropFrame)
corner(Bot._riftDropBtn, 6)
Bot._riftDropList = new("ScrollingFrame", {
    Size = UDim2.new(1, -8, 0, 150),
    Position = UDim2.fromOffset(4, 36),
    BackgroundColor3 = COL.bg,
    BorderSizePixel = 0,
    ScrollBarThickness = 4,
    CanvasSize = UDim2.new(0, 0, 0, 0),
    AutomaticCanvasSize = Enum.AutomaticSize.Y,
    Visible = false,
    ZIndex = 13,
}, Bot._riftDropFrame)
new("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, Bot._riftDropList)
new("UIPadding", { PaddingBottom = UDim.new(0, 6) }, Bot._riftDropList)
Bot._riftDropOpen = false
Bot._riftList = {}
Bot._riftPicked = nil
Bot._riftDropBtn.MouseButton1Click:Connect(function()
    if dead() then return end
    Bot._riftDropOpen = not Bot._riftDropOpen
    Bot._riftDropList.Visible = Bot._riftDropOpen
    Bot._riftDropFrame.Size = UDim2.new(1, -4, 0, Bot._riftDropOpen and 192 or 34)
end)
Bot._riftPrioStateLbl = infoLabel(hatchPage, "rift priority: press SCAN RIFTS", 18)
Bot._riftScanBtn = button(hatchPage, "SCAN RIFTS", COL.btn, function()
    if dead() then return end
    if Bot.riftScan then pcall(Bot.riftScan) end
end)
-- v119 priority rows live here (Bot.* only, no new chunk locals).
Bot._riftPrioHost = new("ScrollingFrame", {
    Size = UDim2.new(1, -4, 0, 132),
    BackgroundTransparency = 1,
    BorderSizePixel = 0,
    ScrollBarThickness = 4,
    CanvasSize = UDim2.new(0, 0, 0, 0),
    AutomaticCanvasSize = Enum.AutomaticSize.Y,
    ZIndex = 11,
}, hatchPage)
new("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, Bot._riftPrioHost)
Bot._riftGoBtn = button(hatchPage, "TELEPORT TO RIFT", COL.good, function()
    if dead() then return end
    task.spawn(function()
        if Bot.riftGo then pcall(Bot.riftGo, Bot._riftPicked) end
    end)
end)
spacer(hatchPage, 4)

-- Rewards
addTab("Rewards")
local rewPage = Tab.Rewards.page
prizeToggle = row(rewPage, "Auto claim Prizes", CFG.AutoPrizes, function(v) CFG.AutoPrizes = v; Bot.saveSettings() end)
milesToggle = row(rewPage, "Auto claim Milestones", CFG.AutoMiles, function(v) CFG.AutoMiles = v; Bot.saveSettings() end)
dailyToggle = row(rewPage, "Auto claim Daily gift + free wheel spin", CFG.AutoDaily, function(v) CFG.AutoDaily = v; Bot.saveSettings() end)
playToggle = row(rewPage, "Auto claim Playtime gifts", CFG.AutoPlay, function(v) CFG.AutoPlay = v; Bot.saveSettings() end)
Bot.rwIndexToggle = row(rewPage, "Auto claim Egg index rewards", CFG.AutoIndex, function(v) CFG.AutoIndex = v; Bot.saveSettings() end)
Bot.rwGuildToggle = row(rewPage, "Auto claim Guild rewards (Guild + Global)", CFG.AutoGuild, function(v) CFG.AutoGuild = v; Bot.saveSettings() end)
Bot.rwGenieToggle = row(rewPage, "Auto Gem Genie quests (StartGenieQuest, before egg hatching)", CFG.AutoGenie, function(v) CFG.AutoGenie = v; Bot.saveSettings() end)
spacer(rewPage, 2)
caption(rewPage, "PRIZES")
local prizeLbl = infoLabel(rewPage, "prizes: reading data", 32)
caption(rewPage, "MILESTONES")
local milesLbl = infoLabel(rewPage, "milestones: reading data", 46)
caption(rewPage, "DAILY + PLAYTIME")
local dailyLbl = infoLabel(rewPage, "daily: reading data", 48)
caption(rewPage, "GEM GENIE")
Bot.rwGenieLbl = infoLabel(rewPage, "genie: reading quest", 34)
caption(rewPage, "EGG INDEX + GUILD")
Bot.rwIndexLbl = infoLabel(rewPage, "egg index: reading data", 34)
Bot.rwGuildLbl = infoLabel(rewPage, "guild: reading data", 34)
rewardNowBtn = button(rewPage, "CHECK REWARDS NOW", COL.btn, function()
    if Rw.check then Rw.check() end
end)

-- Pass
addTab("Pass")
local passPage = Tab.Pass.page
passToggle = row(passPage, "Auto claim pass rewards", CFG.AutoPass, function(v) CFG.AutoPass = v; Bot.saveSettings() end)
chalToggle = row(passPage, "Auto do hourly/daily challenges", CFG.AutoChal, function(v) CFG.AutoChal = v; Bot.saveSettings() end)
spacer(passPage, 2)
caption(passPage, "PASS")
local passLbl = infoLabel(passPage, "pass: reading data", 18)
caption(passPage, "CHALLENGES (live list)")
local chalLbl = infoLabel(passPage, "challenges: reading data", 64)
local passNowBtn = button(passPage, "CHECK PASS NOW", COL.btn, function() end)
local chalDumpBtn = button(passPage, "DUMP CHALLENGE LABELS TO LOG", COL.btn, function()
    if dead() then return end
    pcall(Bot.chalDump)
end)

--------------------------------------------------------------------- chests tab
-- World chests (cooldown, free when ready) under one master toggle.
-- Peppermint is a Christmas-event chest, so it sits under its own EVENT
-- header here, kept apart from the always-on world chests. Key chests
-- need a stored key each; the counts start at 0 (never spend) - the user
-- raises them when they want keys spent. The bot also checks the fresh
-- key count in LocalData before any send and never sends at zero.
addTab("Chests")
local chestPage = Tab.Chests.page
chestToggle = row(chestPage, "Auto claim all chests", CFG.AutoChests, function(v) CFG.AutoChests = v; Bot.saveSettings() end)
caption(chestPage, "AUTO OBBY (SEVEN SEAS - USES OBBY KEYS)")
obbyToggle = row(chestPage, "Auto run obbies (StartObby, CompleteObby, chest)", CFG.AutoObby, function(v) CFG.AutoObby = v; Bot.saveSettings() end)
row(chestPage, "Easy obby", CFG.ObbyEasy, function(v) CFG.ObbyEasy = v; Bot.saveSettings() end)
row(chestPage, "Medium obby", CFG.ObbyMedium, function(v) CFG.ObbyMedium = v; Bot.saveSettings() end)
row(chestPage, "Hard obby", CFG.ObbyHard, function(v) CFG.ObbyHard = v; Bot.saveSettings() end)
Bot.obbyLbl = infoLabel(chestPage, "obby: idle", 18)
caption(chestPage, "WORLD CHESTS")
local chestWorldLbl = infoLabel(chestPage, "world chests: reading data", 62)
caption(chestPage, "RIFT + KEY CHESTS (need keys)")
local chestKeyLbl = infoLabel(chestPage, "key chests: reading data", 92)
caption(chestPage, "EVENT - CHRISTMAS")
pepToggle = row(chestPage, "Auto claim Peppermint chest", CFG.AutoPeppermint, function(v) CFG.AutoPeppermint = v; Bot.saveSettings() end)
local chestPepLbl = infoLabel(chestPage, "peppermint: reading data", 18)
spacer(chestPage, 2)
caption(chestPage, "KEYS TO SPEND (0 = never)")
keyNoLimitToggle = row(chestPage, "No limit (ignore caps, spend any keys)", CFG.KeyNoLimit, function(v) CFG.KeyNoLimit = v; Bot.saveSettings() end)
chestFastToggle = row(chestPage, "Fast open rift chests (burst keys)", CFG.ChestFast, function(v) CFG.ChestFast = v; Bot.saveSettings() end)
field(chestPage, "Golden keys", CFG.KeyGolden, function(s) local n = tonumber(s); if n then CFG.KeyGolden = math.clamp(math.floor(n), 0, 999); Bot.saveSettings() end end)
field(chestPage, "Royal keys", CFG.KeyRoyal, function(s) local n = tonumber(s); if n then CFG.KeyRoyal = math.clamp(math.floor(n), 0, 999); Bot.saveSettings() end end)
field(chestPage, "Super keys", CFG.KeySuper, function(s) local n = tonumber(s); if n then CFG.KeySuper = math.clamp(math.floor(n), 0, 999); Bot.saveSettings() end end)
field(chestPage, "Dice keys", CFG.KeyDice, function(s) local n = tonumber(s); if n then CFG.KeyDice = math.clamp(math.floor(n), 0, 999); Bot.saveSettings() end end)
field(chestPage, "Season keys", CFG.KeySeason, function(s) local n = tonumber(s); if n then CFG.KeySeason = math.clamp(math.floor(n), 0, 999); Bot.saveSettings() end end)
field(chestPage, "Easy obby keys", CFG.KeyObbyEasy, function(s) local n = tonumber(s); if n then CFG.KeyObbyEasy = math.clamp(math.floor(n), 0, 999); Bot.saveSettings() end end)
field(chestPage, "Medium obby keys", CFG.KeyObbyMedium, function(s) local n = tonumber(s); if n then CFG.KeyObbyMedium = math.clamp(math.floor(n), 0, 999); Bot.saveSettings() end end)
field(chestPage, "Hard obby keys", CFG.KeyObbyHard, function(s) local n = tonumber(s); if n then CFG.KeyObbyHard = math.clamp(math.floor(n), 0, 999); Bot.saveSettings() end end)
spacer(chestPage, 2)
caption(chestPage, "STOCK UP THEN DRAIN (hold to this many, then drain to 0; 0 = off)")
field(chestPage, "Golden stock trigger", CFG.StoreGolden, function(s) local n = tonumber(s); if n then CFG.StoreGolden = math.clamp(math.floor(n), 0, 999); Bot.saveSettings() end end)
field(chestPage, "Royal stock trigger", CFG.StoreRoyal, function(s) local n = tonumber(s); if n then CFG.StoreRoyal = math.clamp(math.floor(n), 0, 999); Bot.saveSettings() end end)
field(chestPage, "Super stock trigger", CFG.StoreSuper, function(s) local n = tonumber(s); if n then CFG.StoreSuper = math.clamp(math.floor(n), 0, 999); Bot.saveSettings() end end)
field(chestPage, "Dice stock trigger", CFG.StoreDice, function(s) local n = tonumber(s); if n then CFG.StoreDice = math.clamp(math.floor(n), 0, 999); Bot.saveSettings() end end)
field(chestPage, "Season stock trigger", CFG.StoreSeason, function(s) local n = tonumber(s); if n then CFG.StoreSeason = math.clamp(math.floor(n), 0, 999); Bot.saveSettings() end end)
field(chestPage, "Easy obby stock trigger", CFG.StoreObbyEasy, function(s) local n = tonumber(s); if n then CFG.StoreObbyEasy = math.clamp(math.floor(n), 0, 999); Bot.saveSettings() end end)
field(chestPage, "Medium obby stock trigger", CFG.StoreObbyMedium, function(s) local n = tonumber(s); if n then CFG.StoreObbyMedium = math.clamp(math.floor(n), 0, 999); Bot.saveSettings() end end)
field(chestPage, "Hard obby stock trigger", CFG.StoreObbyHard, function(s) local n = tonumber(s); if n then CFG.StoreObbyHard = math.clamp(math.floor(n), 0, 999); Bot.saveSettings() end end)
chestNowBtn = button(chestPage, "CHECK CHESTS NOW", COL.btn, function()
    if dead() then return end
    Bot.chestCheck()
end)
local _chestSeed = pcall(function() if Bot.chestLine then Bot.chestLine() end end)

--------------------------------------------------------------------- shops tab
-- v152: world shops and the gum shop. One pass a minute, the same
-- interval the reference uses, so a restock is bought on the next tick.
addTab("Shops")
Bot.shopPage = Tab.Shops.page
local shopPage = Bot.shopPage
Bot.shopToggle = row(shopPage, "Auto buy in shops", CFG.AutoShops, function(v) CFG.AutoShops = v; Bot.saveSettings() end)
caption(shopPage, "GUM SHOP")
Bot.gumToggle = row(shopPage, "Auto buy gum flavors", CFG.BuyGum, function(v) CFG.BuyGum = v; Bot.saveSettings() end)
Bot.storageToggle = row(shopPage, "Auto buy gum storage", CFG.BuyStorage, function(v) CFG.BuyStorage = v; Bot.saveSettings() end)
caption(shopPage, "WORLD SHOPS")
Bot.shopRowDefs = {
    { "BuyBlack", "Blackmarket" }, { "BuyAlien", "Alien Shop" },
    { "BuyDice", "Dice Merchant" }, { "BuyMerchant", "Traveling Merchant" },
    { "BuyShadow", "Shadow Shop" }, { "BuyIce", "Ice Palace Shop" },
    { "BuyCandy", "Candy Cane Shop" }, { "BuyPresent", "Present Shop" },
}
for _, d in ipairs(Bot.shopRowDefs) do
    local key = d[1]
    row(shopPage, d[2], CFG[key], function(v) CFG[key] = v; Bot.saveSettings() end)
end
-- v157: the defs table is built here now, before the UI reads it.
-- The shop logic further down uses local SHOP_DEFS = Bot.shopDefs.
Bot.shopDefs = {
    { key = "BuyBlack",    id = "darkmarket-shop",    label = "Blackmarket",        stock = 10 },
    { key = "BuyAlien",    id = "alien-shop",         label = "Alien Shop",         stock = 8 },
    { key = "BuyDice",     id = "dice-shop",          label = "Dice Merchant",      stock = 8 },
    { key = "BuyMerchant", id = "traveling-merchant", label = "Traveling Merchant", stock = 12 },
    { key = "BuyShadow",   id = "shadow-shop",        label = "Shadow Shop",        stock = 17 },
    { key = "BuyIce",      id = "icepalace-shop",     label = "Ice Palace Shop",    stock = 15 },
    { key = "BuyCandy",    id = "xmas26-shop",        label = "Candy Cane Shop",    stock = 12 },
    { key = "BuyPresent",  id = "xmasgift-shop",      label = "Present Shop",       stock = 14 },
}
caption(shopPage, "SLOTS PER SHOP (empty = default, then all)")
field(shopPage, "Default slots (all shops)", CFG.ShopPicks, function(s)
    CFG.ShopPicks = tostring(s or ""):sub(1, 80)
    Bot.saveSettings()
end)
for _, def in ipairs(Bot.shopDefs) do
    field(shopPage, def.label .. " slots", (type(CFG.ShopPickBy) == "table" and CFG.ShopPickBy[def.id]) or "", function(s)
        CFG.ShopPickBy = type(CFG.ShopPickBy) == "table" and CFG.ShopPickBy or {}
        CFG.ShopPickBy[def.id] = tostring(s or ""):sub(1, 80)
        Bot.saveSettings()
    end)
end
caption(shopPage, "STATE")
Bot.shopLbl = infoLabel(shopPage, "shops: reading", 60)
shopNowBtn = button(shopPage, "CHECK SHOPS NOW", COL.btn, function()
    if dead() then return end
    pcall(Bot.shopCheck)
end)
spacer(shopPage, 2)
caption(shopPage, "NOTES")
infoLabel(shopPage, "v154: each shop uses its own slot count from the shop data, its own slot list, and the default list when its own is empty. With no picks the pass sends Buy all once, then Buy once per slot only if stock and wallet did not move. Bought slots and slots you cannot afford are skipped. One pass a minute.", 100)

--------------------------------------------------------------------- minigames tab
-- v156: World 2 only. The board game sits under the minigames in the
-- same tab, like the reference's two channels under Minigame Paradise.
addTab("Minigames")
Bot.miniPage = Tab.Minigames.page
caption(Bot.miniPage, "MINIGAMES (World 2 - Minigame Paradise)")
row(Bot.miniPage, "Auto climb difficulties", CFG.MiniAuto, function(v)
    CFG.MiniAuto = v
    Bot.saveSettings()
end)
field(Bot.miniPage, "Fixed difficulty (only if auto climb is off: Easy / Medium / Hard / Insane)", CFG.MiniDiff, function(s)
    local v = tostring(s or ""):sub(1, 30)
    for _, okd in ipairs({ "Easy", "Medium", "Hard", "Insane" }) do
        if v:lower() == okd:lower() then CFG.MiniDiff = okd end
    end
    Bot.saveSettings()
end)
row(Bot.miniPage, "Auto Hyper Darts", CFG.AutoDarts, function(v) CFG.AutoDarts = v; Bot.saveSettings() end)
row(Bot.miniPage, "Auto Robot Claw", CFG.AutoClaw, function(v) CFG.AutoClaw = v; Bot.saveSettings() end)
row(Bot.miniPage, "Auto Cart Escape", CFG.AutoCart, function(v) CFG.AutoCart = v; Bot.saveSettings() end)
row(Bot.miniPage, "Auto Pet Match", CFG.AutoMatch, function(v) CFG.AutoMatch = v; Bot.saveSettings() end)
row(Bot.miniPage, "Use Super Tickets to replay", CFG.AutoSuperTicket, function(v)
    CFG.AutoSuperTicket = v
    Bot.saveSettings()
end)
Bot.miniLbl = infoLabel(Bot.miniPage, "minigames: not tried", 34)
Bot.miniProgLbl = infoLabel(Bot.miniPage, "next difficulty: reading", 34)
Bot.miniResetBtn = button(Bot.miniPage, "RESET AUTO DIFFICULTIES TO EASY", COL.btn, function()
    if dead() then return end
    for _, k in ipairs({ "AutoDarts", "AutoClaw", "AutoCart", "AutoMatch" }) do CFG.MiniNext[k] = "Easy" end
    Bot.saveSettings()
    if Bot.miniProgUpdate then pcall(Bot.miniProgUpdate) end
end)
Bot.miniNowBtn = button(Bot.miniPage, "RUN MINIGAMES NOW", COL.btn, function()
    if dead() then return end
    pcall(Bot.miniCheck)
end)
spacer(Bot.miniPage, 2)
caption(Bot.miniPage, "BOARD GAME (World 2 board)")
field(Bot.miniPage, "Dice (Dice / Giant Dice / Golden Dice)", CFG.DiceType, function(s)
    CFG.DiceType = tostring(s or "Dice"):sub(1, 30)
    Bot.saveSettings()
end)
row(Bot.miniPage, "Auto roll", CFG.AutoDice, function(v)
    CFG.AutoDice = v
    Bot.saveSettings()
end)
Bot.diceLbl = infoLabel(Bot.miniPage, "board game: not tried", 34)
Bot.diceNowBtn = button(Bot.miniPage, "ROLL DICE NOW", COL.btn, function()
    if dead() then return end
    pcall(Bot.rollDice, true)
end)
spacer(Bot.miniPage, 2)
infoLabel(Bot.miniPage, "v197: each game unlocks Easy, then Medium, then Hard, then Insane, one finish each. Auto climb (default ON) uses the next unfinished difficulty per game (saved in settings) and moves up after a sent start+finish. Turn it off to send the fixed difficulty. Remotes: StartMinigame(game, difficulty), then FinishMinigame() 1.5 s later; with Super Tickets on, SkipMinigameCooldown(game) spends one to clear the cooldown. One game every 15 s, round-robin over the games on. RollDice goes through InvokeServer every 15 s. The game's own board is the only proof.", 150)

--------------------------------------------------------------------- mastery tab
-- v83: auto mastery. The remote takes one tree name (spy proof), so
-- the plan only names trees and target levels; the server charges the
-- next level's own cost from Shared.Data.Mastery. Nothing is sent while
-- Data.MasteryLevels is missing (mastery unlocks near Outer Space).
addTab("Mastery")
Bot.masteryToggle = row(Tab.Mastery.page, "Auto buy mastery (Pets first, then Buffs)", CFG.Mastery, function(v)
    CFG.Mastery = v
    Bot.mastery.at = 0
    Bot.saveSettings()
end)
spacer(Tab.Mastery.page, 2)
caption(Tab.Mastery.page, "PLAN - DEFAULT PATH")
Bot.masteryLbl = infoLabel(Tab.Mastery.page, "mastery: reading data", 62)
field(Tab.Mastery.page, "Keep coins (reserve)", CFG.MasteryKeepCoins, function(s)
    local n = tonumber(s)
    if n then CFG.MasteryKeepCoins = math.max(0, math.floor(n)) Bot.saveSettings() end
end)
field(Tab.Mastery.page, "Keep gems (reserve)", CFG.MasteryKeepGems, function(s)
    local n = tonumber(s)
    if n then CFG.MasteryKeepGems = math.max(0, math.floor(n)) Bot.saveSettings() end
end)
Bot.masteryNowBtn = button(Tab.Mastery.page, "BUY NEXT NOW", COL.btn, function()
    if dead() then return end
    Bot.mastery.at = 0
    local okM, errM = pcall(Bot.masteryTick)
    if not okM then log("mastery now error: " .. tostring(errM):sub(1, 140)) end
    if Bot.masteryLbl then Bot.masteryLbl.Text = Bot.masteryStatus() end
end)
Bot.masteryPlanBtn = button(Tab.Mastery.page, "SHOW PLAN IN LOG", COL.btn, function()
    if dead() then return end
    pcall(Bot.masteryLogTrees)
    log("mastery plan: " .. Bot.masteryPlanText())
    log("mastery state: " .. tostring(Bot.mastery.note))
end)

--------------------------------------------------------------------- teams tab (v194)
-- Pet teams: one dropdown per place. The game's TeamEquipped data says
-- which team is on; EquipTeam(n) is the spy-confirmed remote. The list
-- size comes from d.Teams when readable, else from the Pets Mastery
-- levels (wiki: Teams I lvl 7, Teams II lvl 13 (+2), Teams III lvl 16
-- (+3), Teams IV lvl 17 (+4); base 2 teams).
addTab("Teams")
Bot.teamPage = Tab.Teams.page
caption(Bot.teamPage, "AUTO PET TEAMS (EquipTeam)")
Bot.teamAutoToggle = row(Bot.teamPage, "Auto equip teams for the current place", CFG.AutoTeams, function(v)
    CFG.AutoTeams = v
    Bot.saveSettings()
end)
caption(Bot.teamPage, "TEAM FOR EACH PLACE (DROPDOWN)")
Bot.teamDrops = {}
Bot.teamDropMake = function(parent, text, cfgKey)
    local f = card(parent, 34)
    new("TextLabel", {
        Size = UDim2.new(1, -150, 1, 0),
        Position = UDim2.fromOffset(10, 0),
        BackgroundTransparency = 1,
        Text = text,
        TextColor3 = COL.text,
        Font = Enum.Font.Gotham,
        TextSize = 12,
        TextXAlignment = Enum.TextXAlignment.Left,
        ZIndex = 12,
    }, f)
    local btn = new("TextButton", {
        Size = UDim2.fromOffset(120, 24),
        Position = UDim2.new(1, -128, 0.5, -12),
        BackgroundColor3 = COL.btn,
        Text = tostring(CFG[cfgKey] or "Off") .. "  v",
        TextColor3 = COL.text,
        Font = Enum.Font.GothamBold,
        TextSize = 12,
        BorderSizePixel = 0,
        ZIndex = 13,
        AutoButtonColor = false,
    }, f)
    corner(btn, 5)
    local list = new("ScrollingFrame", {
        Size = UDim2.new(1, -8, 0, 0),
        Position = UDim2.fromOffset(4, 36),
        BackgroundColor3 = COL.bg,
        BorderSizePixel = 0,
        ScrollBarThickness = 4,
        CanvasSize = UDim2.new(0, 0, 0, 0),
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        Visible = false,
        ZIndex = 13,
    }, f)
    new("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, list)
    new("UIPadding", { PaddingBottom = UDim.new(0, 6) }, list)
    local dr = { frame = f, btn = btn, list = list, key = cfgKey, text = text, open = false, sig = nil }
    btn.MouseButton1Click:Connect(function()
        if dead() then return end
        for _, o in ipairs(Bot.teamDrops) do
            if o ~= dr and o.open then
                o.open = false
                o.list.Visible = false
                o.frame.Size = UDim2.new(1, -4, 0, 34)
            end
        end
        dr.open = not dr.open
        dr.sig = nil
        list.Visible = dr.open
        f.Size = UDim2.new(1, -4, 0, 34)
        if dr.open and Bot.teamDropRefresh then pcall(Bot.teamDropRefresh) end
    end)
    Bot.teamDrops[#Bot.teamDrops + 1] = dr
end
Bot.teamDropRefresh = function()
    local max = 0
    if Bot.teamMax then
        local okM, m = pcall(Bot.teamMax)
        if okM and type(m) == "number" then max = m end
    end
    for _, dr in ipairs(Bot.teamDrops or {}) do
        local cur = tostring(CFG[dr.key] or "Off")
        dr.btn.Text = cur .. (dr.open and "  ^" or "  v")
        if dr.open then
            local opts = { "Off" }
            for i = 1, math.max(max, 1) do opts[#opts + 1] = "Team " .. i end
            local have = false
            for _, o in ipairs(opts) do if o == cur then have = true break end end
            if not have and cur ~= "Off" then table.insert(opts, 2, cur) end
            local sig = table.concat(opts, "|")
            if dr.sig ~= sig then
                dr.sig = sig
                for _, c in ipairs(dr.list:GetChildren()) do c:Destroy() end
                new("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, dr.list)
                new("UIPadding", { PaddingBottom = UDim.new(0, 6) }, dr.list)
                for _, o in ipairs(opts) do
                    local opt = o
                    local b = new("TextButton", {
                        Size = UDim2.new(1, -6, 0, 24),
                        BackgroundColor3 = COL.panel,
                        Text = "  " .. opt,
                        TextColor3 = COL.text,
                        Font = Enum.Font.Gotham,
                        TextSize = 12,
                        TextXAlignment = Enum.TextXAlignment.Left,
                        BorderSizePixel = 0,
                        ZIndex = 14,
                        AutoButtonColor = false,
                    }, dr.list)
                    corner(b, 5)
                    b.MouseButton1Click:Connect(function()
                        if dead() then return end
                        CFG[dr.key] = opt
                        Bot.saveSettings()
                        dr.open = false
                        dr.sig = nil
                        dr.list.Visible = false
                        dr.frame.Size = UDim2.new(1, -4, 0, 34)
                        dr.btn.Text = opt .. "  v"
                        log(("teams: %s = %s"):format(dr.text, opt))
                        Bot.teamDropRefresh()
                    end)
                end
            end
            local rows = math.min(#opts, 6)
            dr.list.Size = UDim2.new(1, -8, 0, rows * 28 + 8)
            dr.frame.Size = UDim2.new(1, -4, 0, 34 + rows * 28 + 14)
        else
            dr.frame.Size = UDim2.new(1, -4, 0, 34)
        end
    end
end
Bot.teamDropMake(Bot.teamPage, "Hatching team (while hatching eggs)", "TeamHatch")
Bot.teamDropMake(Bot.teamPage, "World 1 team (The Overworld)", "TeamWorld1")
Bot.teamDropMake(Bot.teamPage, "World 2 team (Minigame Paradise)", "TeamWorld2")
Bot.teamDropMake(Bot.teamPage, "World 3 team (Seven Seas)", "TeamWorld3")
Bot.teamDropMake(Bot.teamPage, "Candycane team (Christmas event)", "TeamCandy")
Bot.teamDropMake(Bot.teamPage, "Ice shard team (Ice Palace)", "TeamIce")
Bot.teamLbl = infoLabel(Bot.teamPage, "teams: reading data", 60)
Bot.teamNowBtn = button(Bot.teamPage, "EQUIP TEAM FOR THIS PLACE NOW", COL.btn, function()
    if dead() then return end
    local ok = false
    if Bot.teamTick then ok = Bot.teamTick(true) end
    if Bot.teamRefresh then pcall(Bot.teamRefresh) end
    setFooter(ok and "team equip sent" or "no team picked for this place")
end)
spacer(Bot.teamPage, 2)
infoLabel(Bot.teamPage, "v196: Pet teams via EquipTeam(n), n = team number in the game menu (spy: EquipTeam 3 -> TeamEquipped 3). List size: live d.Teams count, else Pets Mastery: level 7 = 2 teams, 13 = +2, 16 = +3, 17 = +4. Hatching team goes on before every hatch and wins for 8 s after. Ticket Chest, minigames and dice use World 2 team and hold it 20 s. Other places pick by where you stand: near Ice Palace = ice shard, near Christmas26 Spawn = candycane, else WorldUtil world (Minigame Paradise = world 2, Seven Seas = world 3, all other = world 1).", 140)

-- Shrines (v88)
addTab("Shrine")
local shrinePage = Tab.Shrine.page
caption(shrinePage, "BUBBLE SHRINE")
field(shrinePage, "Potion (name + level, e.g. Lucky V)", CFG.ShrinePotion, function(t)
    CFG.ShrinePotion = t:gsub("%s+$", "")
end)
field(shrinePage, "Amount per donation (1-400)", CFG.ShrineAmount, function(t)
    local n = tonumber(t)
    if n then CFG.ShrineAmount = math.clamp(math.floor(n), 1, 400) end
end)
shrineBubbleLbl = infoLabel(shrinePage, "bubble shrine: not tried", 28)
shrineBubbleToggle = row(shrinePage, "Auto donate (every 4 h)", CFG.AutoShrineBubble, function(v)
    CFG.AutoShrineBubble = v; Bot.saveSettings()
end)
shrineBubbleBtn = button(shrinePage, "DONATE BUBBLE SHRINE NOW", COL.btn, function()
    pcall(Bot.shrineDonate, "bubble", true)
end)
caption(shrinePage, "ICE PALACE SHRINE")
field(shrinePage, "Potion (name + level, e.g. Lucky V)", CFG.ShrinePotionIce, function(t)
    CFG.ShrinePotionIce = t:gsub("%s+$", "")
end)
field(shrinePage, "Amount per donation (1-400)", CFG.ShrineAmountIce, function(t)
    local n = tonumber(t)
    if n then CFG.ShrineAmountIce = math.clamp(math.floor(n), 1, 400) end
end)
shrineIceLbl = infoLabel(shrinePage, "ice shrine: not tried", 28)
shrineIceToggle = row(shrinePage, "Auto donate (every 4 h)", CFG.AutoShrineIce, function(v)
    CFG.AutoShrineIce = v; Bot.saveSettings()
end)
shrineIceBtn = button(shrinePage, "DONATE ICE SHRINE NOW", COL.btn, function()
    pcall(Bot.shrineDonate, "ice", true)
end)
caption(shrinePage, "DREAMER SHRINE")
field(shrinePage, "Dream Shards per donation", CFG.DreamerAmount, function(t)
    local n = tonumber(t)
    if n then CFG.DreamerAmount = math.clamp(math.floor(n), 1, 100000) end
end)
local shrineDreamerLbl = infoLabel(shrinePage, "dreamer shrine: not tried", 28)
shrineDreamerToggle = row(shrinePage, "Auto donate (once a day, checked every 60 s)", CFG.AutoDreamer, function(v)
    CFG.AutoDreamer = v; Bot.saveSettings()
end)
shrineDreamerBtn = button(shrinePage, "DONATE DREAM SHARDS NOW", COL.btn, function()
    pcall(Bot.shrineDreamer, true)
end)
caption(shrinePage, "SHRINE BUFF REROLL")
field(shrinePage, "Buff you want (empty = reroll without a stop)", CFG.ShrineTarget, function(t)
    CFG.ShrineTarget = t:gsub("%s+$", "")
end)
local shrineRerollLbl = infoLabel(shrinePage, "reroll: not tried", 28)
shrineRerollToggle = row(shrinePage, "Auto reroll with Shrine Tickets", CFG.AutoShrineReroll, function(v)
    CFG.AutoShrineReroll = v; Bot.saveSettings()
end)
shrineRerollBtn = button(shrinePage, "PRESS REROLL NOW", COL.btn, function()
    pcall(Bot.shrineReroll, true)
end)
Bot.shrineLbls = { bubble = shrineBubbleLbl, ice = shrineIceLbl, dreamer = shrineDreamerLbl, reroll = shrineRerollLbl }

--------------------------------------------------------------------- inventory tab
-- Bag items. Studio source pins the paths (v76):
-- Shared.Data.Powerups.Type is "Egg" or "Gift" (a box/present).
-- Egg: HatchPowerupEgg(<item>, min(12, count)), gated by the
--      LocalPlayer attribute NextEggOpenAt.
-- Box: UseGift(<item>, min(count, 50)) (Constants.MaxSpawnableLimit).
--      The box drops Gift models in workspace.Rendered.Gifts; a
--      player hits a gift 8 times and the client sends
--      ClaimGift(<gift name>). PhysicalItem.Gift.
addTab("Inventory")
local invPage = Tab.Inventory.page
invBoxesToggle = row(invPage, "Auto open all boxes", CFG.AutoBoxes, function(v) CFG.AutoBoxes = v; Bot.saveSettings() end)
invGiftWalkToggle = row(invPage, "Gift taps need no walk (hit far gifts first)", CFG.GiftAnywhere, function(v) CFG.GiftAnywhere = v; Bot.saveSettings() end)
invEggsToggle = row(invPage, "Auto open all eggs", CFG.AutoEggItems, function(v) CFG.AutoEggItems = v; Bot.saveSettings() end)
invFragToggle = row(invPage, "Auto use fragments (when count > 0)", CFG.AutoFragments, function(v) CFG.AutoFragments = v; Bot.saveSettings() end)
caption(invPage, "BAG")
local invLbl = infoLabel(invPage, "inventory: reading data", 104)
invNowBtn = button(invPage, "CHECK INVENTORY NOW", COL.btn, function()
    if dead() then return end
    Bot.invCheck()
end)

-- Potions (v117, reference Clauded). Picks are display names.
-- Roman numbers are the potion level, like in your inventory.
-- Counts and the drink proof live near Bot.invLine below.
addTab("Potions")
caption(Tab.Potions.page, "PICK POTIONS TO DRINK")
Bot._potionLbl = infoLabel(Tab.Potions.page, "potions: reading data", 104)
Bot._potionRows = {}
Bot._potionRebuildRows = function()
    for _, r in ipairs(Bot._potionRows) do pcall(function() r.frame:Destroy() end) end
    Bot._potionRows = {}
    if not Bot.POTION_NAMES then return end
    for _, disp in ipairs(Bot.POTION_NAMES) do
        local want = CFG.Potions and CFG.Potions[disp] == true
        local t = row(Tab.Potions.page, disp, want, function(v)
            if not CFG.Potions then CFG.Potions = {} end
            CFG.Potions[disp] = v
            Bot.saveSettings()
        end)
        Bot._potionRows[#Bot._potionRows + 1] = t
    end
end
Bot._potionRefreshLbl = function()
    if not Bot._potionLbl then return end
    local nOwn, nPick = 0, 0
    if CFG.Potions then for _, v in pairs(CFG.Potions) do if v then nPick += 1 end end end
    -- owned total is filled by Bot.potionLine once it exists (v117).
    local txt = ("picked: %d\nauto: %s every %d min\namount each: %d"):format(
        nPick, CFG.AutoPotions and "ON" or "OFF", CFG.PotionEveryMin or 120, CFG.PotionAmount or 1)
    if Bot.potionLine then
        local okL, extra = pcall(Bot.potionLine)
        if okL and type(extra) == "string" and extra ~= "" then txt = txt .. "\n" .. extra end
    end
    Bot._potionLbl.Text = txt
end
Bot._potionRebuildRows()
row(Tab.Potions.page, "Auto drink (every N min)", CFG.AutoPotions, function(v)
    CFG.AutoPotions = v
    Bot.saveSettings()
    Bot._potionRefreshLbl()
end)
field(Tab.Potions.page, "How many of each (1-1000)", CFG.PotionAmount, function(t)
    local n = tonumber(t)
    if n then CFG.PotionAmount = math.clamp(math.floor(n), 1, 1000) end
    Bot.saveSettings()
    Bot._potionRefreshLbl()
end)
field(Tab.Potions.page, "Drink every N minutes (1-1440)", CFG.PotionEveryMin, function(t)
    local n = tonumber(t)
    if n then CFG.PotionEveryMin = math.clamp(math.floor(n), 1, 1440) end
    Bot.saveSettings()
    Bot._potionRefreshLbl()
end)
button(Tab.Potions.page, "DRINK NOW", COL.btn, function()
    if dead() then return end
    task.spawn(function()
        local okD, errD = pcall(Bot.drinkPotions, true)
        if not okD then log("drink now failed: " .. tostring(errD)) end
        Bot._potionRefreshLbl()
    end)
end)
button(Tab.Potions.page, "CHECK POTIONS NOW", COL.btn, function()
    if dead() then return end
    pcall(Bot._potionRefreshLbl)
    if Bot.potionCheck then Bot.potionCheck() end
end)
Bot._potionRefreshLbl()

-- Webhook
addTab("Webhook")
local webPage = Tab.Webhook.page
field(webPage, "Discord webhook URL", CFG.WebhookURL, function(s)
    CFG.WebhookURL = s:gsub("%s+$", "")
    local okSave = Bot.saveSettings()
    if okSave then
        setFooter("url saved", true)
    else
        setFooter("url save FAILED (file write denied)", false)
        log("url save FAILED (file write denied) - check the executor file folder")
    end
end)
caption(webPage, "RARITIES TO SEND")
local rarityRow = new("Frame", {
    Size = UDim2.new(1, -4, 0, 92),
    BackgroundColor3 = COL.panel,
    BorderSizePixel = 0,
    ZIndex = 11,
}, webPage)
corner(rarityRow, 6)
local function refreshRarityStyle()
    for _, b in ipairs(rarityRow:GetChildren()) do
        if b:IsA("TextButton") then
            local on = CFG.Rarities[b.Name] == true
            b.BackgroundColor3 = on and COL.accent or COL.btn
            b.TextColor3 = on and Color3.new(0, 0, 0) or COL.dim
        end
    end
end
for i, r in ipairs(RARITY_ORDER) do
    local b = new("TextButton", {
        Name = r,
        Size = UDim2.new(0.5, -14, 0, 24),
        Position = UDim2.new((i - 1) % 2 * 0.5, 8, 0, 8 + math.floor((i - 1) / 2) * 28),
        BackgroundColor3 = COL.btn,
        Text = r,
        TextColor3 = COL.dim,
        Font = Enum.Font.GothamSemibold,
        TextSize = 11,
        BorderSizePixel = 0,
        ZIndex = 12,
    }, rarityRow)
    corner(b, 5)
    b.MouseButton1Click:Connect(function()
        if dead() then return end
        CFG.Rarities[r] = not (CFG.Rarities[r] == true)
        Bot.saveSettings()
        refreshRarityStyle()
    end)
end
refreshRarityStyle()
spacer(webPage, 2)
local webStatus = new("TextLabel", {
    Size = UDim2.new(1, -4, 0, 40),
    BackgroundTransparency = 1,
    Text = "queue 0",
    TextColor3 = COL.dim,
    Font = Enum.Font.Code,
    TextSize = 11,
    TextWrapped = true,
    TextYAlignment = Enum.TextYAlignment.Top,
    TextXAlignment = Enum.TextXAlignment.Left,
    ZIndex = 12,
}, webPage)
------------------------------------------------------------------ self-test
-- One read-only report for the user to paste back. Nothing here
-- sends a remote, moves the player, or changes a setting. The
-- egg travel check resolves the spawn and looks for the egg
-- model only. Safe to run any time.
-- Forward declarations: the self-test (line ~1860) sits before the
-- egg finder/list, teleport target and Pickups. Without these the
-- report body would read those names as globals (nil) - same bug
-- class as v104. Each real definition below assigns its own name.
local here, findEggByName, eggDefCost, eggLiveNames, eggLiveHas, eggIslandName, eggTeleportTarget, eggEventArea
local Pickups
local EggLive
local function stNum(n) local ok, t = pcall(function() return fmtNum(n) end) return ok and t or tostring(n) end
local function stCount(t) local n = 0 if type(t) == "table" then for _ in pairs(t) do n += 1 end end return n end
local function stFull(inst) local ok, t = pcall(function() return inst:GetFullName() end) return ok and t or "?" end
local function selfTestReport()
    local L = {}
    local function line(k, v) L[#L + 1] = ("%-22s %s"):format(k .. ":", tostring(v)) end
    L[#L + 1] = ("===== SELFTEST v%s | %s ====="):format(tostring(YEON_VERSION), os.date("%Y-%m-%d %H:%M:%S"))
    line("picked egg", CFG.EggName)
    L[#L + 1] = "----- hatch -----"
    line("hatch count", CFG.HatchCount)
    line("fast hatch", CFG.FastHatch)
    line("go to egg", CFG.HatchGoTo)
    line("hatch delay", CFG.HatchDelay)
    local live = eggLiveNames()
    line("live eggs", #live)
    line("picked in live", eggLiveHas(CFG.EggName) and "yes" or "NO")
    local def = type(EggLive.defs) == "table" and EggLive.defs[CFG.EggName] or nil
    if def then
        local amt, cur = eggDefCost(def)
        line("cost", amt and (("%s %s"):format(stNum(amt), cur or "Coins")) or "unknown (kept listed)")
        -- v108: the def's own fields name where this egg lives
        -- (the v107 report showed island "- / -" for Flaming Egg).
        local parts = {}
        for k, v in pairs(def) do
            if type(v) == "string" or type(v) == "number" or type(v) == "boolean" then
                parts[#parts + 1] = tostring(k) .. "=" .. tostring(v)
            end
        end
        table.sort(parts)
        line("egg def fields", #parts > 0 and table.concat(parts, " | "):sub(1, 700) or "none readable")
    else
        line("cost def", "egg not in game defs (kept as saved pick)")
    end
    local isl, w = eggIslandName(CFG.EggName)
    line("egg island/world", (isl or "-") .. " / " .. (w or "-"))
    -- v109: event eggs (Flaming Egg: Event=event-fireice in its
    -- game def) have no island. Show the event area the travel
    -- code resolved and the spawn it will send to, so the next
    -- report proves the travel target without a log hunt. All
    -- reads here are lookup-only; nothing moves or sends.
    local evPart = eggEventArea(CFG.EggName)
    local evSpawn = evPart and evPart:FindFirstChild("Spawn", true)
    -- v110: when no area folder matches, say so plainly (the v109
    -- line printed the def's event string, which read like a hit).
    -- Also list the top-level area folders actually loaded, so
    -- the next report names the real area even when the matching
    -- guessed wrong. Lookup only; nothing moves or sends.
    line("egg event area", evPart and stFull(evPart) or "NO AREA FOUND")
    line("event spawn", evSpawn and stFull(evSpawn) or "NONE FOUND")
    local areaNames = {}
    for _, c in ipairs(WS:GetChildren()) do
        if c:IsA("Folder") or c:IsA("Model") then areaNames[#areaNames + 1] = c.Name end
    end
    table.sort(areaNames)
    line("top-level areas", #areaNames > 0 and table.concat(areaNames, ", "):sub(1, 700) or "none readable")
    local tgt = eggTeleportTarget(CFG.EggName)
    line("teleport spawn", tgt and stFull(tgt) or "NONE FOUND")
    -- v120: Northern Egg copy info. Lookup only.
    do
        local pal = WS:FindFirstChild("IcePalace")
        local palSpawn = pal and pal:FindFirstChild("Spawn", true)
        local palPick = pal and pal:FindFirstChild("Pickups")
        line("ice palace", pal and "loaded" or "NOT LOADED")
        line("ice palace spawn", palSpawn and stFull(palSpawn) or "NONE FOUND")
        line("ice palace pickups", palPick and stFull(palPick) or "NONE FOUND")
        local nm = Bot._eggNorthernModel and Bot._eggNorthernModel("Ice Palace")
        local nm2 = Bot._eggNorthernModel and Bot._eggNorthernModel("Main Egg Area")
        local nsp = Bot._eggNorthernSpot and Bot._eggNorthernSpot()
        line("northern palace copy", nm and "found" or "NOT FOUND")
        line("northern main copy", nm2 and "found" or "NOT FOUND")
        line("northern spot", nsp and "ok" or "NONE")
    end
    local m = findEggByName(CFG.EggName)
    if m then
        local dp = "?"
        pcall(function()
            local me = here()
            if me ~= Vector3.zero then dp = stNum(math.floor((m:GetPivot().Position - me).Magnitude)) .. " studs" end
        end)
        line("egg model now", "found, " .. dp .. " away")
    else
        line("egg model now", "NOT FOUND (travel sends to the spawn above)")
    end
    line("hatched total", Bot.hatched)
    line("last hatch why", (Bot.hatchState and Bot.hatchState.lastWhy) or "-")
    line("travel tries/ok", (Bot.hatchState and Bot.hatchState.travelTries or 0) .. "/" .. (Bot.hatchState and Bot.hatchState.travelOk or 0))
    line("potions picked", (function() local n = 0 if CFG.Potions then for _, v in pairs(CFG.Potions) do if v then n += 1 end end end return tostring(n) end)())
    line("potions auto", (CFG.AutoPotions and "ON" or "OFF") .. " every=" .. tostring(CFG.PotionEveryMin) .. "min amount=" .. tostring(CFG.PotionAmount) .. " next=" .. (Bot.potionNextAt and tostring(math.floor(Bot.potionNextAt)) or "?"))
    line("rift auto", (CFG.RiftAuto and "ON" or "OFF") .. " clock=" .. (CFG.RiftClockOn and "ON" or "OFF")
        .. " prios=" .. table.concat(CFG.RiftPrios or {}, ","))
    line("rift active", (#(Bot._riftActive or {}) .. " live: " .. table.concat(
        (function() local t = {} for _, r in ipairs(Bot._riftActive or {}) do t[#t + 1] = r.name .. (r.luck and (" x" .. r.luck) or "") end return t end)(), ", ")))
    line("rift folder", (function() local rd = WS:FindFirstChild("Rendered") local fd = rd and rd:FindFirstChild("Rifts") if not rd then return "no Rendered" end if not fd then return "no Rifts folder" end local n = 0 for _, ch in ipairs(fd:GetChildren()) do n += 1 end return "Rifts folder, " .. n .. " children" end)())
    line("rift wanted", (function() local w, wp = Bot.riftWanted and Bot.riftWanted(Bot._riftActive) if w then return tostring(wp) .. " " .. w.name end return "none" end)())
    L[#L + 1] = "----- pickups -----"
    line("remote", Pickups.remote() and "ok" or "NOT FOUND")
    line("sent total/got", (Pickups.sent or 0) .. "/" .. (Pickups.got or 0))
    line("stripped/dropped", Pickups.stripped .. "/" .. Pickups.dropped)
    line("ghost sweep", (Pickups.ghostClean or 0) .. " stripped | table live gate " .. (Pickups.gtLiveOk and "ok" or "not matched") .. " | last mode " .. tostring(Pickups.ghostMode or "near fallback ready"))
    line("sent ids held", stCount(Pickups.sentIds))
    line("game table", Pickups.gameTbl and "found" or "not found (searched every 30s)")
    L[#L + 1] = "----- guild -----"
    line("guild switch", (CFG.AutoGuild and "ON" or "OFF") .. " (Rewards tab)")
    do
        -- Read only: same fields the claim pass reads. If the
        -- seasonId path is wrong, the report shows it here.
        local gd = playerData()
        local g = (type(gd) == "table" and type(gd.Guild) == "table") and gd.Guild or nil
        if g then
            local sid = type(g.Season) == "table" and g.Season.Id or nil
            local claims = (sid ~= nil and type(g.Claims) == "table" and type(g.Claims[sid]) == "table") and g.Claims[sid] or nil
            local n = 0
            local keys = {}
            if type(claims) == "table" then
                for k in pairs(claims) do
                    n += 1
                    if #keys < 14 then keys[#keys + 1] = tostring(k) end
                end
            end
            table.sort(keys)
            line("guild season", sid ~= nil and tostring(sid) or "NO Season.Id")
            line("guild claims", n .. " keys: " .. (#keys > 0 and table.concat(keys, ", ") or "none"))
            line("guild window", Bot.guildRoot and Bot.guildRoot(true) and "found" or "not found (closed or other name)")
            local btns = Bot.guildClaimButtons and Bot.guildClaimButtons() or {}
            line("guild claim buttons", tostring(#btns))
            line("drive text", Bot.guildProgressText and Bot.guildProgressText(Bot.guildRoot and Bot.guildRoot(true)) or "no helper")
            local gs = Bot.guildClaimSet and Bot.guildClaimSet(claims)
            if gs and Bot.guildTierClaimed then
                for _, tr in ipairs({ "Guild", "Global" }) do
                    local miss = {}
                    for tier = 1, 50 do
                        if not Bot.guildTierClaimed(gs, tr, tier) and #miss < 8 then miss[#miss + 1] = tier end
                    end
                    line("guild missing " .. tr, #miss > 0 and table.concat(miss, ", ") or "none in 1-50")
                end
            end
        else
            line("guild data", "NO Guild table in player data")
        end
        line("guild sends", "via fire(GuildClaimReward, track, tier)")
        line("guild data keys", (function()
            local ks = {}
            if type(g) == "table" then
                for k, v in pairs(g) do
                    local vt = type(v)
                    if vt == "table" then
                        local n = 0
                        for _ in pairs(v) do n += 1 end
                        ks[#ks + 1] = tostring(k) .. "={" .. n .. "}"
                    else
                        ks[#ks + 1] = tostring(k) .. "=" .. tostring(v)
                    end
                end
            end
            table.sort(ks)
            return #ks > 0 and table.concat(ks, " | ") or "none"
        end)())
        line("guild refused memory", (function()
                local rm = Bot._guildRefused
                if type(rm) ~= "table" then return "none" end
                local parts = {}
                for tr, s in pairs(rm) do
                    local list = {}
                    for t in pairs(s) do list[#list + 1] = t end
                    table.sort(list)
                    parts[#parts + 1] = tr .. ":[" .. table.concat(list, ",") .. "]"
                end
                table.sort(parts)
                return #parts > 0 and table.concat(parts, " ") or "none"
            end)())
    end
    L[#L + 1] = "----- remotes -----"
    line("remote event", remoteEvent and "ok" or "NOT FOUND")
    line("network module", netModule and "ok" or "not found")
    line("paste hint", "send this whole block back; no log hunt needed")
    L[#L + 1] = "===== END SELFTEST ====="
    return table.concat(L, "\n")
end

local debugPage
local debugLbl
local updateBtn
addTab("Debug")
debugPage = Tab.Debug.page
row(debugPage, "Print log lines to console (off = less work)", CFG.PrintLog, function(v)
    CFG.PrintLog = v
    Bot.saveSettings()
end)
spacer(debugPage, 2)
caption(debugPage, "SPY")
-- v79: learn the real call for one chest. Click the spy, then click a
-- chest's own Unlock button in the game; the log prints the remote
-- name and the arguments the game itself sends. v178: moved here.
chestSpyBtn = button(debugPage, "SPY GAME CALLS (60 s)", COL.btn, function()
    if dead() then return end
    Bot.chestSpy(60)
end)
local function updateSelf(force)
    local body = fetchScript()
    if not body then return false, "could not load the hosted file" end
    local hv = hostedVersion(body)
    log(("update check: loaded %s, hosted %s, bytes %d"):format(tostring(YEON_VERSION), tostring(hv or "?"), #body))
    local same = hv ~= nil and hv <= YEON_VERSION
    if same and not force then
        return false, ("already the newest version (loaded %s, hosted %s)"):format(tostring(YEON_VERSION), tostring(hv))
    end
    if same and force then
        log(("force reload anyway: version %s (hosted %s)"):format(tostring(YEON_VERSION), tostring(hv)))
    end
    local fn, err = loadstring(body)
    if not fn then return false, "syntax: " .. tostring(err):sub(1, 120) end
    -- Run the new load FIRST. It sets a fresh YeonRun token, which
    -- stops the old loops by itself. Disconnecting all connections
    -- before running it (old code) killed the very handler that
    -- called us and could leave a broken half state on failure.
    log(("updating: version %s -> %s (running new load)"):format(tostring(YEON_VERSION), tostring(hv or "?")))
    local ok, runErr = pcall(fn)
    if not ok then return false, "run: " .. tostring(runErr):sub(1, 160) end
    -- New load is live. Now stop the old bot generation here so no
    -- old loop keeps firing beside the new panel.
    Bot.gen += 1
    Bot.running = false
    return true
end
local function updateCheckText(ok, msg)
    if ok then return "UPDATED" end
    if type(msg) == "string" and msg:find("newest version", 1, true) then return "UP TO DATE" end
    return "FAILED: " .. tostring(msg):sub(1, 40)
end
updateBtn = button(debugPage, "UPDATE SCRIPT", COL.btn, function()
    updateBtn.Text = "CHECKING..."
    task.spawn(function()
        local ok, msg = updateSelf(false)
        if LP:GetAttribute("YeonRun") ~= runToken then return end
        updateBtn.Text = updateCheckText(ok, msg)
        log("update check: " .. tostring(msg or (ok and "updated" or "?")))
        if debugLbl then
            task.spawn(function()
                local body2 = fetchScript()
                local hv2 = body2 and hostedVersion(body2) or nil
                if LP:GetAttribute("YeonRun") ~= runToken then return end
                debugLbl.Text = ("loaded version %s | hosted version %s\n%s"):format(
                    tostring(YEON_VERSION), tostring(hv2 or "?"),
                    hv2 ~= nil and hv2 > YEON_VERSION and "update ready"
                        or (body2 and "up to date" or "could not load (tap UPDATE SCRIPT)"))
            end)
        end
    end)
end)
forceBtn = button(debugPage, "RELOAD HOSTED ANYWAY", COL.btn, function()
    forceBtn.Text = "RELOADING..."
    task.spawn(function()
        local ok, msg = updateSelf(true)
        if LP:GetAttribute("YeonRun") ~= runToken then return end
        forceBtn.Text = updateCheckText(ok, msg)
        log("force reload: " .. tostring(msg or (ok and "updated" or "?")))
    end)
end)
debugLbl = infoLabel(debugPage, "hosted: checking", 48)
spacer(debugPage, 2)
spacer(debugPage, 2)
caption(debugPage, "SELF-TEST")
selfTestLbl = infoLabel(debugPage, "One tap: runs the checks, then auto-copies the report. Paste it back here. Sends nothing, moves nothing.", 48)
spacer(debugPage, 2)
selfTestBtn = button(debugPage, "RUN SELF-TEST + AUTO-COPY", COL.btn, function()
    task.spawn(function()
        local ok, txt = pcall(selfTestReport)
        if not ok then txt = "SELFTEST FAILED TO RUN: " .. tostring(txt) end
        if selfTestLbl then selfTestLbl.Text = txt:sub(1, 900) end
        local copied = false
        if typeof(setclipboard) == "function" then copied = pcall(function() setclipboard(txt) end) end
        log(copied and ("self-test done, report auto-copied (%d chars) - paste it back here"):format(#txt)
            or "SELFTEST COPY FAILED: setclipboard not available - select the report text above or send a screenshot")
    end)
end)
spacer(debugPage, 2)
caption(debugPage, "LOGS")
copyLogsBtn = button(debugPage, "COPY LOGS", COL.btn, function()
    -- Oldest first, with a header line. Paste this into chat.
    local header = ("YeonINFINITY v%s logs | %s"):format(tostring(YEON_VERSION), os.date("%Y-%m-%d %H:%M:%S"))
    local rev = {}
    for i = #logLines, 1, -1 do rev[#rev + 1] = logLines[i] end
    local text = header .. "\n" .. table.concat(rev, "\n")
    local copied = false
    if typeof(setclipboard) == "function" then copied = (pcall(function() setclipboard(text) end)) end
    if copied then
        log("logs copied to clipboard (" .. #text .. " chars) - paste them here")
    else
        log("COPY FAILED: setclipboard not available - open Debug, select log text, or send a screenshot")
    end
end)
spacer(debugPage, 2)
caption(debugPage, "SCRIPT SOURCE")
sourceBtn = button(debugPage, "COPY SCRIPT SOURCE", COL.btn, function()
    local bodyNow = fetchScript()
    local ok = bodyNow and pcall(function() return setclipboard(bodyNow) end)
    log(ok and "script source copied to clipboard" or "could not copy: setclipboard is not available in this executor")
end)
spacer(debugPage, 2)
caption(debugPage, "ABOUT")
aboutLbl = infoLabel(debugPage, "Update Script loads the newest hosted file in place. It stops the old loops and replaces the panel. Your settings save to a file when the executor allows it, and load back on start.", 64)

task.spawn(function()
    local body = fetchScript()
    if LP:GetAttribute("YeonRun") ~= runToken then return end
    if debugLbl then
        local hv = body and hostedVersion(body) or nil
        local state = "could not load (tap UPDATE SCRIPT)"
        if hv ~= nil then
            state = hv > YEON_VERSION and "update ready" or "up to date"
        elseif body then
            state = "update ready (no version marker)"
        end
        debugLbl.Text = ("loaded version %s | hosted version %s\n%s"):format(
            tostring(YEON_VERSION), tostring(hv or "?"), state)
    end
end)

local testBtn = button(webPage, "SEND TEST MESSAGE", COL.btn, function() end)
local flushBtn = button(webPage, "CLEAR QUEUE", COL.btn, function() end)

--------------------------------------------------------------------- webhook
local queue = {}
local queueDropped = 0
local flushing = false
local WEBHOOK_CAP = 50
local function refreshWebStatus(msg)
    webStatus.Text = ("queue %d%s"):format(#queue, msg and ("  |  " .. msg) or "")
end
local function enqueueHook(text)
    if CFG.WebhookURL == "" then return end
    if dead() then return end
    queue[#queue + 1] = text
    while #queue > WEBHOOK_CAP do
        table.remove(queue, 1)
        queueDropped += 1
    end
    refreshWebStatus()
end

local function post(content)
    if CFG.WebhookURL == "" then return false, "no url" end
    local ok, res = pcall(function()
        return Http:RequestAsync({
            Url = CFG.WebhookURL,
            Method = "POST",
            Headers = { ["Content-Type"] = "application/json" },
            Body = Http:JSONEncode({ content = content, username = "YeonINFINITY" }),
        })
    end)
    if not ok then return false, tostring(res):sub(1, 90) end
    if res and res.Success then return true end
    return false, ("http %s"):format(res and res.StatusCode or "?")
end

local function flush()
    if flushing then return end
    if #queue == 0 then return end
    flushing = true
    local batch = {}
    for i = 1, #queue do batch[i] = queue[i] end
    local ok, err = post(table.concat(batch, "\n"))
    flushing = false
    if ok then
        local left = {}
        for i = #batch + 1, #queue do left[#left + 1] = queue[i] end
        queue = left
        refreshWebStatus("sent" .. (queueDropped > 0 and (" | dropped " .. queueDropped) or ""))
        setFooter("webhook sent", true)
    else
        refreshWebStatus("failed: " .. (err or "?"))
        setFooter("webhook failed: " .. (err or "?"), false)
    end
end

testBtn.MouseButton1Click:Connect(function()
    if dead() then return end
    -- Test sends apart. The pending queue is never replaced.
    local ok, err = post(("YeonINFINITY test at %s"):format(os.date("%H:%M:%S")))
    if ok then
        refreshWebStatus("test sent")
        setFooter("webhook test sent", true)
    else
        refreshWebStatus("queue kept | test failed: " .. (err or "?"))
        setFooter("webhook test failed: " .. (err or "?"), false)
    end
    flush()
end)
flushBtn.MouseButton1Click:Connect(function()
    if dead() then return end
    queue = {}
    refreshWebStatus()
end)
refreshWebStatus()

------------------------------------------------------------------ world scan
-- Hatch hold (v94): while the main loop teleports for gifts,
-- challenges, pickups or onboarding, the hatch loop waits. This
-- flag blocks only the hatch loop; park() itself still follows
-- Bot.moveUntil (chest/rain/inventory locks), which the hatch
-- loop also obeys.
local function hatchHoldTap(why, secs)
    Bot.hatchHoldUntil = os.clock() + (secs or 12)
    Bot.hatchHoldWhy = why
end
local function hatchHoldRelease(why)
    if why == nil or Bot.hatchHoldWhy == why then
        Bot.hatchHoldUntil = 0
        Bot.hatchHoldWhy = nil
    end
end

local function park(pos)
    Bot.parkWhy = nil
    -- Move lock (v60): a chest claim holds the lock while it walks and waits.
    if not Bot.moveBypass and (Bot.moveUntil or 0) > os.clock() then
        Bot.parkWhy = "move locked (" .. tostring(Bot.moveWhy or "?") .. ")"
        return nil
    end
    local char = LP.Character
    -- Root part: any BasePart child works. This rig has no part
    -- named HumanoidRootPart (v35 log: teleport failed). PivotTo
    -- itself needs a PrimaryPart on the Model; set it here from
    -- the first BasePart child when the game left it unset.
    if not char then Bot.parkWhy = "no character"; return nil end
    if not char.Parent then Bot.parkWhy = "character has no parent"; return nil end
    if not char.PrimaryPart then
        local firstPart = char:FindFirstChildOfClass("BasePart")
        if firstPart then pcall(function() char.PrimaryPart = firstPart end) end
        if not char.PrimaryPart then Bot.parkWhy = "no PrimaryPart"; return nil end
    end
    -- Lift out of solid geometry: if the target point sits inside a solid
    -- part, PivotTo puts the character inside that part and it falls or
    -- gets stuck under the island (Void: Input at Y 10066, deck top at
    -- Y ~10143). Raise the target to the top of whatever solid part
    -- contains it before teleporting.
    local ok = pcall(function()
        local params = RaycastParams.new()
        params.FilterType = Enum.RaycastFilterType.Exclude
        params.FilterDescendantsInstances = { char }
        local hit = WS:Raycast(Vector3.new(pos.X, pos.Y + 80, pos.Z), Vector3.new(0, -160, 0), params)
        if hit and hit.Instance.CanCollide and hit.Position.Y > pos.Y + 0.5 then
            pos = Vector3.new(pos.X, hit.Position.Y + 3, pos.Z)
        end
    end)
    local ok2, err2 = pcall(function() char:PivotTo(CFrame.new(pos)) end)
    if not ok2 then Bot.parkWhy = "pivot: " .. tostring(err2):sub(1, 60); return nil end
    return char
end

-- One movement entry point (Atlas pattern). All travel goes through
-- this helper; modes sit here so a walk/path mode can be added in
-- one place later, instead of inside each feature.
-- up = studs above pos. up == nil means use pos as-is: exact-spot
-- landings (trampoline drop) keep their own Y and get no offset.
local function goTo(pos, up)
    -- type(pos) is userdata on some executors, never "Vector3".
    -- The old check returned nil before park() set any reason,
    -- so v36 logged "teleport: ?" for every house.
    -- type(pos) is "vector" in this executor (v37 diag). Accept
    -- Vector3, vector and userdata values with X/Y/Z numbers.
    local isVec = (type(pos) == "Vector3" or type(pos) == "vector" or type(pos) == "userdata")
        and type(pos.X) == "number" and type(pos.Y) == "number" and type(pos.Z) == "number"
    if not isVec then Bot.parkWhy = "bad pos (" .. type(pos) .. ")"; return nil end
    local target = Vector3.new(pos.X, pos.Y, pos.Z)
    if up == nil then return park(target) end
    return park(target + Vector3.new(0, tonumber(up) or 3, 0))
end
function here()
    local char = LP.Character
    if char and char.PrimaryPart then
        local ok, p = pcall(function() return char:GetPivot().Position end)
        if ok then return p end
    end
    return Vector3.zero
end

-- v118 rifts (reference Rifts.scan + TELEPORT TO RIFT): rifts are the
-- Model children of Workspace.Rendered.Rifts. Luck and time-left come
-- from billboard TextLabels ("x25", "12:34"). Best luck first.
Bot._riftList = Bot._riftList or {}
function Bot.riftScan(quiet)
    local out = {}
    local rendered = WS:FindFirstChild("Rendered")
    local folder = rendered and rendered:FindFirstChild("Rifts")
    Bot._riftScanWhy = nil
    if not rendered then Bot._riftScanWhy = "no Rendered folder in workspace"
    elseif not folder then Bot._riftScanWhy = "no Rifts folder under Rendered" end
    if folder then
        for _, d in ipairs(folder:GetChildren()) do
            if d:IsA("Model") then
                local luck, timer
                for _, t in ipairs(d:GetDescendantsOfType("TextLabel")) do
                    if t:IsA("TextLabel") then
                        local txt = t.Text
                        luck = luck or tonumber(txt:match("[xX](%d+)") or txt:match("(%d+)[xX]"))
                        timer = timer or txt:match("%d+:%d%d")
                    end
                end
                local okP, pos = pcall(function() return d:GetPivot().Position end)
                table.insert(out, { model = d, name = d.Name, luck = luck, timer = timer,
                    pos = okP and pos or nil })
            end
        end
    end
    table.sort(out, function(a, b) return (a.luck or 0) > (b.luck or 0) end)
    Bot._riftList = out
    -- v119: keep priority rows in sync with the scan (same call).
    if not quiet and Bot._riftPrioRebuild then pcall(Bot._riftPrioRebuild, out) end
    if Bot._riftPrioStateLbl then
        local onN = 0
        for pi, pn in ipairs(CFG.RiftPrios or {}) do
            local hit = nil
            for _, r in ipairs(out) do if r.name == pn then hit = r break end end
            if hit then onN += 1 end
        end
        Bot._riftPrioStateLbl.Text = ("rift priority: %d of %d active | %s"):format(onN, #(CFG.RiftPrios or {}),
            onN > 0 and "will jump" or "none active - hatching normal egg")
    end
    local names, lines = {}, {}
    for i, r in ipairs(out) do
        names[i] = ("%d. %s%s"):format(i, r.name, r.luck and (" x" .. r.luck) or "")
        lines[i] = names[i] .. (r.timer and ("  -  " .. r.timer .. " left") or "")
    end
    if Bot._riftLbl then
        Bot._riftLbl.Text = #out == 0 and "No rifts loaded near you." or table.concat(lines, "\n")
        Bot._riftLbl.Size = UDim2.new(1, -8, 0, math.clamp(math.max(#lines, 1) * 15, 18, 165))
    end
    -- v167: a quiet (auto) scan must not reset a manual pick.
    -- Before v167 every scan set the best-luck rift as the
    -- pick, so a pick made in the dropdown was replaced on
    -- the next 30 s auto scan and TELEPORT TO RIFT went to
    -- the wrong rift (or said none picked when out was empty).
    if not quiet then
        Bot._riftPicked = out[1] or nil
    elseif Bot._riftPicked and not (Bot._riftPicked.model and Bot._riftPicked.model.Parent) then
        -- v168: a quiet scan clears a pick whose model is
        -- gone, so TELEPORT TO RIFT stops aiming at a
        -- dead rift (v167 kept any pick, even a dead one).
        Bot._riftPicked = nil
    end
    if Bot._riftDropBtn then
        if quiet then
            -- v167: keep the manual pick text on a quiet scan.
            Bot._riftDropBtn.Text = Bot._riftPicked
                and ("Rift: " .. tostring(Bot._riftPicked.name) .. "  v")
                or "Rift: scan first   v"
        else
            Bot._riftDropBtn.Text = Bot._riftPicked
                and ("Rift: %s  %s"):format(names[1], "^")
                or "Rift: scan first   v"
        end
    end
    if not quiet and Bot._riftDropList then
        for _, c in ipairs(Bot._riftDropList:GetChildren()) do c:Destroy() end
        new("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, Bot._riftDropList)
        for i, r in ipairs(out) do
            local entry, disp = r, names[i]
            local b = new("TextButton", {
                Size = UDim2.new(1, -6, 0, 26),
                BackgroundColor3 = COL.panel,
                Text = "  " .. disp,
                TextColor3 = COL.text,
                Font = Enum.Font.Gotham,
                TextSize = 12,
                TextXAlignment = Enum.TextXAlignment.Left,
                BorderSizePixel = 0,
                ZIndex = 14,
                AutoButtonColor = false,
            }, Bot._riftDropList)
            corner(b, 5)
            b.MouseButton1Click:Connect(function()
                if dead() then return end
                Bot._riftPicked = entry
                if Bot._riftDropBtn then Bot._riftDropBtn.Text = "Rift: " .. disp .. "  v" end
                Bot._riftDropOpen = false
                Bot._riftDropList.Visible = false
                if Bot._riftDropFrame then Bot._riftDropFrame.Size = UDim2.new(1, -4, 0, 34) end
                log("rift picked: " .. disp)
            end)
        end
    end
    if #out == 0 then
        local kids = "?"
        if folder then
            local n = 0
            for _, ch in ipairs(folder:GetChildren()) do n += 1 end
            kids = tostring(n)
        end
        log(("rift scan: 0 rifts | %s | Rifts folder children=%s"):format(
            Bot._riftScanWhy or "folder has no rift models", kids))
    else
        log(("rift scan: %d rifts | best: %s"):format(#out,
            names[1] .. (out[1].timer and (" " .. out[1].timer .. " left") or "")))
    end
    return out
end

function Bot.riftGo(pick)
    if dead() then return false end
    if not pick or not pick.model or not pick.model.Parent then
        log("rift teleport: no rift picked or rift is gone - press SCAN RIFTS first")
        return false
    end
    local okP, pos = pcall(function() return pick.model:GetPivot().Position end)
    if not okP or not pos then
        log(("rift teleport: %s | could not read its position"):format(tostring(pick.name)))
        return false
    end
    local wasBypass = Bot.moveBypass
    Bot.moveBypass = true
    Bot.parkWhy = nil
    local okGo, res = pcall(goTo, pos, 8)
    Bot.moveBypass = wasBypass
    local sent = okGo and res ~= nil
    -- v167: park() refuses silently (move lock, no character) and
    -- sets Bot.parkWhy; name it here so a dead jump is readable
    -- in the log instead of a bare sent=false.
    local whyT = (not sent) and tostring(Bot.parkWhy or (okGo and "goTo returned nil" or tostring(res):sub(1, 60))) or nil
    local distTxt = "?"
    if sent then
        local okH, hp = pcall(here)
        if okH and hp and hp.Magnitude > 0 then
            local okD, dv = pcall(function() return (hp - pos).Magnitude end)
            if okD and dv then distTxt = tostring(math.floor(dv + 0.5)) end
        end
    end
    log(("rift teleport: %s%s | sent=%s | now %s studs away%s"):format(
        tostring(pick.name), pick.luck and (" x" .. pick.luck) or "", tostring(sent), distTxt,
        whyT and (" | " .. whyT) or ""))
    return sent
end

-- v119 rift interrupt. The catalog is every rift name the game
-- knows (live model names + priority picks + def-suffix matches);
-- the active list is what is loaded in the server right now.
-- Lowest priority number wins when several picked rifts are active.
Bot._riftCatalog = Bot._riftCatalog or {}
Bot._riftActive = Bot._riftActive or {}
Bot._riftNextScanAt = 0
Bot._riftLastPick = nil

function Bot.riftPrioOf(name)
    for i, n in ipairs(CFG.RiftPrios or {}) do
        if n == name then return i end
    end
    return nil
end

function Bot.riftCatalog()
    local seen, out = {}, {}
    local function add(n)
        if type(n) == "string" and n ~= "" and not seen[n] then
            seen[n] = true out[#out + 1] = n
        end
    end
    for _, r in ipairs(Bot._riftList or {}) do add(r.name) end
    for _, n in ipairs(CFG.RiftPrios or {}) do add(n) end
    local ok, defs = pcall(function() return require(RS.Shared.Data.Eggs) end)
    if ok and type(defs) == "table" then
        for name in pairs(defs) do
            if type(name) == "string" and name:lower():find("rift", 1, true) then add(name) end
        end
    end
    table.sort(out)
    Bot._riftCatalog = out
    return out
end

function Bot.riftActiveList()
    local out = Bot.riftScan(true)
    Bot._riftActive = out
    return out
end

function Bot.riftWanted(active)
    if not CFG.RiftAuto then return nil end
    if not Bot.running then return nil end
    local byName = {}
    for _, r in ipairs(active or {}) do byName[r.name] = r end
    for _, pn in ipairs(CFG.RiftPrios or {}) do
        local r = byName[pn]
        if r and r.model and r.model.Parent then
            if CFG.RiftClockOn and not r.timer then
                -- log once per rift until its timer shows
                if Bot._riftClockSkip ~= pn then
                    Bot._riftClockSkip = pn
                    log(("rift %s: loaded but no timer shown - skipping (clock gate on)"):format(pn))
                end
            else
                Bot._riftClockSkip = nil
                return r, Bot.riftPrioOf(pn)
            end
        end
    end
    return nil
end

function Bot.riftPrioRebuild(active)
    -- rows for the catalog of rift names. Priority 1/2/3 in order.
    local catalog = Bot.riftCatalog()
    if not Bot._riftPrioHost then return end
    for _, c in ipairs(Bot._riftPrioHost:GetChildren()) do
        if c:IsA("TextButton") then c:Destroy() end
    end
    local holder = Bot._riftPrioHost
    for _, nm in ipairs(catalog) do
        local name = nm
        local prio = Bot.riftPrioOf(name)
        local actTxt = "off"
        if prio then
            actTxt = tostring(prio)
        end
        local b = new("TextButton", {
            Size = UDim2.new(1, -4, 0, 26),
            BackgroundColor3 = prio and COL.good or COL.panel,
            Text = ("  [%s]  %s"):format(actTxt, name),
            TextColor3 = prio and Color3.new(0, 0, 0) or COL.text,
            Font = Enum.Font.GothamBold,
            TextSize = 11,
            TextXAlignment = Enum.TextXAlignment.Left,
            BorderSizePixel = 0,
            ZIndex = 12,
            AutoButtonColor = false,
        }, holder)
        corner(b, 5)
        b.MouseButton1Click:Connect(function()
            if dead() then return end
            local list = CFG.RiftPrios or {}
            local cur = nil
            for i, n in ipairs(list) do if n == name then cur = i break end end
            if cur == nil then
                if #list >= 3 then
                    log(("rift priority full (1/2/3 set) - tap a picked row to free a slot first"))
                    return
                end
                list[#list + 1] = name
                log(("rift priority set: %s = %d"):format(name, #list))
            elseif cur < 3 then
                table.remove(list, cur)
                table.insert(list, math.min(cur + 1, 3), name)
                if #list > 3 then
                    log(("rift priority: %s -> %d (list capped at 3)"):format(name, math.min(cur + 1, 3)))
                else
                    log(("rift priority set: %s = %d"):format(name, cur + 1))
                end
            else
                table.remove(list, cur)
                log(("rift priority off: %s"):format(name))
            end
            CFG.RiftPrios = list
            Bot.saveSettings()
            if Bot._riftPrioRebuild then pcall(Bot._riftPrioRebuild, Bot._riftActive) end
        end)
    end
end

-- Egg name for a rift model: strip a trailing "-egg" id style.
function Bot.riftEggOf(riftName)
    if type(riftName) ~= "string" then return nil end
    local want = riftName:lower()
    if want:sub(-4) == "-egg" then want = want:sub(1, -5) end
    local ok, defs = pcall(function() return require(RS.Shared.Data.Eggs) end)
    if ok and type(defs) == "table" then
        for name in pairs(defs) do
            if type(name) == "string" then
                local low = name:lower():gsub(" egg$", "")
                if low == want then return name end
            end
        end
    end
    local t = riftName:gsub("%-([%a])", function(c) return " " .. c:upper() end)
    if t:sub(1, 1) == "-" then t = t:sub(2) end
    t = t:gsub("^(%a)", function(c) return c:upper() end) .. " Egg"
    return t
end

local function fire(key, ...)
    if not remoteEvent then return false end
    local args = table.pack(...)
    return (pcall(function()
        remoteEvent:FireServer(key, table.unpack(args, 1, args.n))
    end))
end

--------------------------------------------------------------------- pet teams (v194)
-- EquipTeam(n): ("EquipTeam", 3) -> data TeamEquipped = 3 (spy 06:22).
-- Team count: live d.Teams entries when readable; else Pets Mastery
-- (wiki: Teams I lvl 7 unlocks teams (base 2), Teams II lvl 13 +2,
-- Teams III lvl 16 +3, Teams IV lvl 17 +4). Pets mastery comes from
-- Shared.Data.MasteryLevels.Pets via LocalData.
Bot.team = Bot.team or { key = nil, n = nil, at = -100, sentAt = -100, hatchAt = -100, warned = "",
                         holdKey = nil, holdWhy = nil, holdUntil = -100 }
function Bot.teamMax()
    local d = playerData()
    local lv, on
    if type(d) == "table" then
        if type(d.MasteryLevels) == "table" then lv = tonumber(d.MasteryLevels.Pets) end
        on = tonumber(d.TeamEquipped)
        if type(d.Teams) == "table" then
            local n = 0
            for k in pairs(d.Teams) do
                if type(k) == "number" or (type(k) == "string" and tonumber(k)) then n += 1 end
            end
            if n > 0 then return n, lv, on, "data" end
        end
    end
    local max = 0
    if lv then
        for _, step in ipairs({ { 17, 11 }, { 16, 7 }, { 13, 4 }, { 7, 2 } }) do
            if lv >= step[1] then max = step[2] break end
        end
    end
    return max, lv, on, "mastery"
end
function Bot.teamEquip(cfgKey, why, force)
    if not force and not CFG.AutoTeams then return false end
    local n = tonumber(tostring(CFG[cfgKey] or "Off"):match("%d+"))
    if not n then return false end
    local max, lv = Bot.teamMax()
    local T = Bot.team
    if lv and max <= 0 then
        if T.warned ~= "locked" then
            T.warned = "locked"
            log("teams: Teams are locked (Pets Mastery level 7 unlocks them) - skipped")
        end
        return false
    end
    if max > 0 and n > max then
        local w = n .. "/" .. max
        if T.warned ~= w then
            T.warned = w
            log((("teams: Team %d is picked for %s but only %d team(s) unlocked - skipped"):format(n, tostring(why), max)))
        end
        return false
    end
    local _, _, on = Bot.teamMax()
    if on == n then
        T.key, T.n = cfgKey, n
        return true
    end
    local now = os.clock()
    if not force then
        if T.n == n and now - (T.sentAt or -100) < 5 then return false end
        if now - (T.at or -100) < 2 then return false end
    end
    T.at = now
    local ok = fire("EquipTeam", n)
    T.key, T.n, T.sentAt = cfgKey, n, now
    log((("teams: EquipTeam %d (%s, %s)%s"):format(n, tostring(why), tostring(CFG[cfgKey]), ok and "" or " SEND FAILED")))
    return ok
end
-- Hold a picked team for a while so Bot.teamTick keeps it on.
function Bot.teamHold(cfgKey, why, secs)
    if not Bot.team then return false end
    Bot.team.holdKey, Bot.team.holdWhy, Bot.team.holdUntil = cfgKey, why, os.clock() + (secs or 20)
    if Bot.teamEquip then return Bot.teamEquip(cfgKey, why) end
    return false
end
function Bot.teamZone()
    local pos = here()
    local pal = WS:FindFirstChild("IcePalace")
    local xm = WS:FindFirstChild("Christmas26")
    local palA, mainA
    if pal then
        local pp = pal:FindFirstChild("Pickups") or pal:FindFirstChild("Spawn", true)
        if pp and pp:IsA("BasePart") then palA = pp.Position end
    end
    if xm then
        local mp = xm:FindFirstChild("Spawn", true)
        if mp and mp:IsA("BasePart") then mainA = mp.Position end
    end
    if pos and pos ~= Vector3.zero then
        local dP = palA and (pos - palA).Magnitude or nil
        local dM = mainA and (pos - mainA).Magnitude or nil
        if dP and dP < 600 and (not dM or dP < dM) then return "TeamIce", "ice shard (Ice Palace)" end
        if dM and dM < 900 then return "TeamCandy", "candycane (Christmas event)" end
    end
    local w = nil
    if WorldUtil then
        local okW, ww = pcall(function() return WorldUtil:GetPlayerWorld(LP) end)
        if okW and type(ww) == "string" then w = ww end
    end
    if w == "Minigame Paradise" then return "TeamWorld2", "world 2 (Minigame Paradise)" end
    if w == "Seven Seas" then return "TeamWorld3", "world 3 (Seven Seas)" end
    return "TeamWorld1", "world 1 (The Overworld)"
end
function Bot.teamTick(force)
    if not force and not (Bot.running and CFG.AutoTeams) then return false end
    local T = Bot.team
    if os.clock() - (T.hatchAt or -100) < 8 and tostring(CFG.TeamHatch or "Off") ~= "Off" then
        return Bot.teamEquip("TeamHatch", "hatching", force)
    end
    if T.holdKey and os.clock() < (T.holdUntil or 0) then
        return Bot.teamEquip(T.holdKey, T.holdWhy or "hold", force)
    end
    local key, why = Bot.teamZone()
    return Bot.teamEquip(key, why, force)
end
function Bot.teamRefresh()
    local max, lv, on, src = Bot.teamMax()
    local why = "?"
    pcall(function() local _, w = Bot.teamZone() why = w end)
    if Bot.teamLbl then
        Bot.teamLbl.Text = ("teams unlocked: %d (%s) | Pets mastery: %s | game says on: %s | here: %s"):format(
            max, src == "data" and "Teams data" or "mastery level",
            lv and ("Lv " .. tostring(lv)) or "not readable",
            on and ("Team " .. on) or "unknown",
            tostring(why))
    end
    if Bot.teamDropRefresh then pcall(Bot.teamDropRefresh) end
end

-- nearest BasePart under a node with the given name
local function findPad(modelName, partName)
    local best, bestD = nil, math.huge
    local me = here()
    for _, d in ipairs(Bot.wsByName(modelName, 2)) do
        if d.Parent and (d:IsA("Model") or d:IsA("Folder")) then
            local part = d:FindFirstChild(partName or "Root", true)
            if part and part:IsA("BasePart") then
                local dist = (part.Position - me).Magnitude
                if dist < bestD then best, bestD = part, dist end
            end
        end
    end
    return best
end

-- Sell zones carry a Multiplier attribute (hub Coins x2, Twilight x5;
-- Minigame Paradise pays Tickets, not Coins). ONE decision, used by
-- every selling path (onboarding sell, farmCoins, challenge coin
-- tasks): pick the highest Coins multiplier the player can reach.
-- AreasUnlocked[area] ~= nil is the same test the game client uses.
-- Bug fixed in v13: the area walk took the PARENT of the Islands
-- folder ("The Overworld") as the area, so unlocked["The Overworld"]
-- was nil and Twilight x5 never won -- the hub pad won instead.
-- The area is the folder UNDER Islands ("...Islands.Twilight.Island").
-- A Sell directly under The Overworld is the hub (always open).
local SellBest = { pad = nil, mult = nil, cur = nil, area = nil, sig = nil, at = 0 }
function Bot.sellAreaOf(s)
    local node = s.Parent
    local guard = 0
    while node and node.Parent and guard < 16 do
        guard += 1
        if node.Parent.Name == "Islands" then return node.Name, false end
        if node.Name == "The Overworld" then return nil, true end
        if node.Name == "Worlds" then break end
        node = node.Parent
    end
    return nil, false
end
function Bot.sellUnlockSig(unlocked)
    local keys = {}
    if type(unlocked) == "table" then
        for k in pairs(unlocked) do table.insert(keys, tostring(k)) end
    end
    table.sort(keys)
    return table.concat(keys, ",")
end
function Bot.bestSellPad()
    local d = playerData()
    local unlocked = d and d.AreasUnlocked or {}
    local sig = Bot.sellUnlockSig(unlocked)
    local now = os.clock()
    if SellBest.pad and SellBest.sig == sig and now - SellBest.at < 5 then
        return SellBest.pad, SellBest.mult, SellBest.cur, SellBest.area
    end
    local bestPart, bestMult, bestCur, bestArea
    for _, s in ipairs(Bot.wsByName("Sell", 5)) do
        if s.Parent and (s:IsA("Model") or s:IsA("Folder")) then
            local mult = tonumber(s:GetAttribute("Multiplier"))
            local cur = s:GetAttribute("Currency") or "Coins"
            if mult and cur == "Coins" then
                local area, isHub = Bot.sellAreaOf(s)
                local okArea = isHub or (area ~= nil and unlocked[area] ~= nil)
                if okArea and (not bestMult or mult > bestMult) then
                    local root = s:FindFirstChild("Root", true)
                    if root and root:IsA("BasePart") then
                        bestPart, bestMult, bestCur = root, mult, cur
                        bestArea = isHub and "hub" or area
                    end
                end
            end
        end
    end
    -- No nearest-pad fallback: that could pick a locked island or a
    -- Tickets pad. The hub pad always resolves above when it exists.
    SellBest.pad, SellBest.mult, SellBest.cur, SellBest.area = bestPart, bestMult, bestCur, bestArea
    SellBest.sig, SellBest.at = sig, now
    return bestPart, bestMult, bestCur, bestArea
end

local function sellAtBest()
    local pad, mult, cur, area = Bot.bestSellPad()
    if pad then goTo(pad.Position, CFG.StandOffset) end
    fire("SellBubble")
    return mult, area
end

-- v99 egg finder: exact model name only. Rendered.Generic (the
-- game's own egg table) first, then tagged spawns, then one full
-- scan at most every 8 s. No substring or descendant-name scan, so
-- a prop can never pass for an egg. A found model is cached.
local EggFindCache = {}
function findEggByName(name)
    if type(name) ~= "string" or name == "" then return nil end
    local c = EggFindCache[name]
    if c and c.Parent then return c end
    EggFindCache[name] = nil
    local want = name:lower()
    -- 1. the game's own egg table: loaded eggs sit in
    --    Workspace.Rendered.Generic under their own name.
    local quick = nil
    pcall(function()
        local rend = WS:FindFirstChild("Rendered")
        local gen = rend and rend:FindFirstChild("Generic")
        local q = gen and gen:FindFirstChild(name)
        if q and q:IsA("Model") then quick = q end
    end)
    if quick then EggFindCache[name] = quick return quick end
    -- 2. tagged spawn points with the exact def name.
    local tagged = nil
    pcall(function()
        for _, d in ipairs(Coll:GetTagged("Egg")) do
            if d:IsA("Model") and d.Name:lower() == want then tagged = d break end
        end
    end)
    if tagged then EggFindCache[name] = tagged return tagged end
    -- 3. one full scan, nearest exact-named Model wins.
    local now = os.clock()
    if now - (EggFindCache._scanAt or -100) < 8 then return nil end
    EggFindCache._scanAt = now
    local best, bestD = nil, math.huge
    local me = here()
    pcall(function()
        for _, d in ipairs(Bot.wsByName(want, 8)) do
            if d.Parent and d:IsA("Model") then
                local dist = 0
                pcall(function() dist = (d:GetPivot().Position - me).Magnitude end)
                if dist < bestD then best, bestD = d, dist end
            end
        end
    end)
    if best and best.Parent then EggFindCache[name] = best end
    return best and best.Parent and best or nil
end

local function sellWhereText(mult, area)
    -- e.g. "Twilight x5" / "hub x2" / "? x?"
    return ("%s x%s"):format(area or "?", mult and fmtNum(mult) or "?")
end

local function eggPosition(egg)
    if not egg then return nil end
    local ok, p = pcall(function() return egg:GetPivot().Position end)
    return ok and p or nil
end

-- v99 live egg list. Names come from RS.Shared.Data.Eggs defs at run
-- time, never a typed list and never a model scan. An egg shows when
-- the player can pay its readable cost and its island/world is
-- unlocked. A def with no readable cost stays on the list (the
-- server decides). Eggs not in the defs never show.
EggLive = { names = nil, at = 0, sig = "", defs = nil }
-- Game cost shape only (same reader itemCost uses): a table with
-- Type Currency, or a plain number (Coins). Amount may be the price
-- for one, or a Stacks table of prices; the total is the sum.
function eggDefCost(def)
    if type(def) ~= "table" then return nil, nil, nil end
    local c = def.Cost
    local total, cur = nil, nil
    if type(c) == "table" and c.Type == "Currency" then
        cur = (type(c.Currency) == "string" and c.Currency) or "Coins"
        local a = c.Amount
        if type(a) == "table" then
            local s = 0
            for _, v in pairs(a) do
                local n = tonumber(v)
                if n then s += n end
            end
            total = s > 0 and s or nil
        else
            total = tonumber(a)
        end
    elseif type(c) == "number" then
        total, cur = c, "Coins"
    end
    return total, cur, c
end
function eggLiveNames()
    local now = os.clock()
    if EggLive.names and now - EggLive.at < 30 then return EggLive.names end
    local d = playerData()
    local bal, balN = {}, {}
    local function normCur(s) return tostring(s):lower():gsub("[%s_%-]", "") end
    if type(d) == "table" then
        for k, v in pairs(d) do
            if type(k) == "string" then
                if type(v) == "table" then v = v.Amount end
                local n = tonumber(v)
                if n and n > 0 then bal[k] = n balN[normCur(k)] = n end
            end
        end
    end
    local unlocked = (type(d) == "table" and type(d.AreasUnlocked) == "table") and d.AreasUnlocked or {}
    local ok, defs = pcall(function() return require(RS.Shared.Data.Eggs) end)
    EggLive.defs = (ok and type(defs) == "table") and defs or nil
    local out = {}
    if ok and type(defs) == "table" then
        for name, def in pairs(defs) do
            if type(name) == "string" and type(def) == "table" then
                local amt, cur = eggDefCost(def)
                local balVal = bal[cur] or (cur and balN[normCur(cur)]) or nil
                -- known balance too small hides the egg; an unknown
                -- currency name keeps it listed (the server decides).
                local afford = (amt == nil) or (balVal == nil) or (balVal >= amt)
                local isl = def.Island
                if type(isl) ~= "string" or isl == "" then isl = def.Area end
                if type(isl) ~= "string" or isl == "" then isl = nil end
                local w = def.World
                -- The Overworld itself is always open. Any other named
                -- island or world needs an unlock entry. No island and
                -- no world in the def: the egg is always in reach.
                local reach = true
                if isl and isl ~= "The Overworld" then reach = unlocked[isl] ~= nil end
                if reach and type(w) == "string" and w ~= "" and w ~= "The Overworld" then
                    reach = unlocked[w] ~= nil
                end
                if afford and reach then out[#out + 1] = name end
            end
        end
    end
    table.sort(out)
    EggLive.names, EggLive.at = out, now
    return out
end
-- v99: "live" means the name is in the def-driven list. No model
-- scan here; the finder (findEggByName) does the exact model work.
function eggLiveHas(name)
    if type(name) ~= "string" or name == "" then return false end
    for _, n in ipairs(eggLiveNames()) do if n == name then return true end end
    return false
end

-- v102 picker: a dropdown over the live list. The saved egg is never
-- overwritten: when it is not in the live list it stays picked, heads
-- the dropdown, and the label says so. Options rebuild only when the
-- list or the pick changes.
function Bot.eggPickRefresh()
    local names = eggLiveNames()
    local idx = nil
    for i, n in ipairs(names) do if n == CFG.EggName then idx = i break end end
    local costTxt = ""
    if type(EggLive.defs) == "table" and type(EggLive.defs[CFG.EggName]) == "table" then
        local amt, cur, craw = eggDefCost(EggLive.defs[CFG.EggName])
        if amt then
            local stacked = type(craw) == "table" and type(craw.Amount) == "table"
            costTxt = (" | cost %s %s%s"):format(fmtNum(amt), cur or "Coins", stacked and " (all)" or "")
        end
    end
    if Bot.eggPickLbl then
        if idx then
            Bot.eggPickLbl.Text = ("egg %d/%d: %s%s"):format(idx, #names, CFG.EggName, costTxt)
        else
            Bot.eggPickLbl.Text = ("egg: %s%s | not in live list (%d live)"):format(CFG.EggName, costTxt, #names)
        end
    end
    if Bot.eggDropBtn then
        Bot.eggDropBtn.Text = ("Egg: %s  [%d/%d]  %s"):format(CFG.EggName, idx or 0, #names, Bot.eggDropOpen and "^" or "v")
    end
    local opts = {}
    if not idx then opts[#opts + 1] = CFG.EggName end
    for _, n in ipairs(names) do opts[#opts + 1] = n end
    local sig = table.concat(opts, "\n")
    if Bot.eggDropList and Bot.eggDropSig ~= sig then
        Bot.eggDropSig = sig
        for _, c in ipairs(Bot.eggDropList:GetChildren()) do c:Destroy() end
        new("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, Bot.eggDropList)
        for _, n in ipairs(opts) do
            local nm = n
            local b = new("TextButton", {
                Size = UDim2.new(1, -6, 0, 26),
                BackgroundColor3 = COL.panel,
                Text = "  " .. nm,
                TextColor3 = COL.text,
                Font = Enum.Font.Gotham,
                TextSize = 12,
                TextXAlignment = Enum.TextXAlignment.Left,
                BorderSizePixel = 0,
                ZIndex = 14,
                AutoButtonColor = false,
            }, Bot.eggDropList)
            corner(b, 5)
            b.MouseButton1Click:Connect(function()
                if dead() then return end
                CFG.EggName = nm
                EggLive.at = 0
                if Bot.hatchState then
                    Bot.hatchState.travelParkEgg, Bot.hatchState.travelParkUntil, Bot.hatchState.travelFailN, Bot.hatchState.travelAt = nm, nil, 0, 0
                end
                Bot.saveSettings()
                Bot.eggDropOpen = false
                if Bot.eggDropList then Bot.eggDropList.Visible = false end
                if Bot.eggDropFrame then Bot.eggDropFrame.Size = UDim2.new(1, -4, 0, 34) end
                local live = eggLiveNames()
                local li = 0
                for i, x in ipairs(live) do if x == nm then li = i break end end
                log(("egg picked: %s (%d/%d live)"):format(nm, li, #live))
                if Bot.eggPickRefresh then Bot.eggPickRefresh() end
            end)
        end
    end
end
task.spawn(function()
    while true do
        if dead() then break end
        local okR, errR = pcall(Bot.eggPickRefresh)
        if not okR then log("egg picker refresh error: " .. tostring(errR):sub(1, 140)) end
        task.wait(10)
    end
end)

-- v119: background rift scan. Every 30 s, read the live rifts and
-- refresh the priority header. Only while the bot runs. The hatch
-- loop interrupt above does the jumping; this thread keeps the
-- header and logs current when several picked rifts are live.
task.spawn(function()
    while true do
        if dead() then break end
        if Bot.running and CFG.RiftAuto then
            local okS, errS = pcall(function()
                local active = Bot.riftActiveList()
                if Bot._riftPrioStateLbl then
                    local onN = 0
                    for _, pn in ipairs(CFG.RiftPrios or {}) do
                        for _, r in ipairs(active or {}) do
                            if r.name == pn and r.model and r.model.Parent then onN += 1 break end
                        end
                    end
                    Bot._riftPrioStateLbl.Text = ("rift priority: %d of %d active | %s"):format(
                        onN, #(CFG.RiftPrios or {}),
                        onN > 0 and "will jump" or "none active - hatching normal egg")
                end
                if Bot._riftPrioRebuild then pcall(Bot._riftPrioRebuild, active) end
            end)
            if not okS then log("rift scan error: " .. tostring(errS):sub(1, 140)) end
            local want, wp = nil, nil
            local okW, wv, wpp = pcall(Bot.riftWanted, Bot._riftActive)
            if okW then want, wp = wv, wpp end
            if want then
                log(("rift scan: priority %s %s is active (luck %s)"):format(
                    tostring(wp or "?"), tostring(want.name), tostring(want.luck or "?")))
            end
        end
        task.wait(30)
    end
end)

------------------------------------------------------------------ onboarding
local ONB_ACTION = {
    ["tutorial-1"] = "blow",
    ["tutorial-2"] = "sell",
    ["tutorial-3"] = "hatch",
    ["tutorial-4"] = "gum",
    ["tutorial-5"] = "blow",
    ["tutorial-6"] = "hatch",
    ["tutorial-7"] = "climb",
}

-- bubbles the tutorial asks for before a climb (TutorialUtil.Climbs)
-- TutorialUtil.Climbs: bubbles needed for the climb TO that island
-- (Floating Island is the first launch, needs 550; see IsReadyToLaunch).
local ONB_CLIMB = {
    ["Floating Island"] = 550,
    ["Outer Space"] = 550,
    ["Twilight"] = 1750,
    ["The Void"] = 12500,
    ["Zen"] = 25000,
}

local function tutorialState(d)
    local done = d.QuestsCompleted or {}
    local live = {}
    for _, q in ipairs(d.Quests or {}) do
        if type(q) == "table" and q.Id then live[q.Id] = q end
    end
    for i = 1, 30 do
        local id = "tutorial-" .. i
        if done[id] == nil then
            if live[id] then
                return i, id, live[id]
            end
            return nil, nil, nil
        end
    end
    return nil, nil, nil
end

local function requirement(task)
    if type(task) ~= "table" then return nil end
    if QuestUtil and type(QuestUtil.GetRequirement) == "function" then
        local ok, n = pcall(function() return QuestUtil:GetRequirement(task) end)
        if ok and type(n) == "number" then return n end
    end
    return task.Amount
end

-- One-line task text for logs and labels. Mirrors the fields the game
-- UI uses (QuestUtil FormatTask): Type, Egg, Name, Rarity, Shiny, Mythic.
-- e.g. "Hatch 10 Hollygala Egg" or "Hatch 1 Epic Pet".
local function taskDetail(task)
    if type(task) ~= "table" then return "?" end
    local t = task.Type or "?"
    local amt = tonumber(task.Amount)
    local amtStr = amt and (" " .. fmtNum(amt)) or ""
    if t == "Hatch" then
        if task.Egg then return ("Hatch%s %s"):format(amtStr, task.Egg) end
        local bits = {}
        if task.Mythic then bits[#bits + 1] = "Mythic" end
        if task.Shiny then bits[#bits + 1] = "Shiny" end
        if task.Rarity then bits[#bits + 1] = tostring(task.Rarity) end
        bits[#bits + 1] = task.Name and tostring(task.Name) or "Pet"
        return ("Hatch%s %s"):format(amtStr, table.concat(bits, " "))
    elseif t == "Bubbles" then
        return "Bubbles" .. amtStr
    elseif t == "Sell" then
        local area = task.Area and (" on " .. tostring(task.Area)) or ""
        return "Sell" .. amtStr .. area
    elseif t == "Collect" then
        local nm = "?"
        if type(task.Item) == "table" then
            nm = tostring(task.Item.Name or task.Item.Currency or task.Item.Type or "?")
        end
        return "Collect " .. nm .. amtStr
    elseif t == "Purchase" then
        local nm = type(task.Purchased) == "table" and (task.Purchased.Name or "?") or "?"
        return "Buy " .. tostring(nm)
    end
    return t .. amtStr
end

local function itemCost(path, name)
    if type(name) ~= "string" or name == "" then return nil, nil end
    local ok, defs = pcall(function() return require(path) end)
    if not ok or type(defs) ~= "table" then return nil, nil end
    local def = defs[name]
    if type(def) ~= "table" then return nil, nil end
    local c = def.Cost
    if type(c) == "table" and c.Type == "Currency" then
        return tonumber(c.Amount), (c.Currency or "Coins")
    end
    if type(c) == "number" then
        return c, "Coins"
    end
    return nil, nil
end

local function balanceOf(cur)
    local d = playerData()
    if not d then return nil end
    local v = d[cur or "Coins"]
    if type(v) == "table" then v = v.Amount end
    return tonumber(v)
end

local function bubbleCap()
    local d = playerData()
    local name = d and type(d.Bubble) == "table" and d.Bubble.Gum or nil
    if type(name) ~= "string" then return nil end
    local ok, defs = pcall(function() return require(RS.Shared.Data.Gum) end)
    if not ok or type(defs) ~= "table" or type(defs[name]) ~= "table" then return nil end
    return tonumber(defs[name].Storage)
end

-- Too poor for the next item: blow bubbles, sell them, repeat until affordable.
local function farmCoins(need, have, what)
    local d = playerData()
    if not d then return false end
    local bubbles = tonumber(d.Bubble and d.Bubble.Amount) or 0
    local cap = bubbleCap() or 100
    local full = bubbles >= math.max(1, cap * 0.85)
    if full and bubbles > 0 then
        local mult, sarea = sellAtBest()
        Pick.sold += 1
        Onb.detail = ("selling at %s to buy %s | %s / %s"):format(
            sellWhereText(mult, sarea), what or "item", fmtNum(have), fmtNum(need))
    else
        fire("BlowBubble")
        Onb.blows += 1
        Onb.detail = ("farming coins for %s | %s / %s (blow %d)"):format(
            what or "item", fmtNum(have), fmtNum(need), Onb.blows)
    end
    return true
end

local function cheapestGum()
    local ok, mod = pcall(function() return require(RS.Shared.Data.Gum) end)
    if not ok or type(mod) ~= "table" then return nil end
    local bestName, bestCost
    for name, def in pairs(mod) do
        if type(name) == "string" and type(def) == "table" then
            local cost = def.Cost
            local amount
            if type(cost) == "table" then amount = tonumber(cost.Amount) end
            amount = amount or tonumber(def.Price)
            if amount and (not bestCost or amount < bestCost) then
                bestName, bestCost = name, amount
            end
        end
    end
    return bestName, bestCost
end

areaInput = function(area)
    if type(area) ~= "string" then return nil end
    local worlds = WS:FindFirstChild("Worlds")
    local ow = worlds and worlds:FindFirstChild("The Overworld")
    local islands = ow and ow:FindFirstChild("Islands")
    local node = islands and islands:FindFirstChild(area)
    local island = node and node:FindFirstChild("Island")
    if not island then return nil end
    local direct = island:FindFirstChild("Input")
    if direct and direct:IsA("BasePart") then return direct end
    for _, d in ipairs(Bot.descOfType(island, "BasePart")) do
        if d.Name == "Input" then return d end
    end
    return nil
end

local function climbNeed(area)
    if TutorialUtil and type(TutorialUtil.Climbs) == "table" then
        local c = TutorialUtil.Climbs[area]
        if type(c) == "table" then return tonumber(c.Bubbles) end
    end
    return nil
end

function eggIslandName(eggName)
    local ok, defs = pcall(function() return require(RS.Shared.Data.Eggs) end)
    if ok and type(defs) == "table" then
        local def = defs[eggName]
        if type(def) == "table" then
            local w = (type(def.World) == "string" and def.World ~= "") and def.World or nil
            if type(def.Island) == "string" and def.Island ~= "" then return def.Island, w end
            -- v109: event eggs carry Event="event-<id>" and no
            -- island (Flaming Egg, v108 self-test). Hand the
            -- event to eggEventArea via the world slot so travel
            -- can find the event area; see eggEventArea below.
            if type(def.Event) == "string" and def.Event ~= "" then return nil, def.Event end
            if type(def.Area) == "string" and def.Area ~= "" then return def.Area, w end
            -- v108: eggs missing from our island table (Flaming Egg,
            -- v107 self-test: island showed "- / -" and travel fell
            -- back to the Overworld spawn, so the model never
            -- loaded). Read the island from the def's own string
            -- fields: a value that names an island folder in any
            -- loaded world, or a known island name, is the island.
            local knownIslands = {
                ["Floating Island"] = true, ["Outer Space"] = true, ["Twilight"] = true,
                ["The Void"] = true, ["Zen"] = true,
                ["Dice Island"] = true, ["Minecart Forest"] = true, ["Robot Factory"] = true,
                ["Hyperwave Island"] = true, ["Fisher's Island"] = true,
                ["Blizzard Hills"] = true, ["Poison Jungle"] = true,
                ["Infernite Volcano"] = true, ["Lost Atlantis"] = true,
                ["Dream Island"] = true, ["Classic Island"] = true,
            }
            local function islandMatch(v)
                if type(v) ~= "string" or v == "" or v == w then return nil end
                local worlds = WS:FindFirstChild("Worlds")
                if worlds then
                    for _, wn in ipairs(worlds:GetChildren()) do
                        local holder = wn:FindFirstChild("Islands") or wn:FindFirstChild("Areas")
                        if holder and holder:FindFirstChild(v) then
                            return v, w or wn.Name
                        end
                    end
                end
                if knownIslands[v] then return v, w end
                return nil
            end
            for k, v in pairs(def) do
                if k ~= "World" then
                    local hit, hw = islandMatch(v)
                    if hit then return hit, hw end
                    if type(v) == "table" then
                        for _, vv in pairs(v) do
                            local hit2, hw2 = islandMatch(vv)
                            if hit2 then return hit2, hw2 end
                        end
                    end
                end
            end
            if w and w ~= "The Overworld" then return w, w end
            return nil, w
        end
    end
    -- tagged spawn points carry the island on an attribute or an ancestor
    for _, d in ipairs(Coll:GetTagged("Egg")) do
        if d:IsA("Model") and d.Name:lower() == eggName:lower() then
            local isl = d:GetAttribute("Island") or d:GetAttribute("Area")
            if type(isl) == "string" and isl ~= "" then return isl, nil end
            local node = d
            while node and node ~= WS do
                if node.Name == "The Overworld" then break end
                if node:IsA("Model") or node:IsA("Folder") then
                    for _, sib in ipairs(node:GetChildren()) do
                        if sib.Name == "EggPlatformSpawn" or sib.Name == "Ei" then return node.Name, nil end
                    end
                end
                node = node.Parent
            end
        end
    end
    return nil, nil
end

-- v109: the event area instance for an egg whose def names an
-- Event ("event-<id>"). Event areas sit as top-level folders in
-- Workspace (Christmas26, IcePalace, ...). The def id is only a
-- hint: the real area is the top-level folder whose name matches
-- the event id or the egg's home folder, and that folder's Spawn
-- part is the game's Teleport target. Returns the area instance
-- or nil. Called by travel (eggTeleportTarget) and the self-test.
function eggEventArea(eggName)
    local evId
    local ok, defs = pcall(function() return require(RS.Shared.Data.Eggs) end)
    if ok and type(defs) == "table" and type(defs[eggName]) == "table" then
        local def = defs[eggName]
        if type(def.Event) == "string" and def.Event ~= "" then evId = def.Event end
    end
    -- EGG_INFO is declared far below this function (line ~4885);
    -- reading it here captures a nil global. The known event
    -- eggs and their home areas are spelled out instead (v110,
    -- the v109 Hollygala self-test missed its own home area).
    local homes = {
        ["Santa Egg"] = "Christmas26", ["Starlight Egg"] = "Christmas26",
        ["Hollygala Egg"] = "Christmas26", ["Northern Egg"] = "Christmas26",
    }
    local home = homes[eggName]
    if not evId and not home then return nil end
    local needles = {}
    if evId then
        needles[#needles + 1] = evId:lower()
        local short = evId:lower():gsub("^event%-", "")
        if short ~= "" and short ~= evId:lower() then needles[#needles + 1] = short end
    end
    if home then needles[#needles + 1] = tostring(home):lower() end
    local function matches(inst)
        local nm = inst.Name:lower()
        for _, n in ipairs(needles) do
            if nm == n or nm:find(n, 1, true) then return true end
        end
        return false
    end
    -- 1. a top-level area folder (Christmas26, IcePalace, ...).
    for _, c in ipairs(WS:GetChildren()) do
        if (c:IsA("Folder") or c:IsA("Model")) and matches(c) then return c end
    end
    -- 2. an event-world folder under Workspace.Worlds.
    local worlds = WS:FindFirstChild("Worlds")
    if worlds then
        for _, c in ipairs(worlds:GetChildren()) do
            if matches(c) then return c end
        end
    end
    -- 3. Christmas26 fallback: the known event eggs live there.
    local xm = WS:FindFirstChild("Christmas26")
    if xm and evId and evId:lower():find("christmas", 1, true) then return xm end
    return nil
end

-- Island Input/Output pads are teleport pads, not floors: CanCollide is
-- false, and they can sit below or beside the real island ground. Landing
-- on the pad puts the character in mid-air and the fall starts (Outer
-- Space: the Input pad sits at the island edge, its ground is ~30 studs
-- away). Worse, the nearest solid ground to that pad can be a machine top
-- (the Rebirth Machine), which also fails the area check for a flavor buy.
-- So travel resolves to a real stand point instead: the island Shop Root
-- for flavors (the pad the shop UI opens at), the EggPlatformSpawn floor
-- for eggs, and only then the nearest solid ground by raycast. All of
-- these are cached per island. The raw marker position is the last
-- fallback and must never be parked on directly for a buy or hatch.
local TravelGround = {}
local function solidGroundNear(island, anchor, cacheKey)
    if cacheKey and TravelGround[cacheKey] then return TravelGround[cacheKey] end
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Include
    params.FilterDescendantsInstances = { island }
    -- Scan a grid around the anchor and collect every solid top. The
    -- Void Input (Y 10066) sits ~77 studs BELOW its walkable deck
    -- (top ~10143), and climb stages float above the deck, so "nearest
    -- column" can land on a stage or under the island. Pick the most
    -- common height band (the deck), then the nearest point in it.
    local tops = {}
    for dx = -120, 120, 10 do
        for dz = -120, 120, 10 do
            local d2 = dx * dx + dz * dz
            if d2 <= 14400 then
                local hit = WS:Raycast(Vector3.new(anchor.X + dx, anchor.Y + 400, anchor.Z + dz), Vector3.new(0, -800, 0), params)
                if hit and hit.Instance.CanCollide and hit.Normal.Y > 0.6 then
                    table.insert(tops, { pos = hit.Position, d2 = d2 })
                end
            end
        end
    end
    if #tops == 0 then return nil end
    local bands = {}
    for _, t in ipairs(tops) do
        local k = math.floor(t.pos.Y / 5) * 5
        bands[k] = (bands[k] or 0) + 1
    end
    local deckY, deckN = nil, 0
    for k, n in pairs(bands) do
        if n > deckN then deckY, deckN = k, n end
    end
    local best, bestD = nil, math.huge
    for _, t in ipairs(tops) do
        if math.abs(t.pos.Y - deckY) < 5 and t.d2 < bestD then
            best, bestD = t.pos, t.d2
        end
    end
    if best and cacheKey then TravelGround[cacheKey] = best end
    return best
end

local function islandTravelPos(node, islandName, kind)
    local island = node:FindFirstChild("Island", true) or node
    local cacheKey = islandName .. ":" .. tostring(kind)
    if TravelGround[cacheKey] then return TravelGround[cacheKey] end
    local function remember(p)
        if p then TravelGround[cacheKey] = p end
        return p
    end
    -- Flavors are bought at the shop: stand on the Shop Root. Its floor is
    -- solid decoration ground on every island that has a shop.
    if kind == "flavor" then
        local shop = island:FindFirstChild("Shop", true)
        local root = shop and shop:FindFirstChild("Root", true)
        if root and root:IsA("BasePart") then return remember(root.Position) end
    end
    -- Eggs hatch at their platform spawn: stand on its floor part.
    if kind == "egg" then
        local spawn = island:FindFirstChild("EggPlatformSpawn", true)
        if spawn then
            local floor = spawn:FindFirstChild("Part", true)
            if floor and floor:IsA("BasePart") then return remember(floor.Position) end
            local ok, p = pcall(function() return spawn:GetPivot().Position end)
            if ok and type(p) == "Vector3" then return remember(solidGroundNear(island, p, cacheKey..":ground") or p) end
        end
    end
    local anchor
    for _, n in ipairs({ "EggPlatformSpawn", "EggPlatform", "PlatformSpawn", "Spawn", "Input" }) do
        local hit = island:FindFirstChild(n, true)
        if hit and hit:IsA("BasePart") then
            anchor = hit.Position
            break
        elseif hit and hit:IsA("Model") then
            local ok, p = pcall(function() return hit:GetPivot().Position end)
            if ok and type(p) == "Vector3" then
                anchor = p
                break
            end
        end
    end
    if anchor then return remember(solidGroundNear(island, anchor, cacheKey..":ground") or anchor) end
    local ok, p = pcall(function() return island:GetPivot().Position end)
    if ok and type(p) == "Vector3" then return remember(solidGroundNear(island, p, cacheKey..":ground") or p) end
    return nil
end

-- Where to stand so the client spawns the egg: its own stand if we have one,
-- else the island's EggPlatformSpawn, else the island Input pad. Parking on
-- the hub Shop pad never loads a higher-island egg.
local function eggTravelPos(eggName)
    local islandName, worldName = eggIslandName(eggName)
    if islandName then
        local worlds = WS:FindFirstChild("Worlds")
        local wname = worldName or "The Overworld"
        local w = worlds and worlds:FindFirstChild(wname)
        local holder = w and (w:FindFirstChild("Islands") or w:FindFirstChild("Areas"))
        local node = holder and holder:FindFirstChild(islandName)
        if node then
            local pos = islandTravelPos(node, islandName, "egg")
            if pos then return pos, islandName end
        end
        return nil, islandName
    end
    -- no island in the def: go to the egg's world spawn (Overworld hub
    -- FastTravel, or the event spawn) and let the finder look again.
    local spawnName = (worldName == "Minigame Paradise" and "Minigame Paradise") or "The Overworld"
    local worlds = WS:FindFirstChild("Worlds")
    local w = worlds and worlds:FindFirstChild(spawnName)
    local ft = w and w:FindFirstChild("FastTravel")
    local sp = ft and ft:FindFirstChild("Spawn")
    if sp and sp:IsA("BasePart") then return sp.Position, worldName or spawnName end
    local xm = WS:FindFirstChild("Christmas26")
    local xs = xm and xm:FindFirstChild("Spawn")
    if xs and xs:IsA("BasePart") then return xs.Position, worldName or "Christmas" end
    return nil, worldName
end

-- Flavors belong to an island (Gold = Outer Space) and the server checks
-- the area, so travelling there comes first. The hub shop pad never counts.
local function flavorTravelPos(flavorName)
    local ok, defs = pcall(function() return require(RS.Shared.Data.Flavors) end)
    if not ok or type(defs) ~= "table" then return nil, nil end
    local def = defs[flavorName]
    if type(def) ~= "table" then return nil, nil end
    local areaName = (type(def.Area) == "string" and def.Area ~= "") and def.Area or nil
    if not areaName then return nil, nil end
    local worlds = WS:FindFirstChild("Worlds")
    local ow = worlds and worlds:FindFirstChild("The Overworld")
    local islands = ow and ow:FindFirstChild("Islands")
    local node = islands and islands:FindFirstChild(areaName)
    if not node then return nil, areaName end
    local pos = islandTravelPos(node, areaName, "flavor")
    if pos then return pos, areaName end
    return nil, areaName
end

-- Onboarding hatch: coins first (Lunar costs 100k), then travel to the egg's
-- own island so the client chunker spawns the egg model, then hatch by name.
local function onbHatch(eggName)
    if not eggName then return false end
    local amount, cur = itemCost(RS.Shared.Data.Eggs, eggName)
    local have = balanceOf(cur or "Coins")
    if amount and have and have < amount then
        return farmCoins(amount, have, "egg " .. eggName)
    end
    local now = os.clock()
    if Onb.buyAt > now then return false end
    local egg = findEggByName(eggName)
    if egg then
        local pos = eggPosition(egg)
        if pos then
            if not goTo(pos, CFG.HatchStand) then return false end
            task.wait(0.2)
            if not Onb.unlocked and egg:GetAttribute("Unlocked") == false and Onb.hatches >= 4 then
                fire("UnlockHatchingZone")
                Onb.unlocked = true
                log("unlock hatching zone sent")
            end
        end
    else
        Onb.buyAt = now + 1.5
        local dest, islandName = eggTravelPos(eggName)
        if dest then
            goTo(dest, CFG.HatchStand)
            Onb.detail = ("travelling to %s egg on %s"):format(eggName, islandName or "?")
            return true
        end
        Onb.detail = ("egg missing, firing by name refused (not in live list): %s"):format(eggName)
        return true
    end
    Onb.buyAt = now + 1.5
    fire("HatchEgg", eggName, 1)
    Onb.hatches += 1
    Onb.detail = ("hatching %s (%d)"):format(eggName, Onb.hatches)
    return true
end

-- Shop stands work like the game's Activation check: the client opens
-- the GumShop only when the character root is near the Shop Root in XZ
-- (within Root.Size.Y/2 studs) and within 10 studs in Y of it. Parking
-- 3 studs above the Root centre passes that check. The server then
-- accepts GumShopPurchase only from that area, so travel+park must
-- finish before we fire. shopStand returns the Root part for an area
-- name ("The Overworld" = hub shop, else the island's own Shop).
local function shopStand(areaName)
    local worlds = WS:FindFirstChild("Worlds")
    local ow = worlds and worlds:FindFirstChild("The Overworld")
    if not ow then return nil end
    local shop
    if areaName == "The Overworld" or areaName == nil then
        shop = ow:FindFirstChild("Shop")
    else
        local islands = ow:FindFirstChild("Islands")
        local node = islands and islands:FindFirstChild(areaName)
        local island = node and node:FindFirstChild("Island", true)
        shop = island and island:FindFirstChild("Shop", true)
    end
    local root = shop and shop:FindFirstChild("Root", true)
    if root and root:IsA("BasePart") then return root end
    return nil
end

-- Park on a shop stand and wait for the game client to register the
-- area (its Activation loop runs every 0.2s). Returns true when parked.
local function parkAtShop(root)
    if not root then return false end
    if not goTo(root.Position, CFG.StandOffset) then return false end
    task.wait(0.6)
    return true
end

local function onbGum(want)
    local name, cost = nil, nil
    if type(want) == "string" and want ~= "" then
        name = want
    else
        name, cost = cheapestGum()
    end
    if not name then
        Onb.detail = "gum list unreadable"
        return false
    end
    local amount, cur = itemCost(RS.Shared.Data.Gum, name)
    cost = amount or cost or 0
    local have = balanceOf(cur or "Coins")
    if amount and have and have < amount then
        return farmCoins(amount, have, "gum " .. name)
    end
    local now = os.clock()
    if Onb.buyAt > now then return false end
    Onb.buyAt = now + 1.5
    local okGumDefs, gumDefs = pcall(function() return require(RS.Shared.Data.Gum) end)
    local gumArea = okGumDefs and type(gumDefs) == "table" and type(gumDefs[name]) == "table" and gumDefs[name].Area or nil
    parkAtShop(shopStand(gumArea) or findPad("Shop", "Root"))
    fire("GumShopPurchase", name)
    Onb.gums += 1
    Onb.detail = ("gum %s (%d)"):format(name, cost or 0)
    return true
end

local function onbClimb(area)
    if type(area) ~= "string" or area == "" then
        Onb.detail = "step has no island name"
        return false
    end
    local d = playerData()
    local need = climbNeed(area) or ONB_CLIMB[area]
    local have = d and d.Bubble and tonumber(d.Bubble.Amount) or 0
    -- Hold the full climb amount before parking in the unlock box.
    -- v19 parked centre with too few bubbles (cap 400 blown) and the
    -- server could not unlock. No cap now: blow until held. If the
    -- bubble is at gum storage cap and still short, sell is wrong
    -- (selling drops the amount) -- log it once and keep trying.
    if need and have < need then
        local gumName = d and d.Bubble and d.Bubble.Gum
        fire("BlowBubble")
        Onb.blows += 1
        Onb.climbBlows += 1
        Onb.detail = ("keep bubbles for %s: %s / %s (gum %s)"):format(area, fmtNum(have), fmtNum(need), tostring(gumName))
        if Onb.climbBlows % 200 == 0 then
            log(("climb to %s: holding %s / %s bubbles - keep blowing"):format(area, fmtNum(have), fmtNum(need)))
        end
        return true
    end
    -- A climb is a bounce, not a teleport to the target island. The game
    -- client (Client.Effects.Physics, hookTrampoline) triggers a bounce
    -- when the local player's character touches the trampoline "Bounce"
    -- part: it then sets the root's AssemblyLinearVelocity straight up
    -- to 75 + JumpPower * max(1, Power), Power from the Trampoline model
    -- (1.5 on islands and stages, 2 on the hub). There is no remote.
    -- Older code parked the character on the From island's Input pad
    -- while it was still below the target island. The character there
    -- is far below the target, so the portal branch fired every tick,
    -- forever, and the bounce never ran. The user saw the character
    -- spam-teleport to a spot offset from the trampoline pad: the From
    -- island's travel ground is picked near its Input/egg anchor, and
    -- that anchor lines up with the Return portal, the trampoline and
    -- the pad, hence the straight line.
    --
    -- New order, checked top to bottom each tick:
    --   1. If the target island Input is the island we are already on
    --      or just below its height band, we are at the top: park on
    --      its Input to finish (park lifts out of solid geometry, so
    --      The Void's low Input pad cannot bury the character).
    --   2. Else take the next stage trampoline above us toward the
    --      target Input and bounce on it (see below). Only when the
    --      character is still at the hub / below every stage band do
    --      we ride the From island's portal Input pad instead -- and
    --      only ONCE per 4 seconds, guarded by Onb.portalAt, so the
    --      character cannot spam-teleport to the pad.
    --   3. The hub trampoline is the entry hop for Floating Island.
    --      With a full bubble the client itself flies the character
    --      to the Floating Island Input (launchToFirstIsland), so one
    --      hub bounce can complete that step.
    -- Bounce method per hop (same as v11 for the first hop, now also
    -- for every stage hop): park ABOVE the Bounce part, zero the fall
    -- speed, then let gravity carry the character down through the
    -- Bounce volume so the client's Touched handler fires exactly as
    -- for a real falling player. Park without zeroing first would
    -- keep the old fall speed and could blow straight past, or the
    -- 0.5s client debounce could eat the touch. We watch for a rise
    -- for up to 1.2s. No rise = no touch registered (teleport-in miss):
    -- fall back at THIS hop to the client's own launch velocity
    -- formula, applied directly at the Bounce. Each hop has its own
    -- try/fallback, so one bad hop cannot stall the whole climb.
    -- Areas chain in TutorialUtil.Climbs: hub -> Floating -> Outer
    -- Space -> Twilight -> The Void -> Zen, each "From" the previous.
    local fromArea = nil
    if TutorialUtil and type(TutorialUtil.Climbs) == "table" and type(TutorialUtil.Climbs[area]) == "table" then
        fromArea = TutorialUtil.Climbs[area].From
    end
    if not fromArea then
        local chain = { ["Outer Space"] = "Floating Island", ["Twilight"] = "Outer Space", ["The Void"] = "Twilight", ["Zen"] = "The Void" }
        fromArea = chain[area]
    end
    local worlds = WS:FindFirstChild("Worlds")
    local ow = worlds and worlds:FindFirstChild("The Overworld")
    local islands = ow and ow:FindFirstChild("Islands")
    local function islandNode(name)
        return islands and islands:FindFirstChild(name)
    end
    local function islandOf(node)
        return node and node:FindFirstChild("Island", true)
    end
    local function trampOf(node)
        local island = islandOf(node)
        return island and island:FindFirstChild("Trampoline", true)
    end
    local function bounceOf(tramp)
        local bounce = tramp and tramp:FindFirstChild("Bounce", true)
        if bounce and bounce:IsA("BasePart") then return bounce end
        local root = tramp and tramp:FindFirstChild("Root", true)
        if root and root:IsA("BasePart") then return root end
        return nil
    end
    local function inputPart(node)
        local island = islandOf(node)
        local inp = island and island:FindFirstChild("Input")
        if inp and inp:IsA("BasePart") then return inp end
        if island then
            for _, x in ipairs(Bot.descOfType(island, "BasePart")) do
                if x.Name == "Input" then return x end
            end
        end
        return nil
    end
    local function rootPart()
        local char = LP.Character
        if char then return char:FindFirstChild("HumanoidRootPart") end
        return nil
    end
    local me = here()
    -- Trigger one bounce exactly like the client expects: fall through
    -- the Bounce volume from above. Returns true when the character
    -- rose (upward velocity or height gained), false when nothing
    -- happened within the wait window.
    local function tryBounce(tramp, label)
        local bounce = bounceOf(tramp)
        if not bounce then return false end
        local root = rootPart()
        if not root then return false end
        local power = tonumber(tramp:GetAttribute("Power")) or 1.5
        local dropY = bounce.Position.Y + bounce.Size.Y / 2 + 12
        -- Straight drop: same X/Z as the Bounce centre, clearly above
        -- its top face, so the fall passes through the whole volume.
        -- No horizontal offset, no raycast lift tricks from park() can
        -- move us beside the pad: park() only lifts Y when a solid top
        -- is above the target, and above a trampoline the first solid
        -- below is the stage/island deck under it, not above dropY.
        goTo(Vector3.new(bounce.Position.X, dropY, bounce.Position.Z))
        pcall(function() root.AssemblyLinearVelocity = Vector3.zero end)
        -- Rise is measured from the DROP point, not from where we were
        -- before the park. The park itself puts us above the old
        -- position, so comparing with the pre-park height would fake
        -- a rise before the Bounce is even touched. A real bounce
        -- launches us back up past the drop point.
        local baseY = dropY
        do
            local r0 = rootPart()
            if r0 then baseY = r0.Position.Y end
        end
        local t0 = os.clock()
        local rose = false
        while os.clock() - t0 < 1.2 do
            task.wait(0.05)
            local r = rootPart()
            if not r then break end
            if r.AssemblyLinearVelocity.Y > 10 then rose = true; break end
            if r.Position.Y > baseY + 8 then rose = true; break end
        end
        Onb.climbs += 1
        if rose then
            Onb.detail = ("bounced to %s (%s, power %s)"):format(area, label, tostring(power))
        else
            Onb.detail = ("bounce no rise to %s (%s)"):format(area, label)
        end
        return rose
    end
    -- Per-hop fallback when Touched never fires (teleport-in registered
    -- no touch, or the client debounce ate it): apply the client's own
    -- launch velocity directly. Same formula hookTrampoline uses.
    local function directLaunch(tramp)
        local root = rootPart()
        local hum = LP.Character and LP.Character:FindFirstChildOfClass("Humanoid")
        if not root then return false end
        local jumpPower = (hum and tonumber(hum.JumpPower)) or 50
        local power = math.max(1, tonumber(tramp and tramp:GetAttribute("Power")) or 1.5)
        local vel = 75 + jumpPower * power
        pcall(function() root.AssemblyLinearVelocity = Vector3.new(0, vel, 0) end)
        return true
    end
    local function bounceOn(tramp, label)
        if tryBounce(tramp, label) then return true end
        -- No rise seen. Give the bounce a short grace window first:
        -- the Touched launch can land just after our first check if
        -- the drop took longer than expected (frame hitch, slow fall).
        -- Re-check height/speed before the fallback, so we never cut a
        -- good bounce short with our own launch.
        local root2 = rootPart()
        if root2 then
            local y0 = root2.Position.Y
            local t1 = os.clock()
            while os.clock() - t1 < 0.6 do
                task.wait(0.05)
                local r = rootPart()
                if not r then break end
                if r.AssemblyLinearVelocity.Y > 10 or r.Position.Y > y0 + 8 then
                    Onb.detail = ("bounced to %s (%s)"):format(area, label)
                    return true
                end
            end
        end
        local ok = directLaunch(tramp)
        if ok then
            Onb.detail = ("bounce fallback launch to %s (%s)"):format(area, label)
        end
        return ok
    end
    -- Stage trampolines: every CollectionService "Trampoline"-tagged
    -- model under Workspace.Stages has a Bounce part and Power 1.5.
    -- The stages form overlapping bands from the hub up past every
    -- island Input, so from any height there is a stage trampoline
    -- above us, and hopping up them one bounce at a time climbs to
    -- the next island exactly like a player does. Skip the island
    -- trampolines themselves: they are not under Stages. Pick the
    -- bounce with the smallest centre height that is still above the
    -- character's root (strictly higher centre, and not already
    -- passed). Among near-ties prefer the closest X/Z so we do not
    -- zig-zag across the map between two stages at similar heights.
    local function nextHop()
        local stages = WS:FindFirstChild("Stages")
        if not stages then return nil end
        local best, bestBounce, bestTramp = nil, nil, nil
        for _, d in ipairs(Bot.descOfType(stages, "Model")) do
            if d.Name == "Trampoline" then
                local b = bounceOf(d)
                if b and b.Position.Y > me.Y + 2 then
                    local dy = b.Position.Y - me.Y
                    local dz2 = (b.Position.X - me.X) ^ 2 + (b.Position.Z - me.Z) ^ 2
                    local score = dy + math.sqrt(dz2) * 0.25
                    if not best or score < best then
                        best, bestBounce, bestTramp = score, b, d
                    end
                end
            end
        end
        return bestTramp, bestBounce
    end
    local targetNode = islandNode(area)
    local targetInput = inputPart(targetNode)
    -- At the top: already on/just below the target Input height band.
    -- Land on the Input pad to finish the step. Guarded by height so
    -- this never runs while we are still far below (that was the
    -- spam-teleport loop in v11).
    if targetInput and me.Y >= targetInput.Position.Y - 40 then
        -- Registration is not the Input pad. The server unlocks an
        -- area when the character is inside its UnlockHitbox volume
        -- (Zen: 512x30x512 at 16,15954,-35) with the climb bubble
        -- amount. The Input pad is at the island edge (3,15938,88),
        -- below the deck and outside the centre. Parking there
        -- loops "arrived" forever with no unlock (Step 21, Zen).
        -- Land on the real deck centre instead: GemGenie pivot
        -- (5,15974,-1) for Zen, island pivot otherwise, lifted by
        -- park(). Then verify in data: if AreasUnlocked[area] is
        -- still nil after parking, keep bouncing toward centre --
        -- never claim arrival from height alone.
        -- Resolve each candidate separately. v19 chained
        -- islandOf(node) and ...FindFirstChild: when the first call
        -- returned nil the whole chain short-circuited, centre stayed
        -- nil, and dest silently fell back to the edge Input pad
        -- (live log: dest=3.1,15938,88). Log proves it. Now: try
        -- GemGenie, then UnlockHitbox centre, then island pivot --
        -- any one that yields a Vector3 wins.
        local centre = nil
        local isl2 = islandOf(targetNode)
        if isl2 then
            local genie = isl2:FindFirstChild("GemGenie", true)
            if genie then
                local ok, p = pcall(function() return genie:GetPivot().Position end)
                if ok and type(p) == "Vector3" then centre = p end
            end
            if not centre then
                local uh = isl2:FindFirstChild("UnlockHitbox", true)
                if uh and uh:IsA("BasePart") then centre = uh.Position end
            end
            if not centre then
                local ok, p = pcall(function() return isl2:GetPivot().Position end)
                if ok and type(p) == "Vector3" then centre = p end
            end
        end
        local dest = centre or targetInput.Position
        goTo(dest, 6)
        task.wait(0.4)
        local dd = playerData()
        local unlocked = dd and dd.AreasUnlocked and dd.AreasUnlocked[area] ~= nil
        Onb.climbs += 1
        if unlocked then
            Onb.detail = ("arrived at %s centre - unlocked (%d)"):format(area, Onb.climbs)
            Onb.hop, Onb.hopTry, Onb.hopTried = nil, 0, 0
            return true
        end
        local rp = rootPart()
        Onb.detail = ("at %s centre, unlock not registered Y=%s need=%s (%d)"):format(
            area, rp and math.floor(rp.Position.Y) or "?", fmtNum(need or 0), Onb.climbs)
        if Onb.climbs <= 3 or Onb.climbs % 10 == 0 then
            log(("climb to %s: parked centre Y=%s dest=%s, AreasUnlocked still nil (need %s bubbles)"):format(
                area, rp and math.floor(rp.Position.Y) or "?", tostring(dest), fmtNum(need or 0)))
        end
        -- stay on this step: next tick re-bounces / re-parks centre.
        -- Do not fall through to portal code (Zen has no trampoline).
        return true
    end
    -- Hop up the stages toward the target. Only when a stage bounce
    -- sits above us. The first hop after a portal/arrival is the From
    -- island trampoline itself when we are standing on that island:
    -- it is the lowest bounce of the climb and under Stages? No -- it
    -- lives on the island, so check it first when close in height.
    local fromNode = fromArea and islandNode(fromArea) or nil
    if fromNode and not Onb.firstBounce then
        local tramp = trampOf(fromNode)
        local fb = tramp and bounceOf(tramp)
        if fb and math.abs(fb.Position.Y - me.Y) < 120 and (fb.Position - me).Magnitude < 400 then
            bounceOn(tramp, "from " .. fromArea)
            Onb.firstBounce = true
            return true
        end
    end
    local hopTramp, hopBounce = nextHop()
    if hopTramp and hopBounce then
        -- Remember the hop we are working on so the log shows progress
        -- and a no-rise hop is retried at the same bounce once, then
        -- the fallback launch takes over (see bounceOn).
        Onb.hop = hopBounce.Position
        bounceOn(hopTramp, ("stage Y %.0f"):format(hopBounce.Position.Y))
        return true
    end
    -- No stage above us and not near the From trampoline: we are below
    -- the climb start (hub, or under the From island). Ride the From
    -- portal ONCE per step, then let the hops above take over. The old
    -- guard was time-based (once per 4s) -- after parking, the next
    -- tick still found no hop above and parked again, forever. That
    -- was the "spam teleport to Shrine" report for Zen: its travel
    -- spot is the EggPlatformSpawn deck by the BubbleShrine.
    -- Zen has no island trampoline, so for it there is nothing to
    -- bounce on after the park either: skip the portal entirely and
    -- rely on stage hops from current height.
    local nowClock = os.clock()
    local fromTramp = fromNode and trampOf(fromNode) or nil
    local portalAllowed = fromNode and fromTramp ~= nil and not Onb.portalDone[fromArea]
    if portalAllowed then
        Onb.portalDone[fromArea] = true
        local dest = islandTravelPos(fromNode, fromArea, "travel")
        if dest then
            goTo(dest, 6)
            Onb.climbs += 1
            Onb.detail = ("portal to %s, then climb to %s (%d)"):format(fromArea, area, Onb.climbs)
            return true
        end
    end
    -- No portal (used up, or From has no trampoline): bounce the next
    -- stage above us. nextHop already ran above and found nothing
    -- higher than us within reach -- except the two high stages near
    -- Zen (Y 15970, 16578). If we are below the target Input band,
    -- bounce the lowest stage that is still above us so we rise.
    if targetInput and me.Y < targetInput.Position.Y - 40 then
        local st, sb = nextHop()
        if st and sb then
            bounceOn(st, ("stage Y %.0f"):format(sb.Position.Y))
            return true
        end
    end
    if area == "Zen" then
        -- Zen cap: no island trampoline, top stage is at Y 16578, and
        -- the Input we must reach sits at 15938. If every bounce is
        -- spent and we are still short, say so once per 30s instead
        -- of parking at the Shrine travel spot on a loop.
        if nowClock - (Onb.zenAt or 0) >= 30 then
            Onb.zenAt = nowClock
            Onb.zenStall += 1
            log(("Zen climb stalled (att %d): Y %.0f / Input %.0f - stage hops only, no portal loop"):format(
                Onb.zenStall, me.Y, targetInput and targetInput.Position.Y or -1))
        end
        Onb.detail = ("climb to Zen: stage hops only (Y %.0f)"):format(me.Y)
        return true
    end
    -- every climb yields here before the hub/last-resort tail below
    Onb.detail = ("climbing to %s from %s (%d)"):format(area, fromArea or "hub", Onb.climbs)
    -- Hub start (Floating Island): bounce on the hub trampoline
    -- (Worlds.The Overworld.Trampoline, Power 2). With a full bubble
    -- the client flies us to Floating Island by itself.
    local hubTramp = ow and ow:FindFirstChild("Trampoline", true)
    if hubTramp and targetInput and me.Y < targetInput.Position.Y - 40 then
        bounceOn(hubTramp, "from hub")
        return true
    end
    -- Last resort: stand on the target Input. park() lifts out of
    -- solid geometry, so this no longer buries the character.
    if targetInput then
        goTo(targetInput.Position, 6)
        Onb.climbs += 1
        Onb.detail = ("climbing to %s (%d)"):format(area, Onb.climbs)
        return true
    end
    Onb.detail = ("island %s not found"):format(area)
    return false
end

local function onboardOnce()
    if not CFG.Onboarding then
        Onb.detail = "off"
        return false
    end
    local d = playerData()
    if not d then
        Onb.detail = "waiting for data"
        return false
    end

    local step, id, quest = tutorialState(d)
    if not step then
        if not Onb.done then
            Onb.done = true
            Onb.detail = "complete"
            log("onboarding complete - engine idle")
        end
        onbStepLbl.Text = "onboarding complete"
        onbProgLbl.Text = "nothing to do"
        return false
    end

    Onb.done = false
    if Onb.id ~= id then
        Onb.climbBlows, Onb.stall, Onb.lastProg = 0, 0, nil
        Onb.firstBounce, Onb.hop, Onb.hopTry, Onb.hopTried, Onb.portalArea = false, nil, 0, 0, nil
        Onb.portalAt, Onb.zenStall, Onb.zenAt = 0, 0, 0
        Onb.portalDone = {}
    end
    Onb.step, Onb.id = step, id

    local task = quest and quest.Tasks and quest.Tasks[1]
    local progress = quest and quest.Progress and quest.Progress[1] or 0
    local goal = requirement(task)
    Onb.progress = progress
    local ttype = (task and task.Type) or "?"
    local where = (task and (task.Area or task.Egg or (task.Purchased and task.Purchased.Name))) or "?"

    onbStepLbl.Text = ("step %d/%s  %s %s"):format(step, id, ttype, where)
    onbProgLbl.Text = goal
        and ("%s / %s   %s"):format(fmtNum(progress), fmtNum(goal), Onb.detail)
        or ("%s   %s"):format(fmtNum(progress), Onb.detail)

    local now = os.clock()
    if now - Onb.last < CFG.OnbGap then return false end
    Onb.last = now

    local kind = ONB_ACTION[id]
    if ttype == "Bubbles" or ttype == "BlowBubbles" then
        kind = "blow"
    elseif ttype == "Sell" then
        kind = "sell"
    elseif ttype == "Hatch" then
        kind = "hatch"
    elseif ttype == "AreaUnlock" then
        kind = "climb"
    elseif ttype == "Purchase" and task.Purchased and task.Purchased.Type == "Gum" then
        kind = "gum"
    elseif ttype == "Purchase" and task.Purchased and task.Purchased.Type == "Flavor" then
        kind = "flavor"
    elseif ttype == "Playtime" then
        kind = "wait"
    end

    if kind == "blow" then
        if goal and progress >= goal then
            Onb.detail = "step done, waiting"
            return false
        end
        if Onb.lastProg == progress then Onb.stall += 1 else Onb.stall = 0 end
        Onb.lastProg = progress
        if Onb.stall >= 12 then
            -- blowing stopped counting: make room, then keep blowing
            sellAtBest()
            Onb.stall = 0
            Onb.detail = ("sold to make room (%d blows)"):format(Onb.blows)
        else
            fire("BlowBubble")
            Onb.blows += 1
            Onb.detail = ("blowing (%d)"):format(Onb.blows)
        end
        return true
    elseif kind == "sell" then
        local mult, sarea = sellAtBest()
        Onb.detail = ("selling at %s (%s)"):format(sellWhereText(mult, sarea), fmtNum(d.Bubble and d.Bubble.Amount))
        return true
    elseif kind == "hatch" then
        return onbHatch((task and task.Egg) or (id == "tutorial-3" and "Common Egg" or "Spotted Egg"))
    elseif kind == "gum" then
        return onbGum(task and task.Purchased and task.Purchased.Name)
    elseif kind == "flavor" then
        local want = task and task.Purchased and task.Purchased.Name
        if type(want) ~= "string" or want == "" then
            Onb.detail = "step has no flavor name"
            return false
        end
        -- The game client buys a new flavor with GumShopPurchase and only
        -- equips an owned one with UpdateFlavor (GumShop lines 607-612).
        -- Firing UpdateFlavor for an unowned flavor buys nothing, so the
        -- step sat at 0/1 forever. Owned/equipped comes from player data.
        local owned = type(d.Flavors) == "table" and d.Flavors[want] ~= nil
        if type(d.Bubble) == "table" and d.Bubble.Flavor == want then
            Onb.detail = ("flavor %s equipped, waiting"):format(want)
            return false
        end
        local amount, cur = itemCost(RS.Shared.Data.Flavors, want)
        local have = balanceOf(cur or "Coins")
        if amount and have and have < amount then
            return farmCoins(amount, have, "flavor " .. want)
        end
        local verb = owned and "equip" or "buy"
        local now = os.clock()
        if Onb.buyAt > now then
            Onb.detail = ("%s flavor %s | %s / %s"):format(verb, want,
                fmtNum(have or 0), amount and fmtNum(amount) or "?")
            return false
        end
        Onb.buyAt = now + 1.5
        -- travel to the flavor's own island shop first (Gold = Outer Space);
        -- the stand must register before the purchase remote is accepted.
        local dest, areaName = flavorTravelPos(want)
        if dest then
            Onb.detail = ("travelling to %s for flavor %s"):format(areaName or "?", want)
        end
        parkAtShop(shopStand(areaName) or findPad("Shop", "Root"))
        if owned then
            fire("UpdateFlavor", want)
            Onb.detail = ("equip flavor %s | %s / %s"):format(want,
                fmtNum(have or 0), amount and fmtNum(amount) or "?")
        else
            fire("GumShopPurchase", want)
            Onb.detail = ("buy flavor %s | %s / %s"):format(want,
                fmtNum(have or 0), amount and fmtNum(amount) or "?")
        end
        return true
    elseif kind == "climb" then
        return onbClimb(task and task.Area)
    elseif kind == "wait" then
        Onb.detail = "waiting (playtime step)"
        return false
    end

    Onb.detail = "no action for " .. tostring(ttype)
    return false
end

resyncBtn.MouseButton1Click:Connect(function()
    if dead() then return end
    fire("RequestDataResync")
    log("data resync sent")
end)
onbLogBtn.MouseButton1Click:Connect(function()
    if dead() then return end
    local d = playerData()
    local done = d and d.QuestsCompleted or {}
    local names = {}
    for k in pairs(done) do table.insert(names, tostring(k)) end
    table.sort(names)
    log(("onb id=%s done=[%s] detail=%s"):format(tostring(Onb.id), table.concat(names, ","), Onb.detail))
end)

--------------------------------------------------------------------- rewards
local function prizeLine()
    if not PrizesDef or not PrizesUtil then
        prizeLbl.Text = "prizes: data missing"
        return 0
    end
    local d = playerData()
    if not d then
        prizeLbl.Text = "prizes: reading data"
        return 0
    end
    local claimed = d.ClaimedPrizes or {}
    -- claimed count comes from the data itself, not from sends: a send the
    -- server drops must not show up as claimed.
    local claimedCount, ready = 0, 0
    for _, p in ipairs(PrizesDef.data) do
        if claimed[p.Key] ~= nil then
            claimedCount += 1
        else
            local ok, prog = pcall(function() return PrizesUtil:GetProgress(d, p.Type) end)
            if ok and type(prog) == "number" and prog >= p.Requirement then ready += 1 end
        end
    end
    prizeLbl.Text = ("claimed %d | ready %d | total %d"):format(claimedCount, ready, #PrizesDef.data)
    return ready
end

-- Server echo tracker for prize sends. The network module routes
-- server events by name (Remote module). If the server answers a
-- ClaimPrize send, we see it here. No echo after 5s = server dropped
-- it (anti-spam or a rule we miss). Wired once, below netModule load.
-- Prize send (v21 fix): the Quests UI fires ClaimPrize with the row
-- NUMBER (the ipairs index), not the key string. Studio proof:
-- Quests makePrizeEntries loops `for v_u_62, v63 in v_u_5.data` and
-- calls FireServer("ClaimPrize", v_u_62). A string key ("b-1") is
-- dropped by the server with no error. Send the number.
Bot.prizeEcho = { got = {}, wired = false, lastSend = 0 }

-- Last hatch payload seen by the tap, for the hatch log line. Set on
-- every HatchEgg event, before the rarity filter for the webhook.
Bot.hatchLast = { at = 0, egg = nil, pets = {} }
function Bot.wirePrizeEcho()
    if Bot.prizeEcho.wired then return end
    if not netModule or type(netModule.Event) ~= "function" then return end
    Bot.prizeEcho.wired = true
    pcall(function()
        link(netModule.Event("ClaimPrize"):Connect(function(...)
            if dead() then return end
            local a = {...}
            if #a > 0 then
                for _, v in ipairs(a) do Bot.prizeEcho.got[tostring(v)] = os.clock() end
                log("prize server echo: " .. tostring(a[1]) .. (a[2] ~= nil and (" | " .. tostring(a[2])) or ""))
            end
        end))
    end)
end

local function claimPrizes()
    Bot.jobGen = Bot.gen
    prizeLine()
    if not CFG.AutoPrizes or not PrizesDef or not PrizesUtil then return end
    local d = playerData()
    if not d then return end
    local now = os.clock()
    local sentAny, landed, failed = false, 0, 0
    for rowIdx, p in ipairs(PrizesDef.data) do
        if not Bot.botLive() then return end
        -- Fresh data each prize: the send below updates ClaimedPrizes on
        -- the server, and our next check must see that. Re-reading per
        -- prize also stops one stale snapshot hiding every claim.
        local fresh = playerData()
        local claimed = (fresh and fresh.ClaimedPrizes) or d.ClaimedPrizes or {}
        if claimed[p.Key] == nil and (Rw.sent[p.Key] or 0) <= now then
            local ok, prog = pcall(function() return PrizesUtil:GetProgress(fresh or d, p.Type) end)
            if ok and type(prog) == "number" and prog >= p.Requirement then
                -- Send through the game network module when present
                -- (same object the Quests UI uses). Fall back to the
                -- raw RemoteEvent. Both send ("ClaimPrize", key).
                Bot.wirePrizeEcho()
                Bot.prizeEcho.lastSend = os.clock()
                local sentOk = false
                if netModule and type(netModule.FireServer) == "function" then
                    sentOk = (pcall(function() netModule:FireServer("ClaimPrize", rowIdx) end))
                end
                if not sentOk then sentOk = fire("ClaimPrize", rowIdx) end
                if sentOk then
                    sentAny = true
                    local tries = (Rw.tries[p.Key] or 0) + 1
                    Rw.tries[p.Key] = tries
                    Rw.sent[p.Key] = now + math.min(15, 3 * tries)
                    -- Data sync can lag the send. Wait and re-check
                    -- twice before calling it NOT landed, so a slow
                    -- sync does not spam false failures.
                    local landedThis = false
                    for _ = 1, 3 do
                        task.wait(0.35)
                        if not Bot.botLive() then return end
                        local after = playerData()
                        local afterClaimed = after and after.ClaimedPrizes or {}
                        if afterClaimed[p.Key] ~= nil then landedThis = true break end
                    end
                    if landedThis then
                        landed += 1
                        Rw.tries[p.Key], Rw.sent[p.Key] = 0, 0
                        -- Fresh data now has this key in ClaimedPrizes.
                        -- Only now say claimed.
                        log(("prize claimed %s | %s %s/%s"):format(p.Key, p.Type, fmtNum(prog), fmtNum(p.Requirement)))
                    else
                        failed += 1
                        local echoAt = Bot.prizeEcho.got[tostring(rowIdx)] or Bot.prizeEcho.got[p.Key]
                        local hadEcho = echoAt ~= nil and echoAt >= Bot.prizeEcho.lastSend - 1 and echoAt <= os.clock()
                        if tries == 1 then
                            log(("prize NOT landed %s | %s %s/%s - sent via %s, echo=%s"):format(
                                p.Key, p.Type, fmtNum(prog), fmtNum(p.Requirement),
                                (netModule and type(netModule.FireServer)=="function") and "network module" or "raw remote",
                                hadEcho and "YES" or "none"))
                        elseif tries == 3 then
                            log(("prize still NOT landed %s after 3 tries | %s %s/%s echo=%s"):format(
                                p.Key, p.Type, fmtNum(prog), fmtNum(p.Requirement), hadEcho and "YES" or "none"))
                        end
                    end
                else
                    failed += 1
                    Rw.sent[p.Key] = now + 5
                    log(("prize send FAILED %s"):format(p.Key))
                end
            end
        end
    end
    if landed > 0 then setFooter(("prize claimed x%d"):format(landed)) end
    if failed > 0 and landed == 0 then setFooter("prize claim sent, not landed (retrying)") end
    prizeLine()
end

local function milestoneLine()
    local d = playerData()
    if not d then
        milesLbl.Text = "milestones: reading data"
        return
    end
    local done = d.QuestsCompleted or {}
    local last, count = nil, 0
    for id in pairs(done) do
        if type(id) == "string" and id:find("^milestone%-") then
            count += 1
            if not last or id > last then last = id end
        end
    end
    if CFG.AutoMiles and last and not Rw.miles[last] then
        Rw.miles[last] = true
        log("milestone reward received: " .. last)
    end
    Rw.mileCount = count
    milesLbl.Text = ("done %d | last %s"):format(count, last or "-")
end

-- playtime gifts: nine slots, each unlocked by played time
local function playtimeInfo()
    local d = playerData()
    if not d then return nil end
    local pr = d.PlaytimeRewards
    if type(pr) ~= "table" then return nil end
    if not PlayDef or type(PlayDef.Gifts) ~= "table" then return nil end
    local elapsed = nowStamp() - (tonumber(pr.Start) or 0)
    local claimed = pr.Claimed or {}
    local list = {}
    for i, g in ipairs(PlayDef.Gifts) do
        local need = tonumber(g.Time) or math.huge
        list[#list + 1] = {
            index = i,
            ready = claimed[tostring(i)] == nil and elapsed >= need,
            wait = math.max(0, need - elapsed),
        }
    end
    return list, math.max(0, elapsed)
end

-- daily login gift: ready when not claimed and the day has not turned yet
local function dailyLine()
    local d = playerData()
    if not d then
        dailyLbl.Text = "daily: reading data"
        return false
    end
    local dr = d.DailyRewards
    if type(dr) ~= "table" then
        dailyLbl.Text = "daily: no data field"
        return false
    end
    local ready = not dr.Claimed
    if ready and TimeUtil and type(TimeUtil.getAbsoluteDay) == "function" then
        local ok, day = pcall(function() return TimeUtil.getAbsoluteDay() end)
        if ok and type(day) == "number" then ready = day <= (dr.LastDay or day) end
    end
    local list, elapsed = playtimeInfo()
    local playReady, playTotal = 0, 0
    if list then
        playTotal = #list
        for _, slot in ipairs(list) do
            if slot.ready then playReady += 1 end
        end
    end
    dailyLbl.Text = ("daily: %s | stars %s\nplaytime: %d/%d ready | %s played"):format(
        ready and "ready" or "claimed", fmtNum(dr.Stars or 0),
        playReady, playTotal, fmtNum(elapsed or 0))
    return ready
end

local function claimDaily()
    Bot.jobGen = Bot.gen
    if not Bot.botLive() then return false end
    local d = playerData()
    if not d or type(d.DailyRewards) ~= "table" then return false end
    local now = os.clock()
    if (Rw.dailyAt or 0) > now then return false end
    local dr = d.DailyRewards
    if dr.Claimed then return false end
    if TimeUtil and type(TimeUtil.getAbsoluteDay) == "function" then
        local ok, day = pcall(function() return TimeUtil.getAbsoluteDay() end)
        if ok and type(day) == "number" and day > (dr.LastDay or day) then return false end
    end
    fire("DailyRewardClaimStars")
    Rw.dailyAt = now + 30
    log("daily gift claim sent")
    return true
end

local function claimPlaytime()
    -- v126: one ClaimAllPlaytime send (the game's Claim All button;
    -- Frames.Playtime line 274, and the reference script's only
    -- playtime call). The old code InvokeServer'd ClaimPlaytime
    -- per ready tier and counted pcall success as claimed, so a
    -- server-side error mid-loop looked like a claim in the log
    -- while the tier (e.g. #8) stayed ready forever.
    -- Proof is the game's own flag: a tier counts only when
    -- PlaytimeRewards.Claimed gains its key after the send.
    Bot.jobGen = Bot.gen
    local list, elapsed = playtimeInfo()
    if not list then return 0 end
    local now = os.clock()
    if (Rw.playAt or 0) > now then return 0 end
    local ready = {}
    for _, slot in ipairs(list) do
        if slot.ready then ready[#ready + 1] = slot.index end
    end
    if #ready == 0 then return 0 end
    local d0 = playerData()
    local claimed0 = (d0 and type(d0.PlaytimeRewards) == "table" and type(d0.PlaytimeRewards.Claimed) == "table")
        and d0.PlaytimeRewards.Claimed or {}
    if not fire("ClaimAllPlaytime") then
        log(("playtime claim send FAILED | %d tier(s) ready [%s] | retry in 60s"):format(#ready, table.concat(ready, ",")))
        Rw.playAt = now + 60
        return 0
    end
    local gained = {}
    for _ = 1, 6 do
        task.wait(0.5)
        if not Bot.botLive() then return 0 end
        local d1 = playerData()
        local claimed1 = (d1 and type(d1.PlaytimeRewards) == "table" and type(d1.PlaytimeRewards.Claimed) == "table")
            and d1.PlaytimeRewards.Claimed or {}
        gained = {}
        for _, i in ipairs(ready) do
            if claimed1[tostring(i)] ~= nil and claimed0[tostring(i)] == nil then
                gained[#gained + 1] = i
            end
        end
        if #gained >= #ready then break end
    end
    local missing = {}
    for _, i in ipairs(ready) do
        if not table.find(gained, i) then missing[#missing + 1] = i end
    end
    if #gained > 0 then
        Rw.playGave = (Rw.playGave or 0) + #gained
        log(("playtime claimed x%d | tiers [%s] proven in Claimed | %s played"):format(#gained, table.concat(gained, ","), fmtNum(elapsed)))
    end
    if #missing > 0 then
        log(("playtime claim FAILED | tiers [%s] still unclaimed after ClaimAllPlaytime | retry in 60s"):format(table.concat(missing, ",")))
        Rw.playAt = now + 60
    else
        Rw.playAt = now + 15
    end
    return #gained
end

Rw.check = function()
    Bot.jobGen = Bot.gen
    claimPrizes()
    milestoneLine()
    if CFG.AutoDaily then claimDaily() end
    if CFG.AutoPlay then claimPlaytime() end
    if CFG.AutoDaily and Bot.claimFreeSpin then Bot.claimFreeSpin() end
    if CFG.AutoIndex and Bot.claimIndex then pcall(Bot.claimIndex) end
    if CFG.AutoGuild and Bot.claimGuild then Bot.guildTry() end
    dailyLine()
    -- Full state line for the log. Fresh data, read now.
    local d = playerData()
    local claimedN, readyN, totalN = 0, 0, 0
    local readyKeys = {}
    if PrizesDef and PrizesUtil and d then
        local cl = d.ClaimedPrizes or {}
        for _, p in ipairs(PrizesDef.data) do
            totalN += 1
            if cl[p.Key] ~= nil then
                claimedN += 1
            else
                local ok, prog = pcall(function() return PrizesUtil:GetProgress(d, p.Type) end)
                if ok and type(prog) == "number" and prog >= p.Requirement then
                    readyN += 1
                    if #readyKeys < 8 then readyKeys[#readyKeys + 1] = p.Key end
                end
            end
        end
    end
    local milesN = (d and d.QuestsCompleted) and (function()
        local n = 0
        for id in pairs(d.QuestsCompleted) do
            if type(id) == "string" and id:find("^milestone%-") then n += 1 end
        end
        return n
    end)() or 0
    log(("CHECK REWARDS | prizes claimed %d/%d ready %d [%s] | milestones %d | daily %s | playtime ready %d | tries %s"):format(
        claimedN, totalN, readyN, table.concat(readyKeys, ","),
        milesN,
        (d and type(d.DailyRewards) == "table" and not d.DailyRewards.Claimed) and "ready" or "claimed/done",
        (function()
            local list = playtimeInfo()
            local n = 0
            if list then for _, s in ipairs(list) do if s.ready then n += 1 end end end
            return n
        end)(),
        (function()
            local parts = {}
            for k, v in pairs(Rw.tries or {}) do if v and v > 0 then parts[#parts + 1] = k .. "=" .. v end end
            table.sort(parts)
            return #parts > 0 and table.concat(parts, ",") or "none"
        end)()))
    setFooter("rewards checked")
end

----------------------------------------------------------------------- tail (wrapped)
-- Everything below runs inside one function. Its locals live in that
-- function scope, not in the chunk. The chunk therefore holds only
-- the head locals plus this one function, so the file stays under
-- the 200-local register limit no matter how many helpers are added.
-- (v30 register guarantee. Behaviour is unchanged.)
local function __tail()
----------------------------------------------------------------------- pass
-- ChallengePass: points, tiers in Claimed, rewards in Rewards, one claim call
-- The game screen reads ChallengePass.Points / .Claimed / .Rewards[t]
-- and calls PassDef:GetTier(Points). Tier 15 needs 20,000 points.
-- v25 fixes three silent failures seen live (tier 0 at 8k-10k points):
-- 1. math.round may be missing in some executors, which killed
--    pointsForTier and left tier at 0. The fallback now uses
--    math.floor(v + 0.5), and the module GetTier is tried first.
-- 2. Claimed may be a set table ({[1]=true}), where #Claimed is 0.
--    Claimed tiers are now read with pairs + tonumber on key and value.
-- 3. Points may arrive as a string ("8,430"). Commas are stripped.
--    A failed PassDef load at startup is retried here, not fatal.
function Bot.passClaimedList(cp)
    local list, seen = {}, {}
    if type(cp) ~= "table" or type(cp.Claimed) ~= "table" then return list end
    local function add(t)
        t = tonumber(t)
        if t and t >= 1 and t <= 15 and not seen[t] then
            seen[t] = true
            list[#list + 1] = math.floor(t)
        end
    end
    for k, v in pairs(cp.Claimed) do
        add(k)
        if type(v) == "number" or type(v) == "string" then add(v) end
    end
    table.sort(list)
    return list
end

function Bot.passClaimedCount(cp)
    return #Bot.passClaimedList(cp)
end

function Bot.passPointsOf(cp)
    if type(cp) ~= "table" then return 0, nil end
    local raw = cp.Points
    if raw == nil then raw = cp.TotalPoints end
    if raw == nil then raw = cp.EarnedPoints end
    -- Fallback: some data shapes carry the total under a different key.
    -- Scan cp for any key whose name contains "point", preferring the
    -- largest number (the lifetime total). Logged in CHECK PASS.
    if raw == nil or (tonumber(raw) or 0) == 0 then
        local best, bestKey = nil, nil
        for k, v in pairs(cp) do
            if type(k) == "string" and k:lower():find("point", 1, true) then
                local n = tonumber(v)
                if n and (best == nil or n > best) then best, bestKey = n, k end
            end
        end
        if best ~= nil then raw = best end
    end
    if type(raw) == "string" then
        local n = tonumber(raw:gsub("[,%s]", ""))
        if n then return n, raw end
        return 0, raw
    end
    return tonumber(raw) or 0, raw
end


local SeasonUtil = nil

-- Points held by finished, unclaimed challenges. The game pays these as
-- Currency "Points" rewards (not Type "Points"), so accept both shapes.
local function finishedChallengePoints(d)
    local tot = 0
    if type(d) ~= "table" or type(d.Quests) ~= "table" then return 0 end
    for _, q in ipairs(d.Quests) do
        if type(q) == "table" and type(q.Id) == "string"
            and q.Id:find("challenge", 1, true) and not q.Claimed
            and QuestUtil and type(QuestUtil.IsComplete) == "function" then
            local okC, done = pcall(function() return QuestUtil:IsComplete(q) end)
            if okC and done == true then
                for _, r in ipairs(q.Rewards or {}) do
                    if type(r) == "table"
                        and (r.Type == "Points" or (r.Type == "Currency" and r.Currency == "Points")) then
                        tot += tonumber(r.Amount) or 0
                    end
                end
            end
        end
    end
    return tot
end

-- The Season pass (Christmas button). Data: Season.Points (lifetime),
-- Season.Level (tiers already taken), Season.Premium, Season.IsInfinite.
-- Earned tier comes from the season track requirements. Ready tiers are
-- the ones above Level that the points already reach.
local function seasonPassInfo(d)
    if type(d) ~= "table" or type(d.Season) ~= "table" then return nil end
    local sn = d.Season
    if not SeasonUtil then
        local okS, su = pcall(function() return require(RS.Shared.Utils.Stats.SeasonUtil) end)
        if okS and type(su) == "table" then SeasonUtil = su end
    end
    local points = tonumber(sn.Points) or 0
    local level = math.floor(tonumber(sn.Level) or 0)
    local cur = nil
    if SeasonUtil and type(SeasonUtil.GetCurrentSeason) == "function" then
        local okC, vC = pcall(function() return SeasonUtil:GetCurrentSeason() end)
        if okC and type(vC) == "table" then cur = vC end
    end
    local trackLen = nil
    if type(cur) == "table" and type(cur.Track) == "table" then trackLen = #cur.Track end
    local finalTier = (trackLen and trackLen > 0) and trackLen or 15
    local earned = 0
    if trackLen and trackLen > 0 then
        for t = 1, trackLen do
            local req = nil
            if SeasonUtil and type(SeasonUtil.GetRequirement) == "function" then
                local okR, vR = pcall(function() return SeasonUtil:GetRequirement(cur, t) end)
                if okR then req = tonumber(vR) end
            end
            if req == nil then
                local v = 20000 * (t / trackLen) ^ 2 / 50
                req = math.floor(v + 0.5) * 50
            end
            if points >= req then earned = t end
        end
    else
        for t = finalTier, 1, -1 do
            local v = 20000 * (t / finalTier) ^ 2 / 50
            if points >= math.floor(v + 0.5) * 50 then earned = t break end
        end
    end
    if earned < level then earned = level end
    local ready = math.max(0, earned - level)
    local readyList = {}
    for t = level + 1, earned do readyList[#readyList + 1] = t end
    -- v122 Infinite track (Studio SeasonUtil.GetInfiniteSegment +
    -- Frames.Season): once IsInfinite, Level keeps counting past
    -- the track and points are compared to each segment's own
    -- cumulative Requirement, not the track formula. Requirement
    -- is 0 on free tiers (every 4th segment), else the running
    -- cost. Level is the last claimed tier, so the next tier is
    -- claimable when points >= its Requirement (0 always ready).
    -- Claimed InfinityTiers rows (Tier/Free/Premium) name the
    -- next rewards for the pet check below.
    local infinite = sn.IsInfinite == true
    local infNextReq, infNextTier, infRewards = nil, nil, nil
    local infUnknown = false
    if infinite then
        infNextTier = level + 1
        if SeasonUtil and type(SeasonUtil.GetInfiniteSegment) == "function" and cur then
            local okInf, seg = pcall(function() return SeasonUtil:GetInfiniteSegment(d, cur, infNextTier, true) end)
            if okInf and type(seg) == "table" then
                infNextReq = tonumber(seg.Requirement)
                if type(seg.Rewards) == "table" then infRewards = seg.Rewards end
            end
        end
        if infRewards == nil and type(sn.InfinityTiers) == "table" then
            for _, row in ipairs(sn.InfinityTiers) do
                if type(row) == "table" and tonumber(row.Tier) == infNextTier then
                    infRewards = row
                    break
                end
            end
        end
        if infNextReq ~= nil then
            if points >= infNextReq then
                ready = 1
                readyList = { infNextTier }
            else
                ready = 0
                readyList = {}
            end
        else
            -- v123 fallback: the segment read failed (no SeasonUtil,
            -- no current season, call error, or no Requirement).
            -- Do not stay silent: mark one tier ready so claimPass
            -- tries ONE ClaimSeason per pass with the same proof.
            infUnknown = true
            ready = 1
            readyList = { infNextTier }
        end
    end
    local petBlocked = false
    if infinite and infRewards and type(infRewards) == "table" then
        local cand = { infRewards.Free }
        if sn.Premium then cand[#cand + 1] = infRewards.Premium end
        for _, r in ipairs(cand) do
            if type(r) == "table" and r.Type == "Pet" then petBlocked = true break end
        end
    end
    if not petBlocked and type(cur) == "table" and type(cur.Track) == "table" and ready > 0 then
        for _, t in ipairs(readyList) do
            local row = cur.Track[t]
            local cand = {}
            if type(row) == "table" then
                local fr = row.Free
                if SeasonUtil and type(SeasonUtil.GetFreeTierReward) == "function" then
                    local okF, vF = pcall(function() return SeasonUtil:GetFreeTierReward(d, row) end)
                    if okF and type(vF) == "table" then fr = vF end
                end
                cand[#cand + 1] = fr
                if sn.Premium then cand[#cand + 1] = row.Premium end
            end
            for _, r in ipairs(cand) do
                if type(r) == "table" and r.Type == "Pet" then petBlocked = true break end
            end
            if petBlocked then break end
        end
    end
    local claimedList = {}
    for t = 1, level do claimedList[#claimedList + 1] = t end
    return { season = true, points = points, tier = earned, ready = ready, final = finalTier,
             readyList = readyList, petBlocked = petBlocked, rawPoints = sn.Points,
             claimedList = claimedList, freeSkips = nil, premium = sn.Premium,
             level = level, infinite = infinite, infNextReq = infNextReq, infNextTier = infNextTier, infUnknown = infUnknown,
             earnedPoints = finishedChallengePoints(d), seasonId = sn.ID }
end

local function passInfo()
    local d = playerData()
    if not d then return nil end
    -- Season is the big pass the Christmas button opens. Prefer it.
    local si = seasonPassInfo(d)
    if si then return si end
    local cp = d.ChallengePass
    if type(cp) ~= "table" then return nil end
    if not PassDef then
        local okR, passR = pcall(function() return require(RS.Shared.Data.ChallengePass) end)
        if okR and type(passR) == "table" then PassDef = passR end
    end
    local points, rawPoints = Bot.passPointsOf(cp)
    local finalTier = (PassDef and tonumber(PassDef.FinalTier)) or 15
    if finalTier < 1 then finalTier = 15 end
    -- Tier from the game module first (same call the screen makes).
    -- The module functions take the module as first argument; a
    -- plain dot call loses it and errors, so always use colon form.
    local tier = nil
    if PassDef and type(PassDef.GetTier) == "function" then
        local okT, vT = pcall(function() return PassDef:GetTier(points) end)
        if okT and type(vT) == "number" then tier = math.clamp(math.floor(vT), 0, finalTier) end
    end
    if tier == nil then
        local function pointsForTier(t)
            local v = 20000 * (t / finalTier) ^ 2 / 50
            return math.floor(v + 0.5) * 50
        end
        tier = 0
        for t = finalTier, 1, -1 do
            if points >= pointsForTier(t) then tier = t break end
        end
    end
    local claimed = {}
    for _, t in ipairs(Bot.passClaimedList(cp)) do claimed[t] = true end
    local ready, readyList = 0, {}
    for i = 1, tier do
        if not claimed[i] then ready += 1; readyList[#readyList + 1] = i end
    end
    -- Does any ready reward hold a pet? The client Claim All button
    -- refuses to fire in that case unless pet storage has room
    -- (CheckInventorySpace = not IsInventoryFull). Mirror that rule
    -- exactly so we never spam a claim the client itself would block.
    local petBlocked = false
    -- Challenge rewards that the game has not taken yet. A finished
    -- challenge only adds its points when the player claims it in the
    -- pass screen. Sum them here so the log shows
    -- earned points even while Points is still 0 on the server data.
    local earnedPoints = 0
    do
        local dAll = playerData()
        if dAll and type(dAll.Quests) == "table" then
            for _, q in ipairs(dAll.Quests) do
                if type(q) == "table" and type(q.Id) == "string"
                    and q.Id:find("challenge", 1, true) and not q.Claimed
                    and QuestUtil and type(QuestUtil.IsComplete) == "function" then
                    local okC, done = pcall(function() return QuestUtil:IsComplete(q) end)
                    if okC and done == true then
                        for _, r in ipairs(q.Rewards or {}) do
                            if type(r) == "table" then
                                local pts = tonumber(r.Amount)
                                if (r.Type == "Points" or (r.Type == "Currency" and r.Currency == "Points")) and pts then earnedPoints += pts end
                            end
                        end
                    end
                end
            end
        end
    end
    local rewards = cp.Rewards
    if type(rewards) == "table" then
        for _, t in ipairs(readyList) do
            local r = rewards[t]
            if type(r) == "table" and r.Type == "Pet" then petBlocked = true break end
        end
    end
    return { points = points, tier = tier, ready = ready, final = finalTier,
             readyList = readyList, petBlocked = petBlocked,
             rawPoints = rawPoints, claimedList = Bot.passClaimedList(cp),
             freeSkips = cp.FreeSkips, premium = cp.Premium or cp.Unlocked or cp.OwnsPass,
             earnedPoints = earnedPoints }
end

local function inventoryFull()
    local d = playerData()
    if not d or not StatsUtil then return false end
    local ok, full = pcall(function() return StatsUtil:IsInventoryFull(d) end)
    if ok and type(full) == "boolean" then return full end
    return false
end

-- v86: the live hourly/daily Season challenges are NOT in Data.Quests.
-- The reference script (Clauded-BGSI V1.1) proved it: no quest id ever
-- held "challenge", so the old data filter found nothing. The real tasks
-- are GUI boxes under ScreenGui.Season.Frame.Content.Challenges.Daily /
-- Hourly. Each box holds a "NN%" label and a task text ("Hatch 6,000
-- Nightmare Eggs"). The boxes only exist after the Season window is
-- opened once per join, so we press the HUD "Season!" button's own
-- events (no mouse) when fewer than 3 tasks are readable.
local ChalGui = { at = -100, list = {}, opened = false, note = "not read", skip = nil }

local function chalPlain(lbl)
    return ((lbl.Text or ""):gsub("<[^>]->", ""))
end

local function chalAmount(txt)
    txt = tostring(txt or ""):gsub(",", ""):upper()
    local n, suf = txt:match("([%d%.]+)%s*([KMBT]?)")
    n = tonumber(n)
    if not n then return nil end
    return n * (({ K = 1e3, M = 1e6, B = 1e9, T = 1e12 })[suf] or 1)
end

function Bot.openSeasonWindow()
    if ChalGui.opened then return false end
    ChalGui.opened = true
    if type(getconnections) ~= "function" then
        ChalGui.note = "no getconnections - open the Season window by hand once"
        log("challenges: " .. ChalGui.note)
        return false
    end
    for _, l in ipairs(Bot.pgByType("TextLabel", 10)) do
        if l:IsA("TextLabel") and chalPlain(l):find("Season!", 1, true) then
            local b = l:FindFirstAncestorWhichIsA("GuiButton")
            if b then
                local function press()
                    for _, sig in ipairs({ b.Activated, b.MouseButton1Click, b.MouseButton1Down }) do
                        local ok, conns = pcall(getconnections, sig)
                        for _, c in ipairs(ok and conns or {}) do
                            pcall(function() c:Fire() end)
                        end
                    end
                end
                press()
                task.wait(1.5)
                press()
                log("challenges: pressed the Season! button once so the hourly/daily boxes load")
                return true
            end
        end
    end
    ChalGui.note = "Season! button not found - open the Season window by hand once"
    log("challenges: " .. ChalGui.note)
    return false
end

function Bot.seasonGuiTasks(force)
    if not force and os.clock() - ChalGui.at < 60 then return ChalGui.list end
    ChalGui.at = os.clock()
    local list, seen = {}, {}
    for _, d in ipairs(Bot.pgByType("TextLabel", 60)) do
        if d.Parent and d:IsA("TextLabel") then
            local txt = chalPlain(d)
            local pct = txt:find("%%") and tonumber(txt:match("^%s*(%d+)%s*%%%s*$")) or nil
            if pct and d:GetFullName():find("ScreenGui.Season.Frame.Content.Challenges", 1, true) then
                local box = d.Parent
                for _ = 1, 3 do
                    if not box or seen[box] then break end
                    local task, done
                    for _, o in ipairs(Bot.descOfType(box, "TextLabel")) do
                        if o:IsA("TextLabel") then
                            local tx = chalPlain(o)
                            if tx:match("^%s*Completed") then done = true end
                            if not task and tx:match("^%s*%a+%s+[%d,%.]+%s*[KMBTkmbt]?%s+%a") then task = tx end
                        end
                    end
                    if task then
                        seen[box] = true
                        local verb, n, what = task:match("^%s*(%a+)%s+([%d,%.]+%s*[KMBTkmbt]?)%s+(.-)%s*$")
                        local need = chalAmount(n) or 1
                        local t = { text = task, what = what, need = need, kind = "Other",
                            done = (done or pct >= 100), path = box:GetFullName() }
                        t.have = t.done and need or need * pct / 100
                        verb = tostring(verb or ""):lower()
                        if verb == "hatch" then
                            t.kind = "Hatch"
                            local egg = tostring(what or ""):match("^(.-%S)%s+Eggs?$")
                            t.egg = egg and (egg .. " Egg") or (tostring(what):find("Pet") and "Spikey Egg") or nil
                        elseif verb == "blow" then
                            t.kind = "Bubbles"
                        elseif verb == "collect" then
                            t.kind, t.cur = "Collect", what
                        end
                        list[#list + 1] = t
                        break
                    end
                    box = box.Parent
                end
            end
        end
    end
    ChalGui.list = list
    ChalGui.note = ("%d GUI task(s)"):format(#list)
    return list
end

-- Raw dump for the log: every percent label and every task-like text
-- the reader can see, plus the count. For the case where it finds nothing.
function Bot.chalDump()
    local list = Bot.seasonGuiTasks(true)
    if #list < 3 and not ChalGui.opened then
        Bot.openSeasonWindow()
        task.wait(1.5)
        list = Bot.seasonGuiTasks(true)
    end
    log(("challenge dump: %d task(s) read | season window pressed=%s | %s"):format(
        #list, tostring(ChalGui.opened), tostring(ChalGui.note)))
    local pcts, tasks = 0, 0
    local seasonGui = playerGui:FindFirstChild("Season")
    log("challenge dump: PlayerGui.Season = " .. (seasonGui
        and ((seasonGui.ClassName .. ", " .. #Bot.descOfType(seasonGui, "GuiObject") .. " gui descendant(s)"))
        or "missing"))
    for _, d in ipairs(Bot.pgByType("TextLabel", 0)) do
        if d:IsA("TextLabel") then
            local tx = chalPlain(d)
            local path = d:GetFullName():sub(-100)
            if tx:find("%%") then
                pcts += 1
                if pcts <= 40 then
                    log(("challenge dump pct %d: %s = '%s'"):format(pcts, path, tx:sub(1, 50)))
                end
            elseif tx:match("^%s*%a+%s+[%d,%.]+%s*[KMBTkmbt]?%s+%a") or tx:match("^%s*Completed") then
                tasks += 1
                if tasks <= 30 then
                    log(("challenge dump task %d: %s = '%s'"):format(tasks, path, tx:sub(1, 50)))
                end
            end
        end
    end
    log(("challenge dump: %d percent label(s), %d task text(s) in all of PlayerGui"):format(pcts, tasks))
    if pcts == 0 then
        log("challenge dump: no percent label anywhere - the Season window is not built in this session")
    end
    for i, t in ipairs(list) do
        log(("challenge dump parsed %d: [%s] '%s' %s/%s egg=%s"):format(
            i, t.kind, t.text:sub(1, 50), fmtNum(t.have), fmtNum(t.need), tostring(t.egg or "-")))
    end
end

-- One action for the first task the bot can do from the GUI list.
function Bot.chalGuiStep(list)
    local pick, skipped
    for _, t in ipairs(list) do
        if not t.done then
            if t.kind ~= "Other" then pick = t break end
            skipped = skipped or t
        end
    end
    if not pick then
        if skipped and ChalGui.skip ~= skipped.text then
            ChalGui.skip = skipped.text
            log("challenge not auto: " .. skipped.text .. " (no action mapped)")
        end
        return false
    end
    if pick.kind == "Bubbles" then
        fire("BlowBubble")
        Rw.chalDone += 1
        return true
    end
    if pick.kind == "Hatch" then
        local wantEgg = pick.egg or CFG.EggName
        if not eggLiveHas(wantEgg) then
            if ChalGui.skip ~= pick.text then
                ChalGui.skip = pick.text
                log(("challenge egg not in live list, not firing: %s"):format(tostring(wantEgg)))
            end
            return true
        end
        local egg = findEggByName(wantEgg)
        if egg then
            local pos = eggPosition(egg)
            if pos and goTo(pos, CFG.HatchStand) then
                task.wait(0.12)
                fire("HatchEgg", wantEgg, 1)
                Rw.chalDone += 1
                return true
            end
            return true
        end
        local dest = eggTravelPos(wantEgg)
        if dest then
            goTo(dest, CFG.HatchStand)
            return true
        end
        if ChalGui.skip ~= pick.text then
            ChalGui.skip = pick.text
            log(("challenge hatch: egg %s not found | %s"):format(tostring(wantEgg), pick.text))
        end
        return false
    end
    if tostring(pick.cur or ""):lower():find("coin") then
        sellAtBest()
        return true
    end
    if ChalGui.skip ~= pick.text then
        ChalGui.skip = pick.text
        log(("challenge collect %s: pickups and events feed this; no extra action"):format(tostring(pick.cur)))
    end
    return false
end

-- the game rolls new hourly/daily quests, so read the live list every time
local function challengeList()
    local d = playerData()
    if not d then return nil end
    local list = {}
    for _, q in ipairs(d.Quests or {}) do
        local id = type(q) == "table" and q.Id or nil
        if type(id) == "string" and string.find(id, "challenge", 1, true) and not q.Claimed then
            local task = q.Tasks and q.Tasks[1]
            local goal = requirement(task) or 0
            local prog = tonumber(q.Progress and q.Progress[1]) or 0
            if task and goal > 0 and prog < goal then
                list[#list + 1] = { id = id, task = task, prog = prog, goal = goal }
            end
        end
    end
    return list
end

-- Finished challenges that still wait for the game to take them.
-- challengeList() only returns open ones, so a done task looked
-- "not detected" in the log. This reads the same live fields.
function Bot.challengeDoneList()
    local d = playerData()
    if not d then return nil end
    local list = {}
    for _, q in ipairs(d.Quests or {}) do
        local id = type(q) == "table" and q.Id or nil
        if type(id) == "string" and string.find(id, "challenge", 1, true) and not q.Claimed then
            local task = q.Tasks and q.Tasks[1]
            local goal = requirement(task) or 0
            local prog = tonumber(q.Progress and q.Progress[1]) or 0
            local done = false
            if QuestUtil and type(QuestUtil.IsComplete) == "function" then
                local ok, v = pcall(function() return QuestUtil:IsComplete(q) end)
                if ok and type(v) == "boolean" then done = v end
            end
            if not done and goal > 0 and prog >= goal then done = true end
            if done and task then
                list[#list + 1] = { id = id, task = task, prog = prog, goal = goal }
            end
        end
    end
    return list
end

function Bot.poolCount(kind)
    if type(ChalDef) ~= "table" then return 0 end
    local group = type(ChalDef.Challenges) == "table" and ChalDef.Challenges or ChalDef
    local set = group[kind]
    if type(set) ~= "table" then return 0 end
    local n = 0
    for _ in pairs(set) do n += 1 end
    return n
end

Bot.passPageSeen = function()
    return panel.Visible and activeName == "Pass"
end
local function passLine()
    local info = passInfo()
    -- v127: in Infinite the standard track is done. Do not show
    -- its capped count (it read "earned tier 27/15"); level only.
    local tierTxt = info and info.infinite and ("INFINITE level " .. (info.level or 0))
        or (info and ("tier " .. info.tier .. "/" .. info.final) or "")
    if info and info.petBlocked and info.ready > 0 and inventoryFull() then
        passLbl.Text = ("points %s | %s | ready %d\nblocked: pet storage full - free space, then claim"):format(
            fmtNum(info.points), tierTxt, info.ready)
    else
        passLbl.Text = info
            and (info.season and info.infinite and (("season points %s | INFINITE level %d | ready %d"):format(fmtNum(info.points), info.level or 0, info.ready) .. ("\nnext infinite tier %s | needs %s points | have %s"):format(tostring(info.infNextTier or "?"), info.infNextReq ~= nil and fmtNum(info.infNextReq) or "unknown - fallback try", fmtNum(info.points))) or (info.season and ("season points %s | level %d | earned tier %d/%d | ready %d"):format(fmtNum(info.points), info.level or 0, info.tier, info.final, info.ready) or ("points %s | tier %d/%d | ready %d"):format(fmtNum(info.points), info.tier, info.final, info.ready)))
            or "pass: reading data"
        if info and info.earnedPoints and info.earnedPoints > 0 then
            passLbl.Text = passLbl.Text .. ("\nready in challenges: +%s points (finished challenges, Season points)"):format(fmtNum(info.earnedPoints))
        end
    end
    local hourly, daily = Bot.poolCount("Hourly"), Bot.poolCount("Daily")
    local pool = (hourly + daily > 0) and ("pool %d/%d"):format(hourly, daily) or "pool n/a"
    local list = challengeList()
    local gui = Bot.seasonGuiTasks()
    if gui and #gui > 0 then
        local done = 0
        for _, t in ipairs(gui) do if t.done then done += 1 end end
        local rows = { ("GUI tasks %d | done %d | %s"):format(#gui, done, pool) }
        for i = 1, math.min(#gui, 5) do
            local t = gui[i]
            rows[#rows + 1] = ("%s%s %s/%s"):format(
                t.done and "[x] " or ("[%s] "):format(t.kind), t.text, fmtNum(t.have), fmtNum(t.need))
        end
        chalLbl.Text = table.concat(rows, "\n")
        return
    end
    if not list then
        chalLbl.Text = "challenges: reading data\n" .. pool
        return
    end
    local rows = { ("open %d | %s"):format(#list, pool) }
    for i = 1, math.min(#list, 4) do
        local c = list[i]
        rows[#rows + 1] = ("%s | %s %s/%s"):format(tostring(c.id), taskDetail(c.task), fmtNum(c.prog), fmtNum(c.goal))
    end
    chalLbl.Text = table.concat(rows, "\n")
end

-- v85: the server answers a paid Season tier with ItemsReceived. The
-- reference script (Clauded-BGSI V1.1) found Season.Level unreliable as
-- a claim signal, so count the ItemReceived answers too. No send and no
-- money is touched here: this is a read-only listener.
Rw.itemsN, Rw.itemsAt = 0, 0
if netModule and type(netModule.Event) == "function" then
    pcall(function()
        link(netModule.Event("ItemsReceived"):Connect(function(...)
            if dead() then return end
            Rw.itemsN = (Rw.itemsN or 0) + 1
            Rw.itemsAt = os.clock()
        end))
    end)
end

function Bot.claimPass()
    Bot.jobGen = Bot.gen
    if not CFG.AutoPass then return end
    local info = passInfo()
    if not info or info.ready == 0 then return end
    local now = os.clock()
    if Rw.passAt > now then return end
    -- Client rule (ChallengePass Claim All): if any ready reward is a
    -- pet and storage is full, do not fire. Say so once, then stay
    -- quiet until storage frees up (checked every pass loop pass).
    if info.petBlocked and inventoryFull() then
        if Rw.passBlock ~= "full" or now - Rw.passBlockAt > 30 then
            Rw.passBlock, Rw.passBlockAt = "full", now
            log(("pass claim BLOCKED: pet storage full (%d tier(s) ready) - free pet space"):format(info.ready))
        end
        Rw.passAt = now + 10
        return
    end
    if info.season then
        -- v122: in Infinite, each ClaimSeason takes one more tier
        -- (same send as standard tiers; Studio Frames.Season).
        -- Drain while the next tier stays ready, proof per tier
        -- is Level rising or an ItemsReceived answer. Cap the
        -- sends per pass so a fast free-tier run cannot spin.
        local beforeLevelAll = info.level or 0
        local totalGot = 0
        for sendN = 1, 20 do
            if not Bot.botLive() then return end
            local curInfo = sendN == 1 and info or passInfo()
            if not curInfo or not curInfo.season or curInfo.ready == 0 then break end
            local beforeLevel = curInfo.level or 0
            local beforeReady = curInfo.ready
            local beforeItems = Rw.itemsN or 0
            local isFallback = curInfo.infinite and (curInfo.infNextReq == nil)
            -- v124: a fallback wait blocks only fallback sends. A
            -- later known-requirement claim is not held by it.
            if isFallback and (Rw.passFbAt or 0) > os.clock() then break end
            local tagInf = isFallback and (" | INFINITE FALLBACK next tier " .. tostring(curInfo.infNextTier or "?") .. " needs ? (segment unreadable, one try per pass)") or (curInfo.infinite and (" | INFINITE next tier " .. tostring(curInfo.infNextTier or "?") .. " needs " .. (curInfo.infNextReq ~= nil and fmtNum(curInfo.infNextReq) or "?")) or "")
            if not fire("ClaimSeason") then
                log("season claim send FAILED - will retry" .. tagInf)
                Rw.passAt = os.clock() + 10
                return
            end
            Rw.passAt = os.clock() + 8
            log(("season claim sent (ClaimSeason, %d tier(s) ready) - waiting for data confirm%s"):format(beforeReady, tagInf))
            local after = nil
            for _ = 1, 6 do
                task.wait(0.5)
                if not Bot.botLive() then return end
                after = passInfo()
                if after and after.season and (after.level or 0) > beforeLevel then break end
            end
            if after and after.season and (after.level or 0) > beforeLevel then
                local got = after.level - beforeLevel
                totalGot += got
                Rw.passGave += got
                Rw.passFbFail, Rw.passFbAt = 0, 0
                log(("season claimed x%d tier(s) via ClaimSeason | points %s | %s"):format(got, fmtNum(after.points), after.infinite and ("INFINITE level " .. after.level) or ("level " .. after.level .. "/" .. after.final)))
                if not after.infinite or isFallback then break end
            elseif (Rw.itemsN or 0) > beforeItems then
                -- A tier paid out even if the level field did not move.
                totalGot += 1
                Rw.passGave += 1
                Rw.passFbFail, Rw.passFbAt = 0, 0
                log(("season tier PAID (ItemsReceived) | level %d | %d tier(s) still ready%s"):format(
                    (after and after.season and after.level) or beforeLevel, (after and after.season and after.ready) or 0, after and after.infinite and " | INFINITE" or ""))
                if not (after and after.infinite) or isFallback then break end
            else
                if isFallback then
                    -- v124: growing backoff for repeated fallback
                    -- failures: 60s, 120s, 300s, 600s, 1800s, then
                    -- 3600s max. A proven claim resets the count.
                    Rw.passFbFail = (Rw.passFbFail or 0) + 1
                    local fbWaits = { 60, 120, 300, 600, 1800, 3600 }
                    local fbWait = fbWaits[math.min(Rw.passFbFail, #fbWaits)]
                    log(("season claim FAILED: ClaimSeason no (%d ready, no reward back) - will retry in %ds (fallback fail #%d, backoff grows, resets on a proven claim)%s"):format(beforeReady, fbWait, Rw.passFbFail, tagInf))
                    Rw.passFbAt = os.clock() + fbWait
                    Rw.passAt = os.clock() + 8
                else
                    log(("season claim FAILED: ClaimSeason no (%d ready, no reward back) - will retry in 60s%s"):format(beforeReady, tagInf))
                    Rw.passAt = os.clock() + 60
                end
                return
            end
        end
        if totalGot > 0 then
            local finInfo = passInfo()
            if finInfo and finInfo.season and finInfo.ready > 0 then
                Rw.passAt = os.clock() + 2
            elseif finInfo and finInfo.season and finInfo.infinite then
                Rw.passAt = os.clock() + 300
            end
            if totalGot > 1 then
                log(("season pass session: claimed x%d tier(s) this pass | level %s -> %s"):format(totalGot, tostring(beforeLevelAll), finInfo and finInfo.season and tostring(finInfo.level) or "?"))
            end
        end
        return
    end
    Rw.passBlock = nil
    local before = info.ready
    local beforeClaimed = 0
    do
        local d0 = playerData()
        local cp0 = d0 and d0.ChallengePass
        if type(cp0) == "table" then beforeClaimed = Bot.passClaimedCount(cp0) end
    end
    local sentAll = fire("ChallengePassClaimAll")
    if not sentAll then
        log("pass ClaimAll send FAILED - trying single-tier claim once")
    else
        Rw.passAt = now + 8
        log(("pass claim sent (ChallengePassClaimAll, %d tier(s) ready) - waiting for data confirm"):format(before))
    end
    -- Confirm in FRESH data. Data sync can lag the send, so re-read
    -- for up to ~3s. Say claimed only when Claimed grew.
    local after, afterClaimed = nil, beforeClaimed
    if sentAll then for _ = 1, 6 do
        task.wait(0.5)
        if not Bot.botLive() then return end
        after = passInfo()
        local dA = playerData()
        local cpA = dA and dA.ChallengePass
        if type(cpA) == "table" then afterClaimed = Bot.passClaimedCount(cpA) end
        if afterClaimed > beforeClaimed then break end
    end end
    if afterClaimed > beforeClaimed then
        local got = afterClaimed - beforeClaimed
        Rw.passGave += got
        log(("pass claimed x%d tier(s) via ChallengePassClaimAll | points %s | claimed total %d"):format(got, fmtNum(after and after.points or info.points), afterClaimed))
        if after and after.ready > 0 then Rw.passAt = os.clock() + 2 end
        return
    end
    -- ChallengePassClaimAll did not grow fresh Claimed. Try the
    -- single-tier claim once, then log exactly what landed.
    if not Bot.botLive() then return end
    local nextTier = info.readyList and info.readyList[1] or "?"
    log(("pass ClaimAll NOT landed (%d ready) - trying single-tier claim once (next tier %s)"):format(before, tostring(nextTier)))
    if not fire("ChallengePassClaimReward") then
        log("pass single-tier claim send FAILED - will retry")
        Rw.passAt = os.clock() + 10
        return
    end
    log("pass single-tier claim sent (ChallengePassClaimReward) - waiting for data confirm")
    for _ = 1, 6 do
        task.wait(0.5)
        after = passInfo()
        local dA = playerData()
        local cpA = dA and dA.ChallengePass
        if type(cpA) == "table" then afterClaimed = Bot.passClaimedCount(cpA) end
        if afterClaimed > beforeClaimed then break end
    end
    if afterClaimed > beforeClaimed then
        local got = afterClaimed - beforeClaimed
        Rw.passGave += got
        log(("pass claimed x%d tier(s) via single-tier claim (ChallengePassClaimReward) | points %s | claimed total %d"):format(got, fmtNum(after and after.points or info.points), afterClaimed))
        if after and after.ready > 0 then Rw.passAt = os.clock() + 2 end
    else
        log(("pass claim FAILED: ClaimAll no, single-tier claim no (%d tier(s) ready) - will retry"):format(before))
        Rw.passAt = os.clock() + 10
    end
end

local function doChallenges()
    if not CFG.AutoChal then return end
    local list = challengeList()
    local gui = nil
    if not list or #list == 0 then
        -- v86: Data.Quests never holds the season challenges. Read the
        -- Season window instead, and open it once when it is still empty.
        gui = Bot.seasonGuiTasks()
        if #gui < 3 and not ChalGui.opened then
            Bot.openSeasonWindow()
            task.wait(1.5)
            gui = Bot.seasonGuiTasks(true)
        end
        if #gui == 0 then return end
    end
    local now = os.clock()
    if Rw.chalAt > now then return end
    Rw.chalAt = now + 1.2
    if gui and Bot.chalGuiStep(gui) then return end

    local pick
    for _, c in ipairs(list) do
        if c.task.Type == "Bubbles" then pick = c break end
    end
    if not pick then
        for _, c in ipairs(list) do
            if c.task.Type == "Hatch" and c.task.Egg then pick = c break end
        end
    end
    if not pick then
        -- No specific egg named. Hatch the configured egg anyway: it may
        -- roll the pet, name, rarity, shiny or mythic this task wants.
        -- Log the target so the log shows why we hatch.
        for _, c in ipairs(list) do
            if c.task.Type == "Hatch" then
                log(("challenge hatch by rarity/name: %s %s/%s - hatching %s"):format(
                    taskDetail(c.task), fmtNum(c.prog), fmtNum(c.goal), CFG.EggName))
                pick = { task = { Type = "Hatch", Egg = CFG.EggName } }
                break
            end
        end
    end

    if not Bot.botLive() then return end
    if pick and pick.task.Type == "Bubbles" then
        fire("BlowBubble")
        Rw.chalDone += 1
        return
    elseif pick then
        if not eggLiveHas(pick.task.Egg) then
            log(("challenge egg not in live list, not firing: %s"):format(tostring(pick.task.Egg)))
            return
        end
        local egg = findEggByName(pick.task.Egg)
        if egg then
            local pos = eggPosition(egg)
            if pos and goTo(pos, CFG.HatchStand) then
                task.wait(0.12)
                if not Bot.botLive() then return end
                fire("HatchEgg", pick.task.Egg, 1)
                Rw.chalDone += 1
            end
            return
        end
        local dest = eggTravelPos(pick.task.Egg)
        if dest then
            goTo(dest, CFG.HatchStand)
            Rw.chalDone += 1
        end
        return
    end

    -- A Collect Gems task does not grow by selling (selling pays Coins).
    -- Ground pickups and the Gem Genie feed Gems; ticks run those already.
    for _, c in ipairs(list) do
        if c.task.Type == "Collect" and type(c.task.Item) == "table"
            and c.task.Item.Currency == "Gems" then
            return
        end
    end
    -- a coin task: selling feeds the coin counter
    sellAtBest()
end

function Bot.passLogState(tag)
    local info = passInfo()
    if not info then
        log(tag .. " | pass: no data (ChallengePass missing)")
        return
    end
    local listStr = #info.readyList > 0 and table.concat(info.readyList, ",") or "none"
    local chals = challengeList()
    local chalStr = "none open"
    if chals and #chals > 0 then
        local parts = {}
        for i = 1, math.min(#chals, 6) do
            local c = chals[i]
            parts[#parts + 1] = ("%s %s %s/%s"):format(tostring(c.id), taskDetail(c.task), fmtNum(c.prog), fmtNum(c.goal))
        end
        chalStr = table.concat(parts, " | ")
    end
    local claimedStr = "none"
    local dNow = playerData()
    local cpNow = dNow and dNow.ChallengePass
    if type(cpNow) == "table" then
        local cl = Bot.passClaimedList(cpNow)
        if #cl > 0 then claimedStr = table.concat(cl, ",") end
    end
    if info.season then claimedStr = ("level %d"):format(info.level or 0) end
    local rawStr = "rawPoints=? keys=?"
    if type(cpNow) == "table" then
        local keys = {}
        for k, v in pairs(cpNow) do keys[#keys + 1] = tostring(k) .. "=" .. type(v) end
        table.sort(keys)
        rawStr = ("rawPoints=%s(%s) claimedType=%s freeSkips=%s premium=%s cpKeys=[%s]"):format(
            tostring(info.rawPoints), type(info.rawPoints), type(cpNow.Claimed),
            tostring(info.freeSkips), tostring(info.premium), table.concat(keys, " "))
    end
    if info.season then
        rawStr = rawStr .. (" | seasonPoints=%s level=%s premium=%s infinite=%s id=%s infNextTier=%s infNextReq=%s infUnknown=%s"):format(
            tostring(info.rawPoints), tostring(info.level), tostring(info.premium), tostring(info.infinite), tostring(info.seasonId), tostring(info.infNextTier), tostring(info.infNextReq), tostring(info.infUnknown))
    end
    local doneChals = Bot.challengeDoneList()
    local doneStr = "none done"
    if info.points == 0 and doneChals and #doneChals > 0 then
        -- Points stay 0 while finished challenges are not claimed in
        -- the Season screen. Finished challenges pay Season.Points.
        -- if the account still shows 0, claim one by hand in the game.
        local parts = {}
        for i = 1, math.min(#doneChals, 6) do
            local c = doneChals[i]
            local pts = 0
            for _, r in ipairs(c.task and {} or {}) do pts = pts end
            parts[#parts + 1] = ("%s %s/%s"):format(tostring(c.id), fmtNum(c.prog), fmtNum(c.goal))
        end
        log(("pass WARNING: points 0 but %d challenge(s) finished - they pay Season Points; check them in the Season screen | %s"):format(
            #doneChals, table.concat(parts, " | ")))
    end
    if doneChals and #doneChals > 0 then
        local parts = {}
        for i = 1, math.min(#doneChals, 6) do
            local c = doneChals[i]
            parts[#parts + 1] = ("%s %s %s/%s"):format(tostring(c.id), taskDetail(c.task), fmtNum(c.prog), fmtNum(c.goal))
        end
        doneStr = "done: " .. table.concat(parts, " | ")
    end
    log(("%s | points %s %s ready %d [%s] claimed [%s] petBlocked=%s invFull=%s earnedInChallenges=%s | %s | challenges: %s | %s"):format(
        tag, fmtNum(info.points), info.infinite and ("INFINITE level " .. (info.level or 0)) or ("tier " .. info.tier .. "/" .. info.final), info.ready, listStr, claimedStr,
        tostring(info.petBlocked), tostring(inventoryFull()), fmtNum(info.earnedPoints or 0), rawStr, chalStr, doneStr))
end

function Bot.passCheck()
    Bot.claimPass()
    passLine()
    Bot.passLogState("CHECK PASS")
    setFooter("pass checked")
end

passNowBtn.MouseButton1Click:Connect(function() if dead() then return end Bot.passCheck() end)

----------------------------------------------------------------------- gifts
local function giveGiftsRoot()
    local now = os.clock()
    if Bot._giftsRootAt and now - Bot._giftsRootAt < 10 then return Bot._giftsRoot end
    Bot._giftsRootAt = now
    local xmas = WS:FindFirstChild("Christmas26")
    local folder = xmas and xmas:FindFirstChild("GiveGifts")
    if folder then Bot._giftsRoot = folder return folder end
    for _, d in ipairs(Bot.wsByName("GiveGifts", 10)) do
        if d.Parent and d:IsA("Folder") then
            Bot._giftsRoot = d
            return d
        end
    end
    Bot._giftsRoot = nil
    return nil
end

local function padState(h)
    if not h.desc or not h.desc.Parent then return "gone", nil end
    local txt = h.desc.Text or ""
    local n = txt:match("[Rr]eady%s+in%s*(%d+)")
    if (h.title and h.title.Visible == false) or n then
        return "locked", tonumber(n)
    end
    return "ready", nil
end

local function houses()
    local root = giveGiftsRoot()
    if not root then return {} end
    local out, me = {}, here()
    for _, h in ipairs(root:GetChildren()) do
        local act = h:FindFirstChild("Activation")
        local pad = act and act:FindFirstChild("Root")
        local bg  = pad and pad:FindFirstChildOfClass("BillboardGui")
        if pad and pad:IsA("BasePart") and bg then
            out[#out + 1] = {
                name  = h.Name,
                pad   = pad,
                title = bg:FindFirstChild("Title"),
                desc  = bg:FindFirstChild("Description"),
                dist  = (pad.Position - me).Magnitude,
            }
        end
    end
    table.sort(out, function(a, b) return a.dist < b.dist end)
    return out
end

local function refreshStats()
    statsLbl.Text = ("gifts %d | hatches %d"):format(Bot.given, Bot.hatched)
end

local function claim(h)
    if not remoteEvent then return false, nil, "no remote" end
    local char = LP.Character
    if not char or not char.Parent then return false, nil, "no character" end
    if not goTo(h.pad.Position, CFG.StandOffset) then return false, nil, "teleport: " .. tostring(Bot.parkWhy or "no reason set") end
    task.wait(0.15)
    if not Bot.botLive() then return false, nil, "stopped" end
    remoteEvent:FireServer("GiveGifts", h.name)

    local t0 = os.clock()
    while os.clock() - t0 < CFG.Confirm do
        local st, n = padState(h)
        if st == "locked" then return true, n end
        if st == "gone" then return false, nil, "gone" end
        task.wait(0.1)
    end

    if Bot.botLive() and goTo(h.pad.Position, CFG.StandOffset) then
        task.wait(CFG.RetryGap)
        if not Bot.botLive() then return false, nil, "stopped" end
        remoteEvent:FireServer("GiveGifts", h.name)
    end
    t0 = os.clock()
    while os.clock() - t0 < CFG.Confirm do
        local st, n = padState(h)
        if st == "locked" then return true, n end
        task.wait(0.1)
    end
    return false, nil, "no reply"
end

----------------------------------------------------------------------- eggs
local function hatchReady()
    local at = LP:GetAttribute("NextEggOpenAt")
    if type(at) ~= "number" then return true end
    return at <= nowStamp()
end

-- Reference egg travel info (world, island) for eggs whose def has
-- no island/world fields. Def values win; this only backs them up.
local EGG_INFO = {
    ["Common Egg"] = { "The Overworld", nil }, ["Spotted Egg"] = { "The Overworld", nil },
    ["Ice Shard Egg"] = { "The Overworld", nil },
    ["Spikey Egg"] = { "The Overworld", "Floating Island" },
    ["Magma Egg"] = { "The Overworld", "Outer Space" }, ["Crystal Egg"] = { "The Overworld", "Outer Space" },
    ["Lunar Egg"] = { "The Overworld", "Twilight" },
    ["Void Egg"] = { "The Overworld", "The Void" }, ["Hell Egg"] = { "The Overworld", "The Void" },
    ["Nightmare Egg"] = { "The Overworld", "The Void" },
    ["Rainbow Egg"] = { "The Overworld", "Zen" },
    ["Infinity Egg"] = { "The Overworld", nil },
    ["Showman Egg"] = { "Minigame Paradise", "Dice Island" },
    ["Mining Egg"] = { "Minigame Paradise", "Minecart Forest" },
    ["Cyber Egg"] = { "Minigame Paradise", "Robot Factory" },
    ["Neon Egg"] = { "Minigame Paradise", "Hyperwave Island" },
    ["Icy Egg"] = { "Seven Seas", "Blizzard Hills" },
    ["Vine Egg"] = { "Seven Seas", "Poison Jungle" },
    ["Secret Egg"] = { "Seven Seas", "Poison Jungle" },
    ["Lava Egg"] = { "Seven Seas", "Infernite Volcano" },
    ["Atlantis Egg"] = { "Seven Seas", "Lost Atlantis" },
    ["Classic Egg"] = { "Seven Seas", "Classic Island" },
    ["Santa Egg"] = { "Christmas26", nil }, ["Starlight Egg"] = { "Christmas26", nil },
    ["Hollygala Egg"] = { "Christmas26", nil }, ["Northern Egg"] = { "Christmas26", nil },
}
local function eggPathPart(dotted)
    local node = WS
    for seg in tostring(dotted):gmatch("[^%.]+") do
        if seg ~= "Workspace" then
            node = node and node:FindFirstChild(seg)
            if not node then return nil end
        end
    end
    return node
end
-- The spawn part the game's own Teleport needs for this egg (v102,
-- reference goTo targets): island spawn, else world spawn, else the
-- Christmas event spawn. nil when no part exists here.
function eggTeleportTarget(eggName)
    -- v120: Northern Egg has two copies (Ice Palace + main
    -- Christmas egg area). hatchGoToEgg owns its travel and
    -- tries both; the single target here would send it to the
    -- Christmas spawn only, which is the v118 stuck loop.
    if eggName == "Northern Egg" then return nil end
    local isl, w = eggIslandName(eggName)
    local info = EGG_INFO[eggName]
    if not isl and info then isl, w = info[2], info[1] end
    if isl then
        local wname = w or "The Overworld"
        local paths = {
            ("Worlds.%s.Islands.%s.Island.Portal.Spawn"):format(wname, isl),
            ("Worlds.%s.Areas.%s.IslandTeleport.Spawn"):format(wname, isl),
        }
        for _, p in ipairs(paths) do
            local part = eggPathPart(p)
            if part and part:IsA("BasePart") then return part end
        end
        local worlds = WS:FindFirstChild("Worlds")
        local wn = worlds and worlds:FindFirstChild(wname)
        local holder = wn and (wn:FindFirstChild("Islands") or wn:FindFirstChild("Areas"))
        local node = holder and holder:FindFirstChild(isl)
        local sp = node and node:FindFirstChild("Spawn", true)
        if sp and sp:IsA("BasePart") then return sp end
        -- v108: the named world may be wrong or guessed. Search
        -- every world for this island's spawn before giving up.
        if worlds then
            for _, wnode in ipairs(worlds:GetChildren()) do
                local hold2 = wnode:FindFirstChild("Islands") or wnode:FindFirstChild("Areas")
                local node2 = hold2 and hold2:FindFirstChild(isl)
                local sp2 = node2 and node2:FindFirstChild("Spawn", true)
                if sp2 and sp2:IsA("BasePart") then return sp2 end
            end
        end
        -- No island spawn anywhere: fall through to the world
        -- spawn below (the old code returned nil here, silent).
    end
    if w == "Christmas26" or (info and info[1] == "Christmas26") then
        local sp = eggPathPart("Christmas26.Spawn")
        if sp and sp:IsA("BasePart") then return sp end
        return nil
    end
    -- v109: event egg (def Event="event-<id>", no island). Teleport
    -- to the event area's own Spawn, never the Overworld hub spawn
    -- (the v108 bug: island "- / -" fell through to FastTravel).
    if w and type(w) == "string" and w:lower():sub(1, 6) == "event-" then
        local area = eggEventArea(eggName)
        local sp = area and area:FindFirstChild("Spawn", true)
        if sp and sp:IsA("BasePart") then return sp end
        local xs = eggPathPart("Christmas26.Spawn")
        if xs and xs:IsA("BasePart") then return xs end
        return nil
    end
    local wname = (w == "Minigame Paradise") and "Minigame Paradise" or "The Overworld"
    local sp = eggPathPart(("Worlds.%s.FastTravel.Spawn"):format(wname))
    if sp and sp:IsA("BasePart") then return sp end
    local xs = eggPathPart("Christmas26.Spawn")
    if xs and xs:IsA("BasePart") then return xs end
    return nil
end
-- Reference goTo (v102): get next to the egg model. A model over
-- 300 studs away (or missing) first takes the game's Teleport to the
-- egg's island/world/event spawn; then the finder caches clear and
-- the model is looked for again. Own travel clears the portal pause.
-- v120 Northern Egg copies (reference Eggs.findNorthern /
-- northernSpot): the egg exists twice, under Workspace.IcePalace
-- and in the main Christmas egg area (next to the Hollygala Egg).
-- The nearest-copy rule kept the bot at whichever copy was near,
-- so travel must pick the copy by place, not by distance.
-- Ice Palace first, then the main area (user order, v120).
do
local function eggNorthernModel(where)
    local pal = WS:FindFirstChild("IcePalace")
    local xm = WS:FindFirstChild("Christmas26")
    local palA, mainA = nil, nil
    pcall(function()
        local pp = pal and (pal:FindFirstChild("Pickups") or pal:FindFirstChild("Spawn", true))
        if pp and pp:IsA("BasePart") then palA = pp.Position end
        local mp = xm and xm:FindFirstChild("Spawn", true)
        if mp and mp:IsA("BasePart") then mainA = mp.Position end
    end)
    local function inPalace(m)
        if pal and m:IsDescendantOf(pal) then return true end
        local pos = nil
        pcall(function() pos = m:GetPivot().Position end)
        if not pos then return false end
        if palA and mainA then return (pos - palA).Magnitude < (pos - mainA).Magnitude end
        if mainA then return (pos - mainA).Magnitude > 600 end
        return false
    end
    local wantPalace = (where == "Ice Palace")
    local c = Bot._northCache
    if c and c.Parent and c:IsDescendantOf(WS) and inPalace(c) == wantPalace then return c end
    Bot._northCache = nil
    local nowN = os.clock()
    if nowN - (Bot._northScanAt or -100) < 4 then return nil end
    Bot._northScanAt = nowN
    local found = nil
    pcall(function()
        for _, d in ipairs(Bot.wsByName("northern egg", 4)) do
            if d.Parent and d:IsA("Model") and inPalace(d) == wantPalace then
                found = d
                break
            end
        end
    end)
    if found then Bot._northCache = found end
    return found
end
-- Where to stand for the Northern Egg, by copy. Ice Palace copy:
-- in front of its bounding box. Main area copy: next to the
-- Hollygala Egg (right of it), like the reference spot. Returns
-- a Vector3 or nil.
local function eggNorthernSpot(foundModel, foundWhere)
    -- v121: stand by the copy actually found for this trip. The
    -- caller passes the model it found and the place it found it
    -- ("Ice Palace" or "Main Egg Area"); this helper must not
    -- re-pick the palace copy on its own. With no model given it
    -- falls back to the main area spot next to the Hollygala Egg.
    if foundModel and foundWhere == "Ice Palace" then
        local cf, size = foundModel:GetBoundingBox()
        return cf.Position + cf.LookVector * (size.Z / 2 + 6) - Vector3.new(0, size.Y / 2 - 3, 0)
    end
    local holly = findEggByName("Hollygala Egg")
    if not holly then return nil end
    local cf2 = holly:GetPivot()
    local base = nil
    if foundModel then
        pcall(function() base = foundModel:GetPivot().Position end)
    end
    if not base or (base - cf2.Position).Magnitude > 30 then
        base = cf2.Position + cf2.RightVector * 13
    end
    return base + cf2.LookVector * 5 + Vector3.new(0, 3, 0)
end
-- Ice Palace entry (reference Game.goIcePalace): the game's own
-- Teleport to a Spawn inside Workspace.IcePalace; if that does not
-- move the player, a direct move onto the palace floor at Pickups.
-- Returns (ok, how). The caller logs where the player stands after.
local function goIcePalaceTry()
    local pal = WS:FindFirstChild("IcePalace")
    if not pal then return false, "ice palace not loaded" end
    local start = here()
    local spawn = pal:FindFirstChild("Spawn", true)
    if spawn and spawn:IsA("BasePart") then
        local spawnName = "?"
        pcall(function() spawnName = spawn:GetFullName() end)
        fire("Teleport", spawnName)
        task.wait(1.5)
        local nowP = here()
        if nowP ~= Vector3.zero and start ~= Vector3.zero and (nowP - start).Magnitude > 50 then
            return true, "teleported to " .. spawnName
        end
    end
    local area = pal:FindFirstChild("Pickups")
    local spot = (area and area:IsA("BasePart") and area) or (spawn and spawn:IsA("BasePart") and spawn) or nil
    if not spot then return false, "no spot inside ice palace" end
    local hitPos = nil
    pcall(function()
        local params = RaycastParams.new()
        params.FilterType = Enum.RaycastFilterType.Exclude
        params.FilterDescendantsInstances = { LP.Character }
        params.RespectCanCollide = true
        local from = spot.Position + Vector3.new(0, spot.Size.Y / 2 + 3, 0)
        local hit = WS:Raycast(from, Vector3.new(0, -(spot.Size.Y + 80), 0), params)
        if hit then hitPos = hit.Position end
    end)
    local dest = (hitPos or spot.Position) + Vector3.new(0, 4, 0)
    -- v127: land by direct PivotTo, like the reference moveTo.
    -- goTo -> park() raycasts from +80 studs up and lifts to the
    -- first solid top; inside the roofed palace that top is the
    -- roof, so the player ended up on top of the palace.
    local char = LP.Character
    if not char then return false, "no character" end
    if not char.PrimaryPart then
        local fp = char:FindFirstChildOfClass("BasePart")
        if fp then pcall(function() char.PrimaryPart = fp end) end
    end
    local okRoot, root = pcall(function() return char.PrimaryPart end)
    if okRoot and root then pcall(function() root.AssemblyLinearVelocity = Vector3.zero end) end
    local okM = pcall(function() char:PivotTo(CFrame.new(dest)) end)
    if not okM then return false, "direct move to palace floor failed" end
    local nowP2 = here()
    if nowP2 ~= Vector3.zero and (nowP2 - dest).Magnitude > 60 then
        return false, "move to palace floor did not land (server may have pulled back)"
    end
    return true, "moved to palace floor"
end
local function hatchGoToEgg(eggName)
    eggName = eggName or CFG.EggName
    -- v120 stop counter: 3 failed travel tries in a row park this
    -- egg for 120 s instead of repeating the same failed teleport
    -- every 8 s forever (v118 Northern Egg log). A found model
    -- clears the counter.
    local hs = Bot.hatchState
    if hs.travelParkEgg ~= eggName then
        hs.travelParkEgg, hs.travelParkUntil, hs.travelFailN = eggName, nil, 0
    end
    if hs.travelParkUntil and os.clock() < hs.travelParkUntil then
        return false, "travel stopped for " .. eggName .. " - retry in " .. math.max(1, math.ceil(hs.travelParkUntil - os.clock())) .. "s"
    end
    if hs.travelParkUntil and os.clock() >= hs.travelParkUntil then
        hs.travelParkUntil, hs.travelFailN = nil, 0
    end
    local isNorthern = (eggName == "Northern Egg")
    local foundWhere = nil
    local m = nil
    if isNorthern then
        m = eggNorthernModel("Ice Palace")
        if m then foundWhere = "Ice Palace" end
        if not m then
            m = eggNorthernModel("Main Egg Area")
            if m then foundWhere = "Main Egg Area" end
        end
    else
        m = findEggByName(eggName)
    end
    local r = here()
    local dist = nil
    if m then
        pcall(function() dist = (m:GetPivot().Position - r).Magnitude end)
    end
    if m and dist and dist < 300 then
        hs.travelFailN = 0
    end
    if not (m and dist and dist < 300) then
        local now = os.clock()
        if now - (hs.travelAt or 0) <= 8 then
            return false, "travelling to " .. eggName
        end
        hs.travelAt = now
        local function stopCount(okFound)
            if okFound then
                hs.travelFailN = 0
            else
                hs.travelFailN = (hs.travelFailN or 0) + 1
                if hs.travelFailN >= 3 then
                    hs.travelParkUntil = os.clock() + 120
                    log(("hatch travel: egg=%s | STOPPED after %d failed tries - parked 120s, other jobs continue"):format(
                        tostring(eggName), hs.travelFailN))
                end
            end
        end
        if isNorthern then
            -- v120: Ice Palace copy first, then main Christmas area.
            local okPal, howPal = pcall(goIcePalaceTry)
            local palPos = here()
            local whereTxt = (" | ice palace try ok=%s how=%s | player at=%s | player after palace=%s"):format(
                tostring(okPal), tostring(howPal),
                palPos ~= Vector3.zero and tostring(palPos) or "?",
                palPos ~= Vector3.zero and tostring(palPos) or "?")
            EggFindCache[eggName] = nil
            EggFindCache._scanAt = -100
            Bot._northCache, Bot._northScanAt = nil, -100
            Bot._eggMissName, Bot._eggMissAt = nil, 0
            task.wait(0.5)
            m = eggNorthernModel("Ice Palace")
            if m then foundWhere = "Ice Palace" end
            if not m then
                local xs = eggPathPart("Christmas26.Spawn")
                if xs and xs:IsA("BasePart") then
                    local xsName = "?"
                    pcall(function() xsName = xs:GetFullName() end)
                    fire("Teleport", xsName)
                    task.wait(2.5)
                    EggFindCache[eggName] = nil
                    EggFindCache._scanAt = -100
                    Bot._northCache, Bot._northScanAt = nil, -100
                    Bot._eggMissName, Bot._eggMissAt = nil, 0
                    local midPos = here()
                    whereTxt = whereTxt .. (" | christmas try spawn=%s | player after=%s"):format(xsName, midPos ~= Vector3.zero and tostring(midPos) or "?")
                    m = eggNorthernModel("Main Egg Area")
                    if m then foundWhere = "Main Egg Area" end
                end
            end
            local afterPos = here()
            whereTxt = whereTxt .. (" | player after=%s"):format(
                afterPos ~= Vector3.zero and tostring(afterPos) or "?")
            log(("hatch travel: egg=%s | spot=two-copy | model after travel=%s%s"):format(
                tostring(eggName), m and "found" or "NOT FOUND", whereTxt))
            hs.travelTries = (hs.travelTries or 0) + 1
            if m then hs.travelOk = (hs.travelOk or 0) + 1 end
            stopCount(m ~= nil)
            hs.lastWhy = ("travel two-copy model=%s%s"):format(m and "found" or "NOT FOUND", whereTxt)
        else
            local target = eggTeleportTarget(eggName)
            if target and r ~= Vector3.zero then
                local spawnName = "?"
                pcall(function() spawnName = target:GetFullName() end)
                local sent = fire("Teleport", target:GetFullName())
                task.wait(2.5)
                EggFindCache[eggName] = nil
                EggFindCache._scanAt = -100
                Bot._eggMissName, Bot._eggMissAt = nil, 0
                m = findEggByName(eggName)
                local afterPos = here()
                local afterTxt = afterPos ~= Vector3.zero and tostring(afterPos) or "?"
                log(("hatch travel: egg=%s | spawn=%s | sent=%s | model after travel=%s | player after=%s"):format(
                    tostring(eggName), spawnName, tostring(sent), m and "found" or "NOT FOUND", afterTxt))
                hs.travelTries = (hs.travelTries or 0) + 1
                if m then hs.travelOk = (hs.travelOk or 0) + 1 end
                stopCount(m ~= nil)
                hs.lastWhy = ("travel spawn=%s sent=%s model=%s player=%s"):format(spawnName, tostring(sent), m and "found" or "NOT FOUND", afterTxt)
            elseif not target then
                -- v108: no spawn part found for this egg at all.
                hs.travelTries = (hs.travelTries or 0) + 1
                hs.lastWhy = "travel spawn=NONE FOUND model=NOT FOUND"
                log(("hatch travel: egg=%s | spawn=NONE FOUND | sent=nil | model after travel=NOT FOUND"):format(
                    tostring(eggName)))
                stopCount(false)
            end
        end
    end
    if not m then return false, "egg not loaded: go near it once" end
    if isNorthern then
        local spot = eggNorthernSpot(m, foundWhere)
        if not spot then return false, "egg not loaded: go near it once" end
        if foundWhere == "Ice Palace" then
            -- v127: park() would lift to the palace roof (see the
            -- entry move). Land by direct PivotTo instead.
            local charN = LP.Character
            if not charN then return false, "teleport: no character" end
            if not charN.PrimaryPart then
                local fpN = charN:FindFirstChildOfClass("BasePart")
                if fpN then pcall(function() charN.PrimaryPart = fpN end) end
            end
            local okN = pcall(function() charN:PivotTo(CFrame.new(spot)) end)
            if not okN then return false, "teleport: direct move failed" end
            -- v128: same landing check as the palace entry move.
            -- If the server pulls the player back, say so instead
            -- of reporting a silent success.
            local landN = here()
            if landN ~= Vector3.zero and (landN - spot).Magnitude > 60 then
                local whyN = ("palace Northern stand spot did not land (server may have pulled back) | dist to spot=%d studs"):format(
                    math.floor((landN - spot).Magnitude + 0.5))
                log("hatch travel: egg=" .. tostring(eggName) .. " | " .. whyN)
                return false, "teleport: " .. whyN
            end
        elseif not goTo(spot, 0) then return false, "teleport: " .. tostring(Bot.parkWhy or "no reason set") end
        hs.pauseUntil = 0
        hs.lastPos = here()
        return true, nil
    end
    local cf, size = m:GetBoundingBox()
    local stand = cf.Position + cf.LookVector * (size.Z / 2 + 6) - Vector3.new(0, size.Y / 2 - 3, 0)
    if not goTo(stand, 0) then return false, "teleport: " .. tostring(Bot.parkWhy or "no reason set") end
    hs.pauseUntil = 0
    hs.lastPos = here()
    return true, nil
end
Bot._eggNorthernModel = eggNorthernModel
Bot._eggNorthernSpot = eggNorthernSpot
Bot._hatchGoToEgg = hatchGoToEgg
end
-- v160: one reader for the game's own per-send cap. This is the
-- number its Hatch prompt shows as Multi (+2 Triple Hatch pass,
-- Extra Hatch buffs, MultiEgg mastery...). A send above it is
-- refused whole, so this value is the safe batch.
function Bot.multiCap()
    if not (StatsUtil and StatsUtil.GetMaxEggHatches) then return nil, "no StatsUtil" end
    local d = playerData()
    if not d then return nil, "no player data" end
    local ok, v = pcall(function() return StatsUtil:GetMaxEggHatches(d) end)
    local n = ok and tonumber(v) or nil
    if not n or n < 1 then return nil, "cap not readable" end
    return math.clamp(math.floor(n), 1, 99)
end
-- v171: press the game's own Auto button on the egg HUD.
-- Source (saved place): HotkeyService creates a "Hotkey" frame
-- under PlayerGui.ScreenGui while the player is near an egg
-- (9 studs). Clicks.Click3 is the Auto button; its label is
-- HotkeyInfo.Text = "Auto". Click3 calls SetActiveEgg(eggName);
-- StepAutoEgg then calls the egg's Buy3(true) or Buy1(true)
-- every hatch cooldown while the player stays near the egg.
-- Pressing it gives the game its own hatch loop beside ours.
Bot.eggAuto = { egg = nil, at = 0, logAt = 0, on = false }
function Bot.pressEggAuto(eggName)
    if not CFG.HatchGameAuto then return false end
    if type(getconnections) ~= "function" or not playerGui then return false end
    local now = os.clock()
    local st = Bot.eggAuto
    if st.egg == eggName and now - st.at < 3 then return st.on == true end
    local frame = nil
    local screen = playerGui:FindFirstChild("ScreenGui")
    frame = screen and screen:FindFirstChild("Hotkey")
    if not frame then
        for _, d in ipairs(Bot.pgFindName("hotkey", 1)) do
            if d:IsA("GuiObject") and d.Parent ~= nil then frame = d break end
        end
    end
    local btn = nil
    if frame then
        for _, b in ipairs(Bot.descOfType(frame, "GuiButton")) do
            if b:IsA("GuiButton") then
                for _, l in ipairs(Bot.descOfType(b, "TextLabel")) do
                    if l:IsA("TextLabel") then
                        local t = tostring(l.Text or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
                        if t == "auto" then btn = b break end
                    end
                end
                if btn then break end
            end
        end
    end
    st.at = now
    if not btn then
        st.on = false
        return false
    end
    local fired = false
    for _, sig in ipairs({ btn.Activated, btn.MouseButton1Click, btn.MouseButton1Down }) do
        local okC, conns = pcall(getconnections, sig)
        for _, c in ipairs(okC and conns or {}) do
            if pcall(function() c:Fire() end) then fired = true end
        end
    end
    if not fired then
        pcall(function()
            local pos = btn.AbsolutePosition + btn.AbsoluteSize / 2
            VU:ClickButton1(pos)
            fired = true
        end)
    end
    st.on = fired
    st.egg = eggName
    if fired then
        if st.logAt == 0 or now - st.logAt > 30 then
            st.logAt = now
            log("hatch " .. tostring(eggName) .. ": game Auto button on (the game hatches on its own as backup)")
        end
    end
    return fired
end
local function hatch(egg, eggName)
    eggName = eggName or CFG.EggName
    Bot.jobGen = Bot.gen
    if not remoteEvent or not egg then return false, "no egg" end
    -- The send always uses the egg def name, never a model name.
    -- A model that is not the exact def-named Model is a false egg.
    if not egg:IsA("Model") or egg.Name:lower() ~= eggName:lower() then return false, "not an egg model" end
    local base = eggPosition(egg)
    if not base then return false, "no pivot" end
    -- v194: put the hatching pet team on right before the hatch send.
    if Bot.team then Bot.team.hatchAt = os.clock() end
    if Bot.teamEquip then pcall(Bot.teamEquip, "TeamHatch", "hatching") end
    -- v171: while we are at the egg, turn the game's own Auto
    -- hatch on too. Skipped quietly when the HUD is not shown.
    pcall(Bot.pressEggAuto, eggName)
    -- v102: travel is the step's job (hatchGoToEgg). By the time the
    -- send runs the player is at the egg or within the walk-to range
    -- the reference allows (40 studs with Go to egg off).
    if CFG.FastHatch then
        -- v95 strict: fire blind on the timer, then count only the
        -- pets in a FRESH HatchEgg payload (the tap stamps
        -- Bot.hatchLast.at on arrival). No cooldown proof, no
        -- sent-count fallback: no fresh payload = not counted.
        -- v130: a blind bulk send is refused whole when the
        -- balance covers fewer eggs than the batch (the game
        -- prompt sends x1 and works; Northern Egg costs 5000
        -- IceCrystal each, x6 needs 30000). Clamp the send to
        -- what the readable balance affords; if a bulk send
        -- still gets no payload, try x1 once. Counting stays
        -- payload-only: no fresh payload, no count.
        local needAmt, needCur = nil, nil
        local defsNow = EggLive.defs
        if defsNow and defsNow[eggName] then needAmt, needCur = eggDefCost(defsNow[eggName]) end
        local bal = nil
        if needCur then
            bal = balanceOf(needCur)
            if bal == nil then
                local dNow = playerData()
                if type(dNow) == "table" then
                    local wantCur = tostring(needCur):lower():gsub("[%s_%-]", "")
                    for k, v in pairs(dNow) do
                        if type(k) == "string" and k:lower():gsub("[%s_%-]", "") == wantCur then
                            if type(v) == "table" then v = v.Amount end
                            bal = tonumber(v)
                            if bal ~= nil then break end
                        end
                    end
                end
            end
        end
        local count = CFG.HatchCount
        -- v131: the game's own per-send cap (prompt Multi /
        -- Hatch label source). Read live; it changes with
        -- buffs and mastery mid-session. A send above the
        -- cap is refused whole, so cap the batch here.
        -- v160: with HatchUseCap on (default) the batch IS that
        -- cap, so the script sends exactly what the game's Multi
        -- prompt sends. The count field only caps it when the
        -- switch is off. Every send logs its plan, so a batch
        -- smaller than Multi always has a printed reason.
        local cap = Bot.multiCap()
        if cap then
            if CFG.HatchUseCap then count = cap else count = math.min(count, cap) end
        end
        local clampedBy = nil
        if needAmt and bal ~= nil then
            local afford = math.floor(bal / needAmt)
            if afford < 1 then
                return false, ("not enough %s for 1 hatch (need %d, have %s)"):format(
                    tostring(needCur), needAmt, fmtNum(bal))
            end
            if afford < count then
                clampedBy = ("balance allows %d (%d %s each, have %s)"):format(afford, needAmt, tostring(needCur), fmtNum(bal))
                count = afford
            end
        end
        do
            local plan = ("send x%d | game Multi x%s"):format(count, cap and tostring(cap) or "not readable")
            if not cap then plan = plan .. " | count field " .. tostring(count) end
            if clampedBy then plan = plan .. " | " .. clampedBy end
            if Bot.hatchState.plan ~= plan then
                Bot.hatchState.plan = plan
                log("hatch " .. tostring(eggName) .. ": " .. plan)
            end
        end
        -- v136 pet-count proof (Astra check): when no reply
        -- comes in 2 s, count pets in LocalData before and
        -- after. A rise proves the hatch worked and only
        -- the reply was late; no rise stays unconfirmed.
        local function petCount(force)
            local dPc = playerData()
            if type(dPc) ~= "table" then return nil end
            local petsPc = dPc.Pets
            if type(petsPc) ~= "table" then return nil end
            -- v165: counting a big Pets table runs on every hatch
            -- try; cache it for 1 s. After a send the caller
            -- forces a fresh count, so the proof stays exact.
            local cache = Bot._petCountCache
            if not force and cache and cache.tbl == petsPc and os.clock() - cache.at < 1 then return cache.n end
            local nPc = 0
            for _ in pairs(petsPc) do nPc += 1 end
            Bot._petCountCache = { tbl = petsPc, at = os.clock(), n = nPc }
            return nPc
        end
        local function trySend(nSend)
            local beforeAt = Bot.hatchLast.at or 0
            if not Bot.botLive() then return nil end
            local petBefore = petCount()
            local okS = pcall(function() remoteEvent:FireServer("HatchEgg", eggName, nSend) end)
            if not okS then return "send failed" end
            -- v160: a good send answers in well under 1 s, so the
            -- window is 0.9 s, not 2 s. A rise in the pet count is
            -- proof the send worked, so it counts as a hatch.
            local t0 = os.clock()
            while os.clock() - t0 < 0.9 do
                if (Bot.hatchLast.at or 0) > beforeAt then
                    local n = #(Bot.hatchLast.pets or {})
                    if n > 0 then return n end
                    local petAfter1 = petCount(true)
                    if petBefore ~= nil and petAfter1 ~= nil and petAfter1 > petBefore then
                        return "PETCOUNT-" .. tostring(petAfter1 - petBefore)
                    end
                    return "REPLY-NO-PETS"
                end
                task.wait(0.05)
            end
            local petAfter = petCount(true)
            if petBefore ~= nil and petAfter ~= nil and petAfter > petBefore then
                return "PETCOUNT-" .. tostring(petAfter - petBefore)
            end
            local petNote = ""
            if petBefore ~= nil and petAfter ~= nil then
                petNote = (" | pets %d -> %d"):format(petBefore, petAfter)
            end
            return "UNCONFIRMED-NONE" .. petNote
        end
        local r1 = trySend(count)
        if type(r1) == "number" then return true, r1 end
        if r1 == nil then return false, "stopped" end
        -- v160: the pets landed (count rose), only the reply was late
        -- or empty. Count it and go on; the old code threw it away
        -- and then waited the 2 s / 5 s / 15 s refusal backoff.
        local function petsGrew(r)
            if type(r) ~= "string" or r:sub(1, 9) ~= "PETCOUNT-" then return nil end
            local nG = tonumber(r:sub(10))
            if nG and nG > 0 then return nG end
            return nil
        end
        local grew1 = petsGrew(r1)
        if grew1 then return true, grew1 end
        local function unconf(r, sentN)
            local proved = type(r) == "string" and r:sub(1, 18) == "UNCONFIRMED-REPLY-"
            local nP = proved and tonumber(r:sub(19)) or nil
            local base = proved and ("hatch unconfirmed (reply late; pet count +%d - hatch worked, not counted)"):format(nP or 0)
                or "hatch unconfirmed (no reply in 2s - not counted)"
            if type(r) == "string" and r:find(" -> ", 1, true) then
                base = base .. r:sub(r:find(" -> ", 1, true) - 6)
            end
            if needAmt and bal ~= nil then
                base = base .. (" (sent x%d; %d %s each, have %s)"):format(sentN, needAmt, tostring(needCur), fmtNum(bal))
            else
                base = base .. (" (sent x%d)"):format(sentN)
            end
            return base
        end
        if type(r1) == "string" and r1:sub(1, 11) == "UNCONFIRMED" and count > 1 then
            local r2 = trySend(1)
            if type(r2) == "number" then return true, r2 end
            if r2 == nil then return false, "stopped" end
            local grew2 = petsGrew(r2)
            if grew2 then return true, grew2 end
            if type(r2) == "string" and r2:sub(1, 11) == "UNCONFIRMED" then
                return false, unconf(r2, 1) .. " (x1 retry after bulk unconfirmed)"
            end
            return false, tostring(r2) .. " (sent x1 after bulk unconfirmed) - not counted"
        end
        if type(r1) == "string" and r1:sub(1, 11) == "UNCONFIRMED" then
            return false, unconf(r1, count)
        end
        if r1 == "REPLY-NO-PETS" then
            if needAmt and bal ~= nil then
                return false, ("reply with no pets (sent x%d; %d %s each, have %s) - not counted"):format(count, needAmt, tostring(needCur), fmtNum(bal))
            end
            return false, ("reply with no pets (sent x%d) - not counted"):format(count)
        end
        return false, r1
    end
    task.wait(0.15)
    -- v131: same game cap as fast mode; the x1 fallback below
    -- stays for when the cap read fails.
    local firstTry = CFG.HatchCount
    local capS = Bot.multiCap()
    if capS then
        if CFG.HatchUseCap then firstTry = capS else firstTry = math.min(firstTry, capS) end
    end
    for _, count in ipairs({ firstTry, 1 }) do
        if not Bot.botLive() then return false, "stopped" end
        local before = LP:GetAttribute("NextEggOpenAt") or 0
        remoteEvent:FireServer("HatchEgg", eggName, count)
        local t0 = os.clock()
        while os.clock() - t0 < CFG.HatchWait do
            local at = LP:GetAttribute("NextEggOpenAt")
            if type(at) == "number" and at > before then return true, count end
            task.wait(0.1)
        end
        log(("hatch %s x%d: no cooldown jump"):format(eggName, count))
    end
    return false, "no hatch"
end

--------------------------------------------------------------------- gem genie
-- v148: Gem Genie quests. Order on the hatch loop:
-- 1. rifts (above), 2. the genie quest, 3. the chosen egg.
-- The quest is read from the game's own Genie window, so no quest
-- list is typed here. The text picks the action: blow, collect,
-- hatch, or hatch a pet of one rarity. A rarity quest keeps the
-- chosen egg only when that egg's pool lists the rarity;
-- otherwise it hatches the Infinity egg, and the pick comes back
-- when the quest is done.
do
    local RARITIES = { "common", "unique", "uncommon", "rare", "epic", "legendary",
        "mythical", "exotic", "divine", "ancient", "secret", "godly", "celestial" }
    Bot.genie = { at = 0, quest = nil, why = "not read yet", sig = "",
        eggBack = nil, openTried = 0, startAt = 0 }

    -- v158: this was the hottest scan in the script: every 2 s it
    -- walked all of PlayerGui and built a full path string for every
    -- label. The Genie window is found once, kept, and only that
    -- window is read after that.
    local function genieUnderGenie(d)
        local node, guard = d.Parent, 0
        while node and node ~= playerGui and guard < 8 do
            guard += 1
            if node.Name:lower():find("genie", 1, true) then return true end
            node = node.Parent
        end
        return false
    end
    local function genieRoot()
        local r = Bot.genie.root
        if r and r.Parent then return r end
        Bot.genie.root = nil
        if os.clock() - (Bot.genie.rootAt or -100) < 5 then return nil end
        Bot.genie.rootAt = os.clock()
        for _, d in ipairs(Bot.pgFindName("genie", 5)) do
            if d:IsA("GuiObject") then
                Bot.genie.root = d
                return d
            end
        end
        return nil
    end
    local function genieLines()
        local out = {}
        local root = genieRoot()
        local list
        if root then
            local okD, dl = pcall(function() return root:GetDescendantsOfType("TextLabel") end)
            list = (okD and type(dl) == "table") and dl or {}
        else
            -- no window found: share the PlayerGui cache, at most
            -- every 8 s, and keep the last result in between
            if os.clock() - (Bot.genie.fallbackAt or -100) < 8 then return Bot.genie.lineCache or {} end
            Bot.genie.fallbackAt = os.clock()
            list = Bot.pgSnap(2)
        end
        for _, d in ipairs(list) do
            if d.ClassName == "TextLabel" and d.Visible and (root or genieUnderGenie(d)) then
                local t = tostring(d.Text or "")
                if t ~= "" then out[#out + 1] = t end
            end
        end
        Bot.genie.lineCache = out
        return out
    end

    -- One press of a Genie button so the window builds its quest
    -- text. Only when nothing at all was readable.
    local function genieTryOpen()
        if os.clock() - (Bot.genie.openTried or 0) < 25 then return false end
        Bot.genie.openTried = os.clock()
        if type(getconnections) ~= "function" then return false end
        local rootG = genieRoot()
        local listG = rootG and Bot.descOfType(rootG, "GuiButton") or Bot.pgByType("GuiButton", 5)
        for _, d in ipairs(listG) do
            if d:IsA("GuiButton") then
                if rootG or genieUnderGenie(d) then
                    for _, sig in ipairs({ d.Activated, d.MouseButton1Click, d.MouseButton1Down }) do
                        local okC, conns = pcall(getconnections, sig)
                        for _, c in ipairs(okC and conns or {}) do pcall(function() c:Fire() end) end
                    end
                    return true
                end
            end
        end
        return false
    end

    local function parseGenie(lines)
        local best
        for _, t in ipairs(lines) do
            local low = t:lower()
            local hit = low:find("blow", 1, true) or low:find("bubble", 1, true)
                or low:find("collect", 1, true) or low:find("hatch", 1, true)
            if hit then
                local have, need = t:match("([%d,]+)%s*/%s*([%d,]+)")
                local q = { text = t, kind = nil, rarity = nil }
                if have then q.have = tonumber((have:gsub(",", ""))) end
                if need then q.need = tonumber((need:gsub(",", ""))) end
                q.done = low:find("completed", 1, true) ~= nil
                    or (q.have ~= nil and q.need ~= nil and q.have >= q.need) or false
                if low:find("blow", 1, true) or low:find("bubble", 1, true) then
                    q.kind = "bubbles"
                elseif low:find("coin", 1, true) then
                    q.kind = "coins"
                elseif low:find("hatch", 1, true) then
                    q.kind = "hatch"
                    for _, r in ipairs(RARITIES) do
                        if low:find(r, 1, true) then q.kind, q.rarity = "rarity", r break end
                    end
                end
                if q.kind and (not best or (best.done and not q.done)) then best = q end
            end
        end
        return best
    end

    -- v192: start a quest through the game's own remote
    -- (key StartGenieQuest, arg = quest slot 1..3), the same
    -- call the reference script uses. Sent only when no quest
    -- is shown or the shown quest is complete, at most once
    -- per 30 s. The quest text is still read from the window.
    function Bot.genieStartQuest(slot)
        slot = tonumber(slot) or 1
        local now = os.clock()
        if now - (Bot.genie.startAt or 0) < 30 then return false end
        Bot.genie.startAt = now
        local ok = fire("StartGenieQuest", slot)
        log(("gem genie: StartGenieQuest slot %d %s"):format(slot, ok and "sent" or "failed"))
        return ok
    end

    function Bot.genieRead()
        local now = os.clock()
        if now - (Bot.genie.at or 0) < 5 then return Bot.genie.quest end
        Bot.genie.at = now
        local lines = genieLines()
        local q = parseGenie(lines)
        if not q then
            if #lines == 0 then genieTryOpen() end
            Bot.genieStartQuest(1)
            Bot.genie.why = "no Genie quest text yet"
        else
            Bot.genie.why = q.text
            if q.done then Bot.genieStartQuest(1) end
        end
        local sig = q and (tostring(q.kind) .. "|" .. tostring(q.rarity) .. "|" .. tostring(q.text)) or "none"
        if sig ~= Bot.genie.sig then
            Bot.genie.sig = sig
            if q then
                log(("gem genie quest: [%s] %s"):format(tostring(q.kind), tostring(q.text)))
            else
                log("gem genie: no quest text found (open the Genie window once)")
            end
        end
        Bot.genie.quest = q
        return q
    end

    function Bot.genieAct(q)
        if not q then return false end
        if q.kind == "bubbles" or q.kind == "coins" then
            local d = playerData()
            local bubbles = d and tonumber(d.Bubble and d.Bubble.Amount) or 0
            local cap = bubbleCap() or 100
            if bubbles >= math.max(1, cap * 0.85) then
                pcall(sellAtBest)
            else
                pcall(fire, "BlowBubble")
            end
            return true
        end
        return false
    end

    function Bot.genieInfinityEgg()
        local ok, defs = pcall(function() return require(RS.Shared.Data.Eggs) end)
        if ok and type(defs) == "table" then
            for name in pairs(defs) do
                if type(name) == "string" and name:lower():find("infinity", 1, true) then
                    return name
                end
            end
        end
        return "Infinity Egg"
    end

    -- true: the egg pool lists that rarity. false: it does not.
    -- nil: the pool shape was not readable.
    function Bot.genieEggHas(eggName, rarity)
        if type(eggName) ~= "string" or type(rarity) ~= "string" then return nil end
        local ok, defs = pcall(function() return require(RS.Shared.Data.Eggs) end)
        if not ok or type(defs) ~= "table" or type(defs[eggName]) ~= "table" then return nil end
        local okP, pets = pcall(function() return require(RS.Shared.Data.Pets) end)
        if not okP or type(pets) ~= "table" then return nil end
        local def = defs[eggName]
        local read = 0
        for _, field in ipairs({ "Pets", "Pool", "Drops", "Chances", "Rarities", "PetsPool" }) do
            local list = def[field]
            if type(list) == "table" then
                read += 1
                for k, e in pairs(list) do
                    local petName = type(k) == "string" and k or nil
                    if not petName then
                        if type(e) == "string" then
                            petName = e
                        elseif type(e) == "table" then
                            petName = e.Pet or e.Name or (type(e[1]) == "string" and e[1]) or nil
                        end
                    end
                    if type(petName) == "string" and type(pets[petName]) == "table" then
                        local r = pets[petName].Rarity
                        if type(r) == "string" and r:lower() == rarity then return true end
                    end
                end
            end
        end
        if read > 0 then return false end
        return nil
    end

    -- v173: fixed egg per rarity for the Overworld egg plaza
    -- (no trip to the heights). Rarities above legendary keep
    -- the old rule below.
    local GENIE_RARITY_EGG = {
        common = "Common Egg",
        unique = "Magma Egg",
        rare = "Ice Shard Egg",
        epic = "Spikey Egg",
        legendary = "Spikey Egg",
    }
    -- The egg a rarity quest hatches: the fixed plaza egg when one
    -- is listed, else the chosen one when its pool lists the
    -- rarity, otherwise the Infinity egg.
    function Bot.genieTargetEgg(rarity)
        if type(rarity) ~= "string" then return nil end
        local fixed = GENIE_RARITY_EGG[rarity:lower()]
        if fixed then return fixed end
        if Bot.genieEggHas(CFG.EggName, rarity) == true then return CFG.EggName end
        return Bot.genieInfinityEgg()
    end
end

local function hatchLoopStep()
    Bot.jobGen = Bot.gen
    if not CFG.Hatch then
        if eggLbl then eggLbl.Text = "egg: off" end
        return CFG.ScanEvery
    end
    -- v119 rift interrupt: when Auto jump is on, a 30 s scan picks
    -- the lowest-numbered priority rift that is live right now.
    -- A hit teleports there and hatches its egg (same FastHatch
    -- counts as the normal egg). No hit falls through to the
    -- normal egg below.
    local nowR = os.clock()
    if CFG.RiftAuto and Bot.running and nowR >= (Bot._riftNextScanAt or 0) then
        Bot._riftNextScanAt = nowR + 30
        local active = nil
        local okA, act = pcall(Bot.riftActiveList)
        if okA then active = act end
        local want, wantPrio = nil, nil
        if active then
            local okW, wv, wp = pcall(Bot.riftWanted, active)
            if okW then want, wantPrio = wv, wp end
        end
        if want then
            local eggNameR = Bot.riftEggOf(want.name) or CFG.EggName
            log(("rift interrupt: priority %s %s active (luck %s%s) - jumping"):format(
                tostring(wantPrio or "?"), tostring(want.name), tostring(want.luck or "?"),
                want.timer and (" | " .. want.timer .. " left") or ""))
            hatchHoldTap("rift jump", 12)
            local okG, resG = pcall(Bot.riftGo, want)
            if not Bot.botLive() then return 0.5 end
            task.wait(0.5)
            if not Bot.botLive() then return 0.5 end
            local rm = findEggByName(eggNameR)
            if not rm then
                hatchHoldTap("rift jump", 12)
                local okT, whyT = pcall(Bot._hatchGoToEgg, eggNameR)
                if okT and whyT == true then rm = findEggByName(eggNameR) end
            end
            if rm then
                local okH, nH = hatch(rm, eggNameR)
                if okH then
                    Bot.hatchState.failN, Bot.hatchState.failUntil = 0, 0
                    Bot.hatched += nH
                    Bot.hatchState.at = os.clock()
                    if refreshStats then refreshStats() end
                    log(("hatched rift egg %s x%d"):format(eggNameR, nH))
                    if eggLbl then eggLbl.Text = "egg: hatched rift " .. eggNameR end
                else
                    if eggLbl then eggLbl.Text = "egg: rift " .. eggNameR .. " " .. tostring(nH or "failed") end
                    log(("rift egg %s: %s - back to normal egg"):format(eggNameR, tostring(nH or "failed")))
                end
                return CFG.FastHatch and (CFG.HatchDelay or 0.25) or 0.5
            else
                if eggLbl then eggLbl.Text = "egg: rift egg not loaded: " .. eggNameR end
                log(("rift egg %s not loaded after jump - back to normal egg"):format(eggNameR))
                return 1
            end
        else
            if eggLbl then eggLbl.Text = "egg: scanning rifts... none picked active" end
        end
    end
    -- v148 gem genie: second priority after rifts. The quest action
    -- runs here, in the hatch loop, so egg hatching never stalls it.
    if CFG.AutoGenie then
        local okQ, q = pcall(Bot.genieRead)
        if Bot.rwGenieLbl then
            Bot.rwGenieLbl.Text = q
                and (("genie: [%s] %s"):format(tostring(q.kind), tostring(q.text):sub(1, 60)))
                or ("genie: " .. tostring(Bot.genie.why or "reading"))
        end
        if okQ then
            local rarityQuest = q ~= nil and q.kind == "rarity" and not q.done
            if not rarityQuest and Bot.genie.eggBack then
                local back = Bot.genie.eggBack
                Bot.genie.eggBack = nil
                CFG.EggName = back
                EggLive.at = 0
                if Bot.hatchState then
                    Bot.hatchState.travelParkEgg, Bot.hatchState.travelFailN, Bot.hatchState.travelAt = back, 0, 0
                end
                log("gem genie: quest done, egg back to " .. tostring(back))
                if Bot.eggPickRefresh then pcall(Bot.eggPickRefresh) end
            end
            if q and not q.done and (q.kind == "bubbles" or q.kind == "coins") then
                -- Guard: a quest whose text never changes and that
                -- shows no numbers could sit here forever. After
                -- 180 s on one quest, the egg work gets the loop
                -- back until the quest text changes.
                local sig = tostring(Bot.genie.sig)
                if Bot.genie.actSig ~= sig then
                    Bot.genie.actSig, Bot.genie.actAt = sig, os.clock()
                end
                if os.clock() - (Bot.genie.actAt or 0) > 180 then
                    if eggLbl then eggLbl.Text = "egg: gem genie " .. tostring(q.kind) .. " (stuck, egg work resumes)" end
                else
                    hatchHoldTap("genie quest", 8)
                    pcall(Bot.genieAct, q)
                    hatchHoldRelease("genie quest")
                    if eggLbl then eggLbl.Text = "egg: gem genie " .. tostring(q.kind) end
                    return 0.35
                end
            elseif rarityQuest then
                local target = nil
                pcall(function() target = Bot.genieTargetEgg(q.rarity) end)
                if target and target ~= CFG.EggName then
                    if not Bot.genie.eggBack then Bot.genie.eggBack = CFG.EggName end
                    CFG.EggName = target
                    EggLive.at = 0
                    if Bot.hatchState then
                        Bot.hatchState.travelParkEgg, Bot.hatchState.travelFailN, Bot.hatchState.travelAt = target, 0, 0
                    end
                    if eggLbl then eggLbl.Text = "egg: gem genie " .. tostring(q.rarity) .. " on " .. target end
                    log(("gem genie: %s quest - hatching %s until it is done"):format(tostring(q.rarity), target))
                    if Bot.eggPickRefresh then pcall(Bot.eggPickRefresh) end
                end
            end
        end
    end
    -- v94: main-loop hold. While gifts, chests, challenges,
    -- pickups, onboarding or inventory move the player (move lock
    -- or hatch hold), the hatch loop waits and never teleports.
    if (Bot.hatchHoldUntil or 0) > os.clock() then
        if eggLbl then eggLbl.Text = "egg: waiting (" .. tostring(Bot.hatchHoldWhy or "main loop moving") .. ")" end
        return 0.5
    end
    if (Bot.moveUntil or 0) > os.clock() and Bot.moveOwner ~= "hatch" then
        if eggLbl then eggLbl.Text = "egg: waiting (" .. tostring(Bot.moveWhy or Bot.moveOwner or "moving") .. ")" end
        return 0.5
    end
    if not hatchReady() and not CFG.FastHatch then
        if eggLbl then eggLbl.Text = "egg: cooling down" end
        return 0.5
    end
    -- v96 refusal backoff (fast mode): a refused send must not
    -- refire every HatchDelay seconds. Streak waits: 2 s, 5 s,
    -- 15 s, then 30 s. One proven batch resets the streak below.
    if CFG.FastHatch and CFG.HatchFailBackoff and os.clock() < (Bot.hatchState.failUntil or 0) then
        if eggLbl then eggLbl.Text = "egg: hatch unconfirmed - waiting " .. tostring(math.max(1, math.ceil(Bot.hatchState.failUntil - os.clock()))) .. "s" end
        return 0.5
    end
    -- v102 portal pause (reference): a >150-stud jump since the last
    -- pass means a portal took us; wait 15 s. Own egg travel clears
    -- this in hatchGoToEgg.
    local me0 = here()
    local st0 = Bot.hatchState
    if me0 ~= Vector3.zero then
        if st0.lastPos and (me0 - st0.lastPos).Magnitude > 150 then
            st0.pauseUntil = math.max(st0.pauseUntil or 0, os.clock() + 15)
        end
        st0.lastPos = me0
    end
    if os.clock() < (Bot.hatchState.pauseUntil or 0) then
        if eggLbl then eggLbl.Text = "egg: paused 15s (you teleported away)" end
        return 0.5
    end
    -- v95: a missing egg model is cached for 3 s. findEggByName
    -- walks all of Workspace on a miss, so the old one-second
    -- loop re-scanned every pass while the egg was not in this map.
    local egg = nil
    local nowC = os.clock()
    if Bot._eggMissName == CFG.EggName and nowC - (Bot._eggMissAt or 0) < 3 then
        egg = nil
    else
        egg = findEggByName(CFG.EggName)
        if not egg then
            Bot._eggMissName, Bot._eggMissAt = CFG.EggName, nowC
        else
            Bot._eggMissName, Bot._eggMissAt = nil, 0
        end
    end
    local base = egg and eggPosition(egg) or nil
    local dist = (base and me0 ~= Vector3.zero) and (base - me0).Magnitude or nil
    local near = egg ~= nil and dist ~= nil and dist <= 18
    if not near then
        if CFG.HatchGoTo then
            local okGo, whyGo = Bot._hatchGoToEgg()
            if not okGo then
                if eggLbl then eggLbl.Text = "egg: " .. tostring(whyGo or "go to egg failed") end
                return 2
            end
            task.wait(0.5)
            if not Bot.botLive() then return 0.5 end
            egg = findEggByName(CFG.EggName)
            if not egg then
                if eggLbl then eggLbl.Text = "egg: no " .. CFG.EggName end
                return 1
            end
        elseif not egg or (dist and dist > 40) then
            if eggLbl then eggLbl.Text = egg and (CFG.EggName .. ": walk to the egg (or turn on Go to egg)") or ("egg: no " .. CFG.EggName) end
            return 1
        end
    end
    local wasAt = Bot.hatchState.at or 0
    local ok, n = hatch(egg)
    if ok then
        Bot.hatchState.failN, Bot.hatchState.failUntil = 0, 0
        Bot.hatched += n
        Bot.hatchState.at = os.clock()
        if refreshStats then refreshStats() end
        local petLine = ""
        local hp = Bot.hatchLast and Bot.hatchLast.pets
        if hp and #hp > 0 then
            local parts = {}
            for _, e in ipairs(hp) do
                local pet = type(e) == "table" and (e.Pet or e) or e
                local nm = type(pet) == "string" and pet or (type(pet) == "table" and pet.Name) or "?"
                local r = petRarity(e) or "?"
                local sh = type(pet) == "table" and pet.Shiny and " Shiny" or ""
                parts[#parts + 1] = ("%s (%s%s)"):format(nm, r, sh)
            end
            petLine = " | " .. table.concat(parts, ", ")
        end
        log(("hatched %s x%d%s"):format(egg.Name, n, petLine))
        if eggLbl then eggLbl.Text = "egg: hatching " .. egg.Name end
        return CFG.FastHatch and (CFG.HatchDelay or 0.25) or 0.15
    end
    if eggLbl then eggLbl.Text = "egg: " .. tostring(n or "failed") end
    -- v96: grow the refusal wait with the streak. Only the two
    -- not-counted payload failures back off; a teleport failure
    -- retries on the normal 1 s pass.
    if CFG.FastHatch and CFG.HatchFailBackoff and type(n) == "string"
        and (n:find("not counted", 1, true) or n:find("hatch unconfirmed", 1, true)
            or n:find("not enough", 1, true)) then
        local st = Bot.hatchState
        st.failN = (st.failN or 0) + 1
        local waits = { 2, 5, 15, 30 }
        local w = waits[math.min(st.failN, #waits)]
        st.failUntil = os.clock() + w
        if eggLbl then eggLbl.Text = ("egg: %s (wait %ds)"):format(n, w) end
        return 0.5
    end
    return 1
end
function Bot.hatchLoopStart(my)
    Bot.jobGen = my
    if Bot.hatchLoopOn then return end
    Bot.hatchLoopOn = true
    task.spawn(function()
        while Bot.hatchLoopOn and Bot.running and my == Bot.gen and not dead() do
            local waitS = 0.5
            local ok, err = pcall(function() waitS = hatchLoopStep() end)
            if not ok then log("hatch loop error: " .. tostring(err):sub(1, 160)) waitS = 2 end
            task.wait(math.clamp(tonumber(waitS) or 0.5, 0.05, 5))
        end
        Bot.hatchLoopOn = false
    end)
end

------------------------------------------------------------- ground pickups
-- v100 (reference method, with ghost cleanup). The server announces
-- pickups on Remotes.Pickups.SpawnPickups as { Id = uuid, Root }; the
-- models are drawn in Workspace.Rendered.Chunker.<Id> (a Model), or in
-- the Root folder the server names. Collecting is
-- Remotes.Pickups.CollectPickup(Id).
--
-- Ghost rule: CollectPickup removes the pickup server-side, but the
-- model stays in the Chunker folder as a ghost. Old code only sent
-- ids (and sent non-pickup models too), so ghosts piled up by the
-- thousand and lagged the game. The script creates no models. Now:
--  * only uuid-named children of pickup folders are sent in a sweep;
--  * gift model names (RenderGifts) are never sent;
--  * a sent model is stripped at once to one invisible part (never
--    destroyed: a destroyed model locks its Parent and the Chunker
--    errors every frame), so nothing stays drawn on the ground.
-- Both switches (AutoPickups coins/gems, AutoIceShards) run this one
-- collector. The hatch hold releases when the models are stripped.
Pickups = {
    queue = {}, qn = 0, sentIds = {}, sent = 0, got = 0, known = {}, gifts = {},
    shapes = {}, removed = 0, stripped = 0, roots = {}, cachedRemote = nil,
    hidden = nil, scanAt = 0, ghostClean = 0, gtLiveOk = false, ghostLogAt = 0,
    -- v101: single release watcher + guarded game-table drop.
    holdWanted = false, holdDeadline = 0, watcherOn = false,
    gameTbl = nil, gameChunkers = nil, findAt = -100, dropped = 0, dropLogAt = 0,
}
Pickups.hidden = setmetatable({}, { __mode = "k" })
Pickups.firstSeen = setmetatable({}, { __mode = "k" })
function Pickups.remote()
    local r = Pickups.cachedRemote
    if r and r.Parent then return r end
    pcall(function()
        local node = RS:FindFirstChild("Remotes")
        node = node and node:FindFirstChild("Pickups")
        r = node and node:FindFirstChild("CollectPickup")
    end)
    if not r then r = RS:FindFirstChild("CollectPickup", true) end
    if r and r:IsA("BaseRemoteEvent") then Pickups.cachedRemote = r return r end
    return nil
end
local function pickupFolders()
    local fc = Pickups.folderCache
    if fc and os.clock() - fc.at < 1 then return fc.list end
    local folders, seenF = {}, {}
    local function addFolder(f)
        if f and f.Parent and not seenF[f] then seenF[f] = true folders[#folders + 1] = f end
    end
    pcall(function()
        local rend = WS:FindFirstChild("Rendered")
        if rend then
            for _, c in ipairs(rend:GetChildren()) do
                if c.Name == "Chunker" then addFolder(c) end
            end
            -- v198: present rain drops are generic pickups too (spy).
            addFolder(rend:FindFirstChild("PresentRain"))
        end
        for _, area in ipairs({ "ShadowRealm", "IcePalace" }) do
            local a = WS:FindFirstChild(area)
            addFolder(a and a:FindFirstChild("Pickups"))
        end
        for f in pairs(Pickups.roots) do addFolder(f) end
    end)
    Pickups.folderCache = { at = os.clock(), list = folders }
    return folders
end
local function findVisual(id)
    for _, f in ipairs(pickupFolders()) do
        local v = f:FindFirstChild(id)
        if v then return v end
    end
    return nil
end
-- Strip a collected model to one invisible part (reference hide).
-- Never destroy the model: its Parent would lock and the Chunker
-- would error every frame. Returns true when it stripped.
function Pickups.strip(v)
    if not (v and v.Parent) or Pickups.hidden[v] then return false end
    Pickups.hidden[v] = true
    local keep = nil
    pcall(function()
        if v:IsA("Model") then keep = v.PrimaryPart end
        if not keep then keep = v:FindFirstChildWhichIsA("BasePart", true) end
    end)
    pcall(function()
        for _, d in ipairs(v:GetChildren()) do
            if d ~= keep then pcall(d.Destroy, d) end
        end
    end)
    pcall(function()
        if keep then
            if keep.Parent ~= v then keep.Parent = v end
            keep:ClearAllChildren()
            keep.Transparency, keep.CanCollide, keep.CanTouch, keep.CanQuery = 1, false, false, false
        end
    end)
    Pickups.stripped += 1
    return true
end
-- v101 guarded drop (reference method): the game keeps every pickup
-- in a table (id -> model). Collected ids are taken out of that table
-- so it stops growing. Guards: only ids we sent are ever dropped;
-- the search runs at most once per 30 s and only when getgc and
-- debug.getupvalues exist; the executor's own closures are skipped;
-- a table matches only when its first key is a uuid and its value an
-- Instance, or its metatable is the game's Chunker class. The model
-- is hidden, never destroyed. Every step is one protected call.
function Pickups.findGame()
    if Pickups.gameTbl or type(getgc) ~= "function" or not debug.getupvalues then return Pickups.gameTbl end
    if (Pickups.findTries or 0) >= 6 then return nil end -- v165: gave up - each getgc scan costs a visible freeze
    if os.clock() - (Pickups.findAt or -100) < 120 then return nil end -- getgc is heavy: at most every 2 min, 6 tries a session
    Pickups.findAt = os.clock()
    Pickups.findTries = (Pickups.findTries or 0) + 1
    local okC, C = pcall(function() return require(RS.Shared.Utils.Chunker) end)
    local found = {}
    local okG, gcList = pcall(getgc)
    if not okG or type(gcList) ~= "table" then return nil end
    for _, f in ipairs(gcList) do
        if type(f) == "function" and not (isexecutorclosure and isexecutorclosure(f)) then
            local okU, ups = pcall(debug.getupvalues, f)
            for _, u in pairs(okU and type(ups) == "table" and ups or {}) do
                if type(u) == "table" then
                    if okC and C and getmetatable(u) == C then found[u] = true
                    elseif not Pickups.gameTbl then
                        local okI, fname = pcall(debug.info, f, "n")
                        if okI and fname == "update" then
                            local k, v = next(u)
                            if type(k) == "string" and k:match("^%x+%-%x+%-%x+%-%x+%-%x+$") and typeof(v) == "Instance" then
                                Pickups.gameTbl = u
                            end
                        end
                    end
                end
            end
        end
    end
    Pickups.gameChunkers = found
    if Pickups.gameTbl then log("pickups: game pickup table found - dropping collected ids from it") end
    return Pickups.gameTbl
end
function Pickups.drop(id)
    if not Pickups.sentIds[id] then return end -- only ids we collected
    local t = Pickups.findGame()
    local m = t and t[id]
    if typeof(m) ~= "Instance" then return end
    t[id] = nil
    for c in pairs(Pickups.gameChunkers or {}) do pcall(c.Remove, c, m) end
    pcall(Pickups.strip, m)
    pcall(function() m.Parent = nil end)
    Pickups.dropped += 1
    if os.clock() - (Pickups.dropLogAt or 0) >= 60 then
        Pickups.dropLogAt = os.clock()
        log(("pickups: dropped %d collected id(s) from the game table"):format(Pickups.dropped))
    end
end
-- Shape of a model: its direct children as "Name:Class", sorted.
-- Learned from announced pickups; a leftover with a learned shape
-- and no Root is a pickup ghost too.
function Pickups.shapeOf(v)
    local t = {}
    for _, c in ipairs(v:GetChildren()) do t[#t + 1] = c.Name .. ":" .. c.ClassName end
    table.sort(t)
    return v.ClassName .. "|" .. table.concat(t, ",")
end
local PickupBits = { Attachment = true, ParticleEmitter = true, Beam = true, Trail = true,
    PointLight = true, SurfaceLight = true, Sparkles = true, Decal = true, Texture = true,
    SpecialMesh = true, Weld = true, WeldConstraint = true, Motor6D = true, BillboardGui = true,
    TextLabel = true, ImageLabel = true, Highlight = true, SurfaceAppearance = true,
    UIGradient = true }
local function isPickupModel(c)
    if not c:IsA("Model") or c:FindFirstChild("Root") then return false end
    local all = c:GetDescendants()
    if #all < 1 or #all > 40 then return false end
    local parts = 0
    for _, d in ipairs(all) do
        if d:IsA("BasePart") then parts += 1
        elseif not PickupBits[d.ClassName] then return false end
    end
    return parts >= 1
end
-- Remove the ghost of a collected pickup. Strip when the model is a
-- known pickup, sits in a folder literally named Pickups, matches
-- the pickup shape, or carries a learned shape (and is not a gift).
local function removeVisual(v)
    if not (v and v.Parent) or Pickups.hidden[v] then return end
    local shape = Pickups.shapeOf(v)
    if Pickups.known[v.Name] then Pickups.shapes[shape] = true end
    if Pickups.known[v.Name] or v.Parent.Name == "Pickups" or isPickupModel(v)
        or (Pickups.shapes[shape] and not v:FindFirstChild("Root") and not Pickups.gifts[v.Name]) then
        Pickups.removed += 1
        Pickups.strip(v)
    end
end
local function isUuid(s)
    return type(s) == "string" and s:match("^%x+%-%x+%-%x+%-%x+%-%x+$") ~= nil
end
-- v175: the game's own client collects pickups within 7.5 studs
-- and leaves the model behind as a ghost. Those ghosts piled up
-- while both pickup switches were off, because the script only
-- stripped models it sent itself. The game keeps live pickups in
-- an id -> model table; a uuid model in a pickup folder that is
-- absent from that table is a leftover ghost. This sweep strips
-- it and never sends CollectPickup, so it collects nothing.
-- Safe gate: it waits until the table matched at least one live
-- model, so a bad or empty table can never hide a live pickup.
function Pickups.cleanGhosts()
    local now = os.clock()
    local gt = Pickups.gameTbl or Pickups.findGame()
    if type(gt) ~= "table" then gt = nil end
    local pos = here()
    local havePos = pos ~= Vector3.zero
    local live, tableGhosts, nearGhosts = 0, {}, {}
    for _, f in ipairs(pickupFolders()) do
        for _, c in ipairs(f:GetChildren()) do
            if isUuid(c.Name) and not Pickups.hidden[c] and not Pickups.gifts[c.Name] then
                local seen = Pickups.firstSeen[c]
                if not seen then Pickups.firstSeen[c] = now seen = now end
                if gt then
                    if gt[c.Name] ~= nil then
                        live += 1
                    else
                        tableGhosts[#tableGhosts + 1] = c
                    end
                end
                if havePos and now - seen >= 2 then
                    local p = nil
                    pcall(function()
                        if c:IsA("Model") then p = c:GetPivot().Position
                        else p = c:GetBoundingBox().Position end
                    end)
                    if p and (p - pos).Magnitude <= 8.5 then
                        nearGhosts[#nearGhosts + 1] = c
                    end
                end
            end
        end
    end
    if gt and live > 0 then Pickups.gtLiveOk = true end
    local ghosts, mode
    if gt and Pickups.gtLiveOk then
        ghosts, mode = tableGhosts, "table"
    else
        ghosts, mode = nearGhosts, "near"
    end
    local n = 0
    for _, c in ipairs(ghosts) do
        if c.Parent and Pickups.strip(c) then n += 1 end
    end
    if n > 0 then
        Pickups.ghostClean += n
        Pickups.ghostMode = mode
        if now - Pickups.ghostLogAt >= 30 then
            Pickups.ghostLogAt = now
            if mode == "table" then
                log(("pickups: stripped %d leftover ghost model(s) the game left on the map"):format(n))
            else
                log(("pickups: stripped %d leftover ghost model(s) near you (live pickup table not available)"):format(n))
            end
        end
    end
    return n
end
-- Send one pickup id (once), then strip its ghost at once.
local function collectId(r, id)
    if not Bot.botLive() then return false end
    if Pickups.sentIds[id] or Pickups.gifts[id] then return false end
    if Bot.rainSeen and Bot.rainSeen[id] then Pickups.sentIds[id] = true return false end
    -- v191: mark sent only after the send succeeds; a failed send
    -- is retried and triggers the walk fallback.
    local ok = pcall(function() r:FireServer(id) end)
    if not ok then
        Pickups.failAt = os.clock()
        return false
    end
    Pickups.sentIds[id] = true
    Pickups.sent += 1
    removeVisual(findVisual(id))
    Pickups.drop(id)
    return true
end
function Pickups.sendId(id)
    local r = Pickups.remote()
    if not r then return false end
    return collectId(r, id)
end
-- v97 prune kept, plus known ids: every 2 minutes, forget ids whose
-- model is no longer on the ground.
task.spawn(function()
    while true do
        if dead() then break end
        task.wait(120)
        if dead() then break end
        local present = {}
        for _, f in ipairs(pickupFolders()) do
            for _, c in ipairs(f:GetChildren()) do present[c.Name] = true end
        end
        local dropped = 0
        for id in pairs(Pickups.sentIds) do
            if not present[id] then Pickups.sentIds[id] = nil dropped += 1 end
        end
        for id in pairs(Pickups.known) do
            if not present[id] then Pickups.known[id] = nil end
        end
        if dropped > 0 then
            log(("pickups: pruned %d sent id(s) - %d kept"):format(dropped, (function() local n = 0 for _ in pairs(Pickups.sentIds) do n += 1 end return n end)()))
        end
    end
end)
-- Live announcements: collect at once while a switch is on, else
-- hold a capped queue (300) for later. Gift model names are kept
-- aside so they are never sent as pickups.
task.spawn(function()
    if dead() then return end
    pcall(function()
        local function findSpawn()
            local node = RS:FindFirstChild("Remotes")
            node = node and node:FindFirstChild("Pickups")
            local sp = node and node:FindFirstChild("SpawnPickups")
            if not sp then sp = RS:FindFirstChild("SpawnPickups", true) end
            return sp
        end
        local sp = findSpawn()
        if sp and sp:IsA("RemoteEvent") then
            link(sp.OnClientEvent:Connect(function(list)
                if dead() then return end
                if type(list) ~= "table" then return end
                local on = Bot.running and (CFG.AutoPickups or CFG.AutoIceShards or CFG.AutoPresentRain)
                local r = on and Pickups.remote() or nil
                for _, p in ipairs(list) do
                    if type(p) == "table" and type(p.Id) == "string" then
                        Pickups.known[p.Id] = true
                        if typeof(p.Root) == "Instance" then Pickups.roots[p.Root] = true end
                        if r then collectId(r, p.Id)
                        elseif Pickups.qn < 300 then
                            Pickups.qn += 1 Pickups.queue[p.Id] = true
                        end
                    end
                end
            end))
            log("pickups: SpawnPickups tap on - collecting by id")
        else
            log("pickups: SpawnPickups not found - sweep only")
        end
    end)
    pcall(function()
        if netModule and type(netModule.Event) == "function" then
            link(netModule.Event("ItemsReceived"):Connect(function(items)
                if dead() then return end
                if type(items) ~= "table" then return end
                for _, it in ipairs(items) do
                    if type(it) == "table" and it.Type == "Currency" then Pickups.got += 1 end
                end
            end))
            link(netModule.Event("RenderGifts"):Connect(function(list)
                if dead() then return end
                if type(list) ~= "table" then return end
                -- Replace, do not grow forever: ids absent from the
                -- new live list are gone (claimed or expired).
                local nextSet = {}
                for id in pairs(list) do nextSet[id] = true end
                Pickups.gifts = nextSet
            end))
        end
    end)
end)
-- Instant cleanup: a collected model drawn late or redrawn by the
-- chunker is stripped when it shows up again. One hook per folder.
task.spawn(function()
    local hooked = setmetatable({}, { __mode = "k" })
    while true do
        if dead() then break end
        for _, f in ipairs(pickupFolders()) do
            if not hooked[f] then
                hooked[f] = true
                pcall(function()
                    link(f.ChildAdded:Connect(function(c)
                        if dead() then return end
                        if Pickups.sentIds[c.Name] then task.defer(removeVisual, c) end
                    end))
                end)
            end
        end
        task.wait(1)
    end
end)

-- v175: ghost sweep runs while the script runs, even when both
-- pickup switches are OFF. It collects nothing; it only strips
-- models the game's live pickup table no longer holds.
task.spawn(function()
    while true do
        if dead() then break end
        task.wait(2)
        if dead() then break end
        if Bot.running and not dead() then pcall(Pickups.cleanGhosts) end
    end
end)

-- v101 single release watcher (started once here, never per pass).
-- collectPickups only marks the hold wanted with a 5 s deadline.
-- This one thread re-taps the hold while sent models stay unstripped
-- and releases it once they are stripped or gone, or at the deadline.
-- The tick never waits and no thread piles up per pass.
task.spawn(function()
    if Pickups.watcherOn then return end
    Pickups.watcherOn = true
    while true do
        if dead() then break end
        if Pickups.holdWanted then
            local left = false
            for _, f in ipairs(pickupFolders()) do
                for _, c in ipairs(f:GetChildren()) do
                    if isUuid(c.Name) and Pickups.sentIds[c.Name] and not Pickups.hidden[c] then left = true break end
                end
                if left then break end
            end
            if left and os.clock() < (Pickups.holdDeadline or 0) then
                hatchHoldTap("pickups", 5)
            else
                Pickups.holdWanted = false
                hatchHoldRelease("pickups")
            end
        end
        task.wait(Pickups.holdWanted and 0.25 or 0.5)
    end
    Pickups.watcherOn = false
end)

-- v191: walk fallback. Used only when the CollectPickup remote is
-- missing or a send fails. Walks to the nearest uuid pickup model
-- inside CFG.PickupRange; the game's own client collects it when
-- the player is within 7.5 studs. Never sends the remote.
function Pickups.walkOne()
    local pos = here()
    if pos == Vector3.zero then return false end
    local best, bestD = nil, nil
    for _, f in ipairs(pickupFolders()) do
        for _, c in ipairs(f:GetChildren()) do
            if isUuid(c.Name) and not Pickups.gifts[c.Name] and not Pickups.hidden[c]
                and not Pickups.sentIds[c.Name] then
                local p = nil
                pcall(function()
                    if c:IsA("Model") then p = c:GetPivot().Position
                    else p = c:GetBoundingBox().Position end
                end)
                if p then
                    local d = (p - pos).Magnitude
                    if d <= (CFG.PickupRange or 30) and (not bestD or d < bestD) then
                        best, bestD = p, d
                    end
                end
            end
        end
    end
    if not best then return false end
    Pickups.walked = (Pickups.walked or 0) + 1
    pcall(function() goTo(best + Vector3.new(0, 4, 0), 4) end)
    return true
end

-- v100: remote collector by pickup id, with ghost strip. The sweep
-- sends only uuid-named models (announced or pre-loaded pickups);
-- every sent model is stripped at once, so nothing fake stays drawn
-- and nothing is created. The hatch hold is released by the strip
-- watch below, never by waiting in the tick.
function Bot.collectPickups()
    Bot.jobGen = Bot.gen
    if not CFG.AutoPickups and not CFG.AutoIceShards and not CFG.AutoPresentRain then return 0 end
    if not Bot.botLive() then return 0 end
    local now = os.clock()
    if Pick.at > now then return 0 end
    Pick.at = now + CFG.PickupEvery
    local r = Pickups.remote()
    if not r then
        -- v191: remote missing - walk fallback.
        Pickups.walkOne()
        if pickLabel then pickLabel.Text = "pickups: remote NOT FOUND - walking fallback" end
        return 0
    end
    local passStart = now
    -- v101: mark the hold wanted; the single watcher thread above
    -- taps and releases it. No per-pass thread is spawned here.
    Pickups.holdWanted = true
    Pickups.holdDeadline = os.clock() + 5
    hatchHoldTap("pickups", 5)
    -- Drain the announcement queue capped at 300 ids.
    local qn = 0
    for id in pairs(Pickups.queue) do
        Pickups.queue[id] = nil
        if not Bot.botLive() then break end
        if collectId(r, id) then qn += 1 end
        if qn >= 300 then break end
    end
    Pickups.qn = 0
    -- Sweep at most every 2 s: only uuid-named models. Non-pickup
    -- models (props, portals, gifts) are never sent.
    local ground = 0
    if now - (Pickups.scanAt or -100) >= 2 then
        Pickups.scanAt = now
        -- v101: clear earlier collected ids (and pre-fix ghosts) from
        -- the game table too, not only this pass's sends.
        local gt = Pickups.findGame()
        if gt then
            for id in pairs(Pickups.sentIds) do if gt[id] ~= nil then Pickups.drop(id) end end
        end
        for _, f in ipairs(pickupFolders()) do
            if not Bot.botLive() then break end
            for _, c in ipairs(f:GetChildren()) do
                ground += 1
                if isUuid(c.Name) and not Pickups.gifts[c.Name] then
                    collectId(r, c.Name)
                end
            end
        end
    end
    -- v191: any failed send this pass -> walk to the nearest one.
    if (Pickups.failAt or 0) > passStart then Pickups.walkOne() end
    -- The single watcher releases the hold in the background. The
    -- tick never waits and no per-pass thread is spawned.
    if pickLabel then
        pickLabel.Text = ("pickups: %d on ground | %d sent | %d collected | %d stripped | %d dropped | %d walked | remote ok"):format(
            ground, Pickups.sent, Pickups.got, Pickups.stripped, Pickups.dropped, Pickups.walked or 0)
    end
    return ground
end


----------------------------------------------------------------------- loop
function Bot.running_now(my)
    return Bot.running and my == Bot.gen
end
-- Captured-pass check (v113). See Bot.botLive above.
function Bot.botLive()
    return Bot.running and Bot.jobGen ~= nil and Bot.jobGen == Bot.gen
end

local function tick(my)
    Bot.jobGen = my
    -- prizes run on their own loop at the bottom of this file, not here:
    -- this tick can be busy with onboarding, eggs and houses for minutes.
    if CFG.AutoDaily then claimDaily() end
    if CFG.AutoPlay then claimPlaytime() end
    if CFG.AutoDaily and Bot.claimFreeSpin then Bot.claimFreeSpin() end
    if CFG.AutoIndex and Bot.claimIndex then pcall(Bot.claimIndex) end
    if CFG.AutoGuild and Bot.claimGuild then Bot.guildTry() end
    -- no claimPass() here: it has its own guarded loop at the bottom.
    -- A second call from this tick raced the loop's throttle.

    -- 1. onboarding owns the body while it runs
    if CFG.Onboarding and not Onb.done and playerData() ~= nil then
        hatchHoldTap("onboarding", 12)
        onboardOnce()
        if not Bot.running_now(my) then return 0, 0 end
        setFooter("onboarding " .. tostring(Onb.id))
        return -1, -1
    end

    -- Move lock (v60): chest claim is walking/waiting. Skip move jobs this tick.
    if (Bot.moveUntil or 0) > os.clock() then
        -- v79: each chest step pushes the lock 10s forward, so a stuck
        -- chest can hold every move job forever and the bot looks
        -- AFK. Track how long the lock has been held and drop it.
        if not Bot.lockFrom then Bot.lockFrom = os.clock() end
        local held = os.clock() - Bot.lockFrom
        if held > 90 then
            log(("move lock held %ds (owner %s, %s) - clearing it"):format(
                math.floor(held), tostring(Bot.moveOwner), tostring(Bot.moveWhy)))
            Bot.moveUntil = 0 Bot.moveOwner = nil Bot.lockFrom = nil
        end
        if Rw.labelAt < os.clock() and Bot.passPageSeen and Bot.passPageSeen() then Rw.labelAt = os.clock() + 3 pcall(passLine) if Bot.chestLine then pcall(Bot.chestLine) end end
        return -1, -1
    end
    Bot.lockFrom = nil

    -- 2. eggs run on their own loop (v93, Bot.hatchLoopStart below):
    --    the tick never waits on an egg again, so gifts, chests and
    --    challenges keep running while a hatch is cooling or the bot
    --    is travelling to a far egg.
    local hatched = (Bot.hatchState and Bot.hatchState.at or 0) > os.clock() - 3
    local hatchRecent = (Bot.hatchState and Bot.hatchState.at or 0) > os.clock() - 30

    -- 3. gifts, only while no egg is waiting
    local list = CFG.Gifts and houses() or {}
    local now, ready = os.clock(), 0
    for _, h in ipairs(list) do
        h.state, h.cd = padState(h)
        if h.state == "ready" and (Bot.busy[h.name] or 0) <= now then ready += 1 end
    end
    setFooter(("houses %d | ready %d | egg %s"):format(#list, ready,
        CFG.Hatch and (hatched and "hatched" or (hatchReady() and "ready" or "cooling")) or "off"))
    -- (idle reset for a recent hatch lives in Bot.startBot below)

    for _, h in ipairs(list) do
        if not Bot.running or my ~= Bot.gen then return #list, ready end
        if h.state == "ready" and (Bot.busy[h.name] or 0) <= os.clock() then
            -- v94: hold the hatch loop for the whole gift trip, so
            -- it cannot teleport back to the egg mid-claim.
            hatchHoldTap("gifts", 12)
            local ok, cd, why = claim(h)
            hatchHoldRelease("gifts")
            if not Bot.running or my ~= Bot.gen then return #list, ready end
            if ok then
                Bot.given += 1
                cd = math.max(cd or CFG.DefaultCD, CFG.MinCD)
                log(("House %s gift given - next gift in %ds"):format(h.name, cd))
            else
                cd = CFG.FailCD
                log(("House %s gift failed: %s"):format(h.name, why or "?"))
            end
            Bot.setGiftCD(h.name, cd)
            refreshStats()
            task.wait(CFG.Between)
        end
    end

    if Bot.masteryTick then pcall(Bot.masteryTick) end
    if Bot.shrineTick then pcall(Bot.shrineTick) end

    hatchHoldTap("challenges", 12)
    doChallenges()
    hatchHoldRelease("challenges")
    if not Bot.running_now(my) then return #list, ready end
    if Rw.labelAt < os.clock() and Bot.passPageSeen and Bot.passPageSeen() then
        Rw.labelAt = os.clock() + 3
        passLine()
        if Bot.chestLine then pcall(Bot.chestLine) end
        if Bot.masteryLbl and Bot.masteryStatus then pcall(function() Bot.masteryLbl.Text = Bot.masteryStatus() end) end
    end
    return #list, ready
end

function Bot.otherWorkOn()
    local keys = {
        "AutoPrizes", "AutoMiles", "AutoDaily", "AutoPlay", "AutoIndex",
        "AutoGuild", "AutoPass", "AutoChal", "AutoChests", "AutoPresentRain",
        "AutoPeppermint", "AutoBoxes", "AutoEggItems", "AutoFragments", "AutoPotions",
        "AutoPickups", "AutoIceShards", "AutoShops", "AutoDice", "AutoDarts",
        "AutoClaw", "AutoCart", "AutoMatch", "AutoFish", "AutoObby", "Mastery", "AutoTeams",
        "AutoShrineBubble", "AutoShrineIce", "AutoDreamer", "AutoShrineReroll",
    }
    for _, k in ipairs(keys) do
        if CFG[k] then return true end
    end
    return CFG.Hatch == true and (CFG.RiftAuto == true or CFG.AutoGenie == true)
end

function Bot.startBot()
    if Bot.running then return end
    if not remoteEvent then
        log("remote not found - are you in the event?")
        setFooter("remote not found", false)
        return
    end
    Bot.gen += 1
    local my = Bot.gen
    Bot.running, Bot.given, Bot.hatched = true, 0, 0
    if Bot.fastFxWrap then pcall(Bot.fastFxWrap) end
    if Bot.hatchLoopStart then Bot.hatchLoopStart(my) end
    startBtn.Text = "STOP"
    startBtn.BackgroundColor3 = COL.bad
    refreshStats()
    log("started")
    task.spawn(function()
        Bot.jobGen = my
        local idle = 0
        while Bot.running and my == Bot.gen and not dead() do
            if not LP.Character or not LP.Character:FindFirstChildOfClass("Humanoid") then
                task.wait(1)
            else
                local okTick, n, r = pcall(tick, my)
                if not okTick then
                    log("main loop error: " .. tostring(n):sub(1, 160))
                    task.wait(2)
                    n, r = 0, 0
                end
                if my ~= Bot.gen then break end
                if n == -1 then
                    idle = 0
                    task.wait(CFG.ScanEvery)
                else
                    local eggUp = CFG.Hatch and hatchReady()
                    if not CFG.Gifts and not CFG.Hatch then
                        if CFG.AutoPrizes then
                            idle = 0
                        else
                            log("both jobs are off")
                        end
                        task.wait(2)
                    elseif n == 0 and not CFG.Hatch then
                        idle += 1
                        log("no houses found - are you in the Christmas event?")
                        task.wait(2)
                    elseif r == 0 and not eggUp then
                        -- v78/v93: a hatch that just ran lands here (the
                        -- egg is now cooling), so the tick looked idle
                        -- and the loop stopped after a few hatches.
                        -- A hatch is work, so it resets the idle count.
                        -- v93: eggs run in their own loop, so read its stamp.
                        local hatched = (Bot.hatchState and Bot.hatchState.at or 0) > os.clock() - 30
                        if hatched then
                            idle = 0
                        else
                            idle += 1
                        end
                        task.wait(CFG.ScanEvery + 0.75)
                    else
                        idle = 0
                        task.wait(CFG.ScanEvery)
                    end
                end
                if idle >= CFG.IdleCycles then
                    if Bot.otherWorkOn() then
                        idle = 0
                        log(("idle for %d scans - gifts/eggs idle, other jobs stay on"):format(CFG.IdleCycles))
                    else
                        log(("idle for %d scans"):format(idle))
                        break
                    end
                end
            end
        end
        if my == Bot.gen then
            Bot.running = false
            startBtn.Text = "START"
            startBtn.BackgroundColor3 = COL.good
            log(("stopped - %d gifts, %d hatches"):format(Bot.given, Bot.hatched))
            setFooter("stopped")
        end
    end)
end

function Bot.stopBot()
    if not Bot.running then return end
    Bot.running = false
    Bot.gen += 1
    Bot.jobGen = Bot.gen
    if startBtn then
        startBtn.Text = "START"
        startBtn.BackgroundColor3 = COL.good
    end
    pcall(function() setFooter("stopped") end)
end

startBtn.MouseButton1Click:Connect(function()
    if dead() then return end
    if Bot.running then Bot.stopBot() else Bot.startBot() end
end)

---------------------------------------------------------------- hatch events
-- Fast hatch part 2 (v93): the reference wraps the client hatch
-- effect module so the animation does nothing while its toggle is
-- on. Same wrap here, gated on CFG.FastHatch. The hit/miss names in
-- the log tell the user if this build wraps nothing: the server
-- send still runs, only the visual effect may stay.
local hatchFxOff = { done = false, n = 0 }
function Bot.fastFxWrap()
    if hatchFxOff.done then return end
    local root = RS:FindFirstChild("Client") and RS.Client:FindFirstChild("Effects") and RS.Client.Effects:FindFirstChild("HatchEgg")
    if not root or not root:IsA("ModuleScript") then return end
    hatchFxOff.done = true
    local mods = { root }
    for _, c in ipairs(root:GetChildren()) do
        if c:IsA("ModuleScript") then mods[#mods + 1] = c end
    end
    for _, mod in ipairs(mods) do
        local ok, m = pcall(require, mod)
        if ok and type(m) == "table" then
            for k, f in pairs(m) do
                if type(f) == "function" then
                    m[k] = function(...) if CFG.FastHatch then return end return f(...) end
                    hatchFxOff.n += 1
                end
            end
        elseif ok and type(m) == "function" and hookfunction then
            local orig
            orig = hookfunction(m, function(...) if CFG.FastHatch then return end return orig(...) end)
            hatchFxOff.n += 1
        end
    end
    if hatchFxOff.n > 0 then
        log(("fast hatch: %d hatch effect functions wrapped (silent while Fast hatch is on)"):format(hatchFxOff.n))
    else
        log("fast hatch: hatch effect module found but nothing wrapped - animation may still play")
    end
end

function Bot.onHatchPayload(payload)
    if dead() then return end
    if type(payload) ~= "table" or type(payload.Pets) ~= "table" then return end
    Bot.hatchLast.at = os.clock()
    Bot.hatchLast.egg = payload.Name
    Bot.hatchLast.pets = payload.Pets
    local lines = {}
    for _, e in ipairs(payload.Pets) do
        local r = petRarity(e)
        if r and CFG.Rarities[r] then
            local pet = e.Pet or e
            local nm = type(pet) == "string" and pet or (type(pet) == "table" and pet.Name) or "?"
            local shiny = type(pet) == "table" and pet.Shiny and " (Shiny)" or ""
            lines[#lines + 1] = ("**%s** %s%s"):format(r, nm, shiny)
        end
    end
    if #lines == 0 then return end
    enqueueHook(("__%s__ from %s\n%s"):format(
        os.date("%H:%M:%S"), tostring(payload.Name or CFG.EggName), table.concat(lines, "\n")))
    flush()
end

task.spawn(function()
    if dead() then return end
    local ok, net = pcall(function() return require(remoteNet) end)
    if dead() then return end
    if not ok or type(net) ~= "table" then
        log("no network module - webhook listens to manual send only")
        return
    end
    pcall(function()
        link(net.Event("HatchEgg"):Connect(Bot.onHatchPayload))
        log("webhook tapping HatchEgg")
    end)
end)

--------------------------------------------------------------- panel wiring
draggable(Bot.hero or title, panel)
draggable(fab, fab, function()
    panel.Visible = not panel.Visible
    if panel.Visible and activeName == "Main" then pcall(logDraw, true) end
end)
link(closeBtn.MouseButton1Click:Connect(function() if dead() then return end panel.Visible = false end))
link(UIS.InputBegan:Connect(function(i, gp)
        if dead() then return end
        if gp then return end
        if i.KeyCode == CFG.Hotkey then panel.Visible = not panel.Visible end
end))

-- viewport can change without a signal (resize, emulator, rotation)
task.spawn(function()
    local last = ""
    while true do
        if dead() then break end
        local cam = WS.CurrentCamera
        local vp = cam and cam.ViewportSize or Vector2.new(0, 0)
        local key = ("%d:%d:%s"):format(vp.X, vp.Y, tostring(UIS.TouchEnabled))
        if key ~= last then
            last = key
            applyScale()
        end
        task.wait(1)
    end
end)

select("Onboarding")
applyAFK()
refreshStats()
print("[Yeon] script chunk reached end, version " .. tostring(YEON_VERSION))

log(("loaded - press G | egg: %s | settings %s | guild rewards %s"):format((function() local e=findEggByName(CFG.EggName) return e and e.Name end)() or "not in this map", Bot.settingsStatus or (hasFileIO() and "saved to file" or "defaults (no file IO)"), CFG.AutoGuild and "ON" or "OFF"))
Bot.restoreGiftCDs()
prizeLine()
-- One prize loop only: the self-restarting claimLoopStart loop at the
-- bottom. The old loop here fought it for the same YeonPrizeLoop token
-- and double-sent claims. Removed in v22.
milestoneLine()
dailyLine()
passLine()
-- Claim loops: self-restarting, token-guarded, with a log heartbeat.
-- Why: the only stop signal is the load token, but a loop can also die
-- quietly -- an error thrown outside its pcall, or task.wait eating the
-- error. The old loops just ran until dead() or forever. Now each loop
-- is a named starter: an outer watcher checks every 8s that the inner
-- loop still runs (its stamp is fresh). If the stamp goes stale and
-- this load still owns the token, the watcher restarts the loop and
-- logs it. Stale-stamp logging IS the heartbeat: while it is quiet,
-- both loops are alive. A forced dead thread must never revive: both
-- the watcher and the loop check dead() and the token first.
--------------------------------------------------------------------- chests
-- Remote-only claim loop, same shape as the pass loop. World chests:
-- ClaimChest(name, true), then the full cooldown runs here so a cold
-- chest never gets a repeat send or a repeat log. Peppermint is a
-- world chest too but gated by its own EVENT toggle. Key chests have
-- no cooldown in the game, so the per-key CFG counts plus a fresh
-- LocalData key-count check gate every send; at zero keys the chest is
-- skipped quietly. If the field name is still unconfirmed the count
-- reads nil and the send is skipped, never guessed.
Bot.chests = Bot.chests or {}
Bot.chests.diag = Bot.chests.diag or false
Bot.chests.nextAt = Bot.chests.nextAt or {}
Bot.chests.tries = Bot.chests.tries or {}
Bot.chests.keySeen = Bot.chests.keySeen or {}
Bot.chests.confirming = Bot.chests.confirming or {}
Bot.chests.multiTried = Bot.chests.multiTried or {}
Bot.chests.draining = Bot.chests.draining or {}
Bot.chests.rate = Bot.chests.rate or {}
-- v134: Infinity Chest is paid VIP access (game pass
-- 1110079647, "50% OFF VIP"). The pass is checked once at
-- load, in the background. Owned: the Infinity Chest auto
-- claim runs. Not owned: the chest is never claimed again
-- this session. The result is stored once and never
-- re-checked; buying the pass mid-session needs a reload.
Bot.infinityVIP = nil
Bot.infinityVIPPending = false
function Bot.infinityVIPStart()
    if Bot.infinityVIP ~= nil or Bot.infinityVIPPending then return end
    Bot.infinityVIPPending = true
    task.spawn(function()
        local ok, owned = pcall(function()
            return game:GetService("MarketplaceService"):UserOwnsGamePassAsync(LP.UserId, 1110079647)
        end)
        Bot.infinityVIPPending = false
        Bot.infinityVIP = (ok and owned == true)
        if Bot.infinityVIP then
            log("Infinity Chest: VIP pass 1110079647 owned - auto claim allowed")
        else
            log("Infinity Chest: VIP pass 1110079647 not owned - Infinity Chest will not be claimed this session (check error: " .. tostring(ok and "no" or owned) .. ")")
        end
    end)
end
Bot.infinityVIPStart()

-- Cooldown fallbacks are the game values (Shared.Data.Chests);
-- the real gate is LocalData.Cooldowns[name], these only cover a
-- missing data read on the first pass.
local CHEST_WORLD = {
    { name = "Giant Chest",     cd = 900 },
    { name = "Void Chest",      cd = 2400 },
    { name = "Infinity Chest",  cd = 600 },
    { name = "Ticket Chest",    cd = 1800 },
    { name = "Icy Chest",       cd = 1800 },
}
local CHEST_PEP = { name = "Peppermint Chest", cd = 1800 }
local CHEST_KEY = {
    { name = "Golden Chest", riftkey = "golden-chest", cfg = "KeyGolden", burst = 5 },
    { name = "Royal Chest", riftkey = "royal-chest",  cfg = "KeyRoyal",  burst = 3 },
    { name = "Super Chest", riftkey = "super-chest",  cfg = "KeySuper",  burst = 3 },
    { name = "Dice Chest", riftkey = "dice-rift",   cfg = "KeyDice",   burst = 3 },
    { name = "Season Chest", cfg = "KeySeason", burst = 3 },
    { name = "Easy Obby Chest", cfg = "KeyObbyEasy", burst = 1 },
    { name = "Medium Obby Chest", cfg = "KeyObbyMedium", burst = 1 },
    { name = "Hard Obby Chest", cfg = "KeyObbyHard", burst = 1 },
}

-- Game-clock now, same clock the game uses for Cooldowns values
-- (shared Time util now()). Falls back to os.time when unavailable.
local function chestNow()
    if not TimeUtilNow then return os.time() end
    local ok, v = pcall(TimeUtilNow)
    if ok and type(v) == "number" then return v end
    return os.time()
end

-- Ready-at time for a cooldown chest, straight from the game data.
-- Cooldowns[name] holds the ready-at time in game-clock seconds
-- (PhysicalItem.Chest reads it the same way). nil = not cooling.
local function chestReadyAt(name)
    local d = playerData()
    if type(d) ~= "table" or type(d.Cooldowns) ~= "table" then return nil end
    local v = d.Cooldowns[name]
    if type(v) == "number" then return v end
    return nil
end

local function chestLeft(name)
    -- Game time first: Cooldowns[name] is the ready-at time, so a
    -- chest the game calls ready shows ready here even if a local
    -- guessed timer is still running (Peppermint showed t-28m
    -- while its game time was hours past). Local timer is only
    -- the fallback for chests with no Cooldowns entry.
    local ra = chestReadyAt(name)
    if ra ~= nil then
        return math.max(0, math.floor((ra - chestNow()) + 0.5))
    end
    -- No entry = no game data (v60). Infinity/Ticket never get one.
    return -1
end

local function chestDur(sec)
    sec = math.max(0, math.floor(sec + 0.5))
    if sec < 60 then return sec .. "s" end
    return math.floor(sec / 60) .. "m " .. (sec % 60) .. "s"
end

-- Cooldown fields in LocalData, for the first-scan diagnostic.
-- Chest cooldowns are not read from here yet (local timers in
-- Bot.chests.nextAt stay the gate); this only finds the field
-- names and values so they can be pinned on a later version.
local function chestCdDiag(d)
    if type(d) ~= "table" then return end
    if type(d.Cooldowns) == "table" then
        local hits = {}
        for k, v in pairs(d.Cooldowns) do
            if type(k) == "string" and type(v) == "number" then
                hits[#hits + 1] = ("Cooldowns[%s]=%s"):format(k, tostring(v))
            end
        end
        table.sort(hits)
        if #hits > 60 then
            local cut = {}
            for i = 1, 60 do cut[i] = hits[i] end
            hits = cut
        end
        if #hits > 0 then
            log("chest diag: Cooldowns table: " .. table.concat(hits, ", "))
        else
            log("chest diag: Cooldowns table empty")
        end
        log(("chest diag: game now=%s os.time=%s"):format(tostring(chestNow()), tostring(os.time())))
    else
        log("chest diag: no Cooldowns table in LocalData")
    end
end

-- Key counts live in LocalData.Powerups[powerup name], e.g.
-- Powerups["Golden Key"]. The game reads them the same way
-- (ItemUtil GetAmount: p101.Powerups[p102.Name] or 0). Pinned in
-- v43 from Shared.Data.Rifts (each key chest's Cost) + ItemUtil.
-- A missing entry means 0 keys (the game nils spent-to-zero entries).
local CHEST_TAG = {
    KeyGolden = "Golden", KeyRoyal = "Royal", KeySuper = "Super",
    KeyDice = "Dice", KeySeason = "Season",
    KeyObbyEasy = "ObbyEasy", KeyObbyMedium = "ObbyMedium", KeyObbyHard = "ObbyHard",
}

local CHEST_KEYNAME = {
    Golden = "Golden Key",
    Royal = "Royal Key",
    Super = "Super Key",
    Dice = "Dice Key",
    Season = "Season Key",
    ObbyEasy = "Easy Obby Key",
    ObbyMedium = "Medium Obby Key",
    ObbyHard = "Hard Obby Key",
}

-- Returns the key count, the data field name, and the short tag.
local function chestKeyCount(c)
    local tag = CHEST_TAG[c.cfg]
    if not tag then return nil end
    local d = playerData()
    if type(d) ~= "table" then return nil, nil, tag end
    local kname = CHEST_KEYNAME[tag]
    if type(d.Powerups) == "table" and type(d.Powerups[kname]) == "number" then
        return d.Powerups[kname], "Powerups[" .. kname .. "]", tag
    end
    -- Pinned shape: absent entry means zero. A flat junk field from
    -- the old guesses must never be read as the count.
    return 0, "Powerups[" .. kname .. "]", tag
end

local function chestKeyDiag(d)
    if type(d) ~= "table" then return end
    local hits = {}
    if type(d.Powerups) == "table" then
        for k, v in pairs(d.Powerups) do
            if type(k) == "string" and k:lower():find("key") and type(v) == "number" then
                hits[#hits + 1] = "Powerups[" .. k .. "]=" .. tostring(v)
            end
        end
    end
    table.sort(hits)
    if #hits > 0 then
        if #hits > 40 then
            local cut = {}
            for i = 1, 40 do cut[i] = hits[i] end
            hits = cut
        end
        log("chest diag: key powerups: " .. table.concat(hits, ", "))
    else
        log("chest diag: no key powerups in LocalData.Powerups")
    end
end

--------------------------------------------------------------------- auto obby
-- v193: Classic Island obbies (Seven Seas). Spy sequence from the
-- reference: StartObby(difficulty), 13 s later CompleteObby,
-- 1.5 s later ClaimObbyChest(false), 1 s gap. 13 s is how long the
-- user's run took; the server minimum time is not known, lower it
-- only if a test shows the server accepts it. One difficulty per
-- loop pass, so one pass is about 16 s. Keys are read from the same
-- Powerups field the chest pass uses; no key, no run.
local OBBY_LEVELS = {
    { name = "Easy",   pick = "ObbyEasy",   key = "KeyObbyEasy" },
    { name = "Medium", pick = "ObbyMedium", key = "KeyObbyMedium" },
    { name = "Hard",   pick = "ObbyHard",   key = "KeyObbyHard" },
}
Bot.obby = Bot.obby or { busy = false, idx = 0, noKey = {} }
function Bot.obbyTick()
    if not (Bot.running and CFG.AutoObby) then return end
    local n = #OBBY_LEVELS
    for _ = 1, n do
        Bot.obby.idx = (Bot.obby.idx % n) + 1
        local lv = OBBY_LEVELS[Bot.obby.idx]
        if CFG[lv.pick] then
            local have = chestKeyCount({ cfg = lv.key })
            if type(have) == "number" and have <= 0 then
                if not Bot.obby.noKey[lv.name] then
                    Bot.obby.noKey[lv.name] = true
                    log(("auto obby %s: no %s key - skipped"):format(lv.name, lv.name))
                end
                if Bot.obbyLbl then Bot.obbyLbl.Text = "obby: " .. lv.name .. " - no key" end
            else
                Bot.obby.noKey[lv.name] = nil
                Bot.obby.busy = true
                Bot.moveUntil = os.clock() + 18
                Bot.moveOwner = "obby"
                if Bot.obbyLbl then Bot.obbyLbl.Text = "obby: " .. lv.name .. " run (13s)" end
                log(("auto obby %s: StartObby (keys %s)"):format(lv.name, tostring(have)))
                local okS = fire("StartObby", lv.name)
                if not okS then
                    log(("auto obby %s: StartObby send failed"):format(lv.name))
                else
                    task.wait(13)
                    if Bot.running and CFG.AutoObby then
                        local okC = fire("CompleteObby")
                        log(("auto obby %s: CompleteObby %s"):format(lv.name, okC and "sent" or "send failed"))
                        task.wait(1.5)
                        if Bot.running and CFG.AutoObby then
                            local okB = fire("ClaimObbyChest", false)
                            local after = chestKeyCount({ cfg = lv.key })
                            log(("auto obby %s: ClaimObbyChest(false) %s | keys now %s"):format(
                                lv.name, okB and "sent" or "send failed", tostring(after)))
                            task.wait(1)
                        end
                    end
                end
                Bot.obby.busy = false
                if Bot.moveOwner == "obby" then Bot.moveUntil = 0 Bot.moveOwner = nil end
                if Bot.obbyLbl then Bot.obbyLbl.Text = "obby: " .. lv.name .. " done" end
                return
            end
        end
    end
end

-- Chest-only confirm signal. Coins and Bubbles grow from normal
-- farming during the wait, so they can falsely log "claimed" and are
-- NOT used. Proof is a chest-specific LocalData field changing: a
-- cooldown/opened value for THIS chest (path holds this chest token,
-- or a generic chest field with no other chest token), or, for key
-- chests, this chest's key count dropping (a spent key). A number
-- that only falls is ignored: a countdown ticking down is not proof.
-- The exact field names are still unconfirmed; the first-scan diag
-- logs matching fields so they can be pinned later. Until a field
-- changes, the log stays at "NOT confirmed" - never a false claimed.
local CHEST_TOKENS = { "giant", "void", "infinity", "ticket", "peppermint",
    "icy", "golden", "royal", "super", "dice", "season", "obby",
    "easy", "medium", "hard", "christmas", "moon", "circus", "obsidian",
    "autumn", "ancient", "easter", "flower", "summer", "carnival" }

local function chestMyTokens(c)
    if type(c) ~= "table" or type(c.name) ~= "string" then return {} end
    local first = c.name:lower():match("^%a+") or ""
    local toks = { first }
    if first == "easy" or first == "medium" or first == "hard" then
        toks[#toks + 1] = "obby"
    end
    return toks
end

local function chestPathMine(path, c)
    local pl = tostring(path):lower()
    local mine = chestMyTokens(c)
    for _, t in ipairs(mine) do
        -- Whole token only: "icy" must not match inside
        -- "infinity" (v54 log: Ticket/Infinity "claimed" on the
        -- Icy Chest cooldown change). Borders are non-letters.
        if t ~= "" and pl:find("[^%a]" .. t .. "[^%a]") then return true end
        if t ~= "" and (pl:sub(1, #t + 1) == t .. "." or pl == t) then return true end
        if t ~= "" and pl:sub(-(#t)) == t then return true end
    end
    if pl:find("chest", 1, true) then
        -- Generic chest field: counts only if no OTHER chest token
        -- is in the path, so one chest cannot prove another.
        for _, t in ipairs(CHEST_TOKENS) do
            local isMine = false
            for _, m in ipairs(mine) do if m == t then isMine = true break end end
            if not isMine and pl:find(t, 1, true) then return false end
        end
        return true
    end
    return false
end

local function chestFieldSnap(c)
    local d = playerData()
    if type(d) ~= "table" then return nil end
    local out = { fields = {}, key = nil }
    local function walk(tbl, prefix, depth)
        if depth > 4 or type(tbl) ~= "table" then return end
        for k, v in pairs(tbl) do
            if type(k) == "string" then
                local path = prefix .. k
                if type(v) == "number" or type(v) == "boolean" or type(v) == "string" then
                    if chestPathMine(path, c) then out.fields[path] = v end
                elseif type(v) == "table" then
                    walk(v, path .. ".", depth + 1)
                end
            end
        end
    end
    walk(d, "", 0)
    if type(c) == "table" and c.cfg then
        local have = chestKeyCount(c)
        out.key = have
    end
    return out
end

local function chestChange(before, after)
    if type(before) ~= "table" or type(after) ~= "table" then return nil end
    local paths = {}
    for path in pairs(after.fields or {}) do paths[#paths + 1] = path end
    table.sort(paths)
    local parts = {}
    for _, path in ipairs(paths) do
        local b, a = before.fields[path], after.fields[path]
        if b ~= a then
            if type(a) == "number" and type(b) == "number" then
                if a > b then
                    -- Cooldowns values are ready-at times: a rise is
                    -- the server starting the cooldown = claimed.
                    parts[#parts + 1] = path .. " " .. tostring(b) .. "->" .. tostring(a)
                end
            else
                parts[#parts + 1] = path .. " changed"
            end
        end
    end
    if type(before.key) == "number" and type(after.key) == "number" and after.key < before.key then
        parts[#parts + 1] = "keys spent " .. tostring(before.key - after.key)
    end
    if #parts == 0 then return nil end
    if #parts > 3 then
        local cut = {}
        for i = 1, 3 do cut[i] = parts[i] end
        parts = cut
    end
    return table.concat(parts, ", ")
end

-- Background confirm: waits in its own thread so the chest loop can
-- send the next chest at once. One confirm per chest at a time.
local function chestNoProof(c)
    return c.name == "Infinity Chest" or c.name == "Ticket Chest"
end

-- v82: a chest's shop product, read from Shared.Data.Chests. Used in
-- the park note, so a refused chest names its own purchase id.
local function chestDevProduct(name)
    local ok, m = pcall(function() return require(RS.Shared.Data.Chests) end)
    if ok and type(m) == "table" and type(m[name]) == "table" then
        return m[name].DevProduct
    end
    return nil
end

local function chestConfirmBg(c, label, before, isKey, spend)
    if Bot.chests.confirming[c.name] then return end
    Bot.chests.confirming[c.name] = true
    task.spawn(function()
        local okC, errC = pcall(function()
            local proved = nil
            for _ = 1, 6 do
                task.wait(0.5)
                if dead() then break end
                proved = chestChange(before, chestFieldSnap(c))
                if proved then break end
            end
            if dead() then return end
            if proved then
                -- Re-sync the local timer from the game ready-at
                -- time so the UI countdown is the game's, not local.
                local ra = chestReadyAt(c.name)
                if ra ~= nil then
                    Bot.chests.nextAt[c.name] = os.clock() + math.max(0, ra - chestNow())
                end
                if isKey then
                    log(("key chest claimed %s x%d | %s"):format(c.name, spend or 1, proved))
                else
                    log(("%s chest claimed %s | ready at %s | %s"):format(label or "chest", c.name, ra ~= nil and tostring(ra) or "?", proved))
                end
            else
                if isKey then
                    log(("key chest NOT confirmed %s (sent, no chest field change)"):format(c.name))
                else
                    -- Not proved: never keep the full guessed
                    -- cooldown (Infinity/Ticket/Icy have
                    -- no Cooldowns entry, so the timer showed a
                    -- fake 30m/3h). Sync to game time if it runs,
                    -- else retry in 60s.
                    local ra2 = chestReadyAt(c.name)
                    if ra2 ~= nil and ra2 > chestNow() then
                        Bot.chests.nextAt[c.name] = os.clock() + (ra2 - chestNow())
                    else
                        Bot.chests.nextAt[c.name] = os.clock() + (chestNoProof(c) and c.cd or 60)
                    end
                    local cd3 = ra2 ~= nil and ("cdLeft=" .. math.max(0, math.floor(ra2 - chestNow()))) or "cd=none"
                    log(("world chest REJECT %s | no THIS-chest field change after send | %s | try %d"):format(c.name, cd3, Bot.chests.tries[c.name] or 0))
                    -- v82 park: after 3 sends with no field change,
                    -- back off 5 min. A hand click on such a chest
                    -- fails too (spy, v81), so the server refuses it,
                    -- not the call name. Parking stops the walks from
                    -- stealing moves from the gift and egg jobs.
                    Bot.chests.bad = Bot.chests.bad or {}
                    local bad = (Bot.chests.bad[c.name] or 0) + 1
                    Bot.chests.bad[c.name] = bad
                    if bad >= 3 then
                        Bot.chests.nextAt[c.name] = os.clock() + 300
                        if bad == 3 then
                            log(("world chest %s parked 5 min | %d sends, no field change, and a hand click fails | product id %s"):format(c.name, bad, tostring(chestDevProduct(c.name))))
                        end
                    end
                end
            end
        end)
        Bot.chests.confirming[c.name] = nil
        if not okC and not dead() then
            log("chest confirm error " .. tostring(c.name) .. ": " .. tostring(errC))
        end
    end)
end

-- Press the chest's own client prompt (v70). Rift chests open from a
-- prompt the game builds at runtime (the blue "Unlock" button with the
-- key count), not from a raw ClaimChest call: the server listener is
-- behind that prompt. InputHoldBegin simulates the local hold, so the
-- game's own handler fires the claim. Falls back to clicking a visible
-- button whose text is Unlock/Use/Claim through VirtualUser (the same
-- input channel a real tap uses). Returns the path used, or nil.
-- Look for the chest prompt: first on the chest itself, then any
-- enabled ProximityPrompt inside workspace.Rendered (a rift prompt is
-- built at runtime, not in the asset).
local function chestFindPrompt(inst)
    local found = nil
    if inst then
        pcall(function()
            for _, d in ipairs(Bot.descOfType(inst, "ProximityPrompt")) do
                if d:IsA("ProximityPrompt") and d.Enabled then found = d return end
            end
        end)
    end
    if found then return found end
    pcall(function()
        local rend = WS:FindFirstChild("Rendered")
        if not rend then return end
        for _, d in ipairs(Bot.descOfType(rend, "ProximityPrompt")) do
            if d:IsA("ProximityPrompt") and d.Enabled then found = d return end
        end
    end)
    return found
end

-- Visible button that unlocks a chest. The game draws it as an icon
-- with the word Unlock, so check the button text and a child label.
local function chestGuiButton(chestName)
    local gui = LP:FindFirstChild("PlayerGui")
    if not gui then return nil end
    local hit = nil
    pcall(function()
        for _, d in ipairs(Bot.pgByType("GuiButton", 2)) do
            if d:IsA("GuiButton") and d.Visible and d.AbsoluteSize.X > 0 then
                local label = ""
                if type(d.Text) == "string" then label = d.Text end
                local tl = d:FindFirstChildWhichIsA("TextLabel", true)
                if tl and type(tl.Text) == "string" then label = label .. " " .. tl.Text end
                local l = string.lower(label)
                if l:find("unlock", 1, true) or l == "use" or l:find("claim", 1, true) then
                    hit = d
                    return
                end
            end
        end
    end)
    return hit
end

local function chestPressDiag(chestName)
    local pps, btns = 0, {}
    pcall(function()
        local rend = WS:FindFirstChild("Rendered")
        if rend then
            for _, d in ipairs(Bot.descOfType(rend, "ProximityPrompt")) do
                if d:IsA("ProximityPrompt") then pps = pps + 1 end
            end
        end
        local gui = LP:FindFirstChild("PlayerGui")
        if gui then
            for _, d in ipairs(Bot.pgByType("GuiButton", 0)) do
                if d:IsA("GuiButton") and d.Visible and type(d.Text) == "string"
                    and d.Text ~= "" and #btns < 6 then
                    btns[#btns + 1] = d.Text
                end
            end
        end
    end)
    log(("chest press scan %s | prompts in Rendered=%d | gui buttons: %s"):format(
        tostring(chestName), pps, #btns > 0 and table.concat(btns, " / ") or "none"))
end

-- The prompt appears a moment after you stand close, so look, wait,
-- look again (about 2.4s), then report what was there.
local function chestPress(inst, chestName)
    for _ = 1, 6 do
        local pp = chestFindPrompt(inst)
        if pp then
            local ok = pcall(function() pp:InputHoldBegin() end)
            if ok then
                local hold = 0.15
                pcall(function() hold = math.max(pp.HoldDuration, 0.15) end)
                task.wait(hold + 0.15)
                pcall(function() pp:InputHoldEnd() end)
                return "prompt"
            end
        end
        local btn = chestGuiButton(chestName)
        if btn then
            local pos = nil
            pcall(function() pos = btn.AbsolutePosition + btn.AbsoluteSize * 0.5 end)
            if pos then
                local ok = pcall(function()
                    VU:CaptureController()
                    VU:ClickButton1(pos)
                end)
                task.wait(0.35)
                if ok then return "gui button" end
            end
        end
        task.wait(0.4)
    end
    chestPressDiag(chestName)
    return nil
end

-- Walk to the exact spot the game checks, and report the distance.
-- Prompt path (PhysicalItem): nearest chest within 20 studs to the
-- chest model's CFrame. World chest models are Parts in
-- workspace.Rendered.Chests; rift chest models are Models in
-- workspace.Rendered.Rifts (no Prompt child in the asset). Falls
-- back to a name scan. Returns the distance at send time (nil when
-- the model is not found or the player has no root part).
local function chestGoTo(inst)
    if not inst then return nil end
    Bot.moveUntil = os.clock() + 10
    Bot.moveOwner = "chest"
    Bot.moveWhy = "chest claim"
    -- Single aim (v59): the Prompt part when one exists in
    -- the subtree, else the instance itself. The prompt rule
    -- measures root to the chest pivot; obby measures to the
    -- Prompt part. No client code resolves rift targets.
    local aim = inst
    pcall(function()
        local pr = inst:FindFirstChild("Prompt", true)
        if pr and pr:IsA("BasePart") then aim = pr end
    end)
    -- Spawned rift models rename the prompt part to the rift key
    -- (Chest.golden-chest, probe 63). Aim at that part, else the
    -- inner Chest model - never the whole-model pivot (inside the
    -- island mesh; park() lift then lands ~64 studs off).
    if aim == inst then
        -- Rift keys are the part names (probe 63). CHEST_RIFTKEY is
        -- defined below this helper, so test names directly here.
        local isRift = (inst.Name == "golden-chest" or inst.Name == "royal-chest"
            or inst.Name == "super-chest" or inst.Name == "dice-rift")
        if isRift then
            pcall(function()
                local pr2 = inst:FindFirstChild(inst.Name, true)
                if pr2 and pr2:IsA("BasePart") then aim = pr2 end
            end)
        end
    end
    if aim == inst then
        pcall(function()
            local inner = inst:FindFirstChild("Chest", true)
            if inner and inner:IsA("Model") then aim = inner end
        end)
    end
    local target = nil
    pcall(function() target = aim:GetPivot().Position end)
    if not target then Bot.moveUntil = 0 Bot.moveOwner = nil; return nil end
    -- Front spot (v79): the old walk aimed at the chest part centre,
    -- so a big chest model (Season Chest) put the player INSIDE the
    -- mesh and the server refused the open. Stand outside the front
    -- face instead: half the depth along the part's look, plus 5.
    local stand = target + Vector3.new(0, 3, 0)
    pcall(function()
        local look = aim.CFrame.LookVector
        local half = math.abs(look.X) * aim.Size.X * 0.5 + math.abs(look.Z) * aim.Size.Z * 0.5
        local flat = Vector3.new(look.X, 0, look.Z)
        if flat.Magnitude < 0.1 then flat = Vector3.new(0, 0, 1) end
        stand = target + flat.Unit * (half + 5) + Vector3.new(0, 3, 0)
    end)
    -- Rift walk (v65): teleport direct, skip park(). park()'s
    -- +80 ray hits the stage above the island (probe 64: 59
    -- studs up) and lands the player 62 studs off. Stand 10
    -- studs toward the player from the prompt, 4 up.
    local isRiftAim = (inst.Name == "golden-chest" or inst.Name == "royal-chest"
        or inst.Name == "super-chest" or inst.Name == "dice-rift")
    if isRiftAim then
        -- In FRONT of the chest (v70): prompt local z=2.4, body front
        -- z=7.0 (probe 65), so +look is the face side. Land 8 studs
        -- out on that side, 3 up, and the chest is in view ahead.
        local dest = target + Vector3.new(0, 3, 0)
        pcall(function()
            local look = inst:GetPivot().LookVector
            look = Vector3.new(look.X, 0, look.Z)
            if look.Magnitude > 0.1 then dest = target + look.Unit * 8 + Vector3.new(0, 3, 0) end
        end)
        Bot.moveBypass = true
        pcall(function()
            local char = LP.Character
            if char then char:PivotTo(CFrame.new(dest)) end
        end)
        Bot.moveBypass = false
    else
        Bot.moveBypass = true goTo(stand) Bot.moveBypass = false
    end
    Bot.moveUntil = os.clock() + 10
    local teleAt = os.clock()
    task.wait(0.35)
    -- Re-teleport once (v60) if another loop won the race.
    local d1 = nil
    pcall(function() local h0 = LP.Character and LP.Character:FindFirstChild("HumanoidRootPart") if h0 then d1 = (h0.Position - target).Magnitude end end)
    if d1 == nil or d1 > 20 then
        log(("chest walk %s: dist %s after first teleport - retry once"):format(tostring(inst.Name), d1 ~= nil and tostring(math.floor(d1)) or "?"))
        Bot.moveUntil = os.clock() + 10
        if isRiftAim then
            local dest2 = target + Vector3.new(0, 3, 0)
            pcall(function()
                local look2 = inst:GetPivot().LookVector
                look2 = Vector3.new(look2.X, 0, look2.Z)
                if look2.Magnitude > 0.1 then dest2 = target + look2.Unit * 8 + Vector3.new(0, 3, 0) end
            end)
            Bot.moveBypass = true
            pcall(function() local char = LP.Character if char then char:PivotTo(CFrame.new(dest2)) end end)
            Bot.moveBypass = false
        else
            Bot.moveBypass = true goTo(stand) Bot.moveBypass = false
        end
        Bot.moveUntil = os.clock() + 10
        teleAt = os.clock()
        task.wait(0.35)
    end
    -- v176: settle wait raised to 2 s (v172 was 1.0 s). Server
    -- gets 2 s after the LAST teleport before any prompt press or
    -- remote send for unlock.
    local sinceT = os.clock() - teleAt
    if sinceT < 2.0 then task.wait(2.0 - sinceT) end
    local dist = nil
    pcall(function()
        local hrp = LP.Character and LP.Character:FindFirstChild("HumanoidRootPart")
        if hrp then dist = (hrp.Position - target).Magnitude end
    end)
    if dist ~= nil and dist > 20 then
        log(("chest walk %s: TRAVEL FAILED - still %d studs away, send skipped"):format(tostring(inst.Name), math.floor(dist)))
    end
    if Bot.moveOwner == "chest" then Bot.moveUntil = 0 Bot.moveOwner = nil end
    return dist
end

local function chestFindRendered(name)
    local rendered = WS:FindFirstChild("Rendered")
    if not rendered then return nil end
    for _, folderName in ipairs({ "Chests", "Rifts" }) do
        local folder = rendered:FindFirstChild(folderName)
        if folder then
            for _, ch in ipairs(folder:GetChildren()) do
                if ch.Name == name then return ch end
            end
        end
    end
    return nil
end

local function chestFindWorld(name)
    local inst = chestFindRendered(name)
    if inst then return inst end
    pcall(function()
        for _, x in ipairs(Bot.wsByName(name, 2)) do
            if x.Parent and (x:IsA("Model") or x:IsA("BasePart")) then
                inst = x
                break
            end
        end
    end)
    return inst
end

function Bot.chestSendWorld(c, label)
    -- v134: Infinity Chest needs the VIP pass, checked once
    -- at load (Bot.infinityVIPStart). Not owned, or the check
    -- is still running: skip this chest, all others run.
    if c.name == "Infinity Chest" then
        Bot.infinityVIPStart()
        if Bot.infinityVIP ~= true then return end
    end
    local now = os.clock()
    -- Game gate first: Cooldowns[name] is the ready-at time. While it
    -- is in the future the chest is cooling and the send is skipped
    -- (the server ignores it anyway). Keep the local timer in sync
    -- so the UI countdown matches the game, not a guessed duration.
    local readyAt = chestReadyAt(c.name)
    if readyAt ~= nil then
        local left = readyAt - chestNow()
        if left > 0 then
            Bot.chests.nextAt[c.name] = os.clock() + left
            return
        end
    end
    if (Bot.chests.nextAt[c.name] or 0) > now then return end
    if Bot.chests.confirming[c.name] then return end
    -- v195: Ticket Chest puts the World 2 team on before the walk
    -- and send, and holds it 20 s so the zone loop does not undo it.
    if c.name == "Ticket Chest" and Bot.team then
        if Bot.teamHold then pcall(Bot.teamHold, "TeamWorld2", "ticket chest", 20) end
    end
    -- PROOF (v55), same shape as key chests: log BEFORE, walk,
    -- dist gate, send ONE, re-check THIS chest's Cooldowns entry.
    -- The re-check wait runs in the background thread, so this
    -- loop moves straight on to the next chest check.
    local raB = chestReadyAt(c.name)
    local cdB = raB ~= nil and ("cdLeft=" .. math.max(0, math.floor(raB - chestNow()))) or "cd=none"
    log(("world chest proof %s BEFORE | %s | try %d"):format(c.name, cdB, (Bot.chests.tries[c.name] or 0) + 1))
    local dist = chestGoTo(chestFindWorld(c.name))
    log(("world chest proof %s AFTER WALK | dist=%s"):format(c.name, dist ~= nil and tostring(math.floor(dist)) or "?"))
    if dist == nil or dist > 20 then
        log(("world chest REJECT %s | dist %s > 20 (prompt range) - not sent"):format(c.name, dist ~= nil and tostring(math.floor(dist)) or "?"))
        Bot.chests.nextAt[c.name] = os.clock() + (chestNoProof(c) and c.cd or 60)
        return
    end
    -- Infinity and Ticket have no cooldown field, so a send can never
    -- prove itself. Press their own prompt first, like a player would.
    if chestNoProof(c) then
        local how = chestPress(chestFindWorld(c.name), c.name)
        if how then log(("world chest proof %s PRESS via %s"):format(c.name, how)) end
    end
    local before = chestFieldSnap(c)
    Bot.chests.tries[c.name] = (Bot.chests.tries[c.name] or 0) + 1
    if Bot.moveOwner == "chest" then Bot.moveUntil = 0 Bot.moveOwner = nil end
    local sentOne = fire("ClaimChest", c.name)
    task.wait(0.1)
    log(("world chest proof %s SENT via ClaimChest(%s) | fireOk=%s"):format(c.name, c.name, tostring(sentOne)))
    if not sentOne then
        Bot.chests.nextAt[c.name] = now + (chestNoProof(c) and c.cd or 60)
        log(("world chest REJECT %s | local send failed (no remote)"):format(c.name))
        return
    end
    -- Local timer is only a fallback until fresh data lands; the
    -- background proof re-syncs it from Cooldowns on a real rise
    -- of THIS chest's entry (whole-token match, v55).
    Bot.chests.nextAt[c.name] = os.clock() + c.cd
    chestConfirmBg(c, label, before, false, nil)
end

-- Rift chest presence: the game spawns rift chests as children of
-- workspace.Rendered.Rifts, each tagged with a World attribute
-- (HUD updateRifts reads exactly this). DisplayNames come from
-- Shared.Data.Rifts: golden-chest -> "Golden Chest" (Golden Key),
-- royal-chest -> "Royal Chest" (Royal Key), super-chest ->
-- "Super Chest" (Super Key), dice-rift -> "Dice Chest" (Dice Key).
-- Key sends fire only for a rift that is actually present, so a
-- golden rift in Twilight never wastes a send in another world.
local CHEST_RIFTKEY = {
    ["golden-chest"] = { name = "Golden Chest", tag = "Golden" },
    ["royal-chest"] = { name = "Royal Chest", tag = "Royal" },
    ["super-chest"] = { name = "Super Chest", tag = "Super" },
    ["dice-rift"] = { name = "Dice Chest", tag = "Dice" },
}

local function chestRiftPresent()
    local rendered = WS:FindFirstChild("Rendered")
    if not rendered then return nil end
    local rifts = rendered:FindFirstChild("Rifts")
    if not rifts then return nil end
    -- Player world, the same helper the HUD uses (nearest portal).
    -- Fails closed: an unknown world blocks every rift send (the
    -- caller treats an empty/nil set as "not present").
    local myWorld = nil
    if WorldUtil then
        local okW, w = pcall(function() return WorldUtil:GetPlayerWorld(LP) end)
        if okW and type(w) == "string" and w ~= "" then myWorld = w end
    end
    Bot.chests.lastRifts = {}
    Bot.chests.lastWorld = myWorld
    -- Read the ACTUAL spawned children, exactly like HUD updateRifts:
    -- skip other worlds via the World attribute. RiftsDef only maps
    -- a spawned rift key to its display name; it never marks a
    -- chest present on its own (v45 bug: data-file entries counted
    -- as present, so the gate never blocked).
    local have = {}
    for _, ch in ipairs(rifts:GetChildren()) do
        local info = CHEST_RIFTKEY[ch.Name]
        if info then
            local w = nil
            pcall(function() w = ch:GetAttribute("World") end)
            if myWorld ~= nil and w == myWorld then
                local nm = info.name
                if RiftsDef and type(RiftsDef[ch.Name]) == "table"
                    and type(RiftsDef[ch.Name].DisplayName) == "string" then
                    nm = RiftsDef[ch.Name].DisplayName
                end
                have[nm] = true
            end
        end
    end
    Bot.chests.lastRifts = have
    return have

end

-- Find the spawned rift model for a key chest, the same way the
-- slow proof loop does. Returns nil when that rift is not here.
local function chestRiftModel(c)
    local x = nil
    pcall(function()
        local rendered = WS:FindFirstChild("Rendered")
        local rifts = rendered and rendered:FindFirstChild("Rifts")
        if not rifts then return end
        for _, ch in ipairs(rifts:GetChildren()) do
            local info = CHEST_RIFTKEY[ch.Name]
            if info and info.name == c.name then x = ch return end
        end
    end)
    return x
end

-- Keys per minute (v74): one stamp per proved key, kept for a
-- 60s window, so the log shows the real speed. total/t0 give the
-- session average. Nothing is estimated.
local function chestRateAdd(c, n)
    local r = Bot.chests.rate[c.name]
    if not r then
        r = { at = {}, total = 0, t0 = os.clock() }
        Bot.chests.rate[c.name] = r
    end
    local t = os.clock()
    for _ = 1, (n or 1) do r.at[#r.at + 1] = t end
    r.total = r.total + (n or 1)
end

local function chestRateText(c)
    local r = Bot.chests.rate[c.name]
    if not r then return "0 keys/min" end
    local t = os.clock()
    local keep = {}
    for _, at in ipairs(r.at) do
        if t - at <= 60 then keep[#keep + 1] = at end
    end
    r.at = keep
    local span = t - (r.t0 or t)
    local avg = span > 0 and (r.total * 60 / span) or 0
    return ("%d keys/min now | %d keys this session | avg %d/min"):format(
        #keep, r.total, math.floor(avg + 0.5))
end

-- Fast rift open (v73). The game spends one key per
-- UnlockRiftChest call, so a spent key is the proof for the send
-- just before it. Walk ONCE, then send the calls back to back and
-- read the key count after each send. No walk or cooldown read
-- between sends. A send that spends no key stops the burst (the
-- chest is busy or gated), so nothing is claimed without proof.
function Bot.chestRiftBurst(c, maxOpens, probeMulti)
    Bot.jobGen = Bot.gen
    local have = chestKeyCount(c)
    if type(have) ~= "number" then
        log(("rift burst %s | key field missing - skipped"):format(c.name))
        return 0
    end
    if have <= 0 then return 0 end
    local goal = math.min(maxOpens, have)
    local inst = chestRiftModel(c)
    if not inst then
        log(("rift burst %s | no rift model in this world - not sent"):format(c.name))
        return 0
    end
    local dist = chestGoTo(inst)
    if dist == nil or dist > 10 then
        log(("rift burst %s | dist %s > 10 (rift prompt range) - not sent"):format(
            c.name, dist ~= nil and tostring(math.floor(dist)) or "?"))
        return 0
    end
    -- Multi probe (v74): the game's own multi call, sent ONCE. It
    -- runs only when the hard cap is exactly 2 keys, so one call can
    -- spend at most the 2 keys that exist. The log states what one
    -- call spent, so multi is either a real batch or not.
    if not Bot.botLive() then return 0 end
    if probeMulti then
        local before = have
        log(("rift multi probe %s | hard cap 2 keys | keys before=%d"):format(c.name, before))
        local okSend = fire("UnlockRiftChest", c.riftkey, true)
        Bot.moveUntil = os.clock() + 5 Bot.moveOwner = "chest"
        log(("rift multi probe %s | SENT UnlockRiftChest(%s, true) once | fireOk=%s"):format(
            c.name, c.riftkey, tostring(okSend)))
        if not okSend then return 0 end
        local spent = 0
        for _ = 1, 20 do
            task.wait(0.1)
            local nowK = chestKeyCount(c)
            if type(nowK) == "number" and nowK < before then
                spent = before - nowK
                break
            end
        end
        if spent > 0 then
            chestRateAdd(c, spent)
            log(("rift multi probe %s | one call spent %d key(s) | multi %s | %s"):format(
                c.name, spent, spent > 1 and "IS a real batch" or "is not a batch (one key per call)",
                chestRateText(c)))
        else
            log(("rift multi probe %s | one call spent 0 keys | multi=true adds nothing"):format(c.name))
        end
        return spent
    end
    -- One open, then a gap (v75). The chest refuses a new open while
    -- its last open still runs (v74 log: the second send of every
    -- pass spent nothing), so the gap is learned: longer after a
    -- refused send, shorter after a good one. A refused send retries
    -- instead of ending the pass, so the pass keeps going.
    local opened, sent, last = 0, 0, have
    local gap, stuck = 0.35, 0
    log(("rift burst %s | keys=%d dist=%s goal=%d sends | start gap %.2fs"):format(
        c.name, have, tostring(math.floor(dist)), goal, gap))
    while opened < goal and last > 0 and sent < goal * 3 do
        if dead() then break end
        task.wait(gap)
        if not Bot.botLive() then break end
        if not fire("UnlockRiftChest", c.riftkey, false) then
            log(("rift burst %s | local send failed at send %d"):format(c.name, sent + 1))
            break
        end
        sent = sent + 1
        Bot.moveUntil = os.clock() + 5 Bot.moveOwner = "chest"
        local spent = 0
        for _ = 1, 12 do
            task.wait(0.1)
            local nowK = chestKeyCount(c)
            if type(nowK) == "number" and nowK < last then
                spent = last - nowK
                last = nowK
                break
            end
        end
        if spent > 0 then
            opened = opened + spent
            chestRateAdd(c, spent)
            stuck = 0
            if spent > 1 then
                log(("rift burst %s | one send spent %d keys"):format(c.name, spent))
            end
            gap = math.max(0.15, gap - 0.05)
        else
            stuck = stuck + 1
            if stuck >= 4 then
                log(("rift burst %s | %d sends in a row spent no key - stop (chest busy or gated) | gap %.2fs"):format(c.name, stuck, gap))
                break
            end
            gap = math.min(1.5, gap + 0.2)
        end
    end
    log(("rift burst %s | done | opened %d | sends %d | gap %.2fs"):format(c.name, opened, sent, gap))
    if opened > 0 then
        log(("rift burst %s | PROVED %d key(s) spent over %d send(s) | keys now %d | %s"):format(
            c.name, opened, sent, last, chestRateText(c)))
    elseif sent > 0 then
        log(("rift burst %s | REJECT %d send(s), no key spent | keys still %d"):format(
            c.name, sent, last))
    end
    return opened
end

function Bot.claimChests()
    Bot.jobGen = Bot.gen
    -- Safety clear (v61): the lock auto-expires, but never carry
    -- a stale lock into a new pass.
    if Bot.moveOwner == "chest" then Bot.moveUntil = 0 Bot.moveOwner = nil end
    if not CFG.AutoChests then return end
    if dead() then return end
    -- v79: eggs first. A chest pass holds the move lock for many
    -- seconds per chest, and with gifts off that starved the egg job,
    -- so the bot looked AFK. Skip a pass while a hatch is ready.
    -- v94: the hatch loop obeys the chest move lock, so this skip
    -- stays only as a priority hint (hatch now, chest next pass).
    if CFG.Hatch and hatchReady() then
        -- Only skip when the egg model is here. A missing egg (other
        -- island) must never block the chest pass for good.
        local okE, eggE = pcall(findEggByName, CFG.EggName)
        if okE and eggE then return end
    end
    local now = os.clock()
    for _, c in ipairs(CHEST_WORLD) do
        Bot.chestSendWorld(c, "world chest")
    end
    if CFG.AutoPeppermint and (Bot.chests.nextAt[CHEST_PEP.name] or 0) <= now then
        Bot.chestSendWorld(CHEST_PEP, "event chest")
    end
    -- Key chests: gated by CFG caps and a fresh Powerups key read.
    -- chestKeyCount is pinned to LocalData.Powerups[key name];
    -- nil means the data table is missing, so skip quietly.
    if not Bot.chests.diag then
        Bot.chests.diag = true
        local d = playerData()
        chestCdDiag(d)
        chestKeyDiag(d)
        -- One-time world scan: chest-shaped models under Rendered
        -- only (v94). The old walk covered all of Workspace and
        -- stalled the client when the chest loop first ran.
        local found = {}
        pcall(function()
            local rend = WS:FindFirstChild("Rendered")
            if rend then for _, inst in ipairs(Bot.descOfType(rend, "Model")) do
                local nm = inst.Name
                if inst:IsA("Model") and nm:lower():find("chest") then
                    local p = nil
                    pcall(function() p = inst:GetPivot().Position end)
                    found[#found + 1] = nm .. " @" .. (p and tostring(p) or "?")
                end
            end end
        end)
        if #found > 0 then
            log("chest diag: chest models in world: " .. table.concat(found, ", "))
        else
            log("chest diag: no chest models found in world (rift chests spawn later)")
        end
        local function listFolder(fname)
            local rendered = WS:FindFirstChild("Rendered")
            local folder = rendered and rendered:FindFirstChild(fname)
            if not folder then return fname .. " folder missing" end
            local bits = {}
            for _, ch in ipairs(folder:GetChildren()) do
                local pp = nil pcall(function() pp = ch:GetPivot().Position end)
                bits[#bits + 1] = ch.Name .. "(" .. ch.ClassName .. ")" .. (pp and (" @" .. tostring(pp)) or "")
            end
            return fname .. ": " .. (#bits > 0 and table.concat(bits, ", ") or "empty")
        end
        log("chest diag: " .. listFolder("Chests"))
        log("chest diag: " .. listFolder("Rifts"))
    end
    local riftHere = chestRiftPresent()
    for _, c in ipairs(CHEST_KEY) do
        local ktag = CHEST_TAG[c.cfg]
        local store = (ktag and CFG["Store" .. ktag]) or 0
        local limit = CFG.KeyNoLimit and 9999 or (CFG[c.cfg] or 0)
        -- v164: stock-then-drain. While holding, the chest
        -- waits until the bag reaches the trigger, then the
        -- drain flag latches and the pass spends to 0 (still
        -- under the spend cap once keys pass the trigger).
        -- A store set makes a 0 spend cap mean "no cap" once
        -- the drain starts.
        if store > 0 and limit <= 0 then limit = 9999 end
        -- Rift chests (Golden/Royal/Super/Dice) send only when that
        -- rift is actually spawned in this world. Season/Obby
        -- chests are not rift spawns and are not gated by this.
        local riftGated = (c.cfg == "KeyGolden" or c.cfg == "KeyRoyal"
            or c.cfg == "KeySuper" or c.cfg == "KeyDice")
        local obbyKeyChest = (c.cfg == "KeyObbyEasy" or c.cfg == "KeyObbyMedium"
            or c.cfg == "KeyObbyHard")
        if limit > 0 and (Bot.chests.nextAt[c.name] or 0) <= now
            and (not obbyKeyChest or not (Bot.obby and Bot.obby.busy))
            and (not riftGated or (riftHere and riftHere[c.name])) then
            if not Bot.botLive() then return end
            local have, fname = chestKeyCount(c)
            local draining = false
            if type(have) == "number" then
                draining = Bot.chests.draining[c.name] == true
                if store <= 0 then
                    draining = false Bot.chests.draining[c.name] = nil
                elseif draining and have <= 0 then
                    draining = false Bot.chests.draining[c.name] = nil
                elseif not draining and have >= store then
                    draining = true
                    Bot.chests.draining[c.name] = true
                    log(("chest %s: stocked %d keys (>= %d trigger) - draining to 0"):format(c.name, have, store))
                end
            end
            if have == nil then
                if not Bot.chests.keySeen[c.cfg] then
                    Bot.chests.keySeen[c.cfg] = true
                    log(("chest key field unknown for %s - check the diag line above"):format(c.name))
                end
            elseif not draining and have <= store then
                if not Bot.chests.keySeen[c.cfg] then
                    Bot.chests.keySeen[c.cfg] = true
                    if store > 0 then
                        log(("chest %s: holding keys %d/%d in %s - drains at %d"):format(
                            c.name, have, store, fname or "?", store))
                    else
                        log(("chest %s: 0 keys in %s - skipping"):format(c.name, fname or "?"))
                    end
                end
            else
                Bot.chests.keySeen[c.cfg] = nil
                local spendCap = math.min(limit, draining and have or (have - store), c.burst)
                local isObby = (c.cfg == "KeyObbyEasy" or c.cfg == "KeyObbyMedium"
                    or c.cfg == "KeyObbyHard")
                -- Rift chests have their own remote (v72). Studio
                -- source, StarterPlayerScripts.ClientScript, updateRift
                -- -> openChest: root must be within 10 studs of the
                -- renamed Prompt part, key must cover the cost, then
                -- FireServer("UnlockRiftChest", <rift key>, multi).
                -- ClaimChest is never used for a rift chest.
                local isRiftChest = (c.riftkey ~= nil and riftGated == true)
                local callArg = c.riftkey or c.name
                local callDesc = ("ClaimChest(%s)"):format(callArg)
                if isObby then callDesc = "ClaimObbyChest(false)" end
                if isRiftChest then callDesc = ("UnlockRiftChest(%s, false)"):format(callArg) end
                -- v81: event chests (Season) open through their own
                -- remote. v81 spy: UnlockEventChest(Season Chest, false)
                -- spent the key. v114 spy #6: the game now sends
                -- UnlockEventChest(Season Chest, true). True first.
                if not isObby and not isRiftChest then callDesc = ("UnlockEventChest(%s, true)"):format(callArg) end
                -- PROOF LOOP (v54): one send at a time. Log the
                -- state BEFORE, walk+wait, send ONE, re-read the
                -- key count. Repeat only after a spent key proves
                -- the server opened the chest. Any reject stops
                -- the loop and names its point, so a failure says
                -- exactly where the server said no.
                local function keyInst()
                    if isObby then
                        local x = nil
                        pcall(function()
                            for _, inst in ipairs(Bot.wsByName(c.name, 2)) do
                                if inst.Parent and inst:IsA("Model") then
                                    x = inst
                                    break
                                end
                            end
                        end)
                        return x
                    elseif riftGated then
                        local x = nil
                        pcall(function()
                            local renderedNode = WS:FindFirstChild("Rendered")
                            local riftsFolder = renderedNode and renderedNode:FindFirstChild("Rifts")
                            if riftsFolder then
                                for _, ch in ipairs(riftsFolder:GetChildren()) do
                                    local info = CHEST_RIFTKEY[ch.Name]
                                    if info and info.name == c.name then
                                        x = ch
                                        break
                                    end
                                end
                            end
                        end)
                        return x
                    end
                    return chestFindWorld(c.name)
                end
                local opened = 0
                local keysBefore = have
                -- Fast path (v73): rift chests skip the per-step walk
                -- and proof loop and use one burst (Bot.chestRiftBurst).
                -- The burst reads the key count after every send, so a
                -- spent key still proves each open.
                local fastSkip = false
                if isRiftChest and CFG.ChestFast then
                    fastSkip = true
                    -- Multi probe: one multi=true send, only when the
                    -- hard cap is 2 keys, once per chest per session.
                    local capNow = math.min(limit, draining and have or (have - store))
                    if capNow == 2 and not Bot.chests.multiTried[c.name] then
                        Bot.chests.multiTried[c.name] = true
                        opened = Bot.chestRiftBurst(c, 2, true)
                    else
                        local fastCap = math.min(limit, draining and have or (have - store), 20)
                        if fastCap < 1 then fastCap = 1 end
                        opened = Bot.chestRiftBurst(c, fastCap)
                    end
                    local leftNow = chestKeyCount(c)
                    if type(leftNow) == "number" then keysBefore = leftNow end
                end
                for step = 1, fastSkip and 0 or spendCap do
                    if dead() then break end
                    if not Bot.botLive() then break end
                    local ra = chestReadyAt(c.name)
                    local cdTxt = ra ~= nil and ("cdLeft=" .. math.max(0, math.floor(ra - chestNow()))) or "cd=none"
                    log(("key chest proof %s step %d/%d BEFORE | keys=%s %s cap=%d | %s"):format(c.name, step, spendCap, tostring(keysBefore), cdTxt, limit, fname or "?"))
                    local inst = keyInst()
                    if not inst then
                        log(("key chest REJECT %s | no model found (rift present=%s) - not sent"):format(c.name, tostring(riftGated and riftHere and riftHere[c.name])))
                        break
                    end
                    local dist = chestGoTo(inst)
                    if not Bot.botLive() then break end
                    log(("key chest proof %s step %d AFTER WALK | dist=%s"):format(c.name, step, dist ~= nil and tostring(math.floor(dist)) or "?"))
                    -- Rifts: the game's own check is > 10 studs from
                    -- the Prompt part, so the gate is 10, not 20.
                    local maxD = isRiftChest and 10 or 20
                    if dist == nil or dist > maxD then
                        log(("key chest REJECT %s | dist %s > %d (%s range) - not sent"):format(c.name, dist ~= nil and tostring(math.floor(dist)) or "?", maxD, isRiftChest and "rift prompt" or "prompt"))
                        break
                    end
                    -- Press the chest's own prompt first (v70). The
                    -- server listener sits behind that prompt, so a
                    -- press is the real open path. A spent key means
                    -- the server already opened it: skip the remotes.
                    -- A rift prompt only opens the pool viewer; the
                    -- open itself is the remote below, so skip the
                    -- press there and save the move lock.
                    if not Bot.botLive() then break end
                    local pressHow = nil
                    if not isRiftChest then pressHow = chestPress(inst, c.name) end
                    if not Bot.botLive() then break end
                    if pressHow then
                        log(("key chest proof %s step %d PRESS via %s"):format(c.name, step, pressHow))
                        local pressedSpent = nil
                        for _ = 1, 6 do
                            task.wait(0.4)
                            if dead() then break end
                            if Bot.moveOwner == "chest" then Bot.moveUntil = os.clock() + 10 end
                            local nowK = chestKeyCount(c)
                            if type(nowK) == "number" and nowK < keysBefore then
                                pressedSpent = keysBefore - nowK
                                keysBefore = nowK
                                break
                            end
                        end
                        if pressedSpent then
                            opened = opened + 1
                            if not isObby and not isRiftChest then
                                log(("key chest BALANCE DECREASED %s step %d | key spent x%d by %s | keys now %s | reward unconfirmed"):format(c.name, step, pressedSpent, pressHow, tostring(keysBefore)))
                            else
                                log(("key chest PROVED %s step %d | key spent x%d by %s | keys now %s"):format(c.name, step, pressedSpent, pressHow, tostring(keysBefore)))
                            end
                            if keysBefore <= 0 then break end
                            continue
                        end
                        if not isObby and not isRiftChest then
                            -- v116: a press moved no count. The send below
                            -- may still be live but slow, so do not send
                            -- again this step near the chest. UNCONFIRMED.
                            log(("key chest UNCONFIRMED %s step %d | press via %s moved no count | keys still %s | one action per step - not sending"):format(c.name, step, pressHow, tostring(keysBefore)))
                            break
                        end
                        log(("key chest proof %s step %d PRESS via %s | no key spent yet, trying remote sends"):format(c.name, step, pressHow))
                    end
                    Bot.chests.tries[c.name] = (Bot.chests.tries[c.name] or 0) + 1
                    if not Bot.botLive() then break end
                    local sentOne = false
                    if isObby then
                        sentOne = fire("ClaimObbyChest", false)
                    elseif isRiftChest then
                        -- Exact call the game makes: rift key, multi=false. (Season true/false is the event branch above.)
                        sentOne = fire("UnlockRiftChest", callArg, false)
                    else
                        -- v115: one send per step for event chests:
                        -- UnlockEventChest(name, true) per spy #6.
                        sentOne = fire("UnlockEventChest", callArg, true)
                    end
                    if Bot.moveOwner == "chest" then Bot.moveUntil = 0 Bot.moveOwner = nil end
                    Bot.moveUntil = os.clock() + 10 Bot.moveOwner = "chest"
                    log(("key chest proof %s step %d SENT via %s | fireOk=%s"):format(c.name, step, callDesc, tostring(sentOne)))
                    if not sentOne then
                        log(("key chest REJECT %s | local send failed (no remote)"):format(c.name))
                        break
                    end
                    -- Re-check: a spent key is the server proof.
                    local spentIn = nil
                    for _ = 1, 8 do
                        task.wait(0.4)
                        if dead() then break end
                        if Bot.moveOwner == "chest" then Bot.moveUntil = os.clock() + 10 end
                        local nowK = chestKeyCount(c)
                        if type(nowK) == "number" and nowK < keysBefore then
                            spentIn = keysBefore - nowK
                            keysBefore = nowK
                            break
                        end
                    end
                    if spentIn == nil and isRiftChest then
                        log(("key chest proof %s step %d NO SPEND with UnlockRiftChest(%s, false) - retry with multi=true"):format(c.name, step, callArg))
                        Bot.moveUntil = os.clock() + 10 Bot.moveOwner = "chest"
                        local sentMulti = fire("UnlockRiftChest", callArg, true)
                        Bot.moveUntil = os.clock() + 10 Bot.moveOwner = "chest"
                        log(("key chest proof %s step %d SENT via UnlockRiftChest(%s, true) | fireOk=%s"):format(c.name, step, callArg, tostring(sentMulti)))
                        if sentMulti then
                            for _ = 1, 8 do
                                task.wait(0.4)
                                if dead() then break end
                                if Bot.moveOwner == "chest" then Bot.moveUntil = os.clock() + 10 end
                                local nowK = chestKeyCount(c)
                                if type(nowK) == "number" and nowK < keysBefore then
                                    spentIn = keysBefore - nowK
                                    keysBefore = nowK
                                    break
                                end
                            end
                        end
                    elseif spentIn == nil and not isObby and not isRiftChest then
                        -- v115 (Astra): no balance change seen in 3.2s
                        -- can mean a slow update, not a failed send.
                        -- A second send could spend a second key.
                        -- Stop here; outcome stays UNCONFIRMED below.
                        log(("key chest UNCONFIRMED %s step %d | no balance change after UnlockEventChest(%s, true) | keys still %s | not resent"):format(c.name, step, callArg, tostring(keysBefore)))
                    elseif spentIn == nil and not isObby and c.riftkey and callArg == c.riftkey then
                        log(("key chest proof %s step %d NO SPEND with key %s - retry once with display name"):format(c.name, step, callArg))
                        callArg = c.name
                        callDesc = ("ClaimChest(%s)"):format(callArg)
                        if not Bot.botLive() then break end
                        local sentTwo = fire("ClaimChest", callArg)
                        Bot.moveUntil = os.clock() + 10 Bot.moveOwner = "chest"
                        log(("key chest proof %s step %d SENT via %s (fallback) | fireOk=%s"):format(c.name, step, callDesc, tostring(sentTwo)))
                        if sentTwo then
                            for _ = 1, 8 do
                                task.wait(0.4)
                                if dead() then break end
                                if Bot.moveOwner == "chest" then Bot.moveUntil = os.clock() + 10 end
                                local nowK = chestKeyCount(c)
                                if type(nowK) == "number" and nowK < keysBefore then
                                    spentIn = keysBefore - nowK
                                    keysBefore = nowK
                                    break
                                end
                            end
                        end
                    end
                    if spentIn == nil and not isObby and not isRiftChest and c.riftkey then
                        log(("key chest proof %s step %d NO SPEND with key and display name - third attempt ClaimChest(%s, true)"):format(c.name, step, c.name))
                        if not Bot.botLive() then break end
                        Bot.moveUntil = os.clock() + 10 Bot.moveOwner = "chest"
                        local sentThree = fire("ClaimChest", c.name, true)
                        Bot.moveUntil = os.clock() + 10 Bot.moveOwner = "chest"
                        log(("key chest proof %s step %d SENT via ClaimChest(%s, true) | fireOk=%s"):format(c.name, step, c.name, tostring(sentThree)))
                        if sentThree then
                            for _ = 1, 8 do
                                task.wait(0.4)
                                if dead() then break end
                                if Bot.moveOwner == "chest" then Bot.moveUntil = os.clock() + 10 end
                                local nowK = chestKeyCount(c)
                                if type(nowK) == "number" and nowK < keysBefore then
                                    spentIn = keysBefore - nowK
                                    keysBefore = nowK
                                    break
                                end
                            end
                        end
                    end
                    if spentIn == nil then
                        local ra2 = chestReadyAt(c.name)
                        local cd2 = ra2 ~= nil and ("cdLeft=" .. math.max(0, math.floor(ra2 - chestNow()))) or "cd=none"
                        local triedTxt = ("ClaimChest(%s) then (%s) then (%s, true)"):format(tostring(c.riftkey), c.name, c.name)
                        if isObby then triedTxt = "ClaimObbyChest(false)" end
                        if isRiftChest then triedTxt = ("UnlockRiftChest(%s, false) then (%s, true)"):format(callArg, callArg) end
                        if not isObby and not isRiftChest then triedTxt = ("UnlockEventChest(%s, true) once"):format(callArg) end
                        if not isObby and not isRiftChest then
                            log(("key chest UNCONFIRMED %s | no balance change observed | keys still %s | %s | tried %s at dist %s"):format(c.name, tostring(keysBefore), cd2, triedTxt, tostring(math.floor(dist))))
                        else
                            log(("key chest REJECT %s | no key spent | keys still %s | %s | tried %s at dist %s"):format(c.name, tostring(keysBefore), cd2, triedTxt, tostring(math.floor(dist))))
                        end
                        break
                    end
                    opened = opened + 1
                    if isRiftChest then chestRateAdd(c, spentIn) end
                    if not isObby and not isRiftChest then
                        log(("key chest BALANCE DECREASED %s step %d | key spent x%d | keys now %s | reward unconfirmed"):format(c.name, step, spentIn, tostring(keysBefore)))
                    else
                        log(("key chest PROVED %s step %d | key spent x%d | keys now %s"):format(c.name, step, spentIn, tostring(keysBefore)))
                    end
                    task.wait(0.4)
                    local nowK2 = chestKeyCount(c)
                    if type(nowK2) == "number" then keysBefore = nowK2 end
                    if keysBefore <= 0 then break end
                end
                -- A full reject parks the chest longer, so the gift
                -- and hatch loops stop losing moves to this walk.
                local waitNext = (opened > 0 and 20 or 90)
                if isRiftChest and CFG.ChestFast then
                    -- Keys left: come back in 3s for the next burst.
                    -- No spend at all: park it, so the walks stop.
                    waitNext = (opened > 0 and keysBefore > 0) and 3 or 60
                end
                if draining and type(keysBefore) == "number" and keysBefore <= 0 then
                    Bot.chests.draining[c.name] = nil
                    log(("chest %s: drained to 0 keys - holding again until %d"):format(c.name, store))
                end
                Bot.chests.nextAt[c.name] = os.clock() + waitNext
                if opened > 0 then
                    local rateTxt = isRiftChest and (" | " .. chestRateText(c)) or ""
                    if not isObby and not isRiftChest then
                        log(("key chest balance decreased %s x%d | %s | keys decreased%s | reward unconfirmed"):format(
                            c.name, opened, callDesc, rateTxt))
                    else
                        log(("key chest claimed %s x%d | %s | keys spent proved%s"):format(
                            c.name, opened, callDesc, rateTxt))
                    end
                end
            end
        end
    end
end

function Bot.chestLine()
    local rows = {}
    for _, c in ipairs(CHEST_WORLD) do
        local lft = chestLeft(c.name)
        rows[#rows + 1] = ("%s: %s"):format(c.name, lft < 0 and "no cooldown data" or (lft > 0 and ("ready in " .. chestDur(lft)) or "ready"))
    end
    chestWorldLbl.Text = table.concat(rows, "\n")
    local krows = {}
    for _, c in ipairs(CHEST_KEY) do
        local have, fname = chestKeyCount(c)
        local st = (CHEST_TAG[c.cfg] and CFG["Store" .. CHEST_TAG[c.cfg]]) or 0
        local drn = (st > 0 and Bot.chests.draining and Bot.chests.draining[c.name]) and " | DRAINING to 0" or ""
        krows[#krows + 1] = ("%s: keys %s | spend cap %s | stock trigger %s%s"):format(
            c.name, have == nil and "?" or tostring(have),
            CFG.KeyNoLimit and "no limit" or tostring(CFG[c.cfg] or 0), tostring(st))
    end
    chestKeyLbl.Text = table.concat(krows, "\n")
    chestPepLbl.Text = CFG.AutoPeppermint
        and ("peppermint: " .. (function() local l = chestLeft(CHEST_PEP.name) return l < 0 and "no cooldown data" or (l > 0 and ("ready in " .. chestDur(l)) or "ready") end)())
        or "peppermint: off (EVENT toggle)"
end

-- v79 spy: log every FireServer the game client sends for a few
-- seconds. The user clicks a chest's own Unlock button during that
-- time, so the log shows the exact remote name and arguments the
-- game itself uses for that chest.
Bot.spy = nil
function Bot.chestSpy(seconds)
    seconds = tonumber(seconds) or 60
    local gm = nil
    pcall(function() gm = getrawmetatable(game) end)
    if not gm or type(gm.__namecall) ~= "function" then
        log("spy: this executor has no getrawmetatable - no spy")
        return
    end
    -- v177: stop any running spy first, so hooks never stack.
    local prev = Bot.spy
    pcall(function() setreadonly(gm, false) end)
    if prev and prev.gm == gm and prev.old then
        pcall(function() gm.__namecall = prev.old end)
    end
    local gen = ((prev and prev.gen) or 0) + 1
    local count, shown = 0, 0
    local old = gm.__namecall
    gm.__namecall = newcclosure(function(self, ...)
        local a = table.pack(...)
        local ok, err = pcall(function()
            if getnamecallmethod() ~= "FireServer" then return end
            -- v184: skip calls from this script; log only game calls.
            if type(checkcaller) == "function" and checkcaller() then return end
            count = count + 1
            if shown >= 40 then return end
            shown = shown + 1
            local bits = {}
            for i = 1, math.min(a.n, 3) do bits[i] = tostring(a[i]) end
            local who = "?"
            pcall(function() who = self.Name end)
            log(("spy #%d %s(%s)"):format(shown, who, table.concat(bits, ", ")))
        end)
        if not ok then log("spy hook error: " .. tostring(err)) end
        return old(self, ...)
    end)
    Bot.spy = { gm = gm, old = old, gen = gen }
    log(("spy on for %ds (game calls only) | do the action in game now"):format(seconds))
    task.delay(seconds, function()
        local cur = Bot.spy
        if not cur or cur.gen ~= gen then return end
        pcall(function() gm.__namecall = old setreadonly(gm, true) end)
        Bot.spy = nil
        log(("spy done | %d FireServer call(s) seen"):format(count))
    end)
end

----------------------------------------------------------------------- worlds
-- v89: World 2 (Minigame Paradise, 1B Coins) and World 3 (Seven Seas,
-- 2.5B Coins) unlock from the portals on Zen (~15,955 m). Going into a
-- world you never paid for still restricts it (the reason the Ticket
-- Chest refused every claim), so these buttons do the real thing:
--   1. go to Zen (the game's own Teleport),
--   2. stand on the portal pad, press its prompt or its Pay button,
--   3. wait for the server to write AreasUnlocked[<world>],
--   4. teleport to every island of that world once, which unlocks them.
-- Costs and names are the ones you gave (2026-12-13).
local WORLD_COST = { ["Minigame Paradise"] = 1000000000, ["Seven Seas"] = 2500000000 }
local WORLD_PORTAL = { ["Minigame Paradise"] = "minigame", ["Seven Seas"] = "seven seas" }
-- v155: the popup title. The buy button under it shows the price only.
local WORLD_LABEL = { ["Minigame Paradise"] = "world 2", ["Seven Seas"] = "world 3" }
-- Known island names (reference Game.Worlds). Used when the live
-- Islands/Areas folder is missing or empty.
local WORLD_ISLANDS = {
    ["Minigame Paradise"] = { "Dice Island", "Minecart Forest", "Robot Factory", "Hyperwave Island" },
    ["Seven Seas"] = { "Fisher's Island", "Blizzard Hills", "Poison Jungle", "Infernite Volcano",
                       "Lost Atlantis", "Dream Island", "Classic Island" },
}

Bot.worlds = { busy = false, note = "not tried" }

local function worldNode(worldName)
    -- v179: exact name first, then case/contains match. Also check
    -- Workspace directly (some worlds are not under a Worlds folder).
    local want = tostring(worldName or ""):lower()
    local token = WORLD_PORTAL[worldName]
    local function worldPick(parent)
        if not parent then return nil end
        local exact = parent:FindFirstChild(worldName)
        if exact then return exact end
        for _, c in ipairs(parent:GetChildren()) do
            local n = type(c.Name) == "string" and c.Name:lower() or ""
            if n == want or (token and n:find(token, 1, true)) then return c end
        end
        return nil
    end
    local worlds = WS:FindFirstChild("Worlds")
    local hit = worldPick(worlds) or worldPick(WS)
    if hit then return hit end
    -- last try: any matching top model below Workspace
    local ok, deep = pcall(function() return WS:FindFirstChild(worldName, true) end)
    if ok and deep and deep:IsA("Model") then return deep end
    return nil
end

-- A Spawn part for an island: direct child first, then inside
-- IslandTeleport (Seven Seas), then anywhere below it.
local function worldSpawn(node)
    if not node then return nil end
    for _, n in ipairs({ "Spawn", "IslandTeleport" }) do
        local c = node:FindFirstChild(n, true)
        if c and c:IsA("BasePart") then return c end
        if c then
            local s = c:FindFirstChild("Spawn", true)
            if s and s:IsA("BasePart") then return s end
        end
    end
    return nil
end

local function worldIslands(worldName)
    local w = worldNode(worldName)
    if not w then return {}, nil end
    local holder = w:FindFirstChild("Islands") or w:FindFirstChild("Areas")
    if not holder then
        local ok, deep = pcall(function() return w:FindFirstChild("Islands", true) end)
        if ok and deep then holder = deep end
    end
    if not holder then
        local okA, deepA = pcall(function() return w:FindFirstChild("Areas", true) end)
        if okA and deepA then holder = deepA end
    end
    local out, seen = {}, {}
    if holder then
        for _, c in ipairs(holder:GetChildren()) do
            if c:IsA("Model") or c:IsA("Folder") then
                out[#out + 1] = c
                seen[c.Name:lower()] = true
            end
        end
    end
    -- v182: fallback to the known island names when the folder is
    -- missing/empty or streams only some islands.
    for _, nm in ipairs(WORLD_ISLANDS[worldName] or {}) do
        if not seen[nm:lower()] then
            local node = (holder and holder:FindFirstChild(nm))
                or w:FindFirstChild(nm, true)
            if node then
                out[#out + 1] = node
                seen[nm:lower()] = true
            end
        end
    end
    return out, w
end

-- v182: where to stand on an island model. Its pivot can be empty
-- space. Spawn part if present, else the widest solid part, then a
-- raycast from 300 studs up lands on the real floor (+4 studs).
local function worldIslandTop(model)
    local best, area
    for _, d in ipairs(model:GetDescendants()) do
        if d:IsA("BasePart") then
            if d.Name == "Spawn" then best = d break end
            local a = d.Size.X * d.Size.Z
            if d.CanCollide and (not area or a > area) then best, area = d, a end
        end
    end
    if not best then return nil end
    local top = best.Position + Vector3.new(0, best.Size.Y / 2, 0)
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances = { LP.Character }
    params.RespectCanCollide = true
    local hit = WS:Raycast(top + Vector3.new(0, 300, 0), Vector3.new(0, -310, 0), params)
    return (hit and hit.Position or top) + Vector3.new(0, 4, 0)
end

-- v155: the data key may be the display name ("Minigame Paradise") or
-- an id that holds the portal word ("minigame..."). Both count.
local function worldUnlockedFlag(d, worldName)
    if type(d) ~= "table" then return nil end
    local token = WORLD_PORTAL[worldName]
    local want = tostring(worldName):lower()
    for _, tbl in ipairs({ d.AreasUnlocked, d.WorldsUnlocked }) do
        if type(tbl) == "table" then
            if tbl[worldName] ~= nil then return true end
            for k in pairs(tbl) do
                if type(k) == "string" then
                    local lk = k:lower()
                    if lk == want then return true end
                    if token and lk:find(token, 1, true) then return true end
                    if #lk >= 5 and want:find(lk, 1, true) then return true end
                end
            end
            return false
        end
    end
    return nil
end

-- Press a prompt, the path a real tap uses.
local function worldPressPrompt(node)
    local pp = chestFindPrompt(node)
    if not pp then return false end
    local ok = pcall(function() pp:InputHoldBegin() end)
    task.wait(math.max(0.25, (tonumber(pp.HoldDuration) or 0) + 0.2))
    pcall(function() pp:InputHoldEnd() end)
    return ok
end

-- 1e9 -> "1B", 25e8 -> "2.5B", 1500000 -> "1.5M". The popup's green
-- button prints the price in this short form, so it is the only text
-- that can identify it.
local function shortNum(n)
    n = tonumber(n) or 0
    for _, u in ipairs({ { "T", 1e12 }, { "B", 1e9 }, { "M", 1e6 }, { "K", 1e3 } }) do
        if n >= u[2] then
            local v = n / u[2]
            local s = (v == math.floor(v)) and ("%d"):format(v) or ("%.1f"):format(v)
            return s .. u[1]
        end
    end
    return tostring(math.floor(n))
end

-- Digits only, so "1B", "1 B" and "1,000,000,000" can be compared.
local function digitsOnly(s)
    return (tostring(s or ""):lower():gsub("[^%d%.bmkt]", ""))
end

-- Click a GuiButton the way the game expects: its own connections
-- first, then a virtual mouse click at its centre.
local function guiClick(b)
    local fired = false
    if type(getconnections) == "function" then
        for _, sig in ipairs({ b.Activated, b.MouseButton1Click, b.MouseButton1Down }) do
            local okC, conns = pcall(getconnections, sig)
            for _, c in ipairs(okC and conns or {}) do
                if pcall(function() c:Fire() end) then fired = true end
            end
        end
    end
    if not fired then
        local pos = b.AbsolutePosition + b.AbsoluteSize / 2
        fired = pcall(function() VU:ClickButton1(pos) end)
    end
    return fired
end

-- The popup names the world ("World 2") and the buy button shows the
-- price ("1B"). Both are needed: another frame can hold a button with
-- the same text.
local function worldPayButton(worldName, cost)
    local amt = cost or WORLD_COST[worldName] or 0
    local wantShort = digitsOnly(shortNum(amt))
    local wantPlain = digitsOnly(amt)
    local label = WORLD_LABEL[worldName]
    for _, d in ipairs(Bot.pgByType("GuiButton", 1)) do
        if d:IsA("GuiButton") and d.Visible and d.AbsoluteSize.X > 8 then
            local tx = digitsOnly(type(d.Text) == "string" and d.Text or "")
            local wordy = type(d.Text) == "string" and d.Text:lower() or ""
            local priceHit = tx ~= "" and (tx == wantShort or tx == wantPlain)
            local wordHit = wordy:find("unlock", 1, true) or wordy:find("pay", 1, true)
                or wordy:find("purchase", 1, true)
            if priceHit or wordHit then
                -- the frame must name this world
                local named = true
                if label then
                    named = false
                    local node = d.Parent
                    for _ = 1, 5 do
                        if not node then break end
                        for _, t in ipairs(Bot.descOfType(node, "TextLabel")) do
                            if t:IsA("TextLabel") and type(t.Text) == "string"
                                and t.Text:lower():find(label, 1, true) then
                                named = true
                                break
                            end
                        end
                        if named then break end
                        local up = node.Parent
                        node = (up and up:IsA("GuiObject")) and up or nil
                    end
                end
                if named and guiClick(d) then
                    return tostring(d.Text or d.Name)
                end
            end
        end
    end
    return nil
end

-- Teleport to every island of a world once. Called after the unlock is
-- proved, or straight away when the world was already open.
-- v189: fly up the whole world column, Y 0 to 20100 (user:
-- World 2 spans 0 m to 20,030 m). One sweep passes all 4 islands.
-- Real physics motion: the body rises in Jumping / Freefall, then
-- falls under gravity and lands. Returns (ok, y0, y1).
local WORLD_SWEEP_Y0, WORLD_SWEEP_Y1 = 0, 20100
local function worldFlySweep(place)
    local char = LP.Character
    if not char then return false end
    if not char.PrimaryPart then
        local fp = char:FindFirstChildOfClass("BasePart")
        if fp then pcall(function() char.PrimaryPart = fp end) end
    end
    local okRoot, root = pcall(function() return char.PrimaryPart end)
    if not okRoot or not root then return false end
    local tx, tz = nil, nil
    local okT, pos = pcall(worldIslandTop, place)
    if okT and pos then tx, tz = pos.X, pos.Z end
    if not tx then
        pcall(function()
            local p = place:GetPivot().Position
            tx, tz = p.X, p.Z
        end)
    end
    if not tx then return false end
    local hum = char:FindFirstChildOfClass("Humanoid")
    local y0, y1 = WORLD_SWEEP_Y0, WORLD_SWEEP_Y1
    pcall(function()
        if hum then hum:SetStateEnabled(Enum.HumanoidStateType.Jumping, true) end
    end)
    pcall(function() char:PivotTo(CFrame.new(tx, y0, tz)) end)
    task.wait(0.2)
    if hum then pcall(function() hum:ChangeState(Enum.HumanoidStateType.Jumping) end) end
    local speed = 900
    local t0 = os.clock()
    while not dead() and os.clock() - t0 < 60 do
        local p = here()
        if p.Y >= y1 then break end
        pcall(function() root.AssemblyLinearVelocity = Vector3.new(0, speed, 0) end)
        task.wait(0.05)
    end
    -- stop lifting: fall under normal gravity and land.
    pcall(function() root.AssemblyLinearVelocity = Vector3.new(0, -50, 0) end)
    local t1 = os.clock()
    while not dead() and os.clock() - t1 < 30 do
        local st = nil
        if hum then pcall(function() st = hum:GetState() end) end
        if st == Enum.HumanoidStateType.Running or st == Enum.HumanoidStateType.Landed then break end
        task.wait(0.05)
    end
    task.wait(2.5)
    return true, y0, y1
end

function Bot.worldVisit(worldName)
    local list, w = worldIslands(worldName)
    if not w then
        Bot.worlds.note = worldName .. ": not loaded here"
        log("worlds: " .. Bot.worlds.note .. " - travel to it first")
        return 0
    end
    if #list == 0 then
        Bot.worlds.note = worldName .. ": no island list under Islands/Areas"
        log("worlds: " .. Bot.worlds.note)
        return 0
    end
    local visited = 0
    local pending = {}
    for i, node in ipairs(list) do
        if dead() then break end
        local place = node:FindFirstChild("Island") or node
        local spawn = worldSpawn(place) or worldSpawn(node)
        if spawn then
            local sent = fire("Teleport", spawn:GetFullName())
            visited += 1
            log(("worlds %s: %d/%d %s (Teleport %s)"):format(
                worldName, i, #list, node.Name, sent and "sent" or "refused"))
        else
            -- v183: locked island. Send the game's own Teleport with
            -- the known spawn path even if the Spawn part is not on
            -- the client. A moved body proves the server took it.
            local holder = w:FindFirstChild("Islands") or w:FindFirstChild("Areas")
            local hname = holder and holder.Name or "Islands"
            local paths = {
                ("Workspace.Worlds.%s.%s.%s.Island.Portal.Spawn"):format(worldName, hname, node.Name),
                ("Workspace.Worlds.%s.%s.%s.IslandTeleport.Spawn"):format(worldName, hname, node.Name),
                ("Workspace.Worlds.%s.%s.%s.Island.Spawn"):format(worldName, hname, node.Name),
                ("Workspace.Worlds.%s.%s.%s.Spawn"):format(worldName, hname, node.Name),
            }
            local startPos = here()
            local moved = false
            local sentPath = nil
            for _, path in ipairs(paths) do
                if dead() then break end
                local sent = fire("Teleport", path)
                sentPath = path
                task.wait(1.5)
                local nowPos = here()
                if sent and startPos ~= Vector3.zero and nowPos ~= Vector3.zero
                    and (nowPos - startPos).Magnitude > 50 then
                    moved = true
                    break
                end
            end
            local unlockedByTp = moved and (worldSpawn(place) ~= nil or worldSpawn(node) ~= nil)
            if unlockedByTp then
                visited += 1
                log(("worlds %s: %d/%d %s (Teleport moved, UNLOCKED, path=%s)"):format(
                    worldName, i, #list, node.Name, tostring(sentPath)))
            else
                pending[#pending + 1] = { i = i, node = node, place = place }
            end
        end
        task.wait(0.5)
    end
    -- v189: one full-column sweep 0 -> 20100 for all islands that
    -- stayed locked, then check each one.
    if #pending > 0 and not dead() then
        local okF, y0, y1 = pcall(worldFlySweep, pending[1].place)
        local f0 = (okF and y0) or WORLD_SWEEP_Y0
        local f1 = (okF and y1) or WORLD_SWEEP_Y1
        for _, pd in ipairs(pending) do
            if dead() then break end
            local unlocked = worldSpawn(pd.place) ~= nil or worldSpawn(pd.node) ~= nil
            if unlocked then visited += 1 end
            local status = not okF and "sweep failed" or (unlocked and "UNLOCKED" or "still locked")
            log(("worlds %s: %d/%d %s (full sweep %.0f to %.0f - %s)"):format(
                worldName, pd.i, #list, pd.node.Name, f0, f1, status))
        end
    end
    Bot.worlds.note = ("%s: visited %d/%d island(s)"):format(worldName, visited, #list)
    log("worlds: " .. Bot.worlds.note .. " - check the map")
    if Bot.worldLbl then Bot.worldLbl.Text = "worlds: " .. Bot.worlds.note end
    return visited
end

-- v190: real unlock remote from the spy:
-- FireServer("UnlockWorld", "Seven Seas"). Same format for
-- Minigame Paradise. Sends the remote, waits, reads the data.
-- alsoVisit = true then runs the island sweep (World 2).
function Bot.worldUnlockNow(worldName, alsoVisit)
    local W = Bot.worlds
    if W.busy then
        log("worlds: busy with another world - wait")
        return false
    end
    W.busy = true
    local function fin() W.busy = false end
    local sent = fire("UnlockWorld", worldName)
    log(("worlds %s: UnlockWorld sent (%s)"):format(worldName, sent and "ok" or "refused"))
    if Bot.worldLbl then
        Bot.worldLbl.Text = "worlds: UnlockWorld " .. worldName .. " sent"
    end
    task.wait(2)
    local unlocked = worldUnlockedFlag(playerData(), worldName)
    log(("worlds %s: data unlock=%s"):format(worldName,
        unlocked == true and "yes" or (unlocked == false and "no" or "unknown")))
    if alsoVisit then
        local ok, err = pcall(Bot.worldVisit, worldName)
        if not ok then log("worlds: visit error " .. tostring(err):sub(1, 140)) end
    end
    fin()
    return unlocked == true
end

function Bot.worldUnlock(worldName)
    local W = Bot.worlds
    local cost = WORLD_COST[worldName]
    if not cost then return false end
    if W.busy then
        log("worlds: busy with another world - wait")
        return false
    end
    W.busy = true
    local function fin() W.busy = false end

    local d = playerData()
    local flag = worldUnlockedFlag(d, worldName)
    if Bot.worldLbl then
        Bot.worldLbl.Text = ("worlds: working on %s | coins %s"):format(
            worldName, fmtNum(type(d) == "table" and tonumber(d.Coins) or 0))
    end
    if flag == true then
        log(("worlds: %s is already unlocked - visiting its islands"):format(worldName))
        task.spawn(function()
            Bot.worldVisit(worldName)
            fin()
        end)
        return true
    end
    if flag == nil then
        log("worlds: no AreasUnlocked field in data - cannot tell if it is open, trying anyway")
    end
    local coins = type(d) == "table" and tonumber(d.Coins) or nil
    if not coins or coins < cost then
        W.note = ("%s needs %s Coins, you have %s"):format(worldName, fmtNum(cost), coins and fmtNum(coins) or "?")
        log("worlds: " .. W.note .. " - nothing sent")
        fin()
        return false
    end

    -- 1. Zen, the portal island.
    local zen = nil
    local ow = worldNode("The Overworld")
    if ow then
        zen = ow:FindFirstChild("Zen", true)
    end
    if not zen then
        W.note = "Zen not found in workspace.Worlds.The Overworld"
        log("worlds: " .. W.note)
        fin()
        return false
    end
    local zenSpawn = worldSpawn(zen)
    local me = here()
    local far = (not zenSpawn) or (zenSpawn.Position - me).Magnitude > 400
    if far and zenSpawn then
        fire("Teleport", zenSpawn:GetFullName())
        log("worlds: going to Zen first")
        task.wait(4)
    end

    -- 2. Stand on the portal pad for this world.
    local key = WORLD_PORTAL[worldName]
    local portal, portalPart = nil, nil
    pcall(function()
        for _, n in ipairs(Bot.descOfType(zen, "BasePart")) do
            if type(n.Name) == "string" and n.Name:lower():find(key, 1, true) then
                portalPart, portal = n, n
                break
            end
        end
        if not portalPart then
            for _, cls in ipairs({ "Model", "Folder" }) do
                if portal then break end
                for _, n in ipairs(Bot.descOfType(zen, cls)) do
                    if type(n.Name) == "string" and n.Name:lower():find(key, 1, true) then
                        portal = n
                        break
                    end
                end
            end
        end
    end)
    if portalPart then
        goTo(portalPart.Position + Vector3.new(0, 3, 0), 4)
    elseif portal then
        local ok, pivot = pcall(function() return portal:GetPivot().Position end)
        if ok and type(pivot) == "Vector3" then goTo(pivot, 4) end
    else
        W.note = ("no %s portal part found on Zen"):format(worldName)
        log("worlds: " .. W.note .. " - walking to Zen instead so you can click it by hand")
    end

    -- 3. Pay: the portal prompt first, then the popup's price button.
    -- v155: the popup fades in after you stand on the pad, so the
    -- button is looked for once a second for 8 s, not once.
    local pressed = worldPressPrompt(portal or zen)
    if pressed then log(("worlds %s: portal prompt held"):format(worldName)) end
    local btnText = nil
    for _ = 1, 8 do
        if dead() then break end
        btnText = worldPayButton(worldName, cost)
        if btnText then break end
        task.wait(1)
    end
    log(("worlds %s: prompt=%s payButton=%s | waiting for the server to pass the unlock"):format(
        worldName, tostring(pressed), tostring(btnText or "-")))

    local paid = false
    for _ = 1, 25 do
        task.wait(1)
        if worldUnlockedFlag(playerData(), worldName) == true then paid = true break end
    end
    if not paid then
        local dd = playerData()
        local keys = {}
        if type(dd) == "table" and type(dd.AreasUnlocked) == "table" then
            for k in pairs(dd.AreasUnlocked) do keys[#keys + 1] = tostring(k) end
        end
        table.sort(keys)
        if #keys > 0 then
            log("worlds: AreasUnlocked keys: " .. table.concat(keys, ", "))
        end
        W.note = worldName .. ": no unlock in data after 25 s"
        log("worlds: " .. W.note .. " - open the portal and press Pay by hand once")
        fin()
        return false
    end
    log(("worlds: server passed the unlock for %s - visiting every island"):format(worldName))
    Bot.worldVisit(worldName)
    fin()
    return true
end

----------------------------------------------------------------------- fishing
-- v180: the game has its own auto fish module, same as the gamepass:
--   ReplicatedStorage.Client.Gui.Frames.Fishing.FishingWorldAutoFish
-- Reference probe (PlaceVersion 10773): SetEnabled has no pass check,
-- and while on it does the whole game for you - EquipRod, BeginCastCharge,
-- FinishCastCharge at high precision (the x2.0 zone), then Reel with
-- the green-line hold and HP taps. We only switch it on and off.
Bot.fish = Bot.fish or { want = false, on = false, mod = nil, noted = "", findAt = 0, caught = 0, lastOn = 0 }

function Bot.fishModule()
    local F = Bot.fish
    if F.mod then return F.mod end
    local now = os.clock()
    if now - (F.findAt or 0) < 5 then return nil end
    F.findAt = now
    local node = nil
    pcall(function()
        local c = RS:FindFirstChild("Client")
        local g = c and c:FindFirstChild("Gui")
        local fr = g and g:FindFirstChild("Frames")
        local fi = fr and fr:FindFirstChild("Fishing")
        node = fi and fi:FindFirstChild("FishingWorldAutoFish")
    end)
    if not node then
        pcall(function() node = RS:FindFirstChild("FishingWorldAutoFish", true) end)
    end
    if not node and type(Bot.wsSnap) == "function" then
        -- some builds keep client modules under ReplicatedStorage only;
        -- last resort: direct child scan by name
        pcall(function()
            for _, d in ipairs(RS:GetChildren()) do
                if d.Name == "FishingWorldAutoFish" then node = d break end
            end
        end)
    end
    if not node then return nil end
    local ok, mod = pcall(require, node)
    if ok and type(mod) == "table" and type(mod.SetEnabled) == "function" then
        F.mod = mod
        return mod
    end
    return nil
end

function Bot.fishTick()
    local F = Bot.fish
    local want = (Bot.running and CFG.AutoFish) == true
    local mod = (want or F.on or F.mod) and Bot.fishModule() or nil
    local state = "off"
    if want then
        if not mod then
            state = "auto fish: game auto fish module not found - stay on a fishing island"
        else
            local okNow, isOn = pcall(function() return mod:IsEnabled() end)
            if not okNow or not isOn then
                local okSet, err = pcall(function() mod:SetEnabled(true) end)
                if not okSet then
                    state = "auto fish: SetEnabled failed - " .. tostring(err):sub(1, 80)
                else
                    F.on = true
                    state = "auto fish: ON (rod held, face water) - game handles 2x cast and reel"
                end
            else
                F.on = true
                state = "auto fish: ON (rod held, face water) - game handles 2x cast and reel"
            end
        end
    else
        if mod and F.on then
            pcall(function() mod:SetEnabled(false) end)
        end
        F.on = false
    end
    F.want = want
    if Bot.fishLbl then
        local t = state
        if want and mod and F.on then
            -- one compact line; the count is the game's fishing stat if present
            t = t .. " | panel toggle OFF stops it"
        end
        if Bot.fishLbl.Text ~= t then Bot.fishLbl.Text = t end
    end
    if want and state ~= F.noted then
        F.noted = state
        log(state)
    elseif not want and F.noted ~= "" and F.noted ~= "off" then
        F.noted = "off"
        log("auto fish: off")
    end
    return want and F.on
end

----------------------------------------------------------------------- minigames
-- v156: Minigames tab. Call shapes copied from the reference
-- (Worlds > minigames, Worlds > board-game):
--   StartMinigame(game, difficulty)   - Frames.Minigames
--   FinishMinigame()                  - no arguments
--   SkipMinigameCooldown(game)        - the reference's super ticket
--   RollDice(dice)                    - InvokeServer, not the event
-- The reference does not read a result; the game's own board and
-- popups are the only proof, so the logs stay at "sent".
local MINI_GAMES = {
    { key = "AutoDarts", name = "Hyper Darts" },
    { key = "AutoClaw",  name = "Robot Claw" },
    { key = "AutoCart",  name = "Cart Escape" },
    { key = "AutoMatch", name = "Pet Match" },
}
Bot.miniGames = MINI_GAMES
Bot.mini = { at = 0, note = "not tried" }
Bot.dice = { at = 0, n = 0, note = "not tried" }
Bot.MINI_DIFFS = { "Easy", "Medium", "Hard", "Insane" }

-- v197: next difficulty to finish for a game (Easy -> Medium -> Hard -> Insane).
function Bot.miniNextDiff(g)
    CFG.MiniNext = type(CFG.MiniNext) == "table" and CFG.MiniNext or {}
    local cur = CFG.MiniNext[g.key]
    for _, d in ipairs(Bot.MINI_DIFFS) do
        if cur == d then return d end
    end
    return "Easy"
end
function Bot.miniDiffFor(g)
    if not CFG.MiniAuto then
        local want = tostring(CFG.MiniDiff or "")
        for _, d in ipairs(Bot.MINI_DIFFS) do
            if want:lower() == d:lower() then return d end
        end
        return "Easy"
    end
    return Bot.miniNextDiff(g)
end
function Bot.miniAdvance(g)
    CFG.MiniNext = type(CFG.MiniNext) == "table" and CFG.MiniNext or {}
    local cur = Bot.miniNextDiff(g)
    local nxt = cur
    for i, d in ipairs(Bot.MINI_DIFFS) do
        if d == cur then nxt = Bot.MINI_DIFFS[math.min(#Bot.MINI_DIFFS, i + 1)] break end
    end
    CFG.MiniNext[g.key] = nxt
    return cur, nxt
end
function Bot.miniProgUpdate()
    local bits = {}
    for _, g in ipairs(MINI_GAMES) do
        bits[#bits + 1] = g.name .. "=" .. (CFG.MiniAuto and Bot.miniNextDiff(g) or "fixed " .. Bot.miniDiffFor(g))
    end
    local txt = "next difficulty: " .. table.concat(bits, " | ")
    if Bot.miniProgLbl then Bot.miniProgLbl.Text = txt end
    return txt
end
pcall(Bot.miniProgUpdate)

function Bot.rollDice(force)
    if not Bot.botLive() then return false end
    local now = os.clock()
    if not force and (Bot.dice.at or 0) > now then return false end
    Bot.dice.at = now + 15
    -- v196: the board game runs in World 2; put its team on first.
    if Bot.teamHold then pcall(Bot.teamHold, "TeamWorld2", "dice", 20) end
    local kind = tostring(CFG.DiceType or "Dice")
    local via = "event"
    local ok
    if netModule and type(netModule.InvokeServer) == "function" then
        via = "InvokeServer"
        ok = pcall(function() netModule:InvokeServer("RollDice", kind) end)
    else
        ok = fire("RollDice", kind)
    end
    Bot.dice.n = (Bot.dice.n or 0) + 1
    Bot.dice.note = ("%s: %s #%d %s"):format(kind, via, Bot.dice.n, ok and "sent" or "FAILED")
    if Bot.diceLbl then Bot.diceLbl.Text = "board game: " .. Bot.dice.note end
    -- one line a minute is enough for a 15 s roll
    if force or not ok or Bot.dice.n % 4 == 1 then
        log("board game: RollDice(" .. kind .. ") via " .. via .. " | " .. (ok and "sent" or "FAILED"))
    end
    return ok
end

function Bot.miniTick(force)
    if not Bot.botLive() then return 0 end
    local now = os.clock()
    if CFG.AutoDice then pcall(Bot.rollDice, force) end
    if (Bot.mini.at or 0) > now and not force then return 0 end
    Bot.mini.at = now + 15
    -- v166: one game per pass, round-robin over the games switched
    -- on. Was every enabled game back to back every 5 s, which
    -- spammed Start/Finish sends and one log line per game.
    local on = {}
    for _, g in ipairs(MINI_GAMES) do
        if CFG[g.key] then on[#on + 1] = g end
    end
    if #on == 0 then
        Bot.mini.note = "no minigame on"
        if Bot.miniLbl then Bot.miniLbl.Text = "minigames: " .. Bot.mini.note end
        return 0
    end
    local pickIdx = ((Bot.mini.idx or 1) - 1) % #on + 1
    Bot.mini.idx = pickIdx + 1
    local g = on[pickIdx]
    local diff = Bot.miniDiffFor(g)
    if not Bot.botLive() then return 0 end
    -- v196: minigames run in World 2; put its team on first.
    if Bot.teamHold then pcall(Bot.teamHold, "TeamWorld2", "minigame", 20) end
    local sent = fire("StartMinigame", g.name, diff)
    task.wait(1.5)
    if dead() then return 0 end
    local fin = fire("FinishMinigame")
    local skip = false
    if CFG.AutoSuperTicket then
        task.wait(0.5)
        if dead() then return 0 end
        skip = fire("SkipMinigameCooldown", g.name)
    end
    local moved = nil
    if sent and fin and CFG.MiniAuto then
        local oldD, newD = Bot.miniAdvance(g)
        if newD ~= oldD then moved = oldD .. " -> " .. newD end
    end
    -- v197: real "sent" checks on the return values of all three remotes.
    Bot.mini.n = (Bot.mini.n or 0) + 1
    if not sent or not fin or Bot.mini.n % 4 == 1 then
        log(("minigames: StartMinigame(%s, %s) %s | FinishMinigame %s%s%s"):format(
            g.name, diff, sent and "sent" or "FAILED", fin and "sent" or "FAILED",
            CFG.AutoSuperTicket and (", SkipMinigameCooldown(" .. g.name .. ") " .. (skip and "sent" or "FAILED")) or "",
            moved and (", next " .. moved) or ""))
    end
    task.wait(0.5)
    Bot.mini.note = ("ran %s on %s"):format(g.name, diff)
    if Bot.miniLbl then Bot.miniLbl.Text = "minigames: " .. Bot.mini.note end
    pcall(Bot.miniProgUpdate)
    return 1
end

function Bot.miniCheck()
    if dead() then return end
    local on = {}
    for _, g in ipairs(MINI_GAMES) do
        if CFG[g.key] then on[#on + 1] = g.name end
    end
    local bits = {}
    for _, g in ipairs(MINI_GAMES) do
        if CFG[g.key] then bits[#bits + 1] = g.name .. " on " .. Bot.miniDiffFor(g) end
    end
    log(("minigames check: auto climb %s | fixed %s | on %s | super ticket %s | dice %s %s"):format(
        tostring(CFG.MiniAuto), tostring(CFG.MiniDiff or ""),
        #on > 0 and table.concat(bits, ", ") or "none",
        tostring(CFG.AutoSuperTicket),
        tostring(CFG.DiceType or "Dice"), CFG.AutoDice and "auto roll on" or "auto roll off"))
    local ran = Bot.miniTick(true)
    log("minigames check: " .. tostring(ran) .. " minigame(s) run")
    pcall(Bot.miniProgUpdate)
    setFooter("minigames checked")
end

----------------------------------------------------------------------- codes
-- v90: Onboarding tab button "USE ALL CODES". Calls copied from the
-- reference script's redeemAll (PlaceVersion 10774): one
-- InvokeServer("RedeemCode", code) per code, 0.6 s apart. Used or expired
-- codes are refused by the server, so the game's own popup is the proof.
-- A send with no error only means "sent".
Bot.codes = Bot.codes or { running = false, sent = 0, total = #REDEEM_CODES, note = "codes: not tried" }

function Bot.useCodes(onLine)
    Bot.jobGen = Bot.gen
    local C = Bot.codes
    if C.running then
        log("codes: a pass is already running")
        return false
    end
    if dead() then
        C.note = "codes: stopped (dead)"
        return false
    end
    local canInvoke = netModule and type(netModule.InvokeServer) == "function"
    if not canInvoke and not remoteEvent then
        C.note = "codes: no remote - nothing sent"
        log("codes: " .. C.note)
        return false
    end
    C.running, C.sent = true, 0
    C.note = ("codes: 0/%d"):format(C.total)
    log(("codes: sending %d codes - the game's own popup says which ones worked"):format(C.total))
    for i, code in ipairs(REDEEM_CODES) do
        if not Bot.botLive() then
            C.running = false
            C.note = ("codes: stopped at %d/%d (STOP)"):format(i - 1, C.total)
            log("codes: " .. C.note)
            return false
        end
        if dead() then
            C.running = false
            C.note = ("codes: stopped at %d/%d (dead)"):format(i - 1, C.total)
            log("codes: " .. C.note)
            return false
        end
        local ok
        if canInvoke then
            ok = pcall(function() netModule:InvokeServer("RedeemCode", code) end)
        else
            ok = fire("RedeemCode", code)
        end
        if ok then C.sent = C.sent + 1 end
        C.note = ("codes: %d/%d sent, last %s"):format(i, C.total, code)
        if onLine then pcall(onLine, C.note) end
        if i % 5 == 0 or i == C.total then log("codes: " .. C.note) end
        task.wait(0.6)
    end
    C.running = false
    C.note = ("codes: sent %d/%d - check the game popup"):format(C.sent, C.total)
    log("codes: " .. C.note)
    if onLine then pcall(onLine, C.note) end
    return true
end

----------------------------------------------------------------------- free rewards
-- v91: free reward claims the reference runs, added to the Rewards tab.
-- All three are RemoteEvent sends (not InvokeServer):
--   free wheel spin  ("ClaimFreeWheelSpin")   - Frames.WheelSpin
--   egg index        ("EggPrizeClaim", egg, false)
--   guild            ("GuildClaimReward", track, tier), tracks Guild, Global
-- The server refuses an egg or a tier that is not ready. A send with no
-- error is not a claim; Data.EggPrizesClaimed and
-- Data.Guild.Claims[season]["track:n"] are the only proof.
Bot.freeSpinAt = Bot.freeSpinAt or 0
Bot.indexAt = Bot.indexAt or 0
Bot.guildAt = Bot.guildAt or 0

-- Short text form of a data value, for log lines. Tables show their
-- keys and plain values; past depth 2 a table shows only its key count.
local function dataShort(v, depth)
    if type(v) == "number" or type(v) == "boolean" then return tostring(v) end
    if type(v) == "string" then return ("%q"):format(v:sub(1, 60)) end
    if type(v) ~= "table" then return tostring(v) end
    if (depth or 0) >= 2 then
        local n = 0
        for _ in pairs(v) do n += 1 end
        return ("{table,%d keys}"):format(n)
    end
    local keys = {}
    for k in pairs(v) do keys[#keys + 1] = k end
    table.sort(keys, function(a, b) return tostring(a) < tostring(b) end)
    local parts = {}
    for _, k in ipairs(keys) do
        parts[#parts + 1] = tostring(k) .. "=" .. dataShort(v[k], (depth or 0) + 1)
        if #parts >= 12 then parts[#parts + 1] = "..." break end
    end
    return "{" .. table.concat(parts, ", ") .. "}"
end

-- Every top level data field whose name holds Spin or Wheel, so the
-- log shows the real field after a free spin send.
local function spinDataText(d)
    if type(d) ~= "table" then return "no data" end
    local parts = {}
    for k, v in pairs(d) do
        if type(k) == "string" then
            local lk = k:lower()
            if lk:find("spin", 1, true) or lk:find("wheel", 1, true) then
                parts[#parts + 1] = k .. "=" .. dataShort(v, 0)
            end
        end
    end
    table.sort(parts)
    if #parts == 0 then return "no Spin/Wheel field at top level" end
    return table.concat(parts, " | ")
end

function Bot.claimFreeSpin(force)
    Bot.jobGen = Bot.gen
    if not Bot.botLive() then return false end
    local now = os.clock()
    if not force and (Bot.freeSpinAt or 0) > now then return false end
    Bot.freeSpinAt = now + 300
    log("free wheel spin data before: " .. spinDataText(playerData()))
    local ok = fire("ClaimFreeWheelSpin")
    log("free wheel spin: claim " .. (ok and "sent" or "FAILED"))
    task.wait(1)
    log("free wheel spin data after: " .. spinDataText(playerData()))
    return ok
end

function Bot.eggPrizeNames()
    local names = {}
    local ok, defs = pcall(function() return require(RS.Shared.Data.Eggs) end)
    if ok and type(defs) == "table" then
        for k in pairs(defs) do
            if type(k) == "string" then names[#names + 1] = k end
        end
    end
    table.sort(names)
    return names
end

function Bot.claimIndex(force)
    Bot.jobGen = Bot.gen
    if not Bot.botLive() then return 0 end
    local now = os.clock()
    if not force and (Bot.indexAt or 0) > now then return 0 end
    local d = playerData()
    if not d then return 0 end
    local done = type(d.EggPrizesClaimed) == "table" and d.EggPrizesClaimed or {}
    local names = Bot.eggPrizeNames()
    if #names == 0 then
        if Bot.rwIndexLbl then Bot.rwIndexLbl.Text = "egg index: no egg list from data" end
        log("egg index: RS.Shared.Data.Eggs gave no names - nothing sent")
        return 0
    end
    Bot.indexAt = now + 120
    local sent, left, refused = 0, 0, 0
    local newly = {}
    for _, egg in ipairs(names) do
        if not Bot.botLive() then break end
        if done[egg] == nil then
            left = left + 1
            local ok = fire("EggPrizeClaim", egg, false)
            if ok then sent = sent + 1 end
            task.wait(0.5)
            -- Proof is the data field, read fresh after the send.
            local d2 = playerData()
            local done2 = (type(d2) == "table" and type(d2.EggPrizesClaimed) == "table")
                and d2.EggPrizesClaimed or done
            if done2[egg] ~= nil then
                newly[#newly + 1] = egg
                done = done2
            else
                refused = refused + 1
            end
        end
    end
    local totalDone = 0
    for _ in pairs(done) do totalDone += 1 end
    if Bot.rwIndexLbl then
        Bot.rwIndexLbl.Text = ("egg index: %d eggs | %d claimed in data | %d sent"):format(
            #names, totalDone, sent)
    end
    log(("egg index: %d eggs known, %d unclaimed, %d claim sends | data after: %d claimed in EggPrizesClaimed, newly [%s], refused %d"):format(
        #names, left, sent, totalDone, table.concat(newly, ", "), refused))
    return sent
end

function Bot.guildTierCount() return 50 end

-- v161: the claimed tiers as a lowercase key set, and one test for a
-- track + tier. The game keys are like "Guild:7"; the test also takes
-- a bare "7" or a key that ends with a separator and the number, so a
-- key style change does not make the bot resend a claimed tier.
function Bot.guildClaimSet(claims)
    local set = {}
    if type(claims) ~= "table" then return set end
    for k in pairs(claims) do set[tostring(k):lower()] = true end
    return set
end

function Bot.guildTierClaimed(set, track, tier)
    local n = tostring(tier)
    local t = tostring(track):lower()
    for k in pairs(set) do
        if k == n then return true end
        if k:find(t, 1, true) and k:find("[:_ ]" .. n .. "$") then return true end
    end
    return false
end

-- The game's own drive text, e.g. "Egg Drive 173B/11B", from the open
-- window. It goes into the label and the log so the numbers can be
-- checked against the tier that claims.
function Bot.guildProgressText(root)
    if not root then return "window closed" end
    local out = {}
    for _, d in ipairs(Bot.descOfType(root, "TextLabel")) do
        if d:IsA("TextLabel") then
            local okT, t = pcall(function() return tostring(d.Text or "") end)
            if okT and #t > 0 and #t < 48 and t:find("%d") and t:find("/") then
                out[#out + 1] = t
                if #out >= 2 then break end
            end
        end
    end
    return #out > 0 and table.concat(out, " | ") or "no drive text"
end

-- v149: check first, never a blind send. The guild window shows a
-- Claim button only for a tier the server already unlocked, so the
-- bot presses those buttons and sends no claim call itself. The
-- old pass sent up to 100 GuildClaimReward calls a minute and the
-- refused ones raised "That reward is not unlocked yet.", which
-- stayed on screen.
function Bot.pressGuiButton(b)
    if not b or type(getconnections) ~= "function" then return false end
    local fired = false
    for _, sig in ipairs({ b.Activated, b.MouseButton1Click, b.MouseButton1Down }) do
        local okC, conns = pcall(getconnections, sig)
        for _, c in ipairs(okC and conns or {}) do
            if pcall(function() c:Fire() end) then fired = true end
        end
    end
    return fired
end

-- The guild window: a PlayerGui child named like "guild", else the
-- first GuiObject with that name inside one.
function Bot.guildRoot(force)
    -- v166: a found window is kept while it lives; a miss is
    -- retried at most every 10 s (20 s in the self-test path is
    -- forced). The deep hunt walks only snapshot entries whose
    -- name holds "guild", not all of PlayerGui.
    local hit = Bot._guildRootHit
    if hit and hit.Parent then return hit end
    Bot._guildRootHit = nil
    if not force and os.clock() - (Bot._guildRootAt or -100) < 10 then return nil end
    Bot._guildRootAt = os.clock()
    for _, d in ipairs(playerGui:GetChildren()) do
        if tostring(d.Name or ""):lower():find("guild", 1, true) then
            Bot._guildRootHit = d
            return d
        end
    end
    for _, d in ipairs(Bot.pgFindName("guild", 5)) do
        local name = tostring(d.Name or ""):lower()
        if name == "guild" or name == "guilds" or name == "guildrewards" then
            local p = d
            for _ = 1, 4 do
                if not p or p == playerGui then break end
                if p:IsA("ScreenGui") then
                    Bot._guildRootHit = p
                    return p
                end
                p = p.Parent
            end
            if p and p ~= playerGui then
                Bot._guildRootHit = p
                return p
            end
        end
    end
    return nil
end

-- Claim buttons the window shows now. A locked tier has no button,
-- so this list is the check the old code was missing.
function Bot.guildClaimButtons()
    local out = {}
    local root = Bot.guildRoot()
    if not root then return out end
    local list = {}
    if root:IsA("GuiButton") then list[#list + 1] = root end
    for _, d in ipairs(Bot.descOfType(root, "GuiButton")) do list[#list + 1] = d end
    for _, d in ipairs(list) do
        if d:IsA("GuiButton") then
            local txt = tostring(d.Name or "")
            local okT = pcall(function() txt = txt .. " " .. tostring(d.Text or "") end)
            local label = txt:lower()
            -- v161: a hidden tab (Global) still holds live buttons,
            -- so Visible is not a filter here; only the text is.
            -- v174: "Claimed" also holds "claim"; skip it, and skip
            -- disabled buttons (Active/Interactable false), so a
            -- spent or dead Claim button is never pressed again.
            if label:find("claim", 1, true) and not label:find("claimed", 1, true) then
                local enabled = true
                pcall(function()
                    if d.Active == false or d.Interactable == false then enabled = false end
                end)
                if enabled then out[#out + 1] = d end
            end
        end
    end
    return out
end

-- Closes the game's "That reward is not unlocked yet." notice, and
-- the same shape for a guild notice. Runs after a claim pass and on
-- a slow loop, so a popup never sits on the screen.
function Bot.guildNoticeClose(quiet)
    local closed = 0
    local labels = {}
    pcall(function() labels = playerGui:GetDescendantsOfType("TextLabel") end)
    for _, d in ipairs(labels) do
        if d:IsA("TextLabel") then
            local t = tostring(d.Text or ""):lower()
            if t:find("not unlocked yet", 1, true) or t:find("guild notice", 1, true) then
                local root = d:FindFirstAncestorWhichIsA("GuiObject")
                for _ = 1, 6 do
                    if not root then break end
                    for _, b in ipairs(root:GetDescendantsOfType("GuiButton")) do
                        if b:IsA("GuiButton") then
                            local txt = (tostring(b.Name or "") .. " " .. tostring(b.Text or "")):lower()
                            if txt:find("okay", 1, true) or txt:find("ok", 1, true)
                                or txt:find("close", 1, true) or txt:match("^%s*x%s*$") then
                                if Bot.pressGuiButton(b) then closed += 1 end
                            end
                        end
                    end
                    if closed > 0 then break end
                    local up = root.Parent
                    root = (up and up:IsA("GuiObject")) and up or nil
                end
                if closed > 0 then break end
            end
        end
    end
    if closed > 0 and not quiet then log(("guild: closed %d notice popup(s)"):format(closed)) end
    return closed
end

local function guildClaimsOf(d)
    local g = (type(d) == "table" and type(d.Guild) == "table") and d.Guild or {}
    local season = type(g.Season) == "table" and g.Season.Id or nil
    local claims = (season ~= nil and type(g.Claims) == "table"
        and type(g.Claims[season]) == "table") and g.Claims[season] or {}
    return g, season, claims
end

-- v161: two ways to claim, in this order.
--   1. Press every Claim button the open window shows, and read the
--      button list again after each round: the game rebuilds the
--      reward page after a claim, so a list read once goes dead.
--   2. Walk the tiers on the remote for tracks Guild and Global. A
--      tier that is not unlocked is refused, and tiers go up, so the
--      first refusal ends that track (one refused call per track at
--      most). This needs no window, so rewards land with Guilds shut.
-- Proof for both is Guild.Claims[season]["track:n"].
function Bot.claimGuild(force)
    Bot.jobGen = Bot.gen
    if not Bot.botLive() then return 0 end
    local now = os.clock()
    if not force and (Bot.guildAt or 0) > now then return 0 end
    local d = playerData()
    if not d then
        if (Bot.guildNoDataAt or 0) < now then
            Bot.guildNoDataAt = now + 60
            if Bot.rwGuildLbl then Bot.rwGuildLbl.Text = "guild: no player data yet" end
            log("guild: skipped - no player data yet")
        end
        return 0
    end
    Bot.guildAt = now + 30
    local root = Bot.guildRoot()
    local drive = Bot.guildProgressText(root)
    local _, season, claims = guildClaimsOf(d)
    local before = 0
    for _ in pairs(claims) do before += 1 end
    local pressed = 0
    if root then
        for _ = 1, 6 do
            if not Bot.botLive() then break end
            local beforeRound = 0
            for _ in pairs(claims) do beforeRound += 1 end
            local btns = Bot.guildClaimButtons()
            local hit = 0
            for _, b in ipairs(btns) do
                if not b.Parent then break end
                if Bot.pressGuiButton(b) then
                    hit += 1
                    pressed += 1
                    task.wait(0.35)
                end
            end
            if hit == 0 then break end
            task.wait(0.5)
            d = playerData() or d
            local _, s1, c1 = guildClaimsOf(d)
            season = s1 or season
            claims = c1
            -- v174: a press must move the claim count. A button that
            -- fires but claims nothing (spent/stale) is not pressed
            -- again in this pass, so it cannot raise the notice
            -- popup six times.
            local afterRound = 0
            for _ in pairs(claims) do afterRound += 1 end
            if afterRound <= beforeRound then break end
        end
    end
    -- v170: check before sending. A tier refused by the server
    -- is remembered for this season (Bot._guildRefused) and not
    -- sent again, so the "not unlocked yet" popup stops. The
    -- walk still does not stop at a refusal (v163 gaps: ready
    -- tiers sit above refused ones), but every tier in the
    -- refused set is skipped silently. Once the refused set of
    -- a track covers every unclaimed tier up to its highest
    -- refused tier, that track sends nothing this pass; the
    -- set is touched again when claims grow, when the window
    -- drive text changes, or when a window button lands, so a
    -- tier that unlocks mid-session is still reached.
    local set = Bot.guildClaimSet(claims)
    local seasonKey = tostring(season or "?")
    -- v174: the refused set is sticky for the whole season. v170
    -- cleared it whenever the claims count or the drive text moved,
    -- and whenever a window button was pressed. An active guild or
    -- a stale "Claimed" button therefore wiped the memory every
    -- pass, and the walk resent every locked tier again and again
    -- (notice popup spam). Now only a new season clears it. A tier
    -- that unlocks later is claimed by the window Claim button
    -- pass; locked tiers are learned again on the next session load.
    if Bot._guildRefusedSeason ~= seasonKey then
        Bot._guildRefusedSeason = seasonKey
        Bot._guildRefused = { Guild = {}, Global = {} }
    end
    if type(Bot._guildRefused) ~= "table" then Bot._guildRefused = { Guild = {}, Global = {} } end
    if type(Bot._guildRefused.Guild) ~= "table" then Bot._guildRefused.Guild = {} end
    if type(Bot._guildRefused.Global) ~= "table" then Bot._guildRefused.Global = {} end
    local landed, refused, skipped = 0, 0, 0
    local walk = {}
    for _, track in ipairs({ "Guild", "Global" }) do
        local landT, sentT, skipT, firstRef = 0, 0, 0, 0
        local seen = Bot._guildRefused[track]
        for tier = 1, Bot.guildTierCount() do
            if not Bot.botLive() then break end
            if not Bot.guildTierClaimed(set, track, tier) then
                if seen[tier] then
                    skipT += 1
                else
                    fire("GuildClaimReward", track, tier)
                    sentT += 1
                    task.wait(0.3)
                    local d2 = playerData() or d
                    local _, _, c2 = guildClaimsOf(d2)
                    local s2 = Bot.guildClaimSet(c2)
                    if Bot.guildTierClaimed(s2, track, tier) then
                        set = s2
                        claims = c2
                        landT += 1
                    else
                        seen[tier] = true
                        refused += 1
                        if firstRef == 0 then firstRef = tier end
                        -- v163: no stop here. Claimed keys have gaps,
                        -- so higher tiers sit above a refused one.
                        -- v174: close the notice this refusal raised
                        -- at once, quietly, so it never sits on screen
                        -- while the walk goes on.
                        pcall(Bot.guildNoticeClose, true)
                    end
                end
            end
        end
        skipped += skipT
        landed += landT
        walk[#walk + 1] = ("%s %d landed / %d sent, %d skipped (known refused), first refused %s"):format(track, landT, sentT, skipT, firstRef > 0 and tostring(firstRef) or "none")
    end
    pcall(Bot.guildNoticeClose)
    local _, season2, claims2 = guildClaimsOf(playerData() or d)
    local after = 0
    for _ in pairs(claims2) do after += 1 end
    local sd = tostring(season2 or season or "?")
    local got = math.max(0, after - before)
    if Bot.rwGuildLbl then
        Bot.rwGuildLbl.Text = ("guild: season %s | drive %s | %d button(s) | +%d tier(s), %d in data"):format(
            sd, drive, pressed, got, after)
    end
    log(("guild: season %s | drive %s | window %s | %d claim button(s) pressed | walk [%s] | %d tier(s) landed, %d refused, %d skipped-known-refused | data after: %d (was %d)"):format(
        sd, drive, root and "open" or "closed", pressed, table.concat(walk, ", "),
        landed, refused, skipped, after, before))
    return pressed + landed
end

-- v162: callers used to pcall(Bot.claimGuild) and swallow every
-- error, so a fault inside the pass left no log line at all.
-- This wrapper logs the real error once per minute, and logs
-- the switch-off reason too, so silence is impossible.
Bot.guildLogAt = Bot.guildLogAt or 0
function Bot.guildTry()
    if not CFG.AutoGuild then
        local now = os.clock()
        if (Bot.guildLogAt or 0) < now then
            Bot.guildLogAt = now + 60
            if Bot.rwGuildLbl then Bot.rwGuildLbl.Text = "guild: Auto claim Guild rewards is OFF - turn it on in the Rewards tab" end
            log("guild: skipped - Auto claim Guild rewards is OFF (Rewards tab)")
        end
        return 0
    end
    local ok, err = pcall(Bot.claimGuild)
    if not ok then
        local now = os.clock()
        if (Bot.guildLogAt or 0) < now then
            Bot.guildLogAt = now + 60
            if Bot.rwGuildLbl then Bot.rwGuildLbl.Text = "guild: claim pass error - see log" end
            log("guild: claim pass ERROR | " .. tostring(err))
        end
        return 0
    end
    return err
end

-- Slow loop: the notice popup must not stay on the screen, even when
-- a claim did not come from this script.
task.spawn(function()
    while not dead() do
        task.wait(3)
        if Bot.running and CFG.AutoGuild then pcall(Bot.guildNoticeClose) end
    end
end)


----------------------------------------------------------------------- shops
-- v152: Shops tab. Call shapes copied from the reference spies:
--   BuyShopItem(shopId, slot, false)   - Frames.ItemShop, plural=false
--   GumShopPurchase(item)              - Frames.GumShop, e.g. "Donut"
-- Shop ids are the keys of Shared.Data.Shops, not display names, so
-- "blackmarket-shop" never matches: the real id is darkmarket-shop
-- (the reference hit this too). Stock sizes come from the wiki table
-- in the reference; a slot that does not exist is refused server side.
Bot.shop = { at = 0, why = "", ids = nil }
-- v157: Bot.shopDefs is built in the Shops tab block above.
local SHOP_DEFS = Bot.shopDefs

-- Shared.Data.Shops, read once. nil means the module is not readable.
function Bot.shopModule()
    if Bot.shop.mods ~= nil then return Bot.shop.mods or nil end
    Bot.shop.mods = false
    local ok, t = pcall(function() return require(RS.Shared.Data.Shops) end)
    if ok and type(t) == "table" then
        Bot.shop.mods = t
        return t
    end
    return nil
end

-- Slot labels: "3: Lucky Infinity" when the module names the item.
function Bot.shopSlots(id, n)
    local out = {}
    local t = Bot.shopModule()
    local shop = type(t) == "table" and t[id] or nil
    local items = type(shop) == "table" and (shop.Items or shop.Stock or shop) or nil
    for i = 1, n do
        local nm = nil
        if type(items) == "table" then
            local it = items[i]
            if type(it) == "string" then nm = it
            elseif type(it) == "table" then
                nm = it.Name or (type(it.Item) == "table" and it.Item.Name) or nil
            end
        end
        out[i] = tostring(i) .. (type(nm) == "string" and (": " .. nm) or "")
    end
    return out
end

-- "1,3,5" -> {[1]=true,[3]=true,[5]=true}. Empty means every slot.
local function pickSet(text)
    local set = {}
    for n in tostring(text or ""):gmatch("%d+") do
        local i = tonumber(n)
        if i and i > 0 and i < 200 then set[i] = true end
    end
    return set
end

function Bot.shopPicks()
    return pickSet(CFG.ShopPicks)
end

-- v154: a shop's own list wins; an empty one falls back to the
-- default list, and an empty default means every slot.
function Bot.shopPickFor(id)
    local own = type(CFG.ShopPickBy) == "table" and CFG.ShopPickBy[id] or nil
    if type(own) == "string" and own:match("%d") then return pickSet(own), true end
    return pickSet(CFG.ShopPicks), false
end

-- v154: slot count per shop. The shop data wins (number of items the
-- module lists, or the highest slot the bought table names), the wiki
-- number is the fallback. Shops do not share a stock size, so every
-- count is kept apart.
function Bot.shopStockCount(def)
    local id = type(def) == "table" and def.id or tostring(def)
    local n = 0
    local items = Bot.shopItems(id, 200)
    if type(items) == "table" then
        for i = 1, 200 do
            if items[i] ~= nil then n = i end
        end
    end
    local bought = Bot.shopBoughtSet(id)
    if bought then
        for i in pairs(bought) do if i > n then n = i end end
    end
    if n <= 0 and type(def) == "table" then n = def.stock or 0 end
    return n
end


-- Item list with price and currency when Shared.Data.Shops names them.
function Bot.shopItems(id, n)
    local t = Bot.shopModule()
    local shop = type(t) == "table" and t[id] or nil
    local items = type(shop) == "table" and (shop.Items or shop.Stock or shop) or nil
    if type(items) ~= "table" then return nil end
    local out = {}
    for i = 1, n do
        local it = items[i]
        if type(it) == "string" then it = { Name = it } end
        out[i] = type(it) == "table" and it or nil
    end
    return out
end

-- Price of one shop item: amount plus currency name, or nil, nil.
-- Shapes seen in game data: Price=n, Cost=n, Cost={Coins=n}.
function Bot.shopPrice(it)
    if type(it) ~= "table" then return nil, nil end
    local cur = it.Currency or it.CurrencyName or nil
    local amt = tonumber(it.Price) or tonumber(it.Cost) or tonumber(it.PriceAmount)
    local tbl = type(it.Cost) == "table" and it.Cost or (type(it.Price) == "table" and it.Price or nil)
    if not amt and tbl then
        for k, v in pairs(tbl) do
            if type(k) == "string" and type(v) == "number" then
                cur = cur or k
                amt = amt or v
            end
        end
    end
    return amt, (type(cur) == "string" and cur or nil)
end

-- Currency amount from player data. Plain fields first (Coins, Gems,
-- Tickets), then a Currencies table, then Powerups (Shards, elixirs).
function Bot.shopWallet(cur)
    local d = playerData()
    if type(d) ~= "table" then return nil end
    cur = tostring(cur or "Coins")
    if type(d[cur]) == "number" then return d[cur] end
    for _, tbl in ipairs({ d.Currencies, d.Balances, d.Powerups }) do
        if type(tbl) == "table" then
            if type(tbl[cur]) == "number" then return tbl[cur] end
            for k, v in pairs(tbl) do
                if type(k) == "string" and k:lower() == cur:lower() and type(v) == "number" then
                    return v
                end
            end
        end
    end
    return nil
end

-- true / false / nil (nil = price or wallet unknown, so do not skip)
function Bot.shopCanAfford(amt, cur)
    if type(amt) ~= "number" or amt <= 0 then return nil end
    local w = Bot.shopWallet(cur)
    if type(w) ~= "number" then return nil end
    return w >= amt
end

local SHOP_CURRENCIES = { "Coins", "Gems", "Tickets", "Pearls", "CandyCanes", "Candycanes" }

-- Slots the data says are bought. Reads a per-slot table under
-- Shops.<id> (or Shops.<id>.<state>): a truthy value or a number > 0
-- means bought. nil means the shape is not there, so no slot is cut.
local function slotSet(t)
    if type(t) ~= "table" then return nil end
    local set, any = {}, false
    for k, v in pairs(t) do
        local i = nil
        if type(k) == "number" then i = math.floor(k)
        elseif type(k) == "string" and k:match("^%d+$") then i = tonumber(k) end
        if i and i >= 1 and i <= 60 then
            any = true
            if v == true or (type(v) == "number" and v > 0) or type(v) == "table" then set[i] = v end
        end
    end
    return any and set or nil
end

function Bot.shopBoughtSet(id)
    local d = playerData()
    if type(d) ~= "table" then return nil end
    local src = nil
    for _, name in ipairs({ "Shops", "ShopData", "ShopStock", "ShopBought" }) do
        if type(d[name]) == "table" then src = d[name] break end
    end
    if not src then return nil end
    local out, found = {}, false
    local function take(t)
        local s = slotSet(t)
        if s then
            for i, v in pairs(s) do out[i] = v found = true end
            return true
        end
        return false
    end
    local node = src[id]
    if type(node) == "table" then
        if not take(node) then
            for _, key in ipairs({ "Bought", "Sold", "Claimed", "Stock", "Slots" }) do
                if type(node[key]) == "table" then take(node[key]) end
            end
        end
    elseif type(src) == "table" then
        for _, v in pairs(src) do
            if type(v) == "table" and v.Id == id then take(v) end
        end
    end
    return found and out or nil
end

-- Stock and wallet state for one shop, for the before/after compare.
function Bot.shopSnap(id)
    local snap = { w = {}, bought = nil }
    for _, cur in ipairs(SHOP_CURRENCIES) do
        snap.w[cur] = Bot.shopWallet(cur)
    end
    local b = Bot.shopBoughtSet(id)
    if b then
        local n = 0
        for _ in pairs(b) do n += 1 end
        snap.bought = n
    end
    return snap
end

function Bot.shopSnapDiff(a, b)
    if a.bought ~= nil and b.bought ~= nil and a.bought ~= b.bought then
        return ("stock %d -> %d"):format(a.bought, b.bought)
    end
    for cur, v in pairs(a.w) do
        local w2 = b.w[cur]
        if type(v) == "number" and type(w2) == "number" and v ~= w2 then
            return ("%s %s -> %s"):format(cur, fmtNum(v), fmtNum(w2))
        end
    end
    return nil
end

-- Buy all. BuyShopItem's 4th argument is the window's second button
-- (reference note: true = other button). Two shapes are tried once,
-- then the one that fired is used from then on.
function Bot.shopBuyAll(id)
    if Bot.shop.allShape == false then return nil end
    local shapes = {
        function() return fire("BuyShopItem", id, nil, true) end,
        function() return fire("BuyShopItem", id, 0, true) end,
    }
    if Bot.shop.allShape then
        if shapes[Bot.shop.allShape]() then return Bot.shop.allShape end
        Bot.shop.allShape = false
        return nil
    end
    for i, fn in ipairs(shapes) do
        if fn() then Bot.shop.allShape = i return i end
    end
    Bot.shop.allShape = false
    return nil
end

-- Item names for the gum shop: Shared.Data.Flavors / Shared.Data.Gum.
-- The reference fires every name and lets the server refuse owned or
-- unaffordable ones, so the list only needs to be complete.
function Bot.gumNames(mod)
    Bot.shop.gum = Bot.shop.gum or {}
    local cached = Bot.shop.gum[mod]
    if cached ~= nil then return cached or nil end
    Bot.shop.gum[mod] = false
    local ok, t = pcall(function() return require(RS.Shared.Data[mod]) end)
    if ok and type(t) == "table" then
        local out = {}
        for k, v in pairs(t) do
            if type(k) == "string" then out[#out + 1] = k
            elseif type(v) == "table" and type(v.Name) == "string" then out[#out + 1] = v.Name end
        end
        if #out > 0 then
            table.sort(out)
            Bot.shop.gum[mod] = out
            return out
        end
    end
    return nil
end

function Bot.claimShops(force)
    Bot.jobGen = Bot.gen
    if not Bot.botLive() then return 0 end
    local now = os.clock()
    if not force and (Bot.shop.at or 0) > now then return 0 end
    Bot.shop.at = now + 60
    if not CFG.AutoShops then return 0 end
    if dead() then return 0 end
    local sent, parts, via = 0, {}, {}
    for _, def in ipairs(SHOP_DEFS) do
        if CFG[def.key] then
            local picks, ownPick = Bot.shopPickFor(def.id)
            local anyPick = next(picks) ~= nil
            local slots = Bot.shopStockCount(def)
            local bought = Bot.shopBoughtSet(def.id)
            local items = Bot.shopItems(def.id, slots)
            local targets, skipBought, skipDear = {}, 0, 0
            for i = 1, slots do
                if (not anyPick) or picks[i] then
                    if bought and bought[i] then
                        skipBought += 1
                    else
                        local it = items and items[i] or nil
                        local amt, cur = Bot.shopPrice(it)
                        if Bot.shopCanAfford(amt, cur) == false then
                            skipDear += 1
                        else
                            targets[#targets + 1] = { slot = i, amt = amt, cur = cur }
                        end
                    end
                end
            end
            if #targets > 0 then
                local how, boughtAll = nil, false
                -- Buy all only when every slot is fair game: with slot
                -- picks it would buy what was not picked.
                if not anyPick then
                    local before = Bot.shopSnap(def.id)
                    if Bot.shopBuyAll(def.id) then
                        task.wait(1.0)
                        local change = Bot.shopSnapDiff(before, Bot.shopSnap(def.id))
                        if change then
                            boughtAll = true
                            sent += 1
                            how = "buy all ok (" .. change .. ")"
                        else
                            how = "buy all refused"
                        end
                    else
                        how = "buy all not available"
                    end
                end
                if not boughtAll then
                    local n = 0
                    for _, t in ipairs(targets) do
                        if not Bot.botLive() then break end
                        if Bot.shopCanAfford(t.amt, t.cur) == false then
                            skipDear += 1
                        else
                            if fire("BuyShopItem", def.id, t.slot, false) then n += 1 end
                            task.wait(0.35)
                        end
                    end
                    sent += n
                    how = (how and (how .. ", ") or "") .. ("buy once x" .. n)
                end
                via[#via + 1] = def.label .. ": " .. tostring(how)
            end
            parts[#parts + 1] = ("%s %d slot(s), %d target(s)%s%s%s"):format(
                def.label, slots, #targets,
                ownPick and " | own picks" or "",
                skipBought > 0 and (" | " .. skipBought .. " bought") or "",
                skipDear > 0 and (" | " .. skipDear .. " too dear") or "")
        end
    end
    -- Gum shop: flavors and storage, one send per item name.
    local gumParts = {}
    for _, pair in ipairs({ { "BuyGum", "Flavors", "flavors" }, { "BuyStorage", "Gum", "storage" } }) do
        if CFG[pair[1]] then
            local names = Bot.gumNames(pair[2])
            if names then
                local n = 0
                for _, name in ipairs(names) do
                    if not Bot.botLive() then break end
                    if fire("GumShopPurchase", name) then sent += 1 n += 1 end
                    task.wait(0.3)
                end
                gumParts[#gumParts + 1] = ("%s %d/%d"):format(pair[3], n, #names)
            else
                gumParts[#gumParts + 1] = pair[3] .. " no item list (Shared.Data." .. pair[2] .. " unreadable)"
            end
        end
    end
    local txt = (#parts > 0 and table.concat(parts, " | ") or "no world shop on")
        .. (#gumParts > 0 and (" | gum " .. table.concat(gumParts, " | ")) or "")
    Bot.shop.last = txt
    if Bot.shopLbl then
        Bot.shopLbl.Text = ("shops: %d send(s) this pass | %s"):format(sent, txt)
    end
    log(("shops: %d send(s) | %s"):format(sent, txt))
    if #via > 0 then log("shops: " .. table.concat(via, " ; ")) end
    return sent
end

function Bot.shopCheck()
    if dead() then return end
    local t = Bot.shopModule()
    if t then
        local ids = {}
        for k in pairs(t) do if type(k) == "string" then ids[#ids + 1] = k end end
        table.sort(ids)
        log("shop ids in Shared.Data.Shops: " .. (#ids > 0 and table.concat(ids, ", ") or "none"))
    else
        log("shop: Shared.Data.Shops not readable - ids used from the reference spies")
    end
    for cur in pairs({ Coins = true, Gems = true, Tickets = true, Pearls = true }) do
        local w = Bot.shopWallet(cur)
        log(("shop wallet %s: %s"):format(cur, w == nil and "not found in data" or fmtNum(w)))
    end
    for _, def in ipairs(SHOP_DEFS) do
        local bought = Bot.shopBoughtSet(def.id)
        local nBought = 0
        if bought then for _ in pairs(bought) do nBought += 1 end end
        local slots = Bot.shopStockCount(def)
        local items = Bot.shopItems(def.id, slots)
        local lines = {}
        for i = 1, slots do
            local it = items and items[i] or nil
            local amt, cur = Bot.shopPrice(it)
            local afford = Bot.shopCanAfford(amt, cur)
            lines[#lines + 1] = ("%d%s %s%s"):format(
                i,
                type(it) == "table" and type(it.Name) == "string" and (": " .. tostring(it.Name)) or "",
                amt and (fmtNum(amt) .. " " .. tostring(cur or "?")) or "price ?",
                bought and bought[i] and " BOUGHT" or (afford == false and " TOO DEAR" or ""))
        end
        log(("shop %s (%s): %d slot(s) | %s | %s"):format(def.label, def.id,
            slots, bought and (nBought .. " bought in data") or "no bought data",
            table.concat(lines, ", ")))
    end
    local sent = Bot.claimShops(true)
    log("shop check: " .. tostring(sent) .. " send(s)")
    setFooter("shops checked")
end

----------------------------------------------------------------------- shrines
-- v88: Shrine tab. Calls copied from the reference script (Clauded-BGSI
-- V1.1) and its spy notes (PlaceVersion 10774):
--   Bubble Shrine: InvokeServer("DonateToShrine",
--                  { Amount = n, Level = lv, Name = "Lucky", Type = "Potion" })
--   Ice Palace:    InvokeServer("DonateToIceShrine", name, lv, n)
--   Dreamer:       InvokeServer("DonateToDreamerShrine", shards). Data
--                  DreamerShrine.LastDonationTime gates 24 h.
--   Reroll:        the reference marks the remote UNKNOWN, so the bot
--                  presses the shrine panel's own Reroll button instead.
-- A shrine takes one potion donation a day, so auto waits 4 h between tries.
Bot.shrine = { at = {}, note = {}, reroll = 0 }

local SHRINE_ROMAN = { I = 1, II = 2, III = 3, IV = 4, V = 5, VI = 6, VII = 7 }

-- "Lucky V" -> "Lucky", 5. "Secret Elixir" -> "Secret Elixir", 1.
local function shrinePotion(text)
    local s = tostring(text or ""):gsub("^%s+", ""):gsub("%s+$", "")
    if s == "" then return nil end
    local name, lv = s:match("^(.-)%s+([IVX]+)$")
    if name and SHRINE_ROMAN[lv] then return name, SHRINE_ROMAN[lv] end
    return s, 1
end

local function shrineData(which)
    local d = playerData()
    if type(d) ~= "table" then return nil, nil end
    if which == "bubble" then return d, d.BubbleShrine end
    return d, d.IceShrine
end

function Bot.shrineDonate(which, manual)
    Bot.jobGen = Bot.gen
    if not manual and not Bot.botLive() then return end
    local S = Bot.shrine
    local label = (which == "bubble") and "Bubble Shrine" or "Ice Palace Shrine"
    local name, lv = shrinePotion((which == "bubble") and CFG.ShrinePotion or CFG.ShrinePotionIce)
    if not name then
        S.note[which] = "potion text empty"
        log("shrine " .. label .. ": potion text is empty - nothing sent")
        return false
    end
    local rawN = (which == "bubble") and CFG.ShrineAmount or CFG.ShrineAmountIce
    local n = math.clamp(math.floor(tonumber(rawN) or 400), 1, 400)
    if not netModule or type(netModule.InvokeServer) ~= "function" then
        S.note[which] = "no network module"
        log("shrine " .. label .. ": no network module - nothing sent")
        return false
    end
    local _, before = shrineData(which)
    local xpBefore = type(before) == "table" and tonumber(before.Experience or before.XPOffered) or nil
    local ok, err
    if which == "bubble" then
        ok, err = pcall(function()
            netModule:InvokeServer("DonateToShrine", { Amount = n, Level = lv, Name = name, Type = "Potion" })
        end)
    else
        ok, err = pcall(function()
            netModule:InvokeServer("DonateToIceShrine", name, lv, n)
        end)
    end
    if not ok then
        S.note[which] = ("send failed: %s"):format(tostring(err):sub(1, 60))
        S.at[which] = os.clock() + 600
        log(("shrine %s FAILED: %s"):format(label, tostring(err):sub(1, 120)))
        return false
    end
    S.at[which] = os.clock() + 4 * 3600
    S.note[which] = ("sent %d x %s %d"):format(n, name, lv)
    log(("shrine %s: sent %d x %s %d - reading the answer"):format(label, n, name, lv))
    task.delay(1.5, function()
        local _, after = shrineData(which)
        local xp = type(after) == "table" and tonumber(after.Experience or after.XPOffered) or nil
        if xp and (not xpBefore or xp > xpBefore) then
            S.note[which] = ("donated %d x %s %d | shrine XP %s"):format(n, name, lv, fmtNum(xp))
            log("shrine " .. S.note[which])
        else
            log(("shrine %s: no XP field changed after the send (may still be accepted)"):format(label))
        end
    end)
    return true
end

function Bot.shrineDreamer(manual)
    Bot.jobGen = Bot.gen
    if not manual and not Bot.botLive() then return end
    local S = Bot.shrine
    local d = playerData()
    if type(d) ~= "table" then return false end
    local sd = type(d.DreamerShrine) == "table" and d.DreamerShrine or nil
    local last = sd and tonumber(sd.LastDonationTime) or 0
    local left = last + 86400 - os.time()
    local want = math.clamp(math.floor(tonumber(CFG.DreamerAmount) or 1), 1, 100000)
    local have = type(d.Powerups) == "table" and tonumber(d.Powerups["Dream Shard"]) or nil
    if left > 0 and not manual then
        S.note.dreamer = ("next donation in %dh %dm"):format(left // 3600, left % 3600 // 60)
        return false
    end
    if have and have < want then
        S.note.dreamer = ("need %d Dream Shards, have %s"):format(want, fmtNum(have))
        return false
    end
    if not netModule or type(netModule.InvokeServer) ~= "function" then
        S.note.dreamer = "no network module"
        log("shrine Dreamer: no network module - nothing sent")
        return false
    end
    local ok, err = pcall(function() netModule:InvokeServer("DonateToDreamerShrine", want) end)
    if not ok then
        S.note.dreamer = ("send failed: %s"):format(tostring(err):sub(1, 60))
        S.at.dreamer = os.clock() + 600
        log("shrine Dreamer FAILED: " .. tostring(err):sub(1, 120))
        return false
    end
    S.at.dreamer = os.clock() + 60
    S.note.dreamer = ("sent %d Dream Shard(s)"):format(want)
    log("shrine Dreamer: " .. S.note.dreamer .. " - check DreamerShrine data for the new time")
    return true
end

-- No proven remote name for the reroll, so this presses the game's own
-- Reroll button in the Shrine screen. It stops when the wanted buff text
-- shows up near it.
function Bot.shrineReroll(manual)
    local S = Bot.shrine
    local want = tostring(CFG.ShrineTarget or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
    -- v166: scan only the Shrine screens (snapshot name index,
    -- climbed to their top frame), at most every 10 s unless the
    -- button was pressed by hand. Was a full PlayerGui walk with
    -- a GetFullName string build per instance every 2 s.
    if not manual and os.clock() - (S.scanAt or -100) < 10 then return false end
    S.scanAt = os.clock()
    local btn = nil
    local roots, seenRoots = {}, {}
    for _, d in ipairs(Bot.pgFindName("shrine", 5)) do
        local p, top, guard = d, nil, 0
        while p and p ~= playerGui and guard < 32 do
            guard += 1
            top = p
            p = p.Parent
        end
        if top and not seenRoots[top] then
            seenRoots[top] = true
            roots[#roots + 1] = top
        end
    end
    for _, root in ipairs(roots) do
        if dead() then break end
        for _, d in ipairs(Bot.descOfType(root, "TextLabel")) do
            if d.Visible and type(d.Text) == "string" and d.Text ~= "" then
                local tx = d.Text:gsub("<[^>]->", "")
                if want ~= "" and tx:lower():find(want, 1, true) then
                    S.note.reroll = "wanted buff shows: " .. tx:sub(1, 40)
                    if manual then log("shrine reroll: " .. S.note.reroll) end
                    return false
                end
            end
        end
        if not btn then
            for _, d in ipairs(Bot.descOfType(root, "TextButton")) do
                if d.Visible and type(d.Text) == "string"
                    and d.Text:lower():find("reroll", 1, true) and d.AbsoluteSize.X > 8 then
                    btn = d
                    break
                end
            end
        end
    end
    if not btn then
        S.note.reroll = "no Reroll button in a Shrine frame (open the Shrine screen)"
        if manual then log("shrine reroll: " .. S.note.reroll) end
        return false
    end
    local d = playerData()
    local tickets = type(d) == "table" and type(d.Powerups) == "table" and tonumber(d.Powerups["Shrine Ticket"]) or nil
    if tickets == 0 and not manual then
        S.note.reroll = "no Shrine Tickets"
        return false
    end
    local pos = btn.AbsolutePosition + btn.AbsoluteSize / 2
    local ok = pcall(function() VU:ClickButton1(pos) end)
    if not ok then
        S.note.reroll = "click failed"
        return false
    end
    S.reroll += 1
    S.note.reroll = ("pressed Reroll x%d | tickets %s"):format(S.reroll, tickets and fmtNum(tickets) or "?")
    if manual then log("shrine reroll: " .. S.note.reroll) end
    return true
end

-- Called from the main loop. Every auto is off by default.
function Bot.shrineTick()
    local now = os.clock()
    local S = Bot.shrine
    if CFG.AutoShrineBubble and now >= (S.at.bubble or 0) then pcall(Bot.shrineDonate, "bubble") end
    if CFG.AutoShrineIce and now >= (S.at.ice or 0) then pcall(Bot.shrineDonate, "ice") end
    if CFG.AutoDreamer and now >= (S.at.dreamer or 0) then
        S.at.dreamer = now + 60
        pcall(Bot.shrineDreamer)
    end
    if CFG.AutoShrineReroll and now >= (S.at.reroll or 0) then
        S.at.reroll = now + 15
        pcall(Bot.shrineReroll)
    end
    local L = Bot.shrineLbls
    if L then
        -- v166: write the labels only when the text changes; this
        -- tick runs on every main-loop pass.
        local cache = S._lblCache
        if not cache then cache = {} S._lblCache = cache end
        local texts = {
            bubble = "bubble shrine: " .. tostring(S.note.bubble or "not tried"),
            ice = "ice shrine: " .. tostring(S.note.ice or "not tried"),
            dreamer = "dreamer shrine: " .. tostring(S.note.dreamer or "not tried"),
            reroll = "reroll: " .. tostring(S.note.reroll or "not tried"),
        }
        for k, t in pairs(texts) do
            if cache[k] ~= t then
                cache[k] = t
                if L[k] then L[k].Text = t end
            end
        end
    end
end

----------------------------------------------------------------------- mastery
-- Spy proof (v82 log, 2026-12-13): the game's own Mastery Upgrade button
-- sends RemoteEvent:FireServer("UpgradeMastery", <tree>) - one string,
-- no level and no node id. The server picks the next level, charges
-- Mastery.Upgrades[tree].Levels[level + 1].Cost and writes the new level
-- into Data.MasteryLevels[tree]. The client only checks your money first.
-- So the bot sends the same call and proves it by a level going up in
-- fresh data. Mastery unlocks near Outer Space (~2,640m): while
-- Data.MasteryLevels is not a table, nothing is sent.
Bot.mastery = { at = 0, busy = false, fails = {}, buys = 0, note = "starting", spent = {} }

local MasteryDef
do
    local ok, m = pcall(function() return require(RS.Shared.Data.Mastery) end)
    if ok and type(m) == "table" then
        MasteryDef = m
        local n = 0
        if type(m.Upgrades) == "table" then for _ in pairs(m.Upgrades) do n += 1 end end
        Bot.mastery.dataNote = ("loaded | %d tree(s) in Mastery.Upgrades"):format(n)
    else
        Bot.mastery.dataNote = "NOT loaded (" .. tostring(m):sub(1, 140) .. ")"
    end
end

-- Default path from bgsi-mastery-priority.md (F2P order, 2026-12-12):
-- Pets 1-15 (equip slots, shiny, teams, map, multi egg, faster hatch),
-- Buffs 1-6 cheap coin levels, Rifts 1 (shard summoning), Shops 1-9
-- (nearly free), Buffs 7-15 QoL, Buffs 17-20 only when gems are steady.
-- v84: these are wanted NAMES, not tree keys. The real keys are read
-- from Mastery.Upgrades at runtime and the names are matched to them,
-- so a renamed tree is logged and skipped, never sent blind.
local MASTERY_WANT = {
    { "Pets", 15 },
    { "Buffs", 6 },
    { "Rifts", 1 },
    { "Shops", 9 },
    { "Buffs", 15 },
    { "Buffs", 20 },
}

-- Real tree key for a wanted name: exact match first, then a key that
-- contains the name (case-insensitive).
local function masteryTreeKey(name)
    local U = MasteryDef and MasteryDef.Upgrades
    if type(U) ~= "table" then return nil end
    local want = tostring(name):lower()
    local fuzzy = nil
    for k in pairs(U) do
        if type(k) == "string" then
            local lk = k:lower()
            if lk == want then return k end
            if not fuzzy and lk:find(want, 1, true) then fuzzy = k end
        end
    end
    return fuzzy
end

-- The plan the bot buys: wanted names mapped onto the real keys, in the
-- wanted order, merged to the highest target per tree. Empty while the
-- data module is missing.
local function masteryPlan()
    if Bot.mastery.plan then return Bot.mastery.plan end
    local out, seen = {}, {}
    for _, want in ipairs(MASTERY_WANT) do
        local key = masteryTreeKey(want[1])
        if key then
            if seen[key] then
                if want[2] > seen[key].to then seen[key].to = want[2] end
            else
                local st = { tree = key, to = want[2] }
                seen[key] = st
                out[#out + 1] = st
            end
        end
    end
    if #out > 0 then Bot.mastery.plan = out end
    return out
end

local function masteryLevel(d, tree)
    if type(d) ~= "table" or type(d.MasteryLevels) ~= "table" then return nil end
    return tonumber(d.MasteryLevels[tree]) or 0
end

-- Currencies live as plain fields on the data table (Coins, Gems,
-- Tickets, Pearls, Candycanes...). Fall back to a Currencies table if
-- a patch moves them.
local function masteryBalance(d, cur)
    if type(d) ~= "table" then return nil end
    if type(d[cur]) == "number" then return d[cur] end
    if type(d.Currencies) == "table" and type(d.Currencies[cur]) == "number" then return d.Currencies[cur] end
    return nil
end

-- Next level cost as { Currency, Amount } from the game's own data
-- module, or nil when it cannot be read (then nothing is sent - no
-- blind spending).
local function masteryCost(d, tree, level)
    if not MasteryDef or type(MasteryDef.Upgrades) ~= "table" then return nil end
    local t = MasteryDef.Upgrades[tree]
    local lvl = t and t.Levels and t.Levels[level + 1]
    local c = lvl and lvl.Cost
    if type(c) ~= "table" then return nil end
    local free = false
    if type(lvl.UnlockEarly) == "function" then
        local okE, v = pcall(lvl.UnlockEarly, d)
        if okE and v then free = true end
    end
    if free then return { Currency = "Coins", Amount = 0, Free = true } end
    return { Currency = tostring(c.Currency or c.Type or "?"), Amount = tonumber(c.Amount) or 0 }
end

local function masteryCostText(c)
    if not c then return "cost ?" end
    return ("%s %s"):format(fmtNum(c.Amount), tostring(c.Currency))
end

-- Option 3 fallback: press the frame's own "Unlock for" button, the
-- path a player uses. Opens the Mastery icon first when the frame is
-- not built yet.
local function masteryClickUnlock()
    local function clickBtn(b)
        local pos = b.AbsolutePosition + b.AbsoluteSize / 2
        local ok = pcall(function() VU:ClickButton1(pos) end)
        return ok
    end
    -- v166: one pass over the snapshot's TextButtons, not two
    -- full PlayerGui walks.
    local icon, unlockBtn, unlockTxt = nil, nil, nil
    for _, g in ipairs(Bot.pgByType("TextButton", 5)) do
        if g.Visible and g.AbsoluteSize.X > 8 then
            if not icon and g.Name == "Mastery" then icon = g end
            if not unlockBtn and type(g.Text) == "string"
                and g.Text:find("Unlock for", 1, true) then
                unlockBtn, unlockTxt = g, g.Text
            end
            if icon and unlockBtn then break end
        end
    end
    if unlockBtn and clickBtn(unlockBtn) then return unlockTxt end
    if icon and clickBtn(icon) then return "opened frame" end
    return nil
end

-- Logs the data module state, every real tree with its level and next
-- cost, and runs once from the log button, once on load, and once when
-- player data first arrives (levels need data).
function Bot.masteryLogTrees()
    log("mastery data module: " .. tostring(Bot.mastery.dataNote or "?") )
    local U = MasteryDef and MasteryDef.Upgrades
    if type(U) ~= "table" then
        log("mastery trees: none readable - no tree names, no cost, no buys")
        return
    end
    local names = {}
    for k, v in pairs(U) do
        if type(k) == "string" then
            local levels = type(v) == "table" and v.Levels or nil
            local n = 0
            if type(levels) == "table" then for _ in pairs(levels) do n += 1 end end
            names[#names + 1] = { name = k, levels = n }
        end
    end
    table.sort(names, function(a, b) return a.name < b.name end)
    local bits = {}
    for _, e in ipairs(names) do bits[#bits + 1] = ("%s(%d)"):format(e.name, e.levels) end
    log(("mastery trees: %d readable [%s]"):format(#names, table.concat(bits, ", ")))
    local plan = masteryPlan()
    local want = {}
    for _, st in ipairs(plan) do want[#want + 1] = ("%s->%d"):format(st.tree, st.to) end
    if #want > 0 then
        log("mastery plan: " .. table.concat(want, " | "))
    else
        log("mastery plan: EMPTY - no wanted name matched a real tree")
    end
    local d = playerData()
    if type(d) ~= "table" or type(d.MasteryLevels) ~= "table" then
        log("mastery levels: no data yet (locked until Outer Space)")
        return
    end
    for _, e in ipairs(names) do
        local lv = tonumber(d.MasteryLevels[e.name]) or 0
        local c = masteryCost(d, e.name, lv)
        log(("mastery tree %s: lv%d/%d | next %s"):format(e.name, lv, e.levels, masteryCostText(c)))
    end
end

-- Plan text for the log button.
function Bot.masteryPlanText()
    local d = playerData()
    local plan = masteryPlan()
    if #plan == 0 then return "none (mastery data module not readable)" end
    local parts = {}
    for _, st in ipairs(plan) do
        local lv = masteryLevel(d, st.tree)
        parts[#parts + 1] = ("%s -> %d%s"):format(st.tree, st.to, lv ~= nil and (" (now lv" .. lv .. ")") or "")
    end
    return table.concat(parts, " | ")
end

-- Status line for the panel.
function Bot.masteryStatus()
    local d = playerData()
    local M = Bot.mastery
    if type(d) ~= "table" then return "mastery: no data" end
    if type(d.MasteryLevels) ~= "table" then return "mastery: locked (unlocks at Outer Space) | data " .. tostring(Bot.mastery.dataNote or "?") end
    local plan = masteryPlan()
    if #plan == 0 then return "mastery: no plan (data module not readable) | data " .. tostring(Bot.mastery.dataNote or "?") end
    local parts = {}
    for _, st in ipairs(plan) do
        local lv = tonumber(d.MasteryLevels[st.tree]) or 0
        if lv < st.to then
            local c = masteryCost(d, st.tree, lv)
            parts[#parts + 1] = ("%s lv%d -> %d | next %s"):format(st.tree, lv, st.to, masteryCostText(c))
            break
        end
    end
    if #parts == 0 then parts[1] = "plan complete" end
    parts[#parts + 1] = ("coins %s gems %s"):format(
        fmtNum(masteryBalance(d, "Coins") or 0), fmtNum(masteryBalance(d, "Gems") or 0))
    parts[#parts + 1] = ("bought %d"):format(M.buys or 0)
    return "mastery: " .. table.concat(parts, " | ")
end

-- One buy per call. Plan order, reserve check, real send, level proof.
function Bot.masteryTick()
    Bot.jobGen = Bot.gen
    if not Bot.botLive() then return end
    local M = Bot.mastery
    local now = os.clock()
    if M.busy or now < M.at then return end
    if not CFG.Mastery then M.note = "off" return end
    local d = playerData()
    if type(d) ~= "table" then return end
    if type(d.MasteryLevels) ~= "table" then
        M.note = "locked (unlocks at Outer Space)"
        M.at = now + 30
        return
    end
    -- v84: log the real tree list, levels and next costs once, as soon
    -- as levels exist (data is not ready at script load).
    if not M.treesLogged then
        M.treesLogged = true
        pcall(Bot.masteryLogTrees)
    end
    local plan = masteryPlan()
    if #plan == 0 then
        M.note = "no plan (data module not readable)"
        M.at = now + 120
        return
    end
    local tree, level, target
    for _, st in ipairs(plan) do
        local lv = tonumber(d.MasteryLevels[st.tree]) or 0
        if lv < st.to then tree, level, target = st.tree, lv, st.to break end
    end
    if not tree then
        if M.note ~= "plan complete" then log("mastery plan complete | every step of the default path is bought") end
        M.note = "plan complete"
        M.at = now + 120
        return
    end
    local cost = masteryCost(d, tree, level)
    if not cost then
        local note = tree .. " cost unreadable - not sending"
        if M.lastNote ~= note then
            log(("mastery WAIT %s lv%d | cost unreadable (Mastery data module not loaded) - no blind buy"):format(tree, level))
            M.lastNote = note
        end
        M.note = note
        M.at = now + 60
        return
    end
    local keep = (cost.Currency == "Gems") and CFG.MasteryKeepGems or CFG.MasteryKeepCoins
    if cost.Currency == "Tickets" or cost.Currency == "Pearls" or cost.Currency == "Candycanes" then keep = 0 end
    local have = masteryBalance(d, cost.Currency)
    if have == nil or have < (cost.Amount + keep) then
        M.note = ("need %s %s (have %s, keep %s)"):format(fmtNum(cost.Amount + keep), cost.Currency, tostring(have), fmtNum(keep))
        M.at = now + 30
        return
    end
    M.busy = true
    local before = level
    M.note = "buying " .. tree
    if not Bot.botLive() then M.busy = false return end
    local sent = fire("UpgradeMastery", tree)
    if not sent then
        M.busy = false
        M.note = "send failed"
        M.at = os.clock() + 10
        log(("mastery send FAILED %s (remote missing) - retry in 10s"):format(tree))
        return
    end
    local after = nil
    for _ = 1, 8 do
        task.wait(0.4)
        if dead() then break end
        local d2 = playerData()
        after = masteryLevel(d2, tree)
        if after and after > before then break end
    end
    M.busy = false
    if after and after > before then
        M.buys = (M.buys or 0) + 1
        M.fails[tree] = 0
        M.spent[tree] = (M.spent[tree] or 0) + 1
        M.note = ("%s lv%d"):format(tree, after)
        log(("mastery PROVED %s lv%d -> lv%d | paid %s | bought %d this session"):format(
            tree, before, after, masteryCostText(cost), M.buys))
        M.at = os.clock() + 1.5
        if Bot.masteryLbl then Bot.masteryLbl.Text = Bot.masteryStatus() end
        return
    end
    M.fails[tree] = (M.fails[tree] or 0) + 1
    local n = M.fails[tree]
    M.note = ("reject %s lv%d"):format(tree, before)
    if n == 1 then
        M.at = os.clock() + 60
        log(("mastery REJECT %s | no level change after send (still lv%d, target %d, cost %s) - retry in 60s"):format(
            tree, before, target, masteryCostText(cost)))
    elseif n == 2 then
        M.at = os.clock() + 120
        local how = masteryClickUnlock()
        if how then
            local after2 = nil
            for _ = 1, 8 do
                task.wait(0.4)
                if dead() then break end
                after2 = masteryLevel(playerData(), tree)
                if after2 and after2 > before then break end
            end
            if after2 and after2 > before then
                M.buys = (M.buys or 0) + 1
                M.fails[tree] = 0
                M.note = ("%s lv%d"):format(tree, after2)
                log(("mastery PROVED %s lv%d -> lv%d via own Unlock button (%s) | remote alone was refused"):format(
                    tree, before, after2, tostring(how)))
                M.at = os.clock() + 2
                return
            end
        end
        log(("mastery REJECT %s | remote and own button both refused. Server gate. Retry in 2 min; check the frame by hand."):format(tree))
    else
        M.at = os.clock() + 300
        log(("mastery blocked %s | %d refusals. Parked 5 min."):format(tree, n))
    end
end

-- v84: log the data module state and every real tree + next cost at
-- load. The level lines need player data, so masteryTick logs them
-- again once levels exist.
pcall(Bot.masteryLogTrees)

function Bot.chestCheck()
    Bot.claimChests()
    Bot.chestLine()
    local bits = {}
    for _, c in ipairs(CHEST_WORLD) do
        local cl = chestLeft(c.name)
        bits[#bits + 1] = c.name .. (cl < 0 and " t-unknown" or (" t-" .. chestDur(cl)))
    end
    local pl = chestLeft(CHEST_PEP.name)
    bits[#bits + 1] = "Peppermint" .. (pl < 0 and " t-unknown" or (" t-" .. chestDur(pl)))
    local riftBits = {}
    local riftNow = chestRiftPresent()
    if riftNow then
        for nm in pairs(riftNow) do riftBits[#riftBits + 1] = nm end
    end
    table.sort(riftBits)
    bits[#bits + 1] = "rifts here: " .. (#riftBits > 0 and table.concat(riftBits, ", ") or "none")
    bits[#bits + 1] = "world: " .. tostring(Bot.chests.lastWorld or "unknown")
    bits[#bits + 1] = "keyLimit: " .. (CFG.KeyNoLimit and "no limit" or "set caps")
    log("CHECK CHESTS | " .. table.concat(bits, " | ") .. " | diag " .. tostring(Bot.chests.diag))
    setFooter("chests checked")
end

-- Present Rain collector (v67; retry + intercept fix v68). Markers in
-- workspace.Markers.PresentRain carry Origin/Target/Index/Scale/
-- FallDuration attrs; the game frame shows the popup from the
-- "PresentRain" event key. We read markers directly, teleport onto
-- the falling box, and send the same CollectPresentRain(id) the
-- Touched handler sends. A marker counts as done only when the send
-- fired AND the marker is gone shortly after; otherwise it retries.
Bot.rainSeen = Bot.rainSeen or {}
Bot.rainFirst = Bot.rainFirst or {}
Bot.rainTries = Bot.rainTries or {}
Bot.rainGot = Bot.rainGot or 0
local function rainFolder()
    return WS:FindFirstChild("Markers") and WS.Markers:FindFirstChild("PresentRain") or nil
end
local function rainUntilNext()
    -- v125: ask the game for its own countdown. PresentRainUtil
    -- reads the exact game clock (Shared...Math.Time.now), the
    -- same clock chestNow uses. On any failure say "unknown"
    -- instead of guessing from a possibly stale local clock.
    local ok, util = pcall(function() return require(RS.Shared.Utils.PresentRainUtil) end)
    if ok and type(util) == "table" and type(util.GetTimeUntilNextRain) == "function" then
        local ok2, v = pcall(util.GetTimeUntilNextRain, util)
        if ok2 and type(v) == "number" and v >= 0 then return v end
        local ok3, v3 = pcall(util.GetTimeUntilNextRain)
        if ok3 and type(v3) == "number" and v3 >= 0 then return v3 end
    end
    return nil
end
local function rainStatus(txt)
    pcall(function() if rainLbl then rainLbl.Text = txt end end)
end
local function rainRelease()
    pcall(function()
        if Bot.moveOwner == "rain" then Bot.moveUntil = 0 Bot.moveOwner = nil Bot.moveWhy = nil end
        Bot.moveBypass = false
    end)
end
local function rainPredicted(mk)
    local origin = mk:GetAttribute("Origin")
    local target = mk:GetAttribute("Target")
    if typeof(target) ~= "Vector3" then return nil end
    if typeof(origin) ~= "Vector3" then return target end
    local firstAt = Bot.rainFirst[mk.Name]
    local dur = tonumber(mk:GetAttribute("FallDuration")) or 3
    local n = chestNow()
    if type(firstAt) ~= "number" or type(n) ~= "number" or dur <= 0 then return target end
    local a = math.clamp((n - firstAt) / dur, 0, 1)
    return origin:Lerp(target, a)
end
local function rainBoxNear(pos)
    if typeof(pos) ~= "Vector3" then return nil, nil end
    local rendered = WS:FindFirstChild("Rendered")
    local holder = rendered and rendered:FindFirstChild("PresentRain") or nil
    if not holder then return nil, nil end
    local bestPos, bestD = nil, nil
    for _, c in ipairs(holder:GetChildren()) do
        local p = nil
        pcall(function() p = c:GetPivot().Position end)
        if p then
            local d = (p - pos).Magnitude
            if bestD == nil or d < bestD then bestPos, bestD = p, d end
        end
    end
    if bestPos and bestD and bestD <= 30 then return bestPos, bestD end
    return nil, bestD
end
local function rainTry(mk)
    -- v125: the server only pays a landed present. It checks the
    -- player is within 30 studs of the marker Target and that
    -- FallDuration seconds have passed since the client first saw
    -- the marker (server spawn time). So: wait until landed, then
    -- teleport onto the Target with goTo (the helper used by every
    -- other feature) and send CollectPresentRain once. A giftbox
    -- reward answers with ItemsReceived; that answer, not the
    -- marker leaving, is the only proof we count.
    local id = mk.Name
    -- v198: the generic CollectPickup collector may have sent this id.
    if Pickups and Pickups.sentIds and Pickups.sentIds[id] then
        Bot.rainSeen[id] = true
        return true
    end
    local tries = Bot.rainTries[id] or 1
    local target = mk:GetAttribute("Target")
    local origin = mk:GetAttribute("Origin")
    local dur = tonumber(mk:GetAttribute("FallDuration")) or 3
    if typeof(target) ~= "Vector3" then
        log(("present rain try %s #%d | no Target on marker | skip"):format(tostring(id), tries))
        return false
    end
    local now = chestNow()
    local firstAt = Bot.rainFirst[id]
    local landed = type(firstAt) ~= "number" or type(now) ~= "number" or (now - firstAt) >= dur
    log(("present rain try %s #%d | landed=%s | %s"):format(tostring(id), tries, tostring(landed),
        landed and ("target=" .. tostring(target)) or ("still falling, wait " .. math.max(0, math.ceil(dur - ((now or 0) - (firstAt or 0)))) .. "s")))
    if not landed then
        local waitN = math.clamp(dur - (now - firstAt), 0.15, 6)
        task.wait(waitN)
        if not Bot.botLive() then return false end
        if not mk.Parent then
            log(("present rain %s | marker gone while falling (expired/unloaded) | not counted"):format(tostring(id)))
            return false
        end
        landed = true
    end
    Bot.moveUntil = os.clock() + 10
    Bot.moveOwner = "rain"
    Bot.moveWhy = "present rain"
    Bot.moveBypass = true
    local beforeItems = Rw.itemsN or 0
    local okGo, goRes = pcall(goTo, target, 2)
    Bot.moveBypass = false
    local distTxt = "?"
    local hp = here()
    if hp and hp.Magnitude > 0 then
        local okD, dv = pcall(function() return (hp - target).Magnitude end)
        if okD and dv then distTxt = tostring(math.floor(dv + 0.5)) end
    end
    log(("present rain %s | teleport ok=%s | dist to target=%s studs"):format(
        tostring(id), tostring(okGo and goRes ~= nil), distTxt))
    rainRelease()
    if not Bot.botLive() then return false end
    local sent = fire("CollectPresentRain", id)
    if not sent then
        log(("present rain FAILED %s | send failed | will retry"):format(tostring(id)))
        return false
    end
    local paid = false
    for _ = 1, 6 do
        task.wait(0.4)
        if not Bot.botLive() then return false end
        if (Rw.itemsN or 0) > beforeItems then paid = true break end
    end
    if paid then
        Bot.rainSeen[id] = true
        Bot.rainFirst[id] = nil
        Bot.rainTries[id] = nil
        Bot.rainGot = (Bot.rainGot or 0) + 1
        log(("present rain collected %s | reward confirmed (ItemsReceived) | total %d"):format(tostring(id), Bot.rainGot))
        return true
    end
    local folder = rainFolder()
    local still = folder and folder:FindFirstChild(id) or nil
    if still then
        log(("present rain SENT unconfirmed %s | no reward answer, marker still there | will retry"):format(tostring(id)))
    else
        log(("present rain SENT unconfirmed %s | no reward answer, marker gone (expired?) | NOT counted"):format(tostring(id)))
    end
    return false
end
function Bot.claimPresentRain()
    Bot.jobGen = Bot.gen
    if not CFG.AutoPresentRain then
        rainStatus("present rain: off")
        return
    end
    if dead() then return end
    local folder = rainFolder()
    local untilNext = rainUntilNext()
    if untilNext ~= nil then
        local mm = math.floor(untilNext / 60)
        local ss = math.floor(untilNext % 60)
        rainStatus(("present rain: next in %02d:%02d | got %d"):format(mm, ss, Bot.rainGot or 0))
    else
        rainStatus(("present rain: next in unknown (game clock unreadable) | got %d"):format(Bot.rainGot or 0))
    end
    if not folder then return end
    local kids = folder:GetChildren()
    if #kids == 0 then
        Bot.rainSeen, Bot.rainFirst, Bot.rainTries = {}, {}, {}
        return
    end
    local liveIds = {}
    for _, mk in ipairs(kids) do liveIds[mk.Name] = true end
    for id in pairs(Bot.rainSeen) do if not liveIds[id] then Bot.rainSeen[id] = nil end end
    for id in pairs(Bot.rainFirst) do if not liveIds[id] then Bot.rainFirst[id] = nil end end
    for id in pairs(Bot.rainTries) do if not liveIds[id] then Bot.rainTries[id] = nil end end
    for _, mk in ipairs(kids) do
        if not Bot.botLive() then rainRelease() return end
        local id = mk.Name
        if not Bot.rainSeen[id] then
            if Bot.rainFirst[id] == nil then Bot.rainFirst[id] = chestNow() end
            Bot.rainTries[id] = (Bot.rainTries[id] or 0) + 1
            if Bot.rainTries[id] == 1 then
                log(("present rain marker %s | index=%s fall=%ss origin=%s target=%s"):format(
                    tostring(id), tostring(mk:GetAttribute("Index")),
                    tostring(mk:GetAttribute("FallDuration")),
                    tostring(mk:GetAttribute("Origin")), tostring(mk:GetAttribute("Target"))))
            end
            local ok, err = pcall(rainTry, mk)
            rainRelease()
            if not ok then
                log(("present rain try %s error: %s | lock released, will retry"):format(tostring(id), tostring(err):sub(1, 120)))
            end
            if dead() then rainRelease() return end
        end
    end
end

--------------------------------------------------------------------- inventory
-- Bag items (v76). Pinned from Studio source:
-- Shared.Data.Powerups marks every item with a Type. "Egg" is an
-- inventory egg, "Gift" is a box/present. Client.Gui.Frames.Inventory
-- (startAutoExclusiveEgg, startAutoMysteryBox) shows the real calls:
--   egg: FireServer("HatchPowerupEgg", <item>, min(12, count))
--        only when LocalPlayer attribute NextEggOpenAt is past.
--   box: FireServer("UseGift", <item>, min(count, 50))
--        (Constants.MaxSpawnableLimit = 50).
-- The box drops Gift models in workspace.Rendered.Gifts, named after
-- the item. A player hits a gift 8 times and the client then sends
-- ClaimGift(<gift name>) (PhysicalItem.Gift -> Collect). This bot
-- walks to each gift (the game checks 15 studs, flat) and sends
-- ClaimGift. A gift that leaves the folder is the proof; a spent
-- item count is the proof for an egg or a box.
Bot.inv = Bot.inv or { cache = nil, opened = 0, giftsGot = 0, eggsGot = 0 }

function Bot.invLists()
    Bot.inv = Bot.inv or {}
    if Bot.inv.cache then return Bot.inv.cache end
    local boxes, eggs = {}, {}
    local ok, data = pcall(function() return require(RS.Shared.Data.Powerups) end)
    if ok and type(data) == "table" then
        for name, def in pairs(data) do
            if type(name) == "string" and type(def) == "table" then
                if def.Type == "Gift" then
                    boxes[#boxes + 1] = name
                elseif def.Type == "Egg" then
                    eggs[#eggs + 1] = name
                end
            end
        end
    end
    if #boxes == 0 or #eggs == 0 then
        -- Data module unreadable in this executor: read the owned
        -- counts and split by name. Same names, weaker test.
        log("inventory: Powerups data unreadable - using name fallback")
        local d = playerData()
        if type(d) == "table" and type(d.Powerups) == "table" then
            for name in pairs(d.Powerups) do
                if type(name) == "string" then
                    local isEgg = (name:sub(-3) == "Egg")
                    local isBox = (not isEgg) and (name:find("Box", 1, true) ~= nil
                        or name:find("Crate", 1, true) ~= nil
                        or name:find("Gift", 1, true) ~= nil
                        or name:find("Present", 1, true) ~= nil)
                    if isEgg and not table.find(eggs, name) then eggs[#eggs + 1] = name end
                    if isBox and not table.find(boxes, name) then boxes[#boxes + 1] = name end
                end
            end
        end
    end
    table.sort(boxes)
    table.sort(eggs)
    Bot.inv.cache = { boxes = boxes, eggs = eggs }
    log(("inventory lists: %d box item(s), %d egg item(s)"):format(#boxes, #eggs))
    return Bot.inv.cache
end

local function invGifts()
    local rendered = WS:FindFirstChild("Rendered")
    local folder = rendered and rendered:FindFirstChild("Gifts")
    if not folder then return {} end
    return folder:GetChildren()
end

-- Gift objects, the real ones (v77). Client.Effects.PhysicalItem is
-- already required by the game client, so require here returns the
-- SAME table with the live gift list and its Hit method. A gift
-- needs 8 hits (the game's own clicks); Hit number 8 runs Collect,
-- which sends ClaimGift(model name) and destroys the model. Sending
-- ClaimGift alone does nothing (v76 log: 9 gifts stayed put).
local function invGiftAPI()
    -- false means "tried, not readable": no retry, no log spam.
    if Bot.invGiftAPI ~= nil then return Bot.invGiftAPI or nil end
    local ok, m = pcall(function() return require(RS.Client.Effects.PhysicalItem) end)
    if ok and type(m) == "table" and type(m.GetActiveGifts) == "function" then
        Bot.invGiftAPI = m
        return m
    end
    Bot.invGiftAPI = false
    log("gift claim: PhysicalItem module not readable here - click path in use")
    return nil
end

local function invGiftList()
    local api = invGiftAPI()
    local list = {}
    if not api then return list end
    local ok, m = pcall(function() return api:GetActiveGifts() end)
    if ok and type(m) == "table" then
        for model, obj in pairs(m) do
            if model and obj then
                list[#list + 1] = { model = model, obj = obj, name = tostring(model.Name) }
            end
        end
    end
    table.sort(list, function(a, b) return a.name < b.name end)
    return list
end

-- How many gifts wait on the ground. A far gift leaves
-- workspace.Rendered.Gifts (the game chunker unloads it), so the
-- folder count is wrong; the live module list is the true count.
local function invGiftCount()
    local api = invGiftAPI()
    if api then return #invGiftList() end
    return #invGifts()
end

local function invCount(name)
    local d = playerData()
    if type(d) ~= "table" or type(d.Powerups) ~= "table" then return nil end
    return tonumber(d.Powerups[name]) or 0
end

local function giftFlat(pos)
    if not pos then return nil end
    local ok, me = pcall(here)
    if not ok or not me then return nil end
    return Vector3.new(pos.X - me.X, 0, pos.Z - me.Z).Magnitude
end

-- Fallback (v77, batched v98): the module is not readable, so click
-- the gifts like a player. The game's own gift object counts a hit
-- on a mouse or touch press while the gift is in range (15 studs,
-- flat). v98 fires the 8 clicks back to back and proves every gift
-- in the pass with one shared wait, like the screen tap.
local function invClickGifts()
    Bot.jobGen = Bot.gen
    local gifts = invGifts()
    if #gifts == 0 then return 0 end
    for _, g in ipairs(gifts) do
        pcall(function() g._pos = g:GetPivot().Position end)
        g._flat = giftFlat(g._pos)
    end
    table.sort(gifts, function(a, b) return (a._flat or 1e9) < (b._flat or 1e9) end)
    local cam = WS.CurrentCamera
    local triedList = {}
    Bot.moveUntil = os.clock() + 30
    Bot.moveOwner = "inv"
    Bot.moveWhy = "gift click"
    for _, g in ipairs(gifts) do
        if dead() then break end
        if #triedList >= 50 then break end
        if g._pos then
            if g._flat and g._flat > 10 then goTo(g._pos, 2) task.wait(0.2) end
            pcall(function() g._pos = g:GetPivot().Position end)
            local at = nil
            pcall(function()
                local v = cam:WorldToViewportPoint(g._pos)
                at = Vector2.new(v.X, v.Y)
            end)
            if not at then
                at = Vector2.new(cam.ViewportSize.X * 0.5, cam.ViewportSize.Y * 0.5)
            end
            if not Bot.botLive() then break end
            local clicks = 0
            for _ = 1, 8 do
                if dead() then break end
                if not Bot.botLive() then break end
                local ok = pcall(function()
                    VU:CaptureController()
                    VU:ClickButton1(at)
                end)
                if ok then clicks += 1 end
            end
            triedList[#triedList + 1] = { g = g, clicks = clicks }
        end
    end
    local got = 0
    if #triedList > 0 then
        log(("gift tap (click path): sent 8 clicks to %d gift(s) back to back"):format(#triedList))
        local left = {}
        for _, t in ipairs(triedList) do left[t.g] = t end
        local t0 = os.clock()
        while os.clock() - t0 < 2.5 and next(left) ~= nil do
            task.wait(0.1)
            for g, t in pairs(left) do
                if not g.Parent then
                    left[g] = nil
                    got += 1
                    log(("gift claimed %s | left the folder (proof)"):format(g.Name))
                end
            end
        end
        for _, t in pairs(left) do
            log(("gift %s REJECT | clicks did not remove it"):format(t.g.Name))
        end
    end
    if Bot.moveOwner == "inv" then Bot.moveUntil = 0 Bot.moveOwner = nil end
    Bot.inv.giftsGot = (Bot.inv.giftsGot or 0) + got
    return got
end

-- Claim what the boxes dropped, through the game's own Hit path.
-- v98 batch: 8 hits per gift, back to back across every gift in
-- reach, like a screen tap. Near gifts go first; far gifts get one
-- walk per cluster. With "Gift taps need no walk" on, far gifts are
-- hit first and walked to only if they stay. A gift that leaves
-- the live list is the proof.
function Bot.invClaimGifts()
    Bot.jobGen = Bot.gen
    local api = invGiftAPI()
    if not api then return invClickGifts() end
    if #invGiftList() == 0 then return 0 end
    local got = 0
    local anywhereTried = {}
    Bot.moveUntil = os.clock() + 30
    Bot.moveOwner = "inv"
    Bot.moveWhy = "gift hit"
    for round = 1, 6 do
        if dead() then break end
        if not Bot.botLive() then break end
        local gifts = invGiftList()
        if #gifts == 0 then break end
        for _, g in ipairs(gifts) do
            pcall(function() g.pos = g.model:GetPivot().Position end)
            g.flat = giftFlat(g.pos)
        end
        table.sort(gifts, function(a, b) return (a.flat or 1e9) < (b.flat or 1e9) end)
        local target = {}
        for _, g in ipairs(gifts) do
            if not g.flat or g.flat <= 12 then target[#target + 1] = g end
        end
        if #target == 0 then
            if CFG.GiftAnywhere and not anywhereTried[gifts[1].model] then
                target = gifts
                for _, g in ipairs(target) do anywhereTried[g.model] = true end
            else
                if gifts[1].pos then goTo(gifts[1].pos, 2) task.wait(0.2) end
                for _, g in ipairs(gifts) do g.flat = giftFlat(g.pos) end
                table.sort(gifts, function(a, b) return (a.flat or 1e9) < (b.flat or 1e9) end)
                for _, g in ipairs(gifts) do
                    if not g.flat or g.flat <= 12 then target[#target + 1] = g end
                end
                if #target == 0 then target = { gifts[1] } end
            end
        end
        -- Batch hits, like the screen tap: 8 hits per gift, back to
        -- back, no waits between hits or gifts.
        local sent = 0
        for _, g in ipairs(target) do
            if dead() then break end
            if not Bot.botLive() then break end
            local hits = 0
            for _ = 1, 8 do
                local ok = pcall(function() g.obj:Hit() end)
                if ok then hits += 1 end
            end
            g.hits = hits
            sent += hits
        end
        log(("gift tap: sent 8 hits to %d gift(s) back to back | %d hits ok | round %d"):format(#target, sent, round))
        -- One shared proof wait for the whole batch. Hit 8 runs
        -- Collect: ClaimGift, then the model is destroyed, so it
        -- leaves the live list.
        local left = {}
        for _, g in ipairs(target) do left[g.model] = g end
        local t0 = os.clock()
        while os.clock() - t0 < 2.5 and next(left) ~= nil do
            task.wait(0.1)
            local okL, live = pcall(function() return api:GetActiveGifts() end)
            if okL and type(live) == "table" then
                for m, g in pairs(left) do
                    if live[m] == nil then
                        left[m] = nil
                        got += 1
                        log(("gift claimed %s | left the live list (proof)"):format(g.name))
                    end
                end
            else
                for m, g in pairs(left) do
                    if not m.Parent then
                        left[m] = nil
                        got += 1
                        log(("gift claimed %s | left the live list (proof)"):format(g.name))
                    end
                end
            end
        end
        for _, g in pairs(left) do
            log(("gift %s REJECT | still in the live list after %d hit(s)"):format(g.name, g.hits or 0))
        end
    end
    if Bot.moveOwner == "inv" then Bot.moveUntil = 0 Bot.moveOwner = nil end
    Bot.inv.giftsGot = (Bot.inv.giftsGot or 0) + got
    return got
end

-- Open one box: the first box item with a count above zero. Send is
-- the game's own call, min(count, 50). Proof: a gift lands in the
-- folder, or the item count drops.
function Bot.invOpenBox()
    Bot.jobGen = Bot.gen
    local list = Bot.invLists().boxes
    for _, name in ipairs(list) do
        if not Bot.botLive() then return false end
        local n = invCount(name)
        if type(n) == "number" and n > 0 then
            local count = math.min(n, 50)
            local before = invGiftCount()
            local sent = fire("UseGift", name, count)
            log(("box open %s | have=%d send=%d | fireOk=%s"):format(name, n, count, tostring(sent)))
            if not sent then return false end
            local made = 0
            for _ = 1, 25 do
                task.wait(0.15)
                local nowN = invGiftCount()
                if nowN > before then made = nowN - before break end
            end
            local left = invCount(name)
            if made > 0 or (type(left) == "number" and left < n) then
                Bot.inv.opened = (Bot.inv.opened or 0) + math.max(1, n - (left or n))
                log(("box opened %s | gifts now=%d | items now=%s (proof)"):format(
                    name, invGiftCount(), tostring(left)))
                return true
            end
            log(("box open %s REJECT | no gift, no item spent | items still %s"):format(name, tostring(left)))
            return false
        end
    end
    return false
end

-- Open one inventory egg. The game sends min(12, count) and gates on
-- NextEggOpenAt, exactly what hatchReady() reads.
function Bot.invOpenEgg()
    Bot.jobGen = Bot.gen
    if not hatchReady() then return false end
    local list = Bot.invLists().eggs
    for _, name in ipairs(list) do
        if not Bot.botLive() then return false end
        local n = invCount(name)
        if type(n) == "number" and n > 0 then
            local count = math.min(n, 12)
            local sent = fire("HatchPowerupEgg", name, count)
            log(("egg item %s | have=%d send=%d | fireOk=%s"):format(name, n, count, tostring(sent)))
            if not sent then return false end
            local after = nil
            for _ = 1, 30 do
                task.wait(0.2)
                local nowN = invCount(name)
                if type(nowN) == "number" and nowN < n then after = nowN break end
            end
            if after then
                Bot.inv.eggsGot = (Bot.inv.eggsGot or 0) + 1
                log(("egg item opened %s | count %d -> %d (proof)"):format(name, n, after))
                return true
            end
            log(("egg item %s REJECT | count still %s"):format(name, tostring(n)))
            return false
        end
    end
    return false
end


-- Fragments (v111). The send is spy-confirmed:
-- RemoteEvent(UseFragment, <shortName>, 1), e.g. Green, 1.
-- Names and counts: Shared.Data.Powerups names the items; the
-- counts live in LocalData.Powerups, read only here.
local FRAG_NAMES = {
    { Name = "Blue Fragment", Short = "Blue" },
    { Name = "Green Fragment", Short = "Green" },
    { Name = "Purple Fragment", Short = "Purple" },
    { Name = "Rainbow Fragment", Short = "Rainbow" },
}
function Bot.fragmentCounts()
    local out = {}
    for _, f in ipairs(FRAG_NAMES) do
        out[f.Short] = invCount(f.Name) or 0
    end
    return out
end
-- Use up to 5 fragments of each kind with a count above zero.
-- One send, then a short proof wait: the count must drop by 1.
-- A send with no count drop is logged REJECT, never counted.
function Bot.useFragments()
    Bot.jobGen = Bot.gen
    local used = 0
    for _, f in ipairs(FRAG_NAMES) do
        for _ = 1, 5 do
            if dead() then break end
            if not Bot.botLive() and not Bot.running_now(Bot.jobGen) then
                -- captured run ended: stop this batch
            end
            if not (Bot.running and Bot.jobGen == Bot.gen) then break end
            if not CFG.AutoFragments then break end
            local n = invCount(f.Name) or 0
            if n <= 0 then break end
            local sent = fire("UseFragment", f.Short, 1)
            log(("fragment use %s | have=%d send=%d | fireOk=%s"):format(f.Name, n, 1, tostring(sent)))
            if not sent then break end
            local after, t0 = nil, os.clock()
            while os.clock() - t0 < 1.2 do
                task.wait(0.2)
                local nowN = invCount(f.Name) or 0
                if nowN < n then after = nowN break end
            end
            if after then
                Bot.inv.fragsUsed = (Bot.inv.fragsUsed or 0) + 1
                used += 1
                log(("fragment used %s | count %d -> %d (proof)"):format(f.Name, n, after))
            else
                log(("fragment use %s REJECT | count still %s"):format(f.Name, tostring(invCount(f.Name))))
                break
            end
        end
    end
    return used
end

-- Potions (v117, from reference Clauded V1.1). Send: UsePotion(name,
-- level, amount), e.g. ("Mythic", 5, 125). Display names carry the
-- level in roman numerals for tiered potions; elixirs are level 1.
-- Counts live in LocalData.Powerups under the display name. Each
-- drink is proved by the count drop; no drop = UNCONFIRMED, not counted.
Bot.POTION_NAMES = {}
Bot.POTION_BYNAME = {}
do
    local ROMAN = { "I", "II", "III", "IV", "V", "VI", "VII" }
    local TIERED = { "Lucky", "Mythic", "Speed", "Coins", "Tickets" }
    local ELIXIRS = { "Secret Elixir", "Infinity Elixir", "Ultra Infinity Elixir", "Sinister Elixir", "Aurora Elixir",
        "Egg Elixir", "Leaf Elixir", "Star Elixir", "Super Legendary Elixir", "Super Infinity Elixir", "Super XL Elixir",
        "Super Secret Elixir", "Festive Elixir I", "Festive Elixir II", "Festive Elixir III", "Festive Elixir IV",
        "Festive Infinity Elixir" }
    for _, n in ipairs(TIERED) do
        for lv = 7, 1, -1 do
            local d = n .. " " .. ROMAN[lv]
            Bot.POTION_NAMES[#Bot.POTION_NAMES + 1] = d
            Bot.POTION_BYNAME[d] = { n, lv }
        end
    end
    for _, n in ipairs(ELIXIRS) do
        Bot.POTION_NAMES[#Bot.POTION_NAMES + 1] = n
        Bot.POTION_BYNAME[n] = { n, 1 }
    end
end

Bot.POTION_ROMAN = Bot.POTION_ROMAN or { I = 1, II = 2, III = 3, IV = 4, V = 5, VI = 6, VII = 7 }
Bot.potionParse = function(text)
    local t = tostring(text or ""):gsub("^%s+", ""):gsub("%s+$", "")
    if t == "" then return nil end
    local hit = Bot.POTION_BYNAME[t]
    if hit then return hit[1], hit[2] end
    local name, lv = t:match("^(.-)%s+([IVX]+)$")
    if name and Bot.POTION_ROMAN[lv] then return name, Bot.POTION_ROMAN[lv] end
    return t, 1
end

Bot.potionNextAt = 0
Bot.potionState = Bot.potionState or { drank = 0, types = 0, lastAt = 0 }

function Bot.potionLine()
    local d = playerData()
    local picked, owned = 0, 0
    local parts = {}
    if type(d) == "table" and type(d.Powerups) == "table" and Bot.POTION_NAMES then
        for _, disp in ipairs(Bot.POTION_NAMES) do
            if CFG.Potions and CFG.Potions[disp] then picked += 1 end
            local n = tonumber(d.Powerups[disp]) or 0
            if n > 0 then owned += n end
        end
    end
    return ("owned picked total: %d | drank %d of %d type(s)"):format(owned, Bot.potionState.drank or 0, Bot.potionState.types or 0)
end

function Bot.potionCheck()
    local txt = Bot.potionLine()
    -- Read-only: counts only, never sends.
    log("CHECK POTIONS | " .. txt)
    setFooter("potions checked")
    return txt
end

-- Drink CFG.PotionAmount of each picked potion (capped by the owned
-- count). manual=true (DRINK NOW) runs while stopped; auto runs only
-- while Bot.running and CFG.AutoPotions is ON.
Bot.drinkPotions = function(manual)
    Bot.jobGen = Bot.gen
    if not manual and not Bot.botLive() then return 0 end
    if not manual and not CFG.AutoPotions then return 0 end
    if not Bot.POTION_NAMES then return 0 end
    local amount = math.clamp(math.floor(tonumber(CFG.PotionAmount) or 1), 1, 1000)
    local total, types = 0, 0
    for _, disp in ipairs(Bot.POTION_NAMES) do
        if dead() then break end
        if not manual and not Bot.botLive() then break end
        if manual and dead() then break end
        if CFG.Potions and CFG.Potions[disp] then
            local have = invCount(disp) or 0
            if have > 0 then
                local sendN = math.min(amount, have)
                local name, lv = Bot.potionParse(disp)
                if name then
                    types += 1
                    local sent = fire("UsePotion", name, lv, sendN)
                    log(("potion use %s | have=%d send=%d | name=%s lv=%s fireOk=%s"):format(disp, have, sendN, tostring(name), tostring(lv), tostring(sent)))
                    if sent then
                        local after, t0 = nil, os.clock()
                        while os.clock() - t0 < 1.5 do
                            task.wait(0.3)
                            if dead() then break end
                            local nowN = invCount(disp) or 0
                            if nowN < have then after = nowN break end
                        end
                        if after ~= nil then
                            local used = have - after
                            total += used
                            log(("potion drank %s | count %d -> %d (proof)"):format(disp, have, after))
                        else
                            log(("potion %s UNCONFIRMED | no count change in 1.5s | count still %s | not resent"):format(disp, tostring(invCount(disp))))
                        end
                    end
                    if not manual and not Bot.botLive() then break end
                    task.wait(0.4)
                end
            end
        end
    end
    if types > 0 then
        Bot.potionState.drank = (Bot.potionState.drank or 0) + total
        Bot.potionState.types = types
        Bot.potionState.lastAt = os.clock()
        log(("potions drank total %d of %d picked type(s) | amount each %d"):format(total, types, amount))
    else
        log("potions: pick at least one potion with count > 0")
    end
    Bot.potionNextAt = os.clock() + (math.clamp(math.floor(tonumber(CFG.PotionEveryMin) or 120), 1, 1440) * 60)
    return total
end

function Bot.potionTick()
    Bot.jobGen = Bot.gen
    if not Bot.botLive() then return end
    if not CFG.AutoPotions then return end
    if os.clock() < (Bot.potionNextAt or 0) then return end
    pcall(Bot.drinkPotions, false)
end

-- POTION_NAMES is filled above, after the Potions tab was built.
-- Rebuild the pick rows now that the list exists.
if Bot._potionRebuildRows then pcall(Bot._potionRebuildRows) end

function Bot.invLine()
    -- v158: the label asked for this on every pass and each call
    -- built the same strings again. Keep the text for one second.
    local nowI = os.clock()
    if Bot._invLineTxt and nowI - (Bot._invLineAt or 0) < 1 then return Bot._invLineTxt end
    local lists = Bot.invLists()
    local d = playerData()
    local rows = {
        ("boxes: %s | box items owned: %d"):format(CFG.AutoBoxes and "ON" or "OFF", 0),
        ("eggs: %s | egg items owned: %d"):format(CFG.AutoEggItems and "ON" or "OFF", 0),
        ("opened %d box(es) | gifts claimed %d | egg batches %d"):format(
            Bot.inv.opened or 0, Bot.inv.giftsGot or 0, Bot.inv.eggsGot or 0),
        ("fragments: %s | used %d"):format(CFG.AutoFragments and "ON" or "OFF", Bot.inv.fragsUsed or 0),
        ("gifts on the ground: %d"):format(invGiftCount()),
    }
    local bOwned, eOwned = 0, 0
    if type(d) == "table" and type(d.Powerups) == "table" then
        for _, name in ipairs(lists.boxes) do
            local n = tonumber(d.Powerups[name]) or 0
            if n > 0 then bOwned = bOwned + n end
        end
        for _, name in ipairs(lists.eggs) do
            local n = tonumber(d.Powerups[name]) or 0
            if n > 0 then eOwned = eOwned + n end
        end
    end
    rows[1] = ("boxes: %s | box items owned: %d"):format(CFG.AutoBoxes and "ON" or "OFF", bOwned)
    rows[2] = ("eggs: %s | egg items owned: %d"):format(CFG.AutoEggItems and "ON" or "OFF", eOwned)
    if type(d) == "table" and type(d.Powerups) == "table" then
        local fc = Bot.fragmentCounts()
        rows[4] = ("fragments: %s | Blue %d Green %d Purple %d Rainbow %d | used %d"):format(
            CFG.AutoFragments and "ON" or "OFF", fc.Blue or 0, fc.Green or 0, fc.Purple or 0, fc.Rainbow or 0,
            Bot.inv.fragsUsed or 0)
    end
    local outI = table.concat(rows, "\n")
    Bot._invLineTxt, Bot._invLineAt = outI, os.clock()
    return outI
end

function Bot.openInventory()
    Bot.jobGen = Bot.gen
    local did = false
    if not Bot.botLive() then return false end
    if CFG.AutoBoxes then
        if Bot.invClaimGifts() > 0 then did = true end
        if not Bot.botLive() then
            pcall(function() if invLbl then invLbl.Text = Bot.invLine() end end)
            return did
        end
        if invGiftCount() == 0 and Bot.invOpenBox() then did = true end
    end
    if not Bot.botLive() then
        pcall(function() if invLbl then invLbl.Text = Bot.invLine() end end)
        return did
    end
    if CFG.AutoEggItems and Bot.invOpenEgg() then did = true end
    if not Bot.botLive() then
        pcall(function() if invLbl then invLbl.Text = Bot.invLine() end end)
        return did
    end
    if CFG.AutoFragments and Bot.useFragments() > 0 then did = true end
    pcall(function() if invLbl then invLbl.Text = Bot.invLine() end end)
    return did
end

function Bot.invCheck()
    -- Read-only. This must never open, use, or spend any item.
    Bot.inv.cache = nil
    local txt = Bot.invLine()
    if invLbl then invLbl.Text = txt end
    log("CHECK INVENTORY | " .. txt:gsub("\n", " | "))
    setFooter("inventory checked")
end

function Bot.claimLoopStart(name, tokenAttr, fn, waitS)
    local state = { stamp = 0, token = nil, running = false, workerId = 0 }
    local function startInner()
        state.workerId += 1
        local wid = state.workerId
        state.token = tostring(os.clock() * 1000) .. ":" .. tostring(math.random(100000, 999999))
        pcall(function() LP:SetAttribute(tokenAttr, state.token) end)
        state.running = true
        task.spawn(function()
            local okRun, errRun = pcall(function()
                while true do
                    if dead() then break end
                    if wid ~= state.workerId then break end
                    local okAttr, cur = pcall(function() return LP:GetAttribute(tokenAttr) end)
                    if okAttr and cur ~= state.token then break end
                    state.stamp = os.clock()
                    if Bot.running and (CFG.AutoPrizes or CFG.AutoPass or CFG.AutoChests or CFG.AutoPresentRain
                        or CFG.AutoBoxes or CFG.AutoEggItems or CFG.AutoFragments or CFG.AutoPotions
                        or CFG.AutoPickups or CFG.AutoIceShards or CFG.AutoShops
                        or CFG.AutoDice or CFG.AutoDarts or CFG.AutoClaw
                        or CFG.AutoCart or CFG.AutoMatch or CFG.AutoObby or CFG.AutoTeams) then
                        local ok, err = pcall(fn)
                        if not ok then log(name .. " loop error: " .. tostring(err)) end
                        -- Lock safety (v62): only the chest pass clears, only its own lock.
                        pcall(function() if fn == Bot.claimChests and Bot.moveOwner == "chest" then Bot.moveUntil = 0 Bot.moveOwner = nil end if Bot.moveBypass then Bot.moveBypass = false end end)
                    end
                    state.stamp = os.clock()
                    task.wait(waitS)
                end
            end)
            if wid == state.workerId then state.running = false end
            if not okRun and not dead() and wid == state.workerId then
                log(name .. " loop died: " .. tostring(errRun) .. " - watcher will restart")
            end
        end)
    end
    startInner()
    task.spawn(function()
        while true do
            task.wait(8)
            if dead() then break end
            -- A newer load owns the token: stop watching, never revive.
            local okRun, cur = pcall(function() return LP:GetAttribute("YeonRun") end)
            if okRun and cur ~= runToken then break end
            local stale = (not state.running) or (os.clock() - state.stamp > 60)
            if stale then
                log(name .. " loop stalled - restarted (heartbeat was stale)")
                startInner()
            end
        end
    end)
    return state
end
end
__tail()

-- Prize claims are remote-only and need no position, so they run on
-- their own loop, independent of the main tick (which onboarding can
-- own for minutes). The fn gate above uses either toggle because the
-- starter is shared; each fn self-checks its own toggle.
Bot.claimLoopStart("prize", "YeonPrizeLoop", claimPrizes, 3)
Bot.claimLoopStart("pass", "YeonPassLoop", Bot.claimPass, 4)
Bot.claimLoopStart("chest", "YeonChestLoop", Bot.claimChests, 5)
-- v193: auto obby on its own 2 s loop; one run holds the pass ~16 s.
Bot.claimLoopStart("obby", "YeonObbyLoop", Bot.obbyTick, 2)
-- v194: pet team loop (EquipTeam) on its own 2 s loop.
Bot.claimLoopStart("teams", "YeonTeamLoop", Bot.teamTick, 2)
Bot.claimLoopStart("rain", "YeonRainLoop", Bot.claimPresentRain, 2)
Bot.claimLoopStart("inventory", "YeonInvLoop", Bot.openInventory, 2)
Bot.claimLoopStart("potions", "YeonPotionLoop", Bot.potionTick, 5)
-- v152: shop pass, one send per slot with a 0.35 s gap, so a full
-- pass of every shop is under a minute of sending.
Bot.claimLoopStart("shop", "YeonShopLoop", Bot.claimShops, 4)
-- v156: minigames and the dice roll. miniTick self-checks every
-- toggle, and the roll has its own 2.5 s gate inside.
Bot.claimLoopStart("mini", "YeonMiniLoop", Bot.miniTick, 5)
-- v180: auto fish runs on its own 1 s loop, also when the bot is
-- stopped, so it can switch the game module off again.
task.spawn(function()
    while true do
        if dead() then break end
        pcall(Bot.fishTick)
        task.wait(1)
    end
end)
-- v194: Teams tab readout refresh (read-only), every 5 s.
task.spawn(function()
    while true do
        if dead() then break end
        pcall(Bot.teamRefresh)
        task.wait(5)
    end
end)
-- v129: pickups collect on an own fast loop, like Clauded
-- (0.25 s). The main tick cannot be trusted with this: it
-- returns early in onboarding and during a chest walk
-- (move lock), so this loop is the only collector now.
-- Bot.collectPickups self-checks both toggles and the
-- Bot.botLive() STOP gate, so no second gate is needed here.
Bot.claimLoopStart("pickups", "YeonPickLoop", Bot.collectPickups, 0.25)
-- v127: the Pass panel refreshes itself every 3s, also while the
-- main tick is busy (onboarding, gifts, a chest walk), so CHECK
-- PASS NOW is not needed just to see the numbers move.
task.spawn(function()
    while not dead() do
        task.wait(3)
        -- v135: visible Pass tab only. Hidden now means
        -- no work; opening the tab refreshes at once.
        if not dead() and Bot.running and Bot.passPageSeen and Bot.passPageSeen() then pcall(passLine) end
    end
end)
end)
if not _yeonOk then YBanner.show("YEON LOAD ERROR v" .. tostring(_yeonVer), tostring(_yeonErr)) end
