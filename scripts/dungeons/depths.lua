-- The Dwarven Depths's dungeon hooks (docs/DUNGEONS.md). ctx = { dungeon, instance, ... }.
return {
  onBossPulled = function(ctx)
    bq.log("depths " .. ctx.instance .. ": the boss wakes")
  end,
  onEncounterReset = function(ctx)
    bq.log("depths " .. ctx.instance .. ": encounter reset")
  end,
  onCleared = function(ctx)
    bq.log("depths " .. ctx.instance .. " cleared")
  end,
}
