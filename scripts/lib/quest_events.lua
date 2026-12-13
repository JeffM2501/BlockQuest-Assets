-- Escort and defend objectives (docs/QUESTS.md#escort-and-defend).
--
-- A quest step is a {"script": key} objective. A quest script starts an event for a player with
-- events.escort{...} or events.defend{...}; it spawns a "ward" (a passive creature whose hook
-- module is scripts/creatures/quest_ward.lua) and, when the ward gets through, calls
-- bq.quests.advance(player, key). If the ward dies or the player abandons it, the quest fails
-- (bq.quests.fail) and can be taken again.
--
-- State lives here, keyed by the ward's entity id. A reload of this file forgets it: the wards
-- then remove themselves and the players start again (talk to the giver, see the quest script).

local events = {}

local runs = {}   -- ward id -> run
local owner = {}  -- player .. "/" .. quest -> ward id

local function dist2(a, b)
  local dx, dz = a.x - b.x, a.z - b.z
  return math.sqrt(dx * dx + dz * dz)
end

local function slot(player, quest) return tostring(player) .. "/" .. quest end

-- A dry spot about `r` metres from (x, z), trying a few directions starting at `angle`.
local function dryNear(x, z, r, angle)
  for i = 0, 7 do
    local a = angle + i * 0.785
    local px, pz = x + math.cos(a) * r, z + math.sin(a) * r
    local y, wet = bq.groundY(px, pz)
    if not wet then return { x = px, y = y, z = pz } end
  end
  return nil
end

local function finish(ward, keepWard)
  local run = runs[ward]
  if not run then return end
  runs[ward] = nil
  if owner[slot(run.player, run.quest)] == ward then owner[slot(run.player, run.quest)] = nil end
  for _, add in ipairs(bq.summons(ward)) do bq.despawn(add) end
  if not keepWard then bq.despawn(ward) end
end

local function fail(ward, why)
  local run = runs[ward]
  if not run then return end
  bq.quests.fail(run.player, run.quest, why)
  finish(ward)
end

local function spawnWard(o, at)
  local ward = bq.spawnCreature(o.creature, at.x, at.y, at.z, o.player)
  if ward == 0 then return nil end
  return ward
end

-- Is an escort or defence of this quest under way for the player?
function events.running(player, quest)
  local ward = owner[slot(player, quest)]
  return ward ~= nil and runs[ward] ~= nil
end

-- The ward of the player's escort or defence of this quest (an entity id), or nil.
function events.ward(player, quest)
  if not events.running(player, quest) then return nil end
  return owner[slot(player, quest)]
end

-- Send any idle adds back at the ward (a leashed one walks home, then comes again).
local function pressAttack(ward)
  local adds = bq.summons(ward)
  for _, add in ipairs(adds) do
    local e = bq.entity(add)
    if e and e.target == 0 then bq.attack(add, ward) end
  end
  return #adds
end

local function spawnAdds(ward, list, around, radius)
  local base = bq.random() * 6.283
  for i, creature in ipairs(list) do
    local at = dryNear(around.x, around.z, radius, base + i * 6.283 / #list)
    if at then
      local add = bq.spawnCreature(creature, at.x, at.y + 0.5, at.z, ward)
      if add ~= 0 then bq.attack(add, ward) end
    end
  end
end

-- The player stayed away too long (or left): the event fails. Returns true when it did.
local function leftBehind(ward, run, me, maxAway, grace, why)
  local p = bq.entity(run.player)
  if p and p.alive and dist2(p, me) <= maxAway then
    run.awaySince = nil
    return false
  end
  run.awaySince = run.awaySince or bq.now()
  if bq.now() - run.awaySince > grace then
    fail(ward, why)
    return true
  end
  return false
end

-- Checks every event makes each tick. Returns true when the run ended.
local function gone(ward, run)
  if not bq.player(run.player) then finish(ward) return true end
  local status = bq.quests.status(run.player, run.quest)
  if status ~= "active" and not run.arrived then finish(ward) return true end
  return false
end

-- ---- escort --------------------------------------------------------------------------------

-- events.escort{player, quest, key, creature, to = {x, y, z}, ambushes = { {at = 0..1,
--   creatures = {...}}, ... }, lines = {start, wait, ambush, arrive, killed, left}} -> true, or
--   false, why. `start` .. `arrive` are said aloud; `killed` and `left` are why the quest fails.
-- The creature appears beside the player and walks to `to` in legs, waiting while the player is
-- more than 20 m behind and while an ambush lives. Each ambush springs when that share of the way
-- is behind it. The player more than 80 m away (or dead) for 45 s: the quest fails.
function events.escort(o)
  if events.running(o.player, o.quest) then return false, "already under way" end
  local p = bq.entity(o.player)
  if not p then return false, "no such player" end
  local at = dryNear(p.x, p.z, 2, bq.random() * 6.283)
  if not at then return false, "no room here" end
  local ward = spawnWard(o, at)
  if not ward then return false, "couldn't spawn" end
  local run = { kind = "escort", player = o.player, quest = o.quest, key = o.key, to = o.to,
    ambushes = o.ambushes or {}, sprung = 0, lines = o.lines or {},
    total = math.max(1, dist2(at, o.to)), last = { x = at.x, z = at.z }, lastMoved = bq.now(), legAt = 0 }
  runs[ward] = run
  owner[slot(o.player, o.quest)] = ward
  if run.lines.start then bq.say(ward, run.lines.start) end
  return true
end

local function tickEscort(ward, run, me)
  local now = bq.now()
  if run.arrived then
    if now >= run.leaveAt then finish(ward) end
    return
  end
  if dist2(me, run.to) <= 6 then
    run.arrived = true
    run.leaveAt = now + 8
    bq.moveTo(ward, me.x, me.y, me.z)
    bq.quests.advance(run.player, run.key)
    if run.lines.arrive then bq.say(ward, run.lines.arrive) end
    return
  end
  if leftBehind(ward, run, me, 80, 45, run.lines.left or "you left them behind") then return end

  -- An ambush when its share of the way is behind.
  local done = 1 - dist2(me, run.to) / run.total
  local nextAmbush = run.ambushes[run.sprung + 1]
  if nextAmbush and done >= nextAmbush.at and pressAttack(ward) == 0 then
    run.sprung = run.sprung + 1
    spawnAdds(ward, nextAmbush.creatures, me, 12)
    bq.moveTo(ward, me.x, me.y, me.z)
    if run.lines.ambush then bq.say(ward, run.lines.ambush) end
    return
  end
  if pressAttack(ward) > 0 then
    bq.moveTo(ward, me.x, me.y, me.z) -- stand still while it's attacked
    return
  end

  -- Wait for the player.
  local p = bq.entity(run.player)
  if not p or not p.alive or dist2(p, me) > 20 then
    bq.moveTo(ward, me.x, me.y, me.z)
    if not run.waiting and run.lines.wait then bq.say(ward, run.lines.wait) end
    run.waiting = true
    run.lastMoved = now
    return
  end
  run.waiting = false

  -- Stuck (no metre gained in 8 s): try a side step.
  if dist2(me, run.last) > 1 then
    run.last = { x = me.x, z = me.z }
    run.lastMoved = now
  end
  local sidestep = now - run.lastMoved > 8
  -- The next leg: up to 20 m toward the goal, on dry ground; a new one every 4 s or near its end.
  if sidestep or now >= run.legAt or (run.leg and dist2(me, run.leg) < 3) then
    local dx, dz = run.to.x - me.x, run.to.z - me.z
    local d = math.sqrt(dx * dx + dz * dz)
    local step = math.min(20, d)
    local angle = math.atan(dz, dx)
    if sidestep then
      angle = angle + (bq.random() < 0.5 and -1.2 or 1.2)
      step = 8
      run.lastMoved = now
    end
    local leg = step >= d and { x = run.to.x, y = run.to.y, z = run.to.z } or dryNear(me.x, me.z, step, angle)
    if leg then
      run.leg = leg
      bq.moveTo(ward, leg.x, leg.y, leg.z)
    end
    run.legAt = now + 4
  end
end

-- ---- defend --------------------------------------------------------------------------------

-- events.defend{player, quest, key, creature, at = {x, y, z} (default: beside the player),
--   waves = { {after = seconds, creatures = {...}}, ... }, radius = 22, lines = {start, wave
--   ("%d of %d"), done, killed, left}} -> true, or false, why. The creature stands still; each wave comes `after` seconds
-- once the one before is beaten, from `radius` metres off, and goes for it. Every wave beaten:
-- the step advances. The player more than 50 m away (or dead) for 30 s: the quest fails.
function events.defend(o)
  if events.running(o.player, o.quest) then return false, "already under way" end
  local p = bq.entity(o.player)
  if not p then return false, "no such player" end
  local at = o.at or dryNear(p.x, p.z, 2, bq.random() * 6.283)
  if not at then return false, "no room here" end
  local ward = spawnWard(o, at)
  if not ward then return false, "couldn't spawn" end
  local waves = o.waves or {}
  local run = { kind = "defend", player = o.player, quest = o.quest, key = o.key, waves = waves,
    wave = 0, radius = o.radius or 22, lines = o.lines or {}, nextWave = bq.now() + (waves[1] and waves[1].after or 5) }
  runs[ward] = run
  owner[slot(o.player, o.quest)] = ward
  if run.lines.start then bq.say(ward, run.lines.start) end
  return true
end

local function tickDefend(ward, run, me)
  local now = bq.now()
  if run.arrived then
    if now >= run.leaveAt then finish(ward) end
    return
  end
  if leftBehind(ward, run, me, 50, 30, run.lines.left or "you went too far away") then return end
  local alive = pressAttack(ward)
  if alive > 0 then
    run.nextWave = nil
    return
  end
  if run.wave >= #run.waves then
    run.arrived = true
    run.leaveAt = now + 8
    bq.quests.advance(run.player, run.key)
    if run.lines.done then bq.say(ward, run.lines.done) end
    return
  end
  if not run.nextWave then run.nextWave = now + run.waves[run.wave + 1].after end
  if now >= run.nextWave then
    run.wave = run.wave + 1
    run.nextWave = nil
    spawnAdds(ward, run.waves[run.wave].creatures, me, run.radius)
    if run.lines.wave then bq.say(ward, string.format(run.lines.wave, run.wave, #run.waves)) end
  end
end

-- ---- the ward's hooks (scripts/creatures/quest_ward.lua) -------------------------------------

function events.tick(ward)
  local run = runs[ward]
  if not run then bq.despawn(ward) return end -- forgotten by a reload
  if gone(ward, run) then return end
  local me = bq.entity(ward)
  if not me then finish(ward) return end
  if run.kind == "escort" then tickEscort(ward, run, me) else tickDefend(ward, run, me) end
end

function events.died(ward)
  local run = runs[ward]
  if not run then return end
  fail(ward, run.lines.killed or "they were killed")
end

return events
