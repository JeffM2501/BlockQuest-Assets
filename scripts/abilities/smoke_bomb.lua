-- Smoke Bomb: everything it reaches loses track of you (its threat on you is dropped and it
-- stops chasing you). onHit(ctx, values): ctx = { player, target, ability }.
return {
  onHit = function(ctx, values)
    bq.dropThreat(ctx.target, ctx.player)
  end,
}
