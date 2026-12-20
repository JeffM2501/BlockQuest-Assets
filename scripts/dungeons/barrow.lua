-- The Frozen Barrow's dungeon hooks (docs/DUNGEONS.md). ctx = { dungeon, instance, ... }.
return {
  onBossPulled = function(ctx)
    bq.log("barrow " .. ctx.instance .. ": the boss wakes")
  end,
  onEncounterReset = function(ctx)
    bq.log("barrow " .. ctx.instance .. ": encounter reset")
  end,
  onCleared = function(ctx)
    bq.log("barrow " .. ctx.instance .. " cleared")
  end,
}
