SlideWidgets = {
  widgets = {}
}

function SlideWidgets:add(name, active)
  local data = widget.getData(name)

  local w = {
    duration = data.slideDuration,
    startPos = data.slideStart,
    endPos = data.slideEnd,
    hide = data.slideHide,
    active = active,
    moving = false,
    timer = active and data.slideDuration or 0
  }
  self.widgets[name] = w

  widget.setPosition(name, w.active and w.endPos or w.startPos)
  widget.setVisible(name, (not w.hide) or w.timer > 0)
end

function SlideWidgets:setState(name, active)
  local w = self.widgets[name]
  if not w then return end

  w.active = active == true
  w.moving = true
end

function SlideWidgets:update(dt)
  for name, w in pairs(self.widgets) do
    self:updateWidget(dt, name, w)
  end
end

local function lerp(ratio, a, b)
  return {
    a[1] + (b[1] - a[1]) * ratio,
    a[2] + (b[2] - a[2]) * ratio
  }
end

function SlideWidgets:updateWidget(dt, name, w)
  if not w.moving then return end
  
  if w.active then
    w.timer = math.min(w.timer + dt, w.duration)
    w.moving = w.timer ~= w.duration
  else
    w.timer = math.max(w.timer - dt, 0)
    w.moving = w.timer ~= 0
  end
  
  local pos = lerp(w.timer / w.duration, w.startPos, w.endPos)
  widget.setPosition(name, pos)

  if w.hide then
    widget.setVisible(name, w.timer > 0)
  end
end
