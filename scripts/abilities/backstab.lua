-- Backstab: two and a half times the damage from behind the target (within 60 degrees of
-- straight behind it). modifyDamage(ctx, values): ctx = { player, target, ability },
-- values = { power, coeff }. bq.entity gives yaw (radians; facing (sin yaw, -cos yaw) in x, z).
return {
  modifyDamage = function(ctx, values)
    local me, it = bq.entity(ctx.player), bq.entity(ctx.target)
    if not me or not it then return end
    local dx, dz = me.x - it.x, me.z - it.z
    local len = math.sqrt(dx * dx + dz * dz)
    if len < 0.001 then return end
    local facing = (math.sin(it.yaw) * dx - math.cos(it.yaw) * dz) / len
    if facing < -0.5 then
      values.power = values.power * 2.5
      values.coeff = values.coeff * 2.5
    end
  end,
}
