-- Author: Vithrax
-- contains mostly basic function shortcuts and code shorteners

-- initial global variables declaration
vBot = {} -- global namespace for bot variables
vBot.BotServerMembers = {}
vBot.standTime = now
vBot.isUsingPotion = false
vBot.isUsing = false
vBot.customCooldowns = {}

-- Optional spell coordination. The client loader may discard return values.
-- Resolve a module from its explicit publication when this happens.
Lancelloth = Lancelloth or {}
Lancelloth.loadErrors = Lancelloth.loadErrors or {}
local function lbLoadModule(path, key, method)
    local ok, value = pcall(dofile, path)
    if not ok then return nil, tostring(value) end
    local mod = type(value) == "table" and value or Lancelloth[key]
    if type(mod) ~= "table" or type(mod[method]) ~= "function" then
        return nil, path .. ": module not published (" .. key .. "." .. method .. ")"
    end
    return mod
end

-- Optional spell coordination. Missing module keeps the original client flow.
do
    local mod, loadError = lbLoadModule("/vBot/spell_registry.lua", "spellRegistry", "new")
    if mod then
        Lancelloth = Lancelloth or {}
        local registry = mod.new(storage)
        local arbitrationModule,arbitrationError=lbLoadModule("/vBot/spell_arbitration.lua","spellArbitration","new")
        local arbitration=arbitrationModule and arbitrationModule.new()
        if not arbitration then warn("Spell arbitration fallback: "..tostring(arbitrationError)) end
        local API = {}
        local function sync()
            if not player or (g_game.isOnline and not g_game.isOnline()) then
                registry.sync(nil, now)
                if arbitration then arbitration.sync(nil,now) end
                return false
            end
            local character = player:getName()
            local world
            if type(g_game.getWorldName) == "function" then
                local success, value = pcall(g_game.getWorldName)
                if success and type(value) == "string" and value:match("%S") then world = value end
            end
            if type(character) ~= "string" then return false end
            local scope=tostring(world or "")..":"..character
            if arbitration then arbitration.sync(scope,now) end
            return registry.sync(scope, now, world, character)
        end
        function API.configure(spell, metadata)
            if not sync() then return false, "offline" end
            return registry.configure(spell, metadata)
        end
        function API.get(spell)
            if not sync() then return nil, "offline" end
            return registry.get(spell)
        end
        -- Read-only metadata resolution. Never used to authorize live casts.
        function API.resolve(spell, unit)
            if not sync() then return nil, "offline" end
            if type(mod.resolve) ~= "function" then return nil, "spell resolver unavailable" end
            local manual, err = registry.get(spell)
            if not manual and err == "world and character required" then manual = {} end
            if not manual then return nil, err end
            local learned, evidence
            local analyzer = Lancelloth.ComboAnalyzer
            if analyzer and type(analyzer.get) == "function" then
                local ok, m, e = pcall(analyzer.get, spell)
                if not ok then return nil, "analyzer evidence unavailable: " .. tostring(m) end
                learned, evidence = m, e
            end
            return mod.resolve(manual, learned, evidence, unit or "absolute")
        end
        function API.setSharedGap(ms)
            if not sync() then return false, "offline" end
            return registry.setSharedGap(ms)
        end
        function API.setPriorityEnabled(value)
            if not arbitration then return false,"arbitration unavailable" end
            arbitration.setEnabled(value);return true
        end
        local deferredSources = {combo=true, combo_up=true, buff=true, friend_healer=true, anti_paralyze=true, manashield=true, ndbo_special=true,pet_summon=true}
        function API.canAttempt(spell, source)
            if not sync() then return false, "offline" end
            local percent
            if type(manapercent)=="function" then
                local ok,value=pcall(manapercent)
                if ok then percent=value end
            end
            local allowed, reason = registry.canAttempt(spell, now, mana(), percent)
            if not allowed then return false, reason end
            -- Arbitration is independent of sharedGap. Preview is read-only and
            -- queries the registry without a deferred source to avoid recursion.
            if arbitration and arbitration.isEnabled() then
                local R=Lancelloth.Recovery
                return arbitration.canAttempt(spell,source,R and R.hasDispatchableSpell)
            end
            -- Preserve the original optional coordination if the new policy is disabled.
            if deferredSources[source] and registry.getSharedGap and registry.getSharedGap() > 0 then
                local recovery = Lancelloth.Recovery
                if recovery and type(recovery.hasEligibleSpell) == "function" then
                    local ok, pending = pcall(recovery.hasEligibleSpell)
                    if not ok then return false, "recovery_preview_failed" end
                    if pending then return false, "recovery_priority" end
                end
            end
            return true
        end
        function API.tryCast(spell, source, targetName)
            local allowed, reason = API.canAttempt(spell, source)
            if not allowed then return false, reason end
            local payload = spell
            if targetName ~= nil then
                if type(targetName) ~= "string" or not targetName:match("%S") or targetName:find('[%c"]') then
                    return false, "invalid target name"
                end
                payload = spell .. ' "' .. targetName
            end
            if arbitration then arbitration.reserve(spell,source) end
            local analyzer = Lancelloth.ComboAnalyzer
            if analyzer then pcall(analyzer.attempt, spell, source) end
            local sent, result = pcall(say, payload)
            local dispatched = sent and result ~= false
            if analyzer and not dispatched then pcall(analyzer.invalidate) end
            registry.record(spell, now, source, dispatched)
            if not dispatched then return false, "dispatch_failed" end
            return true
        end
        function API.stats()
            sync()
            return registry.stats()
        end
        function API.plan(entries, options)
            if not sync() then return nil, "offline" end
            local metadata = {}
            if type(entries) ~= "table" then return nil, "invalid entries" end
            for _, entry in ipairs(entries) do
                if type(entry) == "table" and type(entry.spellz) == "string" then
                    local key = entry.spellz:match("^%s*(.-)%s*$"):lower()
                    local unit = type(options) == "table" and options.manaUnit or "absolute"
                    local meta, err = API.resolve(entry.spellz, unit)
                    if not meta then return nil, err end
                    metadata[key] = meta
                end
            end
            return mod.plan(entries, options, metadata)
        end
        Lancelloth.Spells = API
        onTalk(function(name, level, mode, text)
            if player and name == player:getName() and type(text) == "string" and sync() then
                registry.observeEcho(text, now)
            end
        end)
        Lancelloth.loadErrors.Spells = nil
    else
        Lancelloth.Spells = nil
        Lancelloth.loadErrors.Spells = loadError
        warn("Lancelloth Spells unavailable: " .. tostring(loadError))
    end
end

function logInfo(text)
    local timestamp = os.date("%H:%M:%S")
    text = tostring(text)
    local start = timestamp.." [vBot]"

    return modules.client_terminal.addLine(start..text, "orange") 
end

-- scripts / functions
onPlayerPositionChange(function(x,y)
    vBot.standTime = now
end)

function standTime()
    return now - vBot.standTime
end

function relogOnCharacter(charName)
    local characters = g_ui.getRootWidget().charactersWindow.characters
    for index, child in ipairs(characters:getChildren()) do
        local name = child:getChildren()[1]:getText()
    
        if name:lower():find(charName:lower()) then
            child:focus()
            schedule(100, modules.client_entergame.CharacterList.doLogin)
        end
    end
end

function castSpell(text)
    if canCast(text) then
        say(text)
    end
end

local dmgTable = {}
local function pruneDamageWindow()
    for i = #dmgTable, 1, -1 do
        if now < dmgTable[i].t or now - dmgTable[i].t > 3000 then
            table.remove(dmgTable, i)
        end
    end
end

onTextMessage(function(mode, text)
    if type(text) ~= "string" then return end
    local lower = text:lower()
    if not lower:find("you lose", 1, true) or not lower:find("due to", 1, true) then
        return
    end
    local dmg = tonumber(text:match("%d+"))
    if not dmg or dmg == math.huge or dmg < 0 then return end
    pruneDamageWindow()
    table.insert(dmgTable, {d = dmg, t = now})
end)

-- Observed damage per second, using the original trailing 3s window.
-- A single event or simultaneous timestamps cannot establish a rate.
function burstDamageValue()
    pruneDamageWindow()
    if #dmgTable < 2 then return 0 end
    local elapsed = now - dmgTable[1].t
    if elapsed <= 0 then return 0 end
    local damage = 0
    for _, entry in ipairs(dmgTable) do damage = damage + entry.d end
    return math.ceil(damage / (elapsed / 1000))
end

-- simplified function from modules
-- displays string as white colour message
function whiteInfoMessage(text)
    return modules.game_textmessage.displayGameMessage(text)
end

function statusMessage(text, logInConsole)
    return not logInConsole and modules.game_textmessage.displayFailureMessage(text) or modules.game_textmessage.displayStatusMessage(text)
end

-- same as above but red message
function broadcastMessage(text)
    return modules.game_textmessage.displayBroadcastMessage(text)
end

-- almost every talk action inside cavebot has to be done by using schedule
-- therefore this is simplified function that doesn't require to build a body for schedule function
function scheduleNpcSay(text, delay)
    if not text or not delay then return false end

    return schedule(delay, function() NPC.say(text) end)
end

-- returns first number in string, already formatted as number
-- returns number or nil
function getFirstNumberInText(text)
    local n = nil
    if string.match(text, "%d+") then n = tonumber(string.match(text, "%d+")) end
    return n
end

-- function to search if item of given ID can be found on certain tile
-- first argument is always ID 
-- the rest of aguments can be:
-- - tile
-- - position
-- - or x,y,z coordinates as p1, p2 and p3
-- returns boolean
function isOnTile(id, p1, p2, p3)
    if not id then return end
    local tile
    if type(p1) == "table" then
        tile = g_map.getTile(p1)
    elseif type(p1) ~= "number" then
        tile = p1
    else
        local p = getPos(p1, p2, p3)
        tile = g_map.getTile(p)
    end
    if not tile then return end

    local item = false
    if #tile:getItems() ~= 0 then
        for i, v in ipairs(tile:getItems()) do
            if v:getId() == id then item = true end
        end
    else
        return false
    end

    return item
end

-- position is a special table, impossible to compare with normal one
-- this is translator from x,y,z to proper position value
-- returns position table
function getPos(x, y, z)
    if not x or not y or not z then return nil end
    local pos = pos()
    pos.x = x
    pos.y = y
    pos.z = z

    return pos
end

-- opens purse... that's it
function openPurse()
    return g_game.use(g_game.getLocalPlayer():getInventoryItem(
                          InventorySlotPurse))
end

-- check's whether container is full
-- c has to be container object
-- returns boolean
function containerIsFull(c)
    if not c then return false end

    if c:getCapacity() > #c:getItems() then
        return false
    else
        return true
    end

end

function dropItem(idOrObject)
    if type(idOrObject) == "number" then
        idOrObject = findItem(idOrObject)
    end

    g_game.move(idOrObject, pos(), idOrObject:getCount())
end

-- not perfect function to return whether character has utito tempo buff
-- known to be bugged if received debuff (ie. roshamuul)
-- TODO: simply a better version
-- returns boolean
function isBuffed()
    local var = false
    if not hasPartyBuff() then return var end

    local skillId = 0
    for i = 1, 4 do
        if player:getSkillBaseLevel(i) > player:getSkillBaseLevel(skillId) then
            skillId = i
        end
    end

    local premium = (player:getSkillLevel(skillId) - player:getSkillBaseLevel(skillId))
    local base = player:getSkillBaseLevel(skillId)
    if (premium / 100) * 305 > base then
        var = true
    end
    return var
end

-- if using index as table element, this can be used to properly assign new idex to all values
-- table needs to contain "index" as value
-- if no index in tables, it will create one
function reindexTable(t)
    if not t or type(t) ~= "table" then return end

    local i = 0
    for _, e in pairs(t) do
        i = i + 1
        e.index = i
    end
end

-- supports only new tibia, ver 10+
-- returns how many kills left to get next skull - can be red skull, can be black skull!
-- reutrns number
function killsToRs()
    return math.min(g_game.getUnjustifiedPoints().killsDayRemaining,
                    g_game.getUnjustifiedPoints().killsWeekRemaining,
                    g_game.getUnjustifiedPoints().killsMonthRemaining)
end

-- calculates exhaust for potions based on "Aaaah..." message
-- changes state of vBot variable, can be used in other scripts
-- already used in pushmax, healbot, etc

onTalk(function(name, level, mode, text, channelId, pos)
    if name ~= player:getName() then return end
    if mode ~= 34 then return end

    if text == "Aaaah..." then
        vBot.isUsingPotion = true
        schedule(950, function() vBot.isUsingPotion = false end)
    end
end)

-- [[ canCast and cast functions ]] --
-- callback connected to cast and canCast function
-- detects if a given spell was in fact casted based on player's text messages 
-- Cast text and message text must match
-- checks only spells inserted in SpellCastTable by function cast
SpellCastTable = {}
onTalk(function(name, level, mode, text, channelId, pos)
    if name ~= player:getName() then return end
    if type(text) ~= "string" then return end
    text = text:lower()

    if SpellCastTable[text] then SpellCastTable[text].t = now end
end)

-- if delay is nil or delay is lower than 100 then this function will act as a normal say function
-- checks or adds a spell to SpellCastTable and updates cast time if exist
function cast(text, delay)
    if type(text) ~= "string" then return end
    text = text:lower()
    if not delay or delay < 100 then
        return say(text) -- if not added delay or delay is really low then just treat it like casual say
    end
    if not SpellCastTable[text] or SpellCastTable[text].d ~= delay then
        SpellCastTable[text] = {t = now - delay, d = delay}
        return say(text)
    end
    local lastCast = SpellCastTable[text].t
    local spellDelay = SpellCastTable[text].d
    if now - lastCast > spellDelay then return say(text) end
end

-- canCast is a base for AttackBot and HealBot
-- checks if spell is ready to be casted again
-- ignoreRL - if true, aparat from cooldown will also check conditions inside gamelib SpellInfo table
-- ignoreCd - it true, will ignore cooldown
-- returns boolean
local Spells = modules and modules.gamelib and modules.gamelib.SpellInfo and modules.gamelib.SpellInfo["Default"] or {}
function canCast(spell, ignoreRL, ignoreCd)
    if type(spell) ~= "string" then return end
    spell = spell:lower()
    if SpellCastTable[spell] then
        if now - SpellCastTable[spell].t > SpellCastTable[spell].d or ignoreCd then
            return true
        else
            return false
        end
    end
    if getSpellData(spell) then
        if (ignoreCd or not getSpellCoolDown(spell)) and
            (ignoreRL or level() >= getSpellData(spell).level and mana() >=
                getSpellData(spell).mana) then
            return true
        else
            return false
        end
    end
    -- if no data nor spell table then return true
    return true
end

local lastPhrase = ""
onTalk(function(name, level, mode, text, channelId, pos)
    if player and name == player:getName() and type(text) == "string" then
        lastPhrase = text:lower()
    end
end)

if onSpellCooldown and onGroupSpellCooldown then
    onSpellCooldown(function(iconId, duration)
        schedule(1, function()
            if not vBot.customCooldowns[lastPhrase] then
                vBot.customCooldowns[lastPhrase] = {id = iconId}
            end
        end)
    end)

    onGroupSpellCooldown(function(iconId, duration)
        schedule(2, function()
            if vBot.customCooldowns[lastPhrase] then
                vBot.customCooldowns[lastPhrase] = {id = vBot.customCooldowns[lastPhrase].id, group = {[iconId] = duration}}
            end
        end)
    end)
else
    warn("Outdated OTClient! update to newest version to take benefits from all scripts!")
end

-- exctracts data about spell from gamelib SpellInfo table
-- returns table
-- ie:['Spell Name'] = {id, words, exhaustion, premium, type, icon, mana, level, soul, group, vocations}
-- cooldown detection module
function getSpellData(spell)
    if type(spell) ~= "string" then return false end
    spell = spell:lower()
    local t = nil
    local c = nil
    for k, v in pairs(Spells) do
        if v.words == spell then
            t = k
            break
        end
    end
    if not t then
        for k, v in pairs(vBot.customCooldowns) do
            if k == spell then
                c = {id = v.id, mana = 1, level = 1, group = v.group}
                break
            end
        end
    end
    if t then
        return Spells[t]
    elseif c then
        return c
    else
        return false
    end
end

-- based on info extracted by getSpellData checks if spell is on cooldown
-- returns boolean
function getSpellCoolDown(text)
    if type(text) ~= "string" then return nil end
    if not modules or not modules.game_cooldown then return nil end
    text = text:lower()
    local data = getSpellData(text)
    if not data then return false end
    local icon = false
    if data.id and type(modules.game_cooldown.isCooldownIconActive) == "function" then
        icon = modules.game_cooldown.isCooldownIconActive(data.id)
    end
    local group = false
    if type(data.group) == "table" and type(modules.game_cooldown.isGroupCooldownIconActive) == "function" then
        for groupId, duration in pairs(data.group) do
            if modules.game_cooldown.isGroupCooldownIconActive(groupId) then
                group = true
                break
            end
        end
    end
    if icon or group then
        return true
    else
        return false
    end
end

-- global var to indicate that player is trying to do something
-- prevents action blocking by scripts
-- below callbacks are triggers to changing the var state
local isUsingTime = now
macro(100, function()
    vBot.isUsing = now < isUsingTime and true or false
end)
onUse(function(pos, itemId, stackPos, subType)
    if pos.x > 65000 then return end
    if getDistanceBetween(player:getPosition(), pos) > 1 then return end
    local tile = g_map.getTile(pos)
    if not tile then return end

    local topThing = tile:getTopUseThing()
    if not topThing then return end
    if topThing:isContainer() then return end

    isUsingTime = now + 1000
end)
onUseWith(function(pos, itemId, target, subType)
    if pos.x < 65000 then isUsingTime = now + 1000 end
end)

-- returns first word in string 
function string.starts(String, Start)
    return string.sub(String, 1, string.len(Start)) == Start
end

-- global tables for cached players to prevent unnecesary resource consumption
-- probably still can be improved, TODO in future
-- c can be creature or string
-- if exected then adds name or name and creature to tables
-- returns boolean
-- Keep legacy globals for compatibility, but do not cache mutable party/list
-- membership across edits, creature replacement or character changes.
CachedFriends = {}
CachedEnemies = {}
local function playerList()
    return type(storage.playerList) == "table" and storage.playerList or {}
end
local function listed(list, name)
    if type(list) ~= "table" then return false end
    for _, entry in pairs(list) do
        if entry == name then return true end
    end
    return false
end
function isFriend(c)
    if not c then return false end
    local name, p
    if type(c) == "string" then name = c else
        p = c
        if player and c == player then return true end
        if not c.getName then return false end
        name = c:getName()
    end
    if type(name) ~= "string" then return false end
    local cfg = playerList()
    if listed(cfg.friendList, name) then return true end
    if vBot.BotServerMembers and vBot.BotServerMembers[name] ~= nil then return true end
    if cfg.groupMembers then
        p = p or getCreatureByName(name, true)
        if p and p:isLocalPlayer() then return true end
        if p and p:isPlayer() and p:isPartyMember() then return true end
    end
    return false
end

function isEnemy(c)
    if not c then return false end
    local name, p
    if type(c) == "string" then
        name = c
        p = getCreatureByName(name, true)
    else
        if player and c == player then return false end
        p = c
        if not p.getName then return false end
        name = p:getName()
    end
    if not p or not name or p:isLocalPlayer() then return false end
    local cfg = playerList()
    return (p:isPlayer() and listed(cfg.enemyList, name))
        or (cfg.marks and not isFriend(p)) == true
        or (p.getEmblem and p:getEmblem() == 2) == true
end

function getPlayerDistribution()
    local friends = {}
    local neutrals = {}
    local enemies = {}
    for i, spec in ipairs(getSpectators()) do
        if spec:isPlayer() and not spec:isLocalPlayer() then
            if isFriend(spec) then
                table.insert(friends, spec)
            elseif isEnemy(spec) then
                table.insert(enemies, spec)
            else
                table.insert(neutrals, spec)
            end
        end
    end

    return friends, neutrals, enemies
end

function getFriends()
    local friends, neutrals, enemies = getPlayerDistribution()

    return friends
end

function getNeutrals()
    local friends, neutrals, enemies = getPlayerDistribution()

    return neutrals
end

function getEnemies()
    local friends, neutrals, enemies = getPlayerDistribution()

    return enemies
end

-- based on first word in string detects if text is a offensive spell
-- returns boolean
function isAttSpell(expr)
    if string.starts(expr, "exori") or string.starts(expr, "exevo") then
        return true
    else
        return false
    end
end

-- returns dressed-up item id based on not dressed id
-- returns number
function getActiveItemId(id)
    if not id then return false end

    if id == 3049 then
        return 3086
    elseif id == 3050 then
        return 3087
    elseif id == 3051 then
        return 3088
    elseif id == 3052 then
        return 3089
    elseif id == 3053 then
        return 3090
    elseif id == 3091 then
        return 3094
    elseif id == 3092 then
        return 3095
    elseif id == 3093 then
        return 3096
    elseif id == 3097 then
        return 3099
    elseif id == 3098 then
        return 3100
    elseif id == 16114 then
        return 16264
    elseif id == 23531 then
        return 23532
    elseif id == 23533 then
        return 23534
    elseif id == 23529 then
        return 23530
    elseif id == 30343 then -- Sleep Shawl
        return 30342
    elseif id == 30344 then -- Enchanted Pendulet
        return 30345
    elseif id == 30403 then -- Enchanted Theurgic Amulet
        return 30402
    elseif id == 31621 then -- Blister Ring
        return 31616
    elseif id == 32621 then -- Ring of Souls
        return 32635
    else
        return id
    end
end

-- returns not dressed item id based on dressed-up id
-- returns number
function getInactiveItemId(id)
    if not id then return false end

    if id == 3086 then
        return 3049
    elseif id == 3087 then
        return 3050
    elseif id == 3088 then
        return 3051
    elseif id == 3089 then
        return 3052
    elseif id == 3090 then
        return 3053
    elseif id == 3094 then
        return 3091
    elseif id == 3095 then
        return 3092
    elseif id == 3096 then
        return 3093
    elseif id == 3099 then
        return 3097
    elseif id == 3100 then
        return 3098
    elseif id == 16264 then
        return 16114
    elseif id == 23532 then
        return 23531
    elseif id == 23534 then
        return 23533
    elseif id == 23530 then
        return 23529
    elseif id == 30342 then -- Sleep Shawl
        return 30343
    elseif id == 30345 then -- Enchanted Pendulet
        return 30344
    elseif id == 30402 then -- Enchanted Theurgic Amulet
        return 30403
    elseif id == 31616 then -- Blister Ring
        return 31621
    elseif id == 32635 then -- Ring of Souls
        return 32621
    else
        return id
    end
end

-- returns amount of monsters within the range of position
-- does not include summons (new tibia)
-- returns number
function getMonstersInRange(pos, range)
    if not pos or not range then return false end
    local monsters = 0
    for i, spec in pairs(getSpectators()) do
        if spec:isMonster() and
            (g_game.getClientVersion() < 960 or spec:getType() < 3) and
            getDistanceBetween(pos, spec:getPosition()) < range then
            monsters = monsters + 1
        end
    end
    return monsters
end

-- shortcut in calculating distance from local player position
-- needs only one argument
-- returns number
function distanceFromPlayer(coords)
    if not coords then return false end
    return getDistanceBetween(pos(), coords)
end

-- returns amount of monsters within the range of local player position
-- does not include summons (new tibia)
-- can also check multiple floors
-- returns number
function getMonsters(range, multifloor)
    if not range then range = 10 end
    local mobs = 0;
    for _, spec in pairs(getSpectators(multifloor)) do
        mobs = (g_game.getClientVersion() < 960 or spec:getType() < 3) and
                   spec:isMonster() and distanceFromPlayer(spec:getPosition()) <=
                   range and mobs + 1 or mobs;
    end
    return mobs;
end

-- returns amount of players within the range of local player position
-- does not include party members
-- can also check multiple floors
-- returns number
function getPlayers(range, multifloor)
    if not range then range = 10 end
    local specs = 0;
    for _, spec in pairs(getSpectators(multifloor)) do
        if not spec:isLocalPlayer() and spec:isPlayer() and distanceFromPlayer(spec:getPosition()) <= range and not ((spec:getShield() ~= 1 and spec:isPartyMember()) or spec:getEmblem() == 1) then
            specs = specs + 1
        end
    end
    return specs;
end

-- this is multifloor function
-- checks if player added in "Anti RS list" in player list is within the given range
-- returns boolean
function isBlackListedPlayerInRange(range)
    if #storage.playerList.blackList == 0 then return end
    if not range then range = 10 end
    local found = false
    for _, spec in pairs(getSpectators(true)) do
        local specPos = spec:getPosition()
        local pPos = player:getPosition()
        if spec:isPlayer() then
            if math.abs(specPos.z - pPos.z) <= 2 then
                if specPos.z ~= pPos.z then specPos.z = pPos.z end
                if distanceFromPlayer(specPos) < range then
                    if table.find(storage.playerList.blackList, spec:getName()) then
                        found = true
                    end
                end
            end
        end
    end
    return found
end

-- checks if there is non-friend player withing the range
-- padding is only for multifloor
-- returns boolean
function isSafe(range, multifloor, padding)
    local onSame = 0
    local onAnother = 0
    if not multifloor and padding then
        multifloor = false
        padding = false
    end

    for _, spec in pairs(getSpectators(multifloor)) do
        if spec:isPlayer() and not spec:isLocalPlayer() and
            not isFriend(spec:getName()) then
            if spec:getPosition().z == posz() and
                distanceFromPlayer(spec:getPosition()) <= range then
                onSame = onSame + 1
            end
            if multifloor and padding and spec:getPosition().z ~= posz() and
                distanceFromPlayer(spec:getPosition()) <= (range + padding) then
                onAnother = onAnother + 1
            end
        end
    end

    if onSame + onAnother > 0 then
        return false
    else
        return true
    end
end

-- returns amount of players within the range of local player position
-- can also check multiple floors
-- returns number
function getAllPlayers(range, multifloor)
    if not range then range = 10 end
    local specs = 0;
    for _, spec in pairs(getSpectators(multifloor)) do
        specs = not spec:isLocalPlayer() and spec:isPlayer() and
                    distanceFromPlayer(spec:getPosition()) <= range and specs +
                    1 or specs;
    end
    return specs;
end

-- returns amount of NPC's within the range of local player position
-- can also check multiple floors
-- returns number
function getNpcs(range, multifloor)
    if not range then range = 10 end
    local npcs = 0;
    for _, spec in pairs(getSpectators(multifloor)) do
        npcs =
            spec:isNpc() and distanceFromPlayer(spec:getPosition()) <= range and
                npcs + 1 or npcs;
    end
    return npcs;
end

-- main function for calculatin item amount in all visible containers
-- also considers equipped items
-- returns number
function itemAmount(id)
    return player:getItemsCount(id)
end

-- self explanatory
-- a is item to use on 
-- b is item to use a on
function useOnInvertoryItem(a, b)
    local item = findItem(b)
    if not item then return end

    return useWith(a, item)
end

-- pos can be tile or position
-- returns table of tiles surrounding given POS/tile
function getNearTiles(pos)
    if type(pos) ~= "table" then pos = pos:getPosition() end

    local tiles = {}
    local dirs = {
        {-1, 1}, {0, 1}, {1, 1}, {-1, 0}, {1, 0}, {-1, -1}, {0, -1}, {1, -1}
    }
    for i = 1, #dirs do
        local tile = g_map.getTile({
            x = pos.x - dirs[i][1],
            y = pos.y - dirs[i][2],
            z = pos.z
        })
        if tile then table.insert(tiles, tile) end
    end

    return tiles
end

-- self explanatory
-- use along with delay, it will only call action
function useGroundItem(id)
    if not id then return false end

    local dest = nil
    for i, tile in ipairs(g_map.getTiles(posz())) do
        for j, item in ipairs(tile:getItems()) do
            if item:getId() == id then
                dest = item
                break
            end
        end
    end

    if dest then
        return use(dest)
    else
        return false
    end
end

-- self explanatory
-- use along with delay, it will only call action
function reachGroundItem(id)
    if not id then return false end

    local dest = nil
    for i, tile in ipairs(g_map.getTiles(posz())) do
        for j, item in ipairs(tile:getItems()) do
            local iPos = item:getPosition()
            local iId = item:getId()
            if iId == id then
                if findPath(pos(), iPos, 20,
                            {ignoreNonPathable = true, precision = 1}) then
                    dest = item
                    break
                end
            end
        end
    end

    if dest then
        return autoWalk(iPos, 20, {ignoreNonPathable = true, precision = 1})
    else
        return false
    end
end

-- self explanatory
-- returns object
function findItemOnGround(id)
    for i, tile in ipairs(g_map.getTiles(posz())) do
        for j, item in ipairs(tile:getItems()) do
            if item:getId() == id then return item end
        end
    end
end

-- self explanatory
-- use along with delay, it will only call action
function useOnGroundItem(a, b)
    if not b then return false end
    local item = findItem(a)
    if not item then return false end

    local dest = nil
    for i, tile in ipairs(g_map.getTiles(posz())) do
        for j, item in ipairs(tile:getItems()) do
            if item:getId() == id then
                dest = item
                break
            end
        end
    end

    if dest then
        return useWith(item, dest)
    else
        return false
    end
end

-- returns target creature
function target()
    if not g_game.isAttacking() then
        return
    else
        return g_game.getAttackingCreature()
    end
end

-- returns target creature
function getTarget() return target() end

-- dist is boolean
-- returns target position/distance from player
function targetPos(dist)
    if not g_game.isAttacking() then return end
    if dist then
        return distanceFromPlayer(target():getPosition())
    else
        return target():getPosition()
    end
end

-- for gunzodus/ezodus only
-- it will reopen loot bag, necessary for depositer
function reopenPurse()
    for i, c in pairs(getContainers()) do
        if c:getName():lower() == "loot bag" or c:getName():lower() ==
            "store inbox" then g_game.close(c) end
    end
    schedule(100, function()
        g_game.use(g_game.getLocalPlayer():getInventoryItem(InventorySlotPurse))
    end)
    schedule(1400, function()
        for i, c in pairs(getContainers()) do
            if c:getName():lower() == "store inbox" then
                for _, i in pairs(c:getItems()) do
                    if i:getId() == 23721 then
                        g_game.open(i, c)
                    end
                end
            end
        end
    end)
    return CaveBot.delay(1500)
end

-- getSpectator patterns
-- param1 - pos/creature
-- param2 - pattern
-- param3 - type of return
-- 1 - everyone, 2 - monsters, 3 - players
-- returns number
function getCreaturesInArea(param1, param2, param3)
    local specs = 0
    local monsters = 0
    local players = 0
    for i, spec in pairs(getSpectators(param1, param2)) do
        if spec ~= player then
            specs = specs + 1
            if spec:isMonster() and
                (g_game.getClientVersion() < 960 or spec:getType() < 3) then
                monsters = monsters + 1
            elseif spec:isPlayer() and not isFriend(spec:getName()) then
                players = players + 1
            end
        end
    end

    if param3 == 1 then
        return specs
    elseif param3 == 2 then
        return monsters
    else
        return players
    end
end

-- can be improved
-- TODO in future
-- uses getCreaturesInArea, specType
-- returns number
function getBestTileByPatern(pattern, specType, maxDist, safe)
    if not pattern or not specType then return end
    if not maxDist then maxDist = 4 end

    local bestTile = nil
    local best = nil
    for _, tile in pairs(g_map.getTiles(posz())) do
        if distanceFromPlayer(tile:getPosition()) <= maxDist then
            local minimapColor = g_map.getMinimapColor(tile:getPosition())
            local stairs = (minimapColor >= 210 and minimapColor <= 213)
            if tile:canShoot() and tile:isWalkable() then
                if getCreaturesInArea(tile:getPosition(), pattern, specType) > 0 then
                    if (not safe or
                        getCreaturesInArea(tile:getPosition(), pattern, 3) == 0) then
                        local candidate =
                            {
                                pos = tile,
                                count = getCreaturesInArea(tile:getPosition(),
                                                           pattern, specType)
                            }
                        if not best or best.count <= candidate.count then
                            best = candidate
                        end
                    end
                end
            end
        end
    end

    bestTile = best

    if bestTile then
        return bestTile
    else
        return false
    end
end

-- returns container object based on name
function getContainerByName(name, notFull)
    if type(name) ~= "string" then return nil end

    local d = nil
    for i, c in pairs(getContainers()) do
        if c:getName():lower() == name:lower() and (not notFull or not containerIsFull(c)) then
            d = c
            break
        end
    end
    return d
end

-- returns container object based on container ID
function getContainerByItem(id, notFull)
    if type(id) ~= "number" then return nil end

    local d = nil
    for i, c in pairs(getContainers()) do
        if c:getContainerItem():getId() == id and (not notFull or not containerIsFull(c)) then
            d = c
            break
        end
    end
    return d
end

-- [[ ready to use getSpectators patterns ]] --
LargeUeArea = [[
    0000001000000
    0000011100000
    0000111110000
    0001111111000
    0011111111100
    0111111111110
    1111111111111
    0111111111110
    0011111111100
    0001111111000
    0000111110000
    0000011100000
    0000001000000
]]

NormalUeAreaMs = [[
    00000100000
    00011111000
    00111111100
    01111111110
    01111111110
    11111111111
    01111111110
    01111111110
    00111111100
    00001110000
    00000100000
]]

NormalUeAreaEd = [[
    00000100000
    00001110000
    00011111000
    00111111100
    01111111110
    11111111111
    01111111110
    00111111100
    00011111000
    00001110000
    00000100000
]]

smallUeArea = [[
    0011100
    0111110
    1111111
    1111111
    1111111
    0111110
    0011100
]]

largeRuneArea = [[
    0011100
    0111110
    1111111
    1111111
    1111111
    0111110
    0011100
]]

adjacentArea = [[
    111
    101
    111
]]

longBeamArea = [[
    0000000N0000000
    0000000N0000000
    0000000N0000000
    0000000N0000000
    0000000N0000000
    0000000N0000000
    0000000N0000000
    WWWWWWW0EEEEEEE
    0000000S0000000
    0000000S0000000
    0000000S0000000
    0000000S0000000
    0000000S0000000
    0000000S0000000
    0000000S0000000
]]

shortBeamArea = [[
    00000100000
    00000100000
    00000100000
    00000100000
    00000100000
    EEEEE0WWWWW
    00000S00000
    00000S00000
    00000S00000
    00000S00000
    00000S00000
]]

newWaveArea = [[
    000NNNNN000
    000NNNNN000
    0000NNN0000
    WW00NNN00EE
    WWWW0N0EEEE
    WWWWW0EEEEE
    WWWW0S0EEEE
    WW00SSS00EE
    0000SSS0000
    000SSSSS000
    000SSSSS000
]]

bigWaveArea = [[
    0000NNN0000
    0000NNN0000
    0000NNN0000
    00000N00000
    WWW00N00EEE
    WWWWW0EEEEE
    WWW00S00EEE
    00000S00000
    0000SSS0000
    0000SSS0000
    0000SSS0000
]]

smallWaveArea = [[
    00NNN00
    00NNN00
    WW0N0EE
    WWW0EEE
    WW0S0EE
    00SSS00
    00SSS00
]]

diamondArrowArea = [[
    01110
    11111
    11111
    11111
    01110
]]


-- Optional diagnostics and inventory coordination, independent of legacy bots.
do
    local ok, err = pcall(function()
        local inventory, inventoryError = lbLoadModule("/vBot/inventory_gate.lua", "inventoryGateModule", "new")
        assert(inventory, inventoryError)
        local metrics, metricsError = lbLoadModule("/vBot/hunt_metrics.lua", "huntMetricsModule", "new")
        assert(metrics, metricsError)
        local adapter, adapterError = lbLoadModule("/vBot/auxiliary_runtime.lua", "auxiliaryRuntime", "install")
        assert(adapter, adapterError)
        assert(adapter.install(Lancelloth, inventory, metrics), "auxiliary installation failed")
    end)
    if not ok then
        Lancelloth.InventoryGate, Lancelloth.HuntMetrics = nil, nil
        Lancelloth.loadErrors.InventoryGate = tostring(err)
        Lancelloth.loadErrors.HuntMetrics = tostring(err)
        warn("Lancelloth auxiliary APIs unavailable: " .. tostring(err))
    else
        Lancelloth.loadErrors.InventoryGate = nil
        Lancelloth.loadErrors.HuntMetrics = nil
    end
end


-- Legacy Combo learning is not installed unless explicitly requested.
Lancelloth.ComboAnalyzer = nil
Lancelloth.loadErrors.ComboAnalyzer = nil
if storage.lancellothLegacyComboLab == true then
    local ok, err = pcall(function()
        local engine, why = lbLoadModule("/vBot/combo_percent.lua", "comboPercent", "new")
        assert(engine, why)
        local adapter, adapterError = lbLoadModule("/vBot/combo_telemetry.lua", "comboTelemetry", "install")
        assert(adapter, adapterError)
        assert(adapter.install(Lancelloth, engine), "Combo Analyzer installation failed")
    end)
    if not ok then
        Lancelloth.ComboAnalyzer = nil
        Lancelloth.loadErrors.ComboAnalyzer = tostring(err)
        warn("Combo Analyzer unavailable: " .. tostring(err))
    else
        Lancelloth.loadErrors.ComboAnalyzer = nil
    end
end
