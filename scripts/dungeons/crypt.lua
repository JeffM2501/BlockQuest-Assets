-- The Sunken Crypt's dungeon hooks (docs/DUNGEONS.md). ctx = { dungeon, instance, ... }.
-- Encounter events also reach bq.events.on handlers (OnRoomCleared, OnBossPulled, ...).
return {
  onBossPulled = function(ctx)
    bq.log("crypt " .. ctx.instance .. ": the Warden wakes")
  end,
  onEncounterReset = function(ctx)
    bq.log("crypt " .. ctx.instance .. ": encounter reset")
  end,
  onCleared = function(ctx)
    bq.log("crypt " .. ctx.instance .. " cleared")
  end,
}
