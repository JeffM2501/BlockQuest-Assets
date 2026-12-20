-- Devout, 4 pieces (Stage 14 set bonus script): healing power grows with mana, +2 for every 100.
-- modifyStats(ctx, stats): ctx = { set, pieces, bonus }.
return {
  modifyStats = function(ctx, stats)
    stats.healing_power = (stats.healing_power or 0) + (stats.max_mana or 0) * 0.02
  end,
  tooltip = function(ctx)
    return { "+2 healing power for every 100 mana" }
  end,
}
