-- Execute: three times the damage against a target below 30% of its health.
-- modifyDamage(ctx, values): ctx = { player, target, ability }, values = { power, coeff }.
return {
  modifyDamage = function(ctx, values)
    local it = bq.entity(ctx.target)
    if it and it.max_health > 0 and it.health < it.max_health * 0.3 then
      values.power = values.power * 3
      values.coeff = values.coeff * 3
    end
  end,
}
