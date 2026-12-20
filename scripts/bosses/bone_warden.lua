-- The Bone Warden, boss of the Sunken Crypt (docs/DUNGEONS.md).
--   Phase 1 (from the pull): cleaves (its melee swing) and Cleaving Slam (a telegraphed circle).
--   Phase 2 (below 66% health): calls skeleton archers to the four pillars.
--   Phase 3 (below 33%): enrages, raises Bone Aegis (85% less damage) while its archers live, and
--   rains Bone Storm circles on everyone every few seconds.
--   Heroic (Stage 15): the Bone Storm starts in phase 2, one circle at each player every 7 seconds.
-- Hooks get ctx = { creature, id, phase, health (0..1), heroic, target / source / killer }.
-- State is kept per Warden (one script serves every instance).

local state = {}

local function s(id)
  state[id] = state[id] or { storm = 0 }
  return state[id]
end

local function summonArchers(boss)
  for _, m in ipairs(bq.markers(boss, "pillar_")) do
    bq.spawnCreature("skeleton_archer", m.x, m.y, m.z, boss)
  end
end

return {
  onAggro = function(ctx)
    state[ctx.creature] = { storm = 0 }
    bq.setPhase(ctx.creature, 1)
    bq.say(ctx.creature, "Who disturbs the crypt? Your bones will guard it with mine!")
  end,

  onTick = function(ctx)
    local id, st = ctx.creature, s(ctx.creature)
    local phase = bq.getPhase(id)
    if phase == 1 and ctx.health < 0.66 then
      bq.setPhase(id, 2)
      bq.say(id, "Rise, my archers!")
      summonArchers(id)
      st.storm = bq.now() + 2
    elseif phase == 2 and ctx.health < 0.33 then
      bq.setPhase(id, 3)
      bq.say(id, "Enough! The storm takes you all!")
      bq.applyStatus(id, "enraged", id)
      bq.applyStatus(id, "bone_aegis", id)
      summonArchers(id)
      st.storm = bq.now() + 2
    end
    if ctx.heroic and bq.getPhase(id) == 2 and bq.now() >= st.storm then
      st.storm = bq.now() + 7
      for _, p in ipairs(bq.playersNear(id, 30)) do
        local e = bq.entity(p)
        if e then bq.telegraph(id, "bone_storm", e.x, e.y, e.z) end
      end
    end
    if bq.getPhase(id) == 3 then
      -- The aegis holds only while archers stand.
      if #bq.summons(id) == 0 and bq.hasStatus(id, "bone_aegis") then
        bq.removeStatus(id, "bone_aegis")
        bq.say(id, "My guard... broken!")
      end
      if bq.now() >= st.storm then
        st.storm = bq.now() + 5
        for _, p in ipairs(bq.playersNear(id, 30)) do
          local e = bq.entity(p)
          if e then
            bq.telegraph(id, "bone_storm", e.x, e.y, e.z)
            bq.telegraph(id, "bone_storm", e.x + 3, e.y, e.z + 2)
          end
        end
      end
    end
  end,

  onDeath = function(ctx)
    state[ctx.creature] = nil
    bq.say(ctx.creature, "The crypt... is yours...")
  end,
}
