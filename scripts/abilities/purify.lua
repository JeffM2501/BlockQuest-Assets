-- Purify: strip every harmful status from the target.
-- onHit(ctx, values): ctx = { player, target, ability }.
return {
  onHit = function(ctx, values)
    local removed = bq.purge(ctx.target, true)
    if removed > 0 then
      bq.message(ctx.player, "Purified " .. removed .. " effect(s)")
    end
  end,
}
