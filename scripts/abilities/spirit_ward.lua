-- Spirit Ward: the warden's own ward is stronger - it also gets Retribution's reflect for a
-- moment when it shields three or more allies. onCast(ctx, values): ctx = { player, ability }.
return {
  onCast = function(ctx, values)
    local allies = bq.entitiesInRadius(ctx.player, 8, "ally")
    if #allies >= 3 then
      bq.applyStatus(ctx.player, "retribution", ctx.player)
    end
  end,
}
