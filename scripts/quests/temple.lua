-- The Temple's escort and defend quests (docs/QUESTS.md#escort-and-defend).
--   The Pilgrim's Road: walk a pilgrim from where you take the quest to the nearest shrine.
--   Vigil at the Shrine: keep the pilgrim alive at a shrine through three waves of the dead.
-- Each starts when the quest is accepted, and again when the player talks to the Temple (a
-- priest, or a shrine keeper for the vigil) while it's in the log and not under way: after a
-- failure, a server restart or a script reload.
local events = bq.require("scripts/lib/quest_events")

local ROAD, VIGIL = "the_pilgrims_road", "vigil_at_the_shrine"

local function shrineNear(p, from, to)
  for _, place in ipairs(bq.places(p.x, p.z, to, "shrine")) do
    if place.distance >= from then return place end
  end
  return nil
end

local function startRoad(player)
  local p = bq.entity(player)
  if not p or events.running(player, ROAD) then return end
  local shrine = shrineNear(p, 60, 700)
  if not shrine then
    bq.message(player, "The pilgrim knows of no shrine near here. Ask at the Temple in another town.")
    return
  end
  events.escort{ player = player, quest = ROAD, key = "escort_pilgrim", creature = "pilgrim",
    to = { x = shrine.x, y = shrine.y, z = shrine.z },
    ambushes = { { at = 0.3, creatures = { "wolf", "wolf" } }, { at = 0.65, creatures = { "wolf", "wolf", "wolf" } } },
    lines = { start = "Thank you, friend. The shrine is this way. Stay close.",
              wait = "Please, don't leave me out here alone!",
              ambush = "Wolves! Keep them off me!",
              arrive = "We made it. Bless you. I'll pray for you here.",
              killed = "the pilgrim was killed", left = "you left the pilgrim behind" } }
end

local function startVigil(player)
  local p = bq.entity(player)
  if not p or events.running(player, VIGIL) then return end
  if not shrineNear(p, 0, 40) then
    bq.message(player, "Go to a shrine and speak to its keeper to begin the vigil.")
    return
  end
  events.defend{ player = player, quest = VIGIL, key = "shrine_vigil", creature = "pilgrim", radius = 22,
    waves = { { after = 8, creatures = { "skeleton", "skeleton" } },
              { after = 12, creatures = { "skeleton", "skeleton" } },
              { after = 12, creatures = { "skeleton", "skeleton", "skeleton_archer" } } },
    lines = { start = "I'll begin the prayers. They will come for me. Don't let them reach me.",
              wave = "They're coming! (wave %d of %d)",
              done = "It's over. The shrine is at peace. Thank you.",
              killed = "the pilgrim was killed", left = "you left the vigil" } }
end

bq.events.on("OnQuestAccepted", function(e)
  if e.quest == ROAD then startRoad(e.player)
  elseif e.quest == VIGIL then startVigil(e.player) end
end)

bq.events.on("OnNpcInteracted", function(e)
  if (e.npc == "priest_npc" or e.npc == "keeper_npc") and bq.quests.status(e.player, ROAD) == "active" then startRoad(e.player) end
  if e.npc == "keeper_npc" and bq.quests.status(e.player, VIGIL) == "active" then startVigil(e.player) end
end)
