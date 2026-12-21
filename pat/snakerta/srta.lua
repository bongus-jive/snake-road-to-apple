require "/pat/snakerta/AchievementManager.lua"
require "/pat/snakerta/CheckAchievements.lua"

local T_HEAD, T_TAIL, T_APPLE, T_SPECIAL = "Head", "Tail", "Apple", "Special"
local D_UP, D_DOWN, D_LEFT, D_RIGHT = "Up", "Down", "Left", "Right"
local S_MENU, S_PLAYING = "Menu", "Playing"

function init()
  Seconds = 0
  Rng = sb.makeRandomSource()

  Achievements:init()

  Canvas = widget.bindCanvas("canvas")
  local cSize = Canvas:size()

  MapX = config.getParameter("data.gridWidth")
  MapY = config.getParameter("data.gridHeight")
  TileSize = cSize[1] // MapX

  TileImages = {}
  for k, v in pairs(config.getParameter("data.tileImages")) do
    local size = root.imageSize(v)
    TileImages[k] = {v, {0, 0, size[1], size[2]}}
  end
  
  Background = config.getParameter("data.background")
  BackgroundRect = { 0, 0, MapX * TileSize, MapY * TileSize }
  DrawScale = TileSize / root.imageSize(Background)[1]

  local scoreFmt = config.getParameter("data.scoreImage")
  local labelImg = scoreFmt:format("score")
  local labelSize = root.imageSize(labelImg)
  ScoreY = cSize[2] - (labelSize[2] * DrawScale)
  ScoreImages = {}
  ScoreImages.Label = {labelImg, labelSize[1] * DrawScale}
  for i = 0, 9 do
    local img = scoreFmt:format(i)
    ScoreImages[tostring(i)] = {img, root.imageSize(img)[1] * DrawScale}
  end

  Keybinds = {}
  for action, list in pairs(config.getParameter("data.keybinds")) do
    for _, key in pairs(list) do
      Keybinds[key] = action
    end
  end

  setState(S_MENU)
end

function update(dt)
  if Dismiss then return pane.dismiss() end

  Seconds = Seconds + dt

  checkAchievements()
  Achievements:update()

  local unlocks = Achievements:pullUnlocks()
  if #unlocks > 0 then
    -- pane.playSound("/sfx/cinematics/quest_event.ogg")
  end
  
  if GameState == S_PLAYING then
    CanTurn = true
    moveSnake()
  end
  
  render()
end

function setState(state)
  GameState = state
  local cfg = config.getParameter("data.states." .. state)

  Map = {}
  for x = 1, MapX do
    Map[x] = {}
  end

  for tile, list in pairs(cfg.tiles) do
    for _, pos in ipairs(list) do
      Map[pos[1]][pos[2]] = tile
    end
  end

  Sprites = {}
  for k, v in pairs(cfg.sprites) do
    local p = v.position
    p[1], p[2] = p[1] * DrawScale, p[2] * DrawScale

    local s = root.imageSize(v.image)
    v.texRect = { 0, 0, s[1], s[2] }
    v.screenRect = { p[1], p[2], (s[1] * DrawScale) + p[1], (s[2] * DrawScale) + p[2] }

    Sprites[k] = v
  end
end

function startGame()
  setState(S_PLAYING)

  Score = 0

  local sp = config.getParameter("data.startPos")
  HeadPos = { sp[1], sp[2] }
  HeadDir = D_RIGHT
  wrapPos(HeadPos)
  setTile(HeadPos, T_HEAD)

  TailPos = { sp[1], sp[2] }
  TailDirs = {}
  for _ = 1, config.getParameter("data.startLength") do
    TailPos[1] = TailPos[1] - 1
    wrapPos(TailPos)
    setTile(TailPos, T_TAIL)
    TailDirs[indexPos(TailPos)] = HeadDir
  end

  placeRandom(T_APPLE)
end


function moveSnake()
  setTile(HeadPos, T_TAIL)
  TailDirs[indexPos(HeadPos)] = HeadDir

  movePos(HeadPos, HeadDir)
  local tile = Map[HeadPos[1]][HeadPos[2]]

  if tile == T_APPLE then
    eatApple()
  else
    local ti = indexPos(TailPos)
    setTile(TailPos, nil)
    movePos(TailPos, TailDirs[ti])
    TailDirs[ti] = nil
  end

  tile = Map[HeadPos[1]][HeadPos[2]]
  setTile(HeadPos, T_HEAD)
  
  if tile == T_TAIL then
    startGame()
  elseif tile == T_SPECIAL then
    eatSpecial()
  end
end

function eatApple()
  Score = Score + 1
  placeRandom(T_APPLE)

  if not SpecialExists and Rng:randf() < 0.2 then
    placeRandom(T_SPECIAL)
    SpecialExists = true
  end
end

function eatSpecial()
  Score = Score + 5
  SpecialExists = false
end


function setTile(pos, tile, emptyOnly)
  local x, y = pos[1], pos[2]
  if emptyOnly and Map[x][y] then
    return false
  end
  Map[x][y] = tile
  return true
end

function placeRandom(tile)
  local p = {}
  repeat
    p[1] = Rng:randUInt(1, MapX)
    p[2] = Rng:randUInt(1, MapY)
  until setTile(p, tile, true)
end


function indexPos(pos)
  return (pos[2] - 1) * MapX + pos[1]
end

function wrapPos(pos)
  pos[1] = ((pos[1] - 1) % MapX) + 1
  pos[2] = ((pos[2] - 1) % MapY) + 1
end

function movePos(pos, dir)
  if dir == D_LEFT then
    pos[1] = pos[1] - 1
  elseif dir == D_RIGHT then
    pos[1] = pos[1] + 1
  elseif dir == D_DOWN then
    pos[2] = pos[2] - 1
  elseif dir == D_UP then
    pos[2] = pos[2] + 1
  end
  wrapPos(pos)
end


function render()
  Canvas:clear()

  Canvas:drawTiledImage(Background, { 0, 0 }, BackgroundRect, DrawScale)

  for x = 1, MapX do
    for y = 1, MapY do
      local tile = Map[x][y]
      if tile then
        local image = TileImages[tile]
        local rect = { TileSize * (x - 1), TileSize * (y - 1), TileSize * x, TileSize * y }
        Canvas:drawImageRect(image[1], image[2], rect)
      end
    end
  end

  if GameState == S_PLAYING then
    local images = { ScoreImages.Label }
    for i in tostring(Score):gmatch("%d") do
      images[#images + 1] = ScoreImages[i]
    end
    
    local pos = { 0, ScoreY }
    for _, v in ipairs(images) do
      Canvas:drawImage(v[1], pos, DrawScale)
      pos[1] = pos[1] + v[2]
    end
  end

  for _, v in pairs(Sprites) do
    Canvas:drawImageRect(v.image, v.texRect, v.screenRect)
  end
end


ClickActions = {
  Play = startGame,
  Exit = function() Dismiss = true end
}

function mouseClicked(pos, button, down)
  if not down then return end
  if button ~= 0 then return end

  local x, y = pos[1], pos[2]
  for _, v in pairs(Sprites) do
    if v.clickAction
    and x >= v.screenRect[1] and x <= v.screenRect[3]
    and y >= v.screenRect[2] and y <= v.screenRect[4] then
      ClickActions[v.clickAction]()
    end
  end
end

local function turn(dir, block)
  return function()
    if not CanTurn or HeadDir == block then return end
    HeadDir = dir
    CanTurn = false
  end
end

KeyActions = {
  TurnUp = turn(D_UP, D_DOWN),
  TurnDown = turn(D_DOWN, D_UP),
  TurnLeft = turn(D_LEFT, D_RIGHT),
  TurnRight = turn(D_RIGHT, D_LEFT)
}

function keyPressed(key, down)
  if not CanTurn or not down then return end

  local action = Keybinds[key]
  if action then
    KeyActions[action]()
  end
end
