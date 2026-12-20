-- Varrick the Bandit Lord, boss of the Bandit Stronghold (docs/DUNGEONS.md).
--   Phase 1 (from the pull): heavy blows and Lord's Sweep (a telegraphed circle around him).
--   Phase 2 (below 66% health): calls his guard: a cutthroat at two pillars, a crossbowman at the
--   other two.
--   Phase 3 (below 33%): enrages, calls the guard again, and hurls a Powder Keg at each player
--   every 6 seconds.
-- Hooks get ctx = { creature, id, phase, health (0..1), target / source / killer }.
-- State is kept per Lord (one script serves every instance).

local state = {}

local function s(id)
  state[id] = state[id] or { keg = 0 }
  return state[id]
end

local function callGuard(boss)
  for i, m in ipairs(bq.markers(boss, "pillar_")) do
    local who = (i % 2 == 1) and "stronghold_cutthroat" or "stronghold_crossbowman"
    bq.spawnCreature(who, m.x, m.y, m.z, boss)
  end
end

return {
  onAggro = function(ctx)
    state[ctx.creature] = { keg = 0 }
    bq.setPhase(ctx.creature, 1)
    bq.say(ctx.creature, "You've come a long way to die in my hall.")
  end,

  onTick = function(ctx)
    local id, st = ctx.creature, s(ctx.creature)
    local phase = bq.getPhase(id)
    if phase == 1 and ctx.health < 0.66 then
      bq.setPhase(id, 2)
      bq.say(id, "Guards! To me!")
      callGuard(id)
    elseif phase == 2 and ctx.health < 0.33 then
      bq.setPhase(id, 3)
      bq.say(id, "Bring the powder! Blow them out of my hall!")
      bq.applyStatus(id, "enraged", id)
      callGuard(id)
      st.keg = bq.now() + 2
    end
    if bq.getPhase(id) == 3 and bq.now() >= st.keg then
      st.keg = bq.now() + 6
      for _, p in ipairs(bq.playersNear(id, 30)) do
        local e = bq.entity(p)
        if e then bq.telegraph(id, "powder_keg", e.x, e.y, e.z) end
      end
    end
  end,

  onDeath = function(ctx)
    state[ctx.creature] = nil
    bq.say(ctx.creature, "Take it... take all of it...")
  end,
}
