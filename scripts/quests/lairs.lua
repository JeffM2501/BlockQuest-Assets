-- The last chapter of each biome chain (docs/QUESTS.md#biome-chains): a named foe waits at the
-- nearest place of a kind (a camp, a den, a tower, ...) with a few of its followers. It appears
-- when the player takes the quest, and again when they talk to the quest's giver while it's in
-- the log and the foe isn't about (it was killed without them, the server restarted, or the
-- player logged out: an overworld spawn leaves once its summoner, the player, is gone).
-- The quest's objective is an ordinary kill of the foe's creature id.

local LAIRS = {
  the_ringleader = { foe = "bandit_ringleader", giver = "village_reeve", kinds = { "camp_small" },
    adds = { "bandit", "bandit_archer" }, where = "his camp",
    yell = "You've come a long way to die, farmhand." },
  the_grey_mother = { foe = "grey_mother", giver = "forester", kinds = { "wolf_den" },
    adds = { "dire_wolf", "dire_wolf" }, where = "her den" },
  the_hill_warlord = { foe = "hill_warlord", giver = "hill_warden", kinds = { "outpost", "ruined_tower" },
    adds = { "bandit", "bandit", "bandit_archer" }, where = "his stronghold",
    yell = "Gorm holds these hills! Come and take them!" },
  the_sun_king = { foe = "sun_king", giver = "desert_scout", kinds = { "shrine", "outpost" },
    adds = { "sand_revenant", "sand_revenant", "sun_priest" }, where = "his resting place",
    yell = "The sun rises again over my kingdom!" },
  heart_of_winter = { foe = "winter_ogre", giver = "snow_trapper", kinds = { "ruined_tower", "outpost" },
    adds = { "frost_wolf", "frost_wolf", "frost_wolf" }, where = "its lair" },
  the_barrow_king = { foe = "barrow_king", giver = "hold_thane", kinds = { "ruined_tower" },
    adds = { "barrow_wight", "barrow_wight" }, where = "his barrow",
    yell = "Kneel. Every king of the mountain has knelt to me." },
}

local MIN_DISTANCE, MAX_DISTANCE = 40, 1000

local foes = {} -- player .. "/" .. quest -> the foe's entity id

local function slot(player, quest) return tostring(player) .. "/" .. quest end

local function alive(id)
  local e = id and bq.entity(id)
  return e ~= nil and e.alive
end

-- "north-east", from the player to the place (north is -z, east is +x).
local function direction(dx, dz)
  local a = math.deg((math.atan2 or math.atan)(dx, -dz)) % 360
  local names = { "north", "north-east", "east", "south-east", "south", "south-west", "west", "north-west" }
  return names[math.floor((a + 22.5) / 45) % 8 + 1]
end

local function nearest(p, kinds)
  local best
  for _, kind in ipairs(kinds) do
    for _, place in ipairs(bq.places(p.x, p.z, MAX_DISTANCE, kind)) do
      if place.distance >= MIN_DISTANCE and (not best or place.distance < best.distance) then best = place break end
    end
  end
  return best
end

-- A dry spot about r metres from (x, z).
local function spotNear(x, z, r, angle)
  for i = 0, 7 do
    local a = angle + i * 0.785
    local px, pz = x + math.cos(a) * r, z + math.sin(a) * r
    local y, wet = bq.groundY(px, pz)
    if not wet then return { x = px, y = y, z = pz } end
  end
  return nil
end

local function summon(player, quest)
  local lair = LAIRS[quest]
  if not lair or alive(foes[slot(player, quest)]) then return end
  local p = bq.entity(player)
  if not p then return end
  local place = nearest(p, lair.kinds)
  if not place then
    bq.message(player, "Nobody here knows where to look. Ask again in another town.")
    return
  end
  local at = spotNear(place.x, place.z, 3, bq.random() * 6.283)
  if not at then return end
  local foe = bq.spawnCreature(lair.foe, at.x, at.y + 0.5, at.z, player)
  if foe == 0 then return end
  foes[slot(player, quest)] = foe
  local base = bq.random() * 6.283
  for i, add in ipairs(lair.adds) do
    local a = spotNear(at.x, at.z, 4, base + i * 6.283 / #lair.adds)
    if a then bq.spawnCreature(add, a.x, a.y + 0.5, a.z, foe) end
  end
  local name = (bq.quests.info(quest) or {}).name or quest
  bq.message(player, string.format("%s: the foe waits at %s, %d m %s of here.", name, lair.where,
    math.floor(place.distance + 0.5), direction(place.x - p.x, place.z - p.z)))
  if lair.yell then bq.say(foe, lair.yell) end
end

bq.events.on("OnQuestAccepted", function(e)
  if LAIRS[e.quest] then summon(e.player, e.quest) end
end)

bq.events.on("OnNpcInteracted", function(e)
  for quest, lair in pairs(LAIRS) do
    if lair.giver == e.npc and bq.quests.status(e.player, quest) == "active" then summon(e.player, quest) end
  end
end)

-- Followers leave with their leader, and a foe that's done leaves too.
bq.events.on("OnCreatureKilled", function()
  for key, foe in pairs(foes) do
    if not alive(foe) then
      for _, add in ipairs(bq.summons(foe)) do bq.despawn(add) end
      foes[key] = nil
    end
  end
end)

bq.events.on("OnQuestFailed", function(e)
  local foe = foes[slot(e.player, e.quest)]
  if foe and alive(foe) then bq.despawn(foe) end
  foes[slot(e.player, e.quest)] = nil
end)

return { lairs = LAIRS }
