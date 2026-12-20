-- Unbound (Fighter, Path of Might, Brawn row 5; Stage 14 keystone): below 35% health you deal 20%
-- more damage. onDamageDealt(ctx, values): ctx = { player, other, type, over_time, talent, rank }.
return {
  onDamageDealt = function(ctx, values)
    local me = bq.entity(ctx.player)
    if me and me.max_health > 0 and me.health < me.max_health * 0.35 then
      values.amount = values.amount * 1.2
    end
  end,
  tooltip = function(ctx)
    return { "Keystone: 20% more damage while below 35% health" }
  end,
}
