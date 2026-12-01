-- Taunt: the target also takes a little extra threat-only "damage" so it stays on you after the
-- taunt wears off. onHit(ctx, values): ctx = { player, target, ability }, values = { amount }.
return {
  onHit = function(ctx, values)
    bq.log("taunt: " .. ctx.player .. " taunted " .. ctx.target)
  end,
}
