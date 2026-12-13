-- The hooks of a creature an escort or defend objective spawns (docs/QUESTS.md#escort-and-defend).
-- Name it as a creature's "script"; scripts/lib/quest_events.lua does the work.
local events = bq.require("scripts/lib/quest_events")

return {
  onTick = function(ctx) events.tick(ctx.creature) end,
  onDeath = function(ctx) events.died(ctx.creature) end,
}
