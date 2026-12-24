require "/pat/snakerta/Game.lua"
require "/pat/snakerta/Notifications.lua"
require "/pat/snakerta/AchievementManager.lua"
require "/pat/snakerta/CheckAchievements.lua"

function init()
  Achievements:init()
  Notifications:init("notifications")
  Game:init("canvas")
end

function update(dt)
  Game:update(dt)

  checkAchievements()
  Achievements:update()

  local unlocks = Achievements:pullUnlocks()
  local unlockCount = #unlocks
  if unlockCount > 0 then
    for i, v in ipairs(unlocks) do
      Notifications:addQueue(v.title, v.description, v.icon, i == unlockCount)
    end
  end

  Notifications:update(dt)
end

function mouseClicked(pos, button, down)
  Game:mouseClicked(pos, button, down)
end

function keyPressed(key, down)
  Game:keyPressed(key, down)
end
