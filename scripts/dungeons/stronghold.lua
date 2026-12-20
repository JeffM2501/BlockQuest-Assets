-- The Bandit Stronghold's dungeon hooks (docs/DUNGEONS.md). ctx = { dungeon, instance, ... }.
return {
  onBossPulled = function(ctx)
    bq.log("stronghold " .. ctx.instance .. ": Varrick draws his blade")
  end,
  onEncounterReset = function(ctx)
    bq.log("stronghold " .. ctx.instance .. ": encounter reset")
  end,
  onCleared = function(ctx)
    bq.log("stronghold " .. ctx.instance .. " cleared")
  end,
}
