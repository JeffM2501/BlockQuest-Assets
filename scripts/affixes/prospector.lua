-- Prospector's: 25% chance of a double drop when gathering ore.
-- onGather(ctx, values): ctx = { player, item, node, tool }, values = { count }.
return {
  onGather = function(ctx, values)
    if string.find(ctx.item, "_ore$") and bq.random() < 0.25 then
      values.count = values.count * 2
      bq.log("prospector: double " .. ctx.item .. " for player " .. ctx.player)
    end
  end,
  tooltip = function(ctx)
    return { "25% chance to double ore drops" }
  end,
}
