-- Lifedrinker (dropped by the Bone Warden): heals the wearer for 8% of the damage they deal.
-- onDamageDealt(ctx, values): ctx = { player, target, ability }, values = { amount }.
return {
  onDamageDealt = function(ctx, values)
    if values.amount > 0 then
      bq.heal(ctx.player, ctx.player, values.amount * 0.08)
    end
  end,
  tooltip = function(ctx)
    return { "Heals you for 8% of the damage you deal" }
  end,
}
