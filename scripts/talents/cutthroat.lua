-- Cutthroat (Rogue, Thieves Guild, Knife row 5; Stage 14 keystone): physical damage to a target
-- below 30% health is 25% higher. onDamageDealt(ctx, values): ctx.other is the target.
return {
  onDamageDealt = function(ctx, values)
    if ctx.type ~= "physical" then return end
    local t = bq.entity(ctx.other)
    if t and t.max_health > 0 and t.health < t.max_health * 0.3 then
      values.amount = values.amount * 1.25
    end
  end,
  tooltip = function(ctx)
    return { "Keystone: 25% more physical damage to targets below 30% health" }
  end,
}
