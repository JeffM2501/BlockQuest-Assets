-- Charge: only worth it with something to charge at.
-- canCast(ctx) -> { "reason" } to refuse; ctx = { player, ability }.
return {
  canCast = function(ctx)
    local near = bq.entitiesInRadius(ctx.player, 10, "enemy")
    if #near == 0 then
      return { "Nothing to charge at (no enemy within 10 m)" }
    end
  end,
}
