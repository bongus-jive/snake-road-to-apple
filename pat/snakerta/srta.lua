require "/pat/snakerta/Game.lua"
require "/pat/snakerta/SlideWidgets.lua"
require "/pat/snakerta/Notifications.lua"
require "/pat/snakerta/AchievementManager.lua"
require "/pat/snakerta/CheckAchievements.lua"

local fmt = string.format

function init()
  Achievements:init()
  Notifications:init("achievements.notifications")
  Game:init("canvas")

  AchievementWidgets = {}
  
  FillAchievementsCo = coroutine.wrap(function()
    local w = "achievements.menu.scroll.list"
    widget.clearListItems(w)

    for i, v in ipairs(Achievements.list) do
      if (i % 100) == 0 then coroutine.yield() end
      local id = widget.addListItem(w)
      AchievementWidgets[v] = fmt("%s.%s", w, id)
      updateAchievementListItem(v)
    end
    FillAchievementsCo = nil
  end)

  local checked = widget.getChecked("trophy")
  SlideWidgets:add("achievements.menu", checked)
  SlideWidgets:add("achievementCounter.label", checked)
  updateCounter()
end

function update(dt)
  Game:update(dt)

  SlideWidgets:update(dt)

  if FillAchievementsCo then FillAchievementsCo() end
  checkAchievements()
  Achievements:update()

  local unlocks = Achievements:pullUnlocks()
  if #unlocks > 0 then
    updateCounter()
    for i, v in ipairs(unlocks) do
      updateAchievementListItem(v)
      Notifications:addQueue(v.title, v.description, v.icon, i == 1)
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

function updateAchievementListItem(ach)
  local name = AchievementWidgets[ach]
  if not name then return end
  
  widget.setVisible(name .. ".dark", not ach.unlocked)
  widget.setImage(name .. ".icon", ach.icon)
  widget.setText(name .. ".title", "^shadow;" .. ach.title)
  widget.setText(name .. ".description", "^shadow;" .. ach.description)
  widget.setFontColor(name .. ".title", ach.unlocked and "white" or "gray")
  widget.setFontColor(name .. ".description", ach.unlocked and "lightgray" or "darkgray")
end

function trophyCheckbox()
  local checked = widget.getChecked("trophy")
  SlideWidgets:setState("achievements.menu", checked)
  SlideWidgets:setState("achievementCounter.label", checked)
end

function updateCounter()
  local t = fmt("^shadow;%s/%s", Achievements.unlockedCount, Achievements.totalCount)
  widget.setText("achievementCounter.label", t)
end
