-- The First Steps chain (docs/QUESTS.md#first-steps): what a new player does by hand, reported to
-- the quests' {"script": key} objectives. Any other quest may use the same keys.

-- equip_gear: something put on. Wearing something already when taking the quest counts too.
bq.events.on("OnItemEquipped", function(e) bq.quests.advance(e.player, "equip_gear") end)
bq.events.on("OnQuestAccepted", function(e)
  if e.quest == "something_in_your_hands" and bq.wearing(e.player) > 0 then bq.quests.advance(e.player, "equip_gear") end
end)

-- hit_dummy: a blow, shot or spell that lands on a training dummy.
bq.events.on("OnDummyHit", function(e) bq.quests.advance(e.player, "hit_dummy") end)

-- gather_logs: wood of any kind; which trees grow by a town depends on the land.
bq.events.on("OnItemGathered", function(e)
  if e.item == "oak_log" or e.item == "pine_log" then bq.quests.advance(e.player, "gather_logs", e.count) end
end)

-- craft_planks and cook_food: whatever the recipe.
bq.events.on("OnItemCrafted", function(e)
  if e.item == "planks" or e.item == "pine_planks" then bq.quests.advance(e.player, "craft_planks") end
  if e.kind == "refine" and e.station == "campfire" then bq.quests.advance(e.player, "cook_food") end
end)

-- bind_<npc>: bound at one, as in bind_priest_npc.
bq.events.on("OnPlayerBound", function(e) bq.quests.advance(e.player, "bind_" .. e.npc) end)
