-- Retribution: refuses to waste itself out of combat.
-- canCast(ctx) -> { "reason" } to refuse.
return {
  canCast = function(ctx)
    local enemies = bq.entitiesInRadius(ctx.player, 20, "enemy")
    if #enemies == 0 then
      return { "No enemies nearby" }
    end
  end,
}
