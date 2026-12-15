-- Walled towns and cities (docs/TOWNS.md): a paved market square in the middle, four main roads
-- out to the gates, ring roads, districts by quarter, a wall, and farms outside it.
-- One script serves several town types; their ctx.params pick the parts and sizes:
--   market_half     half the side of the market square (default 9)
--   rings           ring road offsets from the square's edge, e.g. { 16 } or { 16, 40 }
--   wall            true: a wall with corner towers and four gates (default true)
--   wall_margin     metres between the wall and the edge of the town square (farm belt; 20)
--   road / paving   road and square blocks
--   stalls          market stall parts, in order
--   quarters        { NE = {parts}, NW = {...}, SE = {...}, SW = {...} }: required buildings
--   houses          filler houses: { { id = "house_small", w = 3 }, ... }
--   centerpiece     the market square's middle (default "market_well"; cities: "fountain")
--   water           wells and ponds among the houses: { { id = "well", w = 2 }, ... }
--   water_chance    the chance each lot gets one of those instead of a house (default 0.07)
--   farms           farm parts outside the wall (same form as houses)
--   farms_per_house farm parts wanted per house (default 1/6), at least farms_min (default 4):
--                   bigger towns get more farms. They go along the main roads outside the wall,
--                   then along a farm track that runs around the outside of the wall.
--   (a mailbox stands beside the arrival spot when the part exists: docs/SOCIAL.md#mail)
--   signs           false: no signposts. Otherwise a town_sign stands by each main road where it
--                   leaves the town, facing travellers coming in (the client writes the name on it)
local T = require("townlib")

local function layout(ctx)
  local P = ctx.params
  local cx, cz, R = ctx.x, ctx.z, ctx.radius
  local mh = P.market_half or 9
  local road = P.road or "gravel"
  local paving = P.paving or "cobblestone"
  local rings = P.rings or { 16 }
  local hasWall = P.wall ~= false
  local W = R - (P.wall_margin or 20)        -- the wall's half size

  -- 1. The market square, its well and stalls.
  local ok, why = ctx.plaza({ x1 = cx - mh, z1 = cz - mh, x2 = cx + mh, z2 = cz + mh, block = paving, leveling = 3 })
  if not ok then error("market square: " .. tostring(why)) end
  ctx.place({ part = P.centerpiece or "market_well", x = cx, z = cz, on_plaza = true })
  T.stalls_around(ctx, cx, cz, mh, P.stalls or { "stall_general", "stall_metal", "stall_tailor", "stall_jeweler" })
  -- Visitors arrive just south of the centrepiece (not in a fountain's pool).
  local centre = ctx.part(P.centerpiece or "market_well")
  local arrive = centre and math.floor(math.max(centre.sx, centre.sz) / 2) + 2 or 3
  ctx.spawn_point(cx, cz + arrive)
  -- The mailbox (docs/SOCIAL.md#mail) beside where visitors arrive.
  if ctx.part("mailbox") then
    for _, off in ipairs({ { 3, 0 }, { -3, 0 }, { 3, 2 }, { -3, 2 }, { 4, -2 } }) do
      if ctx.place({ part = "mailbox", x = cx + off[1], z = cz + arrive + off[2], rot = ctx.facing("S"), on_plaza = true, gap = 0 }) then break end
    end
  end

  -- 2. The wall first (roads then keep buildings off their lines; gates sit on the roads).
  if hasWall then
    T.wall_ring(ctx, cx - W, cz - W, cx + W, cz + W, { N = true, E = true, S = true, W = true })
  end

  -- 3. Main roads from the square out to the gates (and on to the edge for the farms).
  local edge = R - 3
  local mains = {
    N = T.road(ctx, cx, cz - mh - 1, cx, cz - edge, 4, road),
    S = T.road(ctx, cx, cz + mh + 1, cx, cz + edge, 4, road),
    W = T.road(ctx, cx - mh - 1, cz, cx - edge, cz, 4, road),
    E = T.road(ctx, cx + mh + 1, cz, cx + edge, cz, 4, road),
  }
  -- 3b. Signposts: one by each main road near the edge of the town, on the right of a traveller
  -- coming in and facing them. The client writes the town's name on the board (docs/TOWNS.md).
  if P.signs ~= false and ctx.part("town_sign") then
    for _, s in ipairs({ { "N", 0, -1 }, { "E", 1, 0 }, { "S", 0, 1 }, { "W", -1, 0 } }) do
      local dir, ox, oz = s[1], s[2], s[3]
      local rx, rz = oz, -ox -- the traveller's right, walking in
      for back = 0, 8, 2 do  -- nudged inwards where the edge is too steep
        local d = edge - 3 - back
        if ctx.place({ part = "town_sign", x = cx + ox * d + rx * 5, z = cz + oz * d + rz * 5, rot = ctx.facing(dir), gap = 0 }) then break end
      end
    end
  end

  local ringRoads = {}
  for _, off in ipairs(rings) do
    local r = mh + off
    if r + 8 < W or not hasWall then
      ringRoads[#ringRoads + 1] = {
        N = T.road(ctx, cx - r, cz - r, cx + r, cz - r, 3, road),
        S = T.road(ctx, cx - r, cz + r, cx + r, cz + r, 3, road),
        W = T.road(ctx, cx - r, cz - r, cx - r, cz + r, 3, road),
        E = T.road(ctx, cx + r, cz - r, cx + r, cz + r, 3, road),
        r = r,
      }
    end
  end

  -- 4. Frontages by quarter. A main road's two sides belong to the quarters either side of it;
  -- a ring road's sides split at the main road crossing it.
  local inner = hasWall and (W - 4) or (R - 6)
  local F = { NE = {}, NW = {}, SE = {}, SW = {} }
  local function add(q, f) F[q][#F[q] + 1] = f end
  local function clipped(rd, a, b)
    -- A copy of a road record limited to [a, b] along it (for frontages only).
    local c = { x1 = rd.x1, z1 = rd.z1, x2 = rd.x2, z2 = rd.z2, width = rd.width }
    if rd.z1 == rd.z2 then c.x1, c.x2 = a, b else c.z1, c.z2 = a, b end
    return c
  end
  -- Main roads, inside the wall.
  add("NE", T.frontage(clipped(mains.N, cz - inner, cz - mh - 3), "E"))
  add("NW", T.frontage(clipped(mains.N, cz - inner, cz - mh - 3), "W"))
  add("SE", T.frontage(clipped(mains.S, cz + mh + 3, cz + inner), "E"))
  add("SW", T.frontage(clipped(mains.S, cz + mh + 3, cz + inner), "W"))
  add("NE", T.frontage(clipped(mains.E, cx + mh + 3, cx + inner), "N"))
  add("SE", T.frontage(clipped(mains.E, cx + mh + 3, cx + inner), "S"))
  add("NW", T.frontage(clipped(mains.W, cx - inner, cx - mh - 3), "N"))
  add("SW", T.frontage(clipped(mains.W, cx - inner, cx - mh - 3), "S"))
  -- Ring roads: both sides, each half in its quarter.
  for _, rr in ipairs(ringRoads) do
    local r = rr.r
    for _, side in ipairs({ "N", "S" }) do
      local rd = rr[side]
      local q = side == "N" and "N" or "S"
      for _, s in ipairs({ "N", "S" }) do
        add(q .. "W", T.frontage(clipped(rd, cx - r, cx - 3), s))
        add(q .. "E", T.frontage(clipped(rd, cx + 3, cx + r), s))
      end
    end
    for _, side in ipairs({ "W", "E" }) do
      local rd = rr[side]
      for _, s in ipairs({ "W", "E" }) do
        add("N" .. side, T.frontage(clipped(rd, cz - r, cz - 3), s))
        add("S" .. side, T.frontage(clipped(rd, cz + 3, cz + r), s))
      end
    end
  end

  -- 5. Required buildings, each in its quarter first, then anywhere.
  local quarters = P.quarters or {}
  local order = { "NE", "NW", "SE", "SW" }
  for _, q in ipairs(order) do
    local frontages = {}
    for _, f in ipairs(F[q]) do frontages[#frontages + 1] = f end
    for _, other in ipairs(order) do
      if other ~= q then
        for _, f in ipairs(F[other]) do frontages[#frontages + 1] = f end
      end
    end
    T.place_required(ctx, quarters[q] or {}, frontages)
  end

  -- 6. Houses everywhere left, with a well or a pond here and there.
  local pickHouse = T.picker(ctx, P.houses or { { id = "house_small" }, { id = "house_medium" } })
  local pickWater = P.water and T.picker(ctx, P.water)
  local function houses()
    if pickWater and ctx.rng.chance(P.water_chance or 0.07) then return pickWater() end
    return pickHouse()
  end
  for _, q in ipairs(order) do
    for _, f in ipairs(F[q]) do T.fill(ctx, f, houses, ctx.rng.int(1, 2)) end
  end

  -- 7. Farms outside the wall, along the main roads (or outside the last ring with no wall), then
  -- along a farm track around the wall, until the town has as many as its houses need.
  if P.farms then
    local want = math.max(P.farms_min or 4, math.ceil(ctx.count("house") * (P.farms_per_house or (1 / 6))))
    local pickFarm = T.picker(ctx, P.farms)
    local function farms()
      if ctx.count("farm") >= want then return nil end
      return pickFarm()
    end
    -- The farm track: a ring road just outside the wall (or the last ring), laid first so the
    -- farms keep off it. Farms go along the main roads beyond it, then all round its outer side.
    local track = hasWall and (W + 6) or (ringRoads[#ringRoads] and ringRoads[#ringRoads].r + 4 or mh + 20)
    local ring
    if R - 4 - (track + 3) >= 9 then
      ring = {
        N = T.road(ctx, cx - track, cz - track, cx + track, cz - track, 3, road),
        S = T.road(ctx, cx - track, cz + track, cx + track, cz + track, 3, road),
        W = T.road(ctx, cx - track, cz - track, cx - track, cz + track, 3, road),
        E = T.road(ctx, cx + track, cz - track, cx + track, cz + track, 3, road),
      }
    end
    local from = ring and (track + 3) or track
    local to = R - 4
    if to - from > 8 then
      T.fill(ctx, T.frontage(clipped(mains.N, cz - to, cz - from), "E"), farms, 2)
      T.fill(ctx, T.frontage(clipped(mains.N, cz - to, cz - from), "W"), farms, 2)
      T.fill(ctx, T.frontage(clipped(mains.S, cz + from, cz + to), "E"), farms, 2)
      T.fill(ctx, T.frontage(clipped(mains.S, cz + from, cz + to), "W"), farms, 2)
      T.fill(ctx, T.frontage(clipped(mains.E, cx + from, cx + to), "N"), farms, 2)
      T.fill(ctx, T.frontage(clipped(mains.E, cx + from, cx + to), "S"), farms, 2)
      T.fill(ctx, T.frontage(clipped(mains.W, cx - to, cx - from), "N"), farms, 2)
      T.fill(ctx, T.frontage(clipped(mains.W, cx - to, cx - from), "S"), farms, 2)
    end
    if ring then
      for _, side in ipairs(T.ORDER) do T.fill(ctx, T.frontage(ring[side], side), farms, 2) end
    end
    if ctx.count("farm") < want then ctx.log(string.format("farms: %d of %d fit", ctx.count("farm"), want)) end
  end

  ctx.log(string.format("%s: %d temple, %d market, %d crafting, %d guild, %d guard, %d wall, %d farm, %d house",
    ctx.id, ctx.count("temple"), ctx.count("market"), ctx.count("crafting"), ctx.count("guild"), ctx.count("guard"),
    ctx.count("wall"), ctx.count("farm"), ctx.count("house")))
end

return { layout = layout }
