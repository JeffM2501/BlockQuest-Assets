-- Sword: well-balanced blades swing faster once upgraded.
-- Hooks are called by the server (and the client's stat preview) for equipped gear.
return {
  modifyStats = function(ctx, stats)
    if ctx.upgrade >= 3 then
      stats.attack_speed = (stats.attack_speed or 0) + 0.1
    end
  end,
  tooltip = function(ctx)
    return { "Balanced: +0.1 attack speed at +3 or higher" }
  end,
}
