-- The mountain hold (docs/TOWNS.md): a town dug into a mountainside. A gatehouse stands on the
-- downhill face; descending tunnels lead into the rock until it is deep enough for the great hall
-- (the market); corridors join the hall to the other halls: forge, temple, barracks, guild,
-- dwellings and a mushroom farm. Every underground part shares one walking level, and parts join
-- doorway to doorway (gap 0), so the whole hold is one walkable space with the gate as its way out.
-- The gate and tunnels sit under a hill (ctx.mound): where the slope is too gentle to bury them,
-- the ground is raised over them, leaving a cut in front of the gate so its face and door stay open,
-- with a level apron at the door and a ramp down to the land.
-- params:
--   rooms        the halls to attach, required ones first
--   tunnels_max  most tunnel sections between the gate and the hall (default 4)
--   cover        rock (metres) the halls need above their roof (default 3)
local T = require("townlib")

-- Centre of a part of size (xs, zs) attached to the `side` of the placed rectangle r, on its axis.
local function beside(r, side, xs, zs)
  local mx, mz = (r.x1 + r.x2) // 2, (r.z1 + r.z2) // 2
  if side == "N" then return mx, r.z1 - zs + zs // 2 end
  if side == "S" then return mx, r.z2 + 1 + zs // 2 end
  if side == "W" then return r.x1 - xs + xs // 2, mz end
  return r.x2 + 1 + xs // 2, mz
end

local function layout(ctx)
  local P = ctx.params
  local cx, cz, R = ctx.x, ctx.z, ctx.radius
  local cover = P.cover or 3

  -- Is there `cover` metres of rock over a part of height sy standing at walking level y?
  local function covered(x1, z1, x2, z2, y, sy)
    local _, lo = ctx.ground(x1, z1, x2, z2)
    return lo >= y + sy + cover
  end

  -- 1. The gate on the downhill side: the lowest of four points half way to the edge.
  local dirs = {}
  for _, d in ipairs(T.ORDER) do
    local v = T.DIRS[d]
    dirs[#dirs + 1] = { d = d, h = ctx.height(cx + v[1] * R // 2, cz + v[2] * R // 2) }
  end
  table.sort(dirs, function(a, b) if a.h ~= b.h then return a.h < b.h end return a.d < b.d end)

  local gate, out
  for _, cand in ipairs(dirs) do
    local v = T.DIRS[cand.d]
    for _, frac in ipairs({ 0.5, 0.4, 0.6, 0.3 }) do
      local gx, gz = cx + math.floor(v[1] * R * frac), cz + math.floor(v[2] * R * frac)
      gate = ctx.place({ part = "hold_gate", x = gx, z = gz, rot = ctx.facing(cand.d), max_slope = 16 })
      if gate then out = cand.d break end
    end
    if gate then break end
  end
  if not gate then error("no slope takes the gate") end
  local inward = T.OPPOSITE[out]
  local rot = ctx.facing(out)
  local v = T.DIRS[out]
  ctx.spawn_point((gate.x1 + gate.x2) // 2 + v[1] * 8, (gate.z1 + gate.z2) // 2 + v[2] * 8)

  -- A road down from the gate and a guard tower beside it, if the slope allows.
  local gmx, gmz = (gate.x1 + gate.x2) // 2, (gate.z1 + gate.z2) // 2
  ctx.mound({ x1 = gate.x1, z1 = gate.z1, x2 = gate.x2, z2 = gate.z2, top = gate.top + 1, open = out, floor = gate.y })
  local reach = (out == "N" or out == "S") and (gate.z2 - gate.z1) // 2 or (gate.x2 - gate.x1) // 2
  -- (It starts 2 m out so its rounded end stays off the hill over the gate.)
  ctx.road({ x1 = gmx + v[1] * (reach + 2), z1 = gmz + v[2] * (reach + 2), x2 = gmx + v[1] * (reach + 24),
             z2 = gmz + v[2] * (reach + 24), width = 3, block = P.road or "gravel" })
  -- A signpost beside that road, on the right of a traveller walking up to the gate and facing
  -- them; the client writes the hold's name on it (docs/TOWNS.md "Signposts").
  if P.signs ~= false and ctx.part("town_sign") then
    for d = reach + 18, reach + 8, -2 do
      if ctx.place({ part = "town_sign", x = gmx + v[1] * d + v[2] * 4, z = gmz + v[2] * d - v[1] * 4, rot = rot, gap = 0, max_slope = 10 }) then break end
    end
  end
  -- The mailbox (docs/SOCIAL.md#mail): beside the road where visitors arrive, on the left.
  if ctx.part("mailbox") then
    for d = math.max(8, reach + 3), reach + 14, 2 do
      if ctx.place({ part = "mailbox", x = gmx + v[1] * d - v[2] * 3, z = gmz + v[2] * d + v[1] * 3, rot = rot, gap = 0, max_slope = 10 }) then break end
    end
  end

  -- 2. Tunnels into the rock until the hall fits under enough of it.
  local hallId = P.hall or "hold_hall"
  local tunnel = P.tunnel or "hold_tunnel_6"
  local drop = ctx.part(tunnel).sy - 7                     -- hold_tunnel_<drop>: height = drop + 7
  local hall = ctx.part(hallId)
  local last, y = gate, gate.y
  local placedHall
  for _ = 1, (P.tunnels_max or 4) do
    local txs, tzs = ctx.size(tunnel, rot)
    local tx, tz = beside(last, inward, txs, tzs)
    local t = ctx.place({ part = tunnel, x = tx, z = tz, rot = rot, y = y - drop, gap = 0 })
    if not t then break end
    last, y = t, y - drop
    ctx.mound({ x1 = t.x1, z1 = t.z1, x2 = t.x2, z2 = t.z2, top = t.top + cover })
    local hx, hz = beside(last, inward, hall.sx, hall.sz)
    local hx1, hz1 = hx - hall.sx // 2, hz - hall.sz // 2
    if covered(hx1, hz1, hx1 + hall.sx - 1, hz1 + hall.sz - 1, y, hall.sy) then
      placedHall = ctx.place({ part = hallId, x = hx, z = hz, y = y, gap = 0 })
      if placedHall then break end
    end
  end
  if not placedHall then error("the rock never got deep enough for the hall") end

  -- 3. Halls around the hall, joined by corridors, breadth first.
  local corridor = P.corridor or "hold_corridor_8"
  local rooms = P.rooms or { "hold_forge", "hold_temple", "hold_farm", "hold_barracks", "hold_guildhall", "hold_dwellings" }
  local next = 1
  local queue = { { r = placedHall, from = out } }
  while #queue > 0 and next <= #rooms do
    local node = table.remove(queue, 1)
    local sides = { "N", "E", "S", "W" }
    ctx.rng.shuffle(sides)
    for _, side in ipairs(sides) do
      if side ~= node.from and next <= #rooms then
        local crot = (side == "N" or side == "S") and 0 or 1
        local cxs, czs = ctx.size(corridor, crot)
        local ccx, ccz = beside(node.r, side, cxs, czs)
        if ctx.fits({ part = corridor, x = ccx, z = ccz, rot = crot, y = y, gap = 0 }) then
          local id = rooms[next]
          local info = ctx.part(id)
          local c1x, c1z = ccx - cxs // 2, ccz - czs // 2
          local crect = { x1 = c1x, z1 = c1z, x2 = c1x + cxs - 1, z2 = c1z + czs - 1 }
          local rx, rz = beside(crect, side, info.sx, info.sz)
          local rx1, rz1 = rx - info.sx // 2, rz - info.sz // 2
          if covered(rx1, rz1, rx1 + info.sx - 1, rz1 + info.sz - 1, y, info.sy)
              and ctx.fits({ part = id, x = rx, z = rz, y = y, gap = 0 }) then
            ctx.place({ part = corridor, x = ccx, z = ccz, rot = crot, y = y, gap = 0 })
            local r = ctx.place({ part = id, x = rx, z = rz, y = y, gap = 0 })
            next = next + 1
            queue[#queue + 1] = { r = r, from = T.OPPOSITE[side] }
          end
        end
      end
    end
  end

  -- 4. A few terraces of fields on the slope outside the gate, where it is gentle enough.
  local fields = T.picker(ctx, P.fields or { { id = "field_wheat" }, { id = "field_carrot" } })
  local placedFields = 0
  for k = 1, 12 do
    if placedFields >= (P.surface_fields or 3) then break end
    local along = (k % 2 == 0) and 1 or -1
    local px = gmx + v[1] * (reach + 8 + (k // 2) * 6) + v[2] * along * 14
    local pz = gmz + v[2] * (reach + 8 + (k // 2) * 6) + v[1] * along * 14
    if ctx.place({ part = fields(), x = px, z = pz, rot = rot, max_slope = 6 }) then placedFields = placedFields + 1 end
  end

  ctx.log(string.format("hold: gate faces %s, hall at y %d, %d halls, %d fields", out, y, next - 1, placedFields))
end

return { layout = layout }
