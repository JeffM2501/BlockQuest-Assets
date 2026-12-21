-- The Frost Wight, boss of the Frozen Barrow (docs/DUNGEONS.md).
--   Phase 1 (from the pull): heavy blows and Wight's Cleave (a telegraphed circle that chills).
--   Phase 2 (below 66% health): an Ice Shard at two of the four pillars (Stage 15 balance). A
--   shard that dies shatters: a circle where it fell, 0.8 s to step off.
--   Phase 3 (below 33%): enrages, raises shards at the other two pillars, and freezes the floor
--   under each player every 5 seconds (Frozen Floor holds you in place).
--   Heroic (Stage 15): a shard at every pillar in both phases, and the floor freezes from phase 2,
--   every 7 seconds.
-- Hooks get ctx = { creature, id, phase, health (0..1), heroic, target / source / killer }.
-- State is kept per Wight (one script serves every instance).

local state = {}

local function s(id)
  state[id] = state[id] or { floor = 0, shards = {} }
  return state[id]
end

-- A shard at the pillars from `from` to `n`; Heroic, at every pillar.
local function raiseShards(boss, heroic, from, n)
  for i, m in ipairs(bq.markers(boss, "pillar_")) do
    if heroic or (i >= from and i <= n) then
      bq.spawnCreature("ice_shard", m.x, m.y, m.z, boss)
    end
  end
end

-- Shards shatter where they fall: the Wight remembers where each one stood, and when one is
-- gone from its summons it bursts there (a dead shard can't cast for itself).
local function watchShards(boss, st)
  local alive = {}
  for _, sid in ipairs(bq.summons(boss)) do
    alive[sid] = true
    local e = bq.entity(sid)
    if e then st.shards[sid] = { x = e.x, y = e.y, z = e.z } end
  end
  for sid, at in pairs(st.shards) do
    if not alive[sid] then
      bq.telegraph(boss, "shatter", at.x, at.y, at.z)
      st.shards[sid] = nil
    end
  end
end

return {
  onAggro = function(ctx)
    state[ctx.creature] = { floor = 0, shards = {} }
    bq.setPhase(ctx.creature, 1)
    bq.say(ctx.creature, "The barrow is cold. You will be colder.")
  end,

  onTick = function(ctx)
    local id, st = ctx.creature, s(ctx.creature)
    local phase = bq.getPhase(id)
    if phase == 1 and ctx.health < 0.66 then
      bq.setPhase(id, 2)
      bq.say(id, "Shards of the barrow, rise!")
      raiseShards(id, ctx.heroic, 1, 2)
      st.floor = bq.now() + 2
    elseif phase == 2 and ctx.health < 0.33 then
      bq.setPhase(id, 3)
      bq.say(id, "Freeze where you stand!")
      bq.applyStatus(id, "enraged", id)
      raiseShards(id, ctx.heroic, 3, 4)
      st.floor = bq.now() + 2
    end
    watchShards(id, st)
    phase = bq.getPhase(id)
    if (phase == 3 or (ctx.heroic and phase == 2)) and bq.now() >= st.floor then
      st.floor = bq.now() + (phase == 3 and 5 or 7)
      for _, p in ipairs(bq.playersNear(id, 30)) do
        local e = bq.entity(p)
        if e then bq.telegraph(id, "frozen_floor", e.x, e.y, e.z) end
      end
    end
  end,

  onDeath = function(ctx)
    state[ctx.creature] = nil
    bq.say(ctx.creature, "The cold... lets go...")
  end,
}
