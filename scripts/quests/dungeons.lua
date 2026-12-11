-- Quest steps that scripts report (docs/QUESTS.md#scripting): entering a dungeon advances any
-- {"script": "enter_<dungeon>"} objective, so a quest can send the player into "the crypt".
bq.events.on("OnDungeonEntered", function(e)
    bq.quests.advance(e.player, "enter_" .. e.dungeon)
end)
