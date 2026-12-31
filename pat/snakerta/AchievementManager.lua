Achievements = {}

function Achievements:init()
  self.list = root.assetJson("/pat/snakerta/achievements.json")
  self.ids = {}
  self.unlocks = {}

  self.unlockedCount = 0
  self.totalCount = #self.list

  for _, v in ipairs(self.list) do
    self.ids[v.id] = v
  end

  self:load()
end

function Achievements:update()
  if self.unsaved then
    self.unsaved = false
    self:save()
  end
end

function Achievements:pullUnlocks()
  local r = self.unlocks
  self.unlocks = {}
  return r
end


function Achievements:get(id)
  local a = self.ids[id]
  return a and a.unlocked or false
end

function Achievements:set(id)
  local a = self.ids[id]
  if a and not a.unlocked then
    a.unlocked = true
    self.unsaved = true
    self.unlockedCount = self.unlockedCount + 1
    table.insert(self.unlocks, a)
  end
end


local PROP = "pat_snakerta_achievements"
local B64 = {}
do
  local chars = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
  for i = 1, #chars do
    local c = chars:sub(i, i)
    B64[i - 1] = c
    B64[c] = i - 1
  end
end

function Achievements:load()
  local packed = player.getProperty(PROP)
  if type(packed) ~= "string" then return end

  local n = 1

  for i = 1, #packed do
    local byte = B64[packed:sub(i, i)] or 0
    for bit = 0, 5 do
      if n > self.totalCount then return end

      local a = self.list[n]
      if a then
        a.unlocked = ((byte >> bit) & 1) == 1
        if a.unlocked then
          self.unlockedCount = self.unlockedCount + 1
        end
      end

      n = n + 1
    end
  end
end

function Achievements:save()
  local out = {}

  for i = 1, self.totalCount, 6 do
    local v = 0
    for bit = 0, 5 do
      local a = self.list[i + bit]
      if a and a.unlocked then
        v = v | (1 << bit)
      end
    end
    out[#out + 1] = B64[v]
  end

  player.setProperty(PROP, table.concat(out))
end
