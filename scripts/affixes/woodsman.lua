-- Woodsman's: logs come down 40% faster.
-- gatherTime(ctx, values): ctx = { player, item, node, tool }, values = { seconds }.
return {
  gatherTime = function(ctx, values)
    if string.find(ctx.item, "_log$") then
      values.seconds = values.seconds * 0.6
    end
  end,
  tooltip = function(ctx)
    return { "Gather logs 40% faster" }
  end,
}
