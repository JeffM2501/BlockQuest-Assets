-- Ice Lance: shatters frozen or chilled targets for double damage.
-- modifyDamage(ctx, values): ctx = { player, target, ability }, values = { power, coeff }.
return {
  modifyDamage = function(ctx, values)
    if bq.hasStatus(ctx.target, "frozen") or bq.hasStatus(ctx.target, "chilled") then
      values.power = values.power * 2
      values.coeff = values.coeff * 2
    end
  end,
}
