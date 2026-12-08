-- Helpers for town layout scripts (docs/TOWNS.md). `local T = require("townlib")`.
--
-- Everything here only calls ctx.* and ctx.rng, so layouts stay deterministic. Conventions:
--   * a part's front (its door) faces south as authored; ctx.facing(dir) turns it to `dir`;
--   * a "frontage" is one side of a straight, axis-aligned road where lots face the road.

local T = {}

T.DIRS = { N = { 0, -1 }, E = { 1, 0 }, S = { 0, 1 }, W = { -1, 0 } }
T.OPPOSITE = { N = "S", S = "N", E = "W", W = "E" }
T.ORDER = { "N", "E", "S", "W" }

-- Copy `extra` fields into `t` (in a fixed order, so nothing depends on table order).
local function merged(t, extra)
  if extra then
    local keys = {}
    for k in pairs(extra) do keys[#keys + 1] = k end
    table.sort(keys)
    for _, k in ipairs(keys) do t[k] = extra[k] end
  end
  return t
end
T.merged = merged

-- A straight road (and its record, for frontages).
function T.road(ctx, x1, z1, x2, z2, width, block)
  local r = { x1 = x1, z1 = z1, x2 = x2, z2 = z2, width = width or 3, block = block or "gravel" }
  ctx.road(r)
  return r
end

-- Where a part with x-extent xs and z-extent zs goes on a frontage at along-road offset `t`.
-- Returns the centre and the rotation.
local function lotCentre(ctx, f, part, t)
  local rot = ctx.facing(f.facing)
  local xs, zs = ctx.size(part, rot)
  local half = (f.road.width + 1) // 2 + (f.setback or 1)
  if f.road.z1 == f.road.z2 then           -- road along x
    local x = t + xs // 2
    if f.side == "N" then                  -- lots north of the road, facing south
      local front = f.road.z1 - half
      return x, front - zs + 1 + zs // 2, rot, xs
    else                                   -- lots south, facing north
      local front = f.road.z1 + half
      return x, front + zs // 2, rot, xs
    end
  else                                     -- road along z
    local z = t + zs // 2
    if f.side == "E" then                  -- lots east, facing west
      local front = f.road.x1 + half
      return front + xs // 2, z, rot, zs
    else                                   -- lots west, facing east
      local front = f.road.x1 - half
      return front - xs + 1 + xs // 2, z, rot, zs
    end
  end
end

-- One side of a road. side = the side the lots are on; they face the road.
function T.frontage(road, side, setback, tag)
  return { road = road, side = side, facing = T.OPPOSITE[side], setback = setback or 1, tag = tag,
           from = math.min(road.z1 == road.z2 and road.x1 or road.z1, road.z1 == road.z2 and road.x2 or road.z2),
           to = math.max(road.z1 == road.z2 and road.x1 or road.z1, road.z1 == road.z2 and road.x2 or road.z2) }
end

-- Try to put `part` somewhere along the frontage (first fit from the start, step 2).
-- Returns the placement, or nil and the last reason a lot was refused.
function T.place_on(ctx, f, part, extra)
  local t, why = f.from, "frontage too short"
  while t <= f.to do
    local x, z, rot, along = lotCentre(ctx, f, part, t)
    if t + along - 1 > f.to then return nil, why end
    local placed, reason = ctx.place(merged({ part = part, x = x, z = z, rot = rot }, extra))
    if placed then return placed end
    why = reason
    t = t + 2
  end
  return nil, why
end

-- Fill a frontage with parts from `pick()` (called per lot; nil = stop), `gap` cells apart.
function T.fill(ctx, f, pick, gap, extra)
  local t, n, misses = f.from, 0, 0
  while t <= f.to and misses < 40 do
    local part = pick()
    if not part then break end
    local x, z, rot, along = lotCentre(ctx, f, part, t)
    if t + along - 1 > f.to then
      misses = misses + 1
      t = t + 1
    else
      local placed = ctx.place(merged({ part = part, x = x, z = z, rot = rot }, extra))
      if placed then
        n = n + 1
        t = t + along + (gap or 1)
      else
        misses = misses + 1
        t = t + 2
      end
    end
  end
  return n
end

-- Place each id of `required` on the first frontage (in order) that takes it. Returns how many.
function T.place_required(ctx, required, frontages, extra)
  local n = 0
  for i, part in ipairs(required) do
    local why = "no frontages"
    for _, f in ipairs(frontages) do
      local placed, reason = T.place_on(ctx, f, part, extra)
      if placed then
        n = n + 1
        break
      end
      why = reason or why
    end
    if n < i then ctx.log("required " .. part .. ": nowhere fits (last: " .. tostring(why) .. ")") end
  end
  return n
end

-- A square wall from (x1, z1) to (x2, z2) (the corner towers' centres), gates in the middle of
-- the sides listed in `gates` (e.g. { N = true, S = true }). Pieces sit edge to edge (gap 0);
-- each levels its own ground, so the wall steps over hills. Returns the gate positions by side.
function T.wall_ring(ctx, x1, z1, x2, z2, gates, extra)
  local tw = ctx.size("wall_tower")            -- the corner tower's side
  local gateW = ctx.size("wall_gate")          -- the gatehouse's length along the wall
  local opts = merged({ gap = 0, max_slope = 14 }, extra)
  local out = {}
  for _, c in ipairs({ { x1, z1 }, { x2, z1 }, { x1, z2 }, { x2, z2 } }) do
    ctx.place(merged({ part = "wall_tower", x = c[1], z = c[2], rot = 0 }, opts))
  end
  -- Fill [a, b] along one side with wall pieces of 12, 6, 3 and 1.
  local function run(side, a, b, line)
    local along = side == "N" or side == "S"
    local rot = along and 0 or 1
    while a <= b do
      local placed = false
      for _, len in ipairs({ 12, 6, 3, 1 }) do
        if b - a + 1 >= len then
          local x, z
          if along then x, z = a + len // 2, line else x, z = line, a + len // 2 end
          if ctx.place(merged({ part = "wall_" .. len, x = x, z = z, rot = rot }, opts)) then
            a = a + len
            placed = true
            break
          end
        end
      end
      if not placed then a = a + 1 end      -- too steep or blocked: leave a breach
    end
  end
  local function side(name, a, b, line)
    local inner_a, inner_b = a + tw // 2 + 1, b - tw // 2 - 1
    if gates[name] then
      local mid = (a + b) // 2
      local x, z
      if name == "N" or name == "S" then x, z = mid, line else x, z = line, mid end
      local g = ctx.place(merged({ part = "wall_gate", x = x, z = z, rot = ctx.facing(name) }, opts))
      if g then
        out[name] = { x = x, z = z, y = g.y }
        run(name, inner_a, mid - gateW // 2 - 1, line)
        run(name, mid + gateW // 2 + 1, inner_b, line)
        return
      end
    end
    run(name, inner_a, inner_b, line)
  end
  side("N", x1, x2, z1)
  side("S", x1, x2, z2)
  side("W", z1, z2, x1)
  side("E", z1, z2, x2)
  return out
end

-- A picker that hands out `list` entries at random (by weight field `w`, default 1).
function T.picker(ctx, list)
  return function()
    local e = ctx.rng.weighted(list, "w")
    return e and e.id
  end
end

-- Stalls around a square plaza (centre cx, cz, half size h), facing in. Vendors from `stalls`.
function T.stalls_around(ctx, cx, cz, h, stalls)
  local n = 0
  local sides = { { "N", cx - h + 4, cz - h + 3 }, { "S", cx + h - 4, cz + h - 3 },
                  { "W", cx - h + 3, cz + h - 4 }, { "E", cx + h - 3, cz - h + 4 } }
  for i, part in ipairs(stalls) do
    local s = sides[(i - 1) % 4 + 1]
    local step = ((i - 1) // 4) * 8
    local x, z = s[2], s[3]
    if s[1] == "N" then x = x + step elseif s[1] == "S" then x = x - step
    elseif s[1] == "W" then z = z - step else z = z + step end
    -- A stall's front faces the middle of the square.
    local placed, why = ctx.place({ part = part, x = x, z = z, rot = ctx.facing(T.OPPOSITE[s[1]]), on_plaza = true, gap = 0 })
    if placed then n = n + 1 else ctx.log("stall " .. part .. ": " .. tostring(why)) end
  end
  return n
end

return T
