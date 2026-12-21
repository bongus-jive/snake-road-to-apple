require "/pat/snakerta/Game.lua"
require "/pat/snakerta/AchievementManager.lua"
require "/pat/snakerta/CheckAchievements.lua"

function init()
  Achievements:init()
  Game:init("canvas")
end

function update(dt)
  Game:update(dt)

  checkAchievements()
  Achievements:update()

  local unlocks = Achievements:pullUnlocks()
  if #unlocks > 0 then
    pane.playSound("/sfx/cinematics/quest_event.ogg", nil, 0.1)
  end
end

function mouseClicked(pos, button, down)
  Game:mouseClicked(pos, button, down)
end

function keyPressed(key, down)
  Game:keyPressed(key, down)
end
