-- Riposte: parrying also steadies you. When you start a riposte below half health, it heals you
-- for 10% of your maximum health. onCast(ctx, values): ctx = { player, ability, target }.
return {
  onCast = function(ctx, values)
    local me = bq.entity(ctx.player)
    if me and me.health < me.max_health * 0.5 then
      bq.heal(ctx.player, ctx.player, me.max_health * 0.1)
    end
  end,
}
