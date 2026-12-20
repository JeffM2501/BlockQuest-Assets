-- The Forge Golem, boss of the Dwarven Depths (docs/DUNGEONS.md).
--   Phase 1 (from the pull): heavy blows and Forge Slam (a telegraphed circle that dazes).
--   Phase 2 (below 66% health): the forge wakes: Molten Floor wells up under each player every
--   6 seconds (it burns).
--   Phase 3 (below 33%): enrages, calls an Iron Sentinel at two pillars, and the floor runs molten
--   every 4 seconds, two pools at each player.
--   Heroic (Stage 15): the floor runs molten from the pull, every 8 seconds.
-- Hooks get ctx = { creature, id, phase, health (0..1), heroic, target / source / killer }.
-- State is kept per Golem (one script serves every instance).

local state = {}

local function s(id)
  state[id] = state[id] or { molten = 0 }
  return state[id]
end

return {
  onAggro = function(ctx)
    state[ctx.creature] = { molten = bq.now() + 3 }
    bq.setPhase(ctx.creature, 1)
    bq.say(ctx.creature, "INTRUDERS IN THE FORGE.")
  end,

  onTick = function(ctx)
    local id, st = ctx.creature, s(ctx.creature)
    local phase = bq.getPhase(id)
    if phase == 1 and ctx.health < 0.66 then
      bq.setPhase(id, 2)
      bq.say(id, "THE FORGE WAKES.")
      st.molten = bq.now() + 1
    elseif phase == 2 and ctx.health < 0.33 then
      bq.setPhase(id, 3)
      bq.say(id, "SENTINELS. BURN THEM.")
      bq.applyStatus(id, "enraged", id)
      for i, m in ipairs(bq.markers(id, "pillar_")) do
        if i % 2 == 1 then bq.spawnCreature("iron_sentinel", m.x, m.y, m.z, id) end
      end
      st.molten = bq.now() + 2
    end
    phase = bq.getPhase(id)
    if (phase >= 2 or ctx.heroic) and bq.now() >= st.molten then
      st.molten = bq.now() + (phase == 3 and 4 or phase == 2 and 6 or 8)
      for _, p in ipairs(bq.playersNear(id, 30)) do
        local e = bq.entity(p)
        if e then
          bq.telegraph(id, "molten_floor", e.x, e.y, e.z)
          if phase == 3 then bq.telegraph(id, "molten_floor", e.x + 3, e.y, e.z - 2) end
        end
      end
    end
  end,

  onDeath = function(ctx)
    state[ctx.creature] = nil
    bq.say(ctx.creature, "THE... FIRE... GOES... OUT.")
  end,
}
