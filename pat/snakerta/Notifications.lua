Notifications = {}

local fmt = string.format

local S_INACTIVE = 0
local S_IN = 1
local S_ACTIVE = 2
local S_OUT = 3
local S_WAIT = 4

function Notifications:init(widgetName)
  self.widgetName = widgetName

  local data = widget.getData(self.widgetName)
  self.template = { type = "layout", layoutType = "basic", scissoring = false, children = data.template }
  
  self.width = widget.getSize(self.widgetName)[1]
  if data.right then self.width = -self.width end

  widget.removeAllChildren(self.widgetName)
  self.slots = {}
  self.queue = {}

  self.soundFile = data.soundFile
  self.times = data.times
  self.cooldown = 0

  for i = 1, data.max do
    local slot = {}
    self.slots[i] = slot

    slot.name = fmt("%s.%s", self.widgetName, i)
    slot.children = {
      icon = fmt("%s.icon", slot.name),
      title = fmt("%s.title", slot.name),
      description = fmt("%s.description", slot.name)
    }

    slot.X = -self.width
    slot.Y = data.spacing * (i - 1)
    self:setSlotState(slot, S_WAIT)

    widget.addChild(self.widgetName, self.template, tostring(i))
    widget.setPosition(slot.name, { slot.X, slot.Y })
  end
end

function Notifications:update(dt)
  if self.cooldown > 0 then
    self.cooldown = math.max(0, self.cooldown - dt)
  end

  for _, slot in ipairs(self.slots) do
    self:updateSlot(dt, slot)
  end
end

function Notifications:addQueue(title, description, icon, playSound)
  local notif = { title = title, description = description, icon = icon, playSound = playSound }
  table.insert(self.queue, notif)
end

function Notifications:updateSlot(dt, slot)
  if slot.state == S_INACTIVE then
    if self.cooldown > 0 or #self.queue == 0 then return end

    local notif = table.remove(self.queue)
    if not notif then return end

    if notif.playSound then
      pane.playSound(self.soundFile)
    end

    widget.setImage(slot.children.icon, notif.icon)
    widget.setText(slot.children.title, "^shadow;" .. notif.title)
    widget.setText(slot.children.description, "^shadow;" .. notif.description)
    self:setSlotState(slot, S_IN)
    self.cooldown = self.times.cooldown
  end

  slot.timer = slot.timer + dt

  if slot.state == S_IN then
    local progress = math.min(1, slot.timer / self.times["in"])
    self:setSlotProgress(slot, progress)
    if progress == 1 then
      self:setSlotState(slot, S_ACTIVE)
    end
  
  elseif slot.state == S_ACTIVE then
    if slot.timer > self.times.stay then
      self:setSlotState(slot, S_OUT)
    end
  
  elseif slot.state == S_OUT then
    local progress = math.min(1, slot.timer / self.times.out)
    self:setSlotProgress(slot, 1 - progress)
    if progress == 1 then
      self:setSlotState(slot, S_WAIT)
    end
  
  elseif slot.state == S_WAIT then
    if slot.timer > self.times.wait then
      self:setSlotState(slot, S_INACTIVE)
    end
  end
end

function Notifications:setSlotState(slot, state)
  slot.state = state
  slot.timer = 0
  widget.setVisible(slot.name, slot.state ~= S_INACTIVE and slot.state ~= S_WAIT)
end

local function easeInOut(ratio, initial, delta)
  ratio = ratio * 2
  if ratio < 1 then
    return initial + (math.sin((ratio * math.pi / 2) - (math.pi / 2)) + 1.0) * delta / 2
  else
    return initial + (delta / 2) + (math.sin((ratio - 1) * math.pi / 2) * delta / 2)
  end
end

function Notifications:setSlotProgress(slot, progress)
  local tx = slot.X + easeInOut(progress, 0, self.width * progress)
  widget.setPosition(slot.name, { tx, slot.Y })
end
