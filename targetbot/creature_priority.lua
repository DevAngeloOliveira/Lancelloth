TargetBot.Creature.calculatePriority = function(creature, config, path)
  -- config is based on creature_editor
  if type(config) ~= "table" or type(path) ~= "table" then return 0, false end
  local distanceLimit, basePriority = tonumber(config.maxDistance), tonumber(config.priority)
  if not distanceLimit or distanceLimit ~= distanceLimit or distanceLimit < 0 or distanceLimit == math.huge
      or not basePriority or basePriority ~= basePriority or math.abs(basePriority) == math.huge then
    return 0, false
  end
  local priority = 0
  local currentTarget = g_game.getAttackingCreature()

  -- extra priority if it's current target
  if currentTarget == creature then
    priority = priority + 1
  end

  -- check if distance is ok
  if #path > distanceLimit then
    if config.rpSafe then return 0, true end
    return priority, false
  end

  -- add config priority
  priority = priority + basePriority
  
  -- extra priority for close distance
  local path_length = #path
  if path_length == 1 then
    priority = priority + 10
  elseif path_length <= 3 then
    priority = priority + 5
  end

  -- extra priority for paladin diamond arrows
  if config.diamondArrows then
    local mobCount = getCreaturesInArea(creature:getPosition(), diamondArrowArea, 2)
    priority = priority + (mobCount * 4)

    if config.rpSafe then
      if getCreaturesInArea(creature:getPosition(), largeRuneArea, 3) > 0 then
        return 0, true -- pvp safe veto; caller owns side effects
      end
    end
  end

  -- extra priority for low health
  if config.chase and creature:getHealthPercent() < 30 then
    priority = priority + 5
  elseif creature:getHealthPercent() < 20 then
    priority = priority + 2.5
  elseif creature:getHealthPercent() < 40 then
    priority = priority + 1.5
  elseif creature:getHealthPercent() < 60 then
    priority = priority + 0.5
  elseif creature:getHealthPercent() < 80 then
    priority = priority + 0.2
  end

  return priority, false
end