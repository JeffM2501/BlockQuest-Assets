-- Varrick the Bandit Lord, boss of the Bandit Stronghold (docs/DUNGEONS.md).
--   Phase 1 (from the pull): heavy blows and Lord's Sweep (a telegraphed circle around him).
--   Phase 2 (below 66% health): calls his guard: a cutthroat and a crossbowman at two of the pillars
--   (Stage 15 balance).
--   Phase 3 (below 33%): enrages, calls the guard again (the other two pillars), and hurls a Powder Keg at each player
--   every 6 seconds.
--   Heroic (Stage 15): the kegs start in phase 2, one at each player every 10 seconds.
-- Hooks get ctx = { creature, id, phase, health (0..1), heroic, target / source / killer }.
-- State is kept per Lord (one script serves every instance).

local state = {}

local function s(id)
  state[id] = state[id] or { keg = 0 }
  return state[id]
end

-- A guard at each pillar from `from` (default 1) to `n` (default all).
local function callGuard(boss, n, from)
  for i, m in ipairs(bq.markers(boss, "pillar_")) do
    if n and i > n then break end
    if from and i < from then goto continue end
    local who = (i % 2 == 1) and "stronghold_cutthroat" or "stronghold_crossbowman"
    bq.spawnCreature(who, m.x, m.y, m.z, boss)
    ::continue::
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
      callGuard(id, 2)
      st.keg = bq.now() + 2
    elseif phase == 2 and ctx.health < 0.33 then
      bq.setPhase(id, 3)
      bq.say(id, "Bring the powder! Blow them out of my hall!")
      bq.applyStatus(id, "enraged", id)
      callGuard(id, 4, 3)
      st.keg = bq.now() + 2
    end
    phase = bq.getPhase(id)
    if (phase == 3 or (ctx.heroic and phase == 2)) and bq.now() >= st.keg then
      st.keg = bq.now() + (phase == 3 and 6 or 10)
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
