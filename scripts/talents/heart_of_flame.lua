-- Heart of Flame (Mage, School of Fire, Flame row 5; Stage 14 keystone): magic damage to a burning
-- target is 15% higher. onDamageDealt(ctx, values): ctx.other is the target.
return {
  onDamageDealt = function(ctx, values)
    if ctx.type == "magic" and bq.hasStatus(ctx.other, "burning") then
      values.amount = values.amount * 1.15
    end
  end,
  tooltip = function(ctx)
    return { "Keystone: 15% more magic damage to burning targets" }
  end,
}
