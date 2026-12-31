local T_HEAD = "Head"
local T_TAIL = "Tail"
local T_APPLE = "Apple"
local T_SPECIAL = "Special"

local D_UP = "Up"
local D_DOWN = "Down"
local D_LEFT = "Left"
local D_RIGHT = "Right"

local S_SPLASH = "Splash"
local S_MENU = "Menu"
local S_PLAYING = "Playing"

Game = {}

function Game:init(canvasName)
  self.canvas = widget.bindCanvas(canvasName)
  local cSize = self.canvas:size()

  self.delta = config.getParameter("data.delta", 12)
  self.tick = 0
  self.dt = 0

  self.seconds = 0
  self.rng = sb.makeRandomSource()

  self.mapX = config.getParameter("data.gridWidth")
  self.mapY = config.getParameter("data.gridHeight")
  self.TileSize = cSize[1] // self.mapX

  self.TileImages = {}
  for k, v in pairs(config.getParameter("data.tileImages")) do
    local size = root.imageSize(v)
    self.TileImages[k] = { v, { 0, 0, size[1], size[2] } }
  end

  self.splashTimer = config.getParameter("data.splashTime")
  self.splashImage = config.getParameter("data.splashImage")
  local splashSize = root.imageSize(self.splashImage)
  self.splashRect = { 0, 0, splashSize[1], splashSize[2] }
  
  self.backgroundImage = config.getParameter("data.background")
  self.canvasRect = { 0, 0, self.mapX * self.TileSize, self.mapY * self.TileSize }
  self.drawScale = self.TileSize / root.imageSize(self.backgroundImage)[1]

  local scoreFmt = config.getParameter("data.scoreImage")
  local labelImg = scoreFmt:format("score")
  local labelSize = root.imageSize(labelImg)
  self.scoreY = cSize[2] - (labelSize[2] * self.drawScale)
  self.scoreImages = {}
  self.scoreImages.label = { labelImg, labelSize[1] * self.drawScale }
  for i = 0, 9 do
    local img = scoreFmt:format(i)
    self.scoreImages[tostring(i)] = { img, root.imageSize(img)[1] * self.drawScale }
  end

  self.keybinds = {}
  for action, list in pairs(config.getParameter("data.keybinds")) do
    for _, key in pairs(list) do
      self.keybinds[key] = action
    end
  end

  self:setState(S_SPLASH)
end

function Game:update(dt)
  self.dt = self.dt + dt
  self.tick = self.tick + 1
  if self.tick < self.delta then return end
  dt = self.dt
  self.tick, self.dt = 0, 0
  
  if self.dismiss then return pane.dismiss() end

  if self.state == S_SPLASH then
    self.splashTimer = self.splashTimer - dt
    if self.splashTimer <= 0 then
      self:setState(S_MENU)
    end
  else
    self.seconds = self.seconds + dt
  end

  if self.state == S_PLAYING then
    self.canTurn = true
    self:moveSnake()
  end
  
  self:render()
end

function Game:setState(state)
  self.state = state
  
  self.map = {}
  self.sprites = {}
  for x = 1, self.mapX do
    self.map[x] = {}
  end

  local cfg = config.getParameter("data.states." .. state)
  if not cfg then return end

  for tile, list in pairs(cfg.tiles) do
    for _, pos in ipairs(list) do
      self.map[pos[1]][pos[2]] = tile
    end
  end

  for k, v in pairs(cfg.sprites) do
    local p = v.position
    p[1], p[2] = p[1] * self.drawScale, p[2] * self.drawScale

    local s = root.imageSize(v.image)
    v.texRect = { 0, 0, s[1], s[2] }
    v.screenRect = { p[1], p[2], (s[1] * self.drawScale) + p[1], (s[2] * self.drawScale) + p[2] }

    self.sprites[k] = v
  end
end

function Game:start()
  self:setState(S_PLAYING)

  self.score = 0

  local sp = config.getParameter("data.startPos")
  self.headPos = { sp[1], sp[2] }
  self.headDir = D_RIGHT
  self:wrapPos(self.headPos)
  self:setTile(self.headPos, T_HEAD)

  self.tailPos = { sp[1], sp[2] }
  self.tailDirs = {}
  for _ = 1, config.getParameter("data.startLength") do
    self.tailPos[1] = self.tailPos[1] - 1
    self:wrapPos(self.tailPos)
    self:setTile(self.tailPos, T_TAIL)
    self.tailDirs[self:indexPos(self.tailPos)] = self.headDir
  end

  self:placeRandom(T_APPLE)
end


function Game:moveSnake()
  self:setTile(self.headPos, T_TAIL)
  self.tailDirs[self:indexPos(self.headPos)] = self.headDir

  self:movePos(self.headPos, self.headDir)
  local tile = self.map[self.headPos[1]][self.headPos[2]]

  if tile == T_APPLE then
    self:eatApple()
  else
    local ti = self:indexPos(self.tailPos)
    self:setTile(self.tailPos, nil)
    self:movePos(self.tailPos, self.tailDirs[ti])
    self.tailDirs[ti] = nil
  end

  tile = self.map[self.headPos[1]][self.headPos[2]]
  self:setTile(self.headPos, T_HEAD)
  
  if tile == T_TAIL then
    self:start()
  elseif tile == T_SPECIAL then
    self:eatSpecial()
  end
end

function Game:eatApple()
  self.score = self.score + 1
  self:placeRandom(T_APPLE)

  if not self.specialExists and self.rng:randf() < 0.2 then
    self:placeRandom(T_SPECIAL)
    self.specialExists = true
  end
end

function Game:eatSpecial()
  self.score = self.score + 5
  self.specialExists = false
end


function Game:setTile(pos, tile, emptyOnly)
  local x, y = pos[1], pos[2]
  if emptyOnly and self.map[x][y] then
    return false
  end
  self.map[x][y] = tile
  return true
end

function Game:placeRandom(tile)
  local p = {}
  repeat
    p[1] = self.rng:randUInt(1, self.mapX)
    p[2] = self.rng:randUInt(1, self.mapY)
  until self:setTile(p, tile, true)
end


function Game:indexPos(pos)
  return (pos[2] - 1) * self.mapX + pos[1]
end

function Game:wrapPos(pos)
  pos[1] = ((pos[1] - 1) % self.mapX) + 1
  pos[2] = ((pos[2] - 1) % self.mapY) + 1
end

function Game:movePos(pos, dir)
  if dir == D_LEFT then
    pos[1] = pos[1] - 1
  elseif dir == D_RIGHT then
    pos[1] = pos[1] + 1
  elseif dir == D_DOWN then
    pos[2] = pos[2] - 1
  elseif dir == D_UP then
    pos[2] = pos[2] + 1
  end
  self:wrapPos(pos)
end

function Game:turnHead(dir, block)
  if not self.canTurn or self.headDir == block then return end

  self.headDir = dir
  self.canTurn = false
end


function Game:render()
  self.canvas:clear()

  if self.state == S_SPLASH then
    self.canvas:drawImageRect(self.splashImage, self.splashRect, self.canvasRect)
    return
  end

  self.canvas:drawTiledImage(self.backgroundImage, { 0, 0 }, self.canvasRect, self.drawScale)

  for x = 1, self.mapX do
    for y = 1, self.mapY do
      local tile = self.map[x][y]
      if tile then
        local image = self.TileImages[tile]
        local rect = { self.TileSize * (x - 1), self.TileSize * (y - 1), self.TileSize * x, self.TileSize * y }
        self.canvas:drawImageRect(image[1], image[2], rect)
      end
    end
  end

  if self.state == S_PLAYING then
    local images = { self.scoreImages.label }
    for i in tostring(self.score):gmatch("%d") do
      images[#images + 1] = self.scoreImages[i]
    end
    
    local pos = { 0, self.scoreY }
    for _, v in ipairs(images) do
      self.canvas:drawImage(v[1], pos, self.drawScale)
      pos[1] = pos[1] + v[2]
    end
  end

  for _, v in pairs(self.sprites) do
    self.canvas:drawImageRect(v.image, v.texRect, v.screenRect)
  end
end


Game.actions = {
  Play = function() Game:start() end,
  Exit = function() Game.dismiss = true end,
  TurnUp = function() Game:turnHead(D_UP, D_DOWN) end,
  TurnDown = function() Game:turnHead(D_DOWN, D_UP) end,
  TurnLeft = function() Game:turnHead(D_LEFT, D_RIGHT) end,
  TurnRight = function() Game:turnHead(D_RIGHT, D_LEFT) end,
}

function Game:mouseClicked(pos, button, down)
  if not down then return end
  if button ~= 0 then return end

  local x, y = pos[1], pos[2]
  for _, v in pairs(self.sprites) do
    if v.clickAction
    and x >= v.screenRect[1] and x <= v.screenRect[3]
    and y >= v.screenRect[2] and y <= v.screenRect[4] then
      self.actions[v.clickAction]()
    end
  end
end

function Game:keyPressed(key, down)
  if not down then return end

  local action = self.keybinds[key]
  if action then
    self.actions[action]()
  end
end
