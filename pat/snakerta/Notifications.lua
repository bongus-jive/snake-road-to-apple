Notifications = {}

local fmt = string.format

local S_IN = 1
local S_ACTIVE = 2
local S_OUT = 3
local S_WAIT = 4

function Notifications:init(widgetName)
  self.widgetName = widgetName

  local size = widget.getSize(self.widgetName)
  local data = widget.getData(self.widgetName)
  self.template = { type = "layout", layoutType = "basic", size = { size[1], data.height }, children = data.template }

  self.max = data.max
  self.height = data.height
  self.bottom = -data.height
  self.soundFile = data.soundFile
  self.times = data.times
  self.cooldown = 0
  self.startY = 0
  
  self.slots = {}
  self.queue = {}
  widget.removeAllChildren(self.widgetName)
end

function Notifications:update(dt)
  if self.cooldown > 0 then
    self.cooldown = math.max(0, self.cooldown - dt)
  end

  while self.cooldown == 0 and #self.slots < self.max and #self.queue > 0 do
    local notif = table.remove(self.queue, 1)
    self:newSlot(notif)
    self.cooldown = self.times.cooldown
  end
  
  self.startY = 0
  
  local newSlots = {}
  for _, slot in ipairs(self.slots) do
    if self:updateSlot(dt, slot) then
      table.insert(newSlots, slot)
    end
  end
  self.slots = newSlots

  local logoY = self:logoHeight()
  for _, slot in ipairs(self.slots) do
    local x = widget.getPosition(slot.logo)[1]
    widget.setPosition(slot.logo, { x, logoY - slot.Y })
  end
end

function Notifications:logoHeight()
  local max = math.max(self.startY - (self.height * (self.max - 1)), 0)
  return math.min(self.startY - self.height, max)
end

function Notifications:addQueue(title, description, icon, playSound)
  local notif = { title = title, description = description, icon = icon }
  table.insert(self.queue, notif)

  if playSound then
    pane.playSound(self.soundFile)
  end
end

function Notifications:newSlot(notif)
  local slot = {}
  table.insert(self.slots, 1, slot)

  slot.id = sb.makeUuid()
  slot.name = fmt("%s.%s", self.widgetName, slot.id)
  slot.logo = fmt("%s.logo", slot.name)
  slot.progress = 0
  slot.Y = 0

  widget.addChild(self.widgetName, self.template, slot.id)

  widget.setImage(fmt("%s.icon", slot.name), notif.icon)
  widget.setText(fmt("%s.title", slot.name), "^shadow;" .. notif.title)
  widget.setText(fmt("%s.description", slot.name), "^shadow;" .. notif.description)

  self:setSlotState(slot, S_IN)
end

function Notifications:setSlotState(slot, state)
  slot.state = state
  slot.timer = 0
end

function Notifications:updateSlot(dt, slot)
  slot.timer = slot.timer + dt

  slot.Y = self.startY + (self.height * slot.progress)
  widget.setPosition(slot.name, { 0, self.bottom + slot.Y })

  if slot.state == S_IN then
    slot.progress = math.min(1, slot.timer / self.times["in"])
    if slot.progress == 1 then
      self:setSlotState(slot, S_ACTIVE)
    end
  
  elseif slot.state == S_ACTIVE then
    if slot.timer > self.times.stay then
      self:setSlotState(slot, S_OUT)
    end
  
  elseif slot.state == S_OUT then
    slot.progress = 1 - math.min(1, slot.timer / self.times.out)
    if slot.progress == 0 then
      self:setSlotState(slot, S_WAIT)
    end
  
  elseif slot.state == S_WAIT then
    if slot.timer > self.times.wait then
      widget.removeChild(self.widgetName, slot.id)

      return false
    end
  end

  self.startY = self.startY + (self.height * slot.progress)

  return true
end
