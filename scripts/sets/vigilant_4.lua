-- Vigilant, 4 pieces (Stage 14 set bonus script): armour grows with health, +2 for every 100.
-- modifyStats(ctx, stats): ctx = { set, pieces, bonus }; runs after gear and affix hooks.
return {
  modifyStats = function(ctx, stats)
    stats.armor = (stats.armor or 0) + (stats.max_health or 0) * 0.02
  end,
  tooltip = function(ctx)
    return { "+2 armour for every 100 health" }
  end,
}
