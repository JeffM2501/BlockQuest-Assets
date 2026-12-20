-- Saint (Healer, House of Light, Grace row 5; Stage 14 keystone): a blow that would leave you
-- below 30% health first heals you for a quarter of your health, at most once a minute.
-- onDamageTaken(ctx, values): ctx.other is the source; values.amount is the blow.
local ready = {} -- player id -> server time it's ready again
return {
  onDamageTaken = function(ctx, values)
    local me = bq.entity(ctx.player)
    if not me or me.max_health <= 0 then return end
    if me.health - values.amount >= me.max_health * 0.3 then return end
    if (ready[ctx.player] or 0) > bq.now() then return end
    ready[ctx.player] = bq.now() + 60
    bq.heal(ctx.player, ctx.player, me.max_health * 0.25)
  end,
  tooltip = function(ctx)
    return { "Keystone: a blow that would leave you below 30% health heals you for 25% first (once a minute)" }
  end,
}
