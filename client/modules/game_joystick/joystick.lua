-- Joystick virtual do modo mobile. Arte: data/images/game/mobile/keypad*.png (os
-- assets do app Android do RubinOT, cujo keypad e' nativo — este modulo faz o
-- equivalente em Lua). Segurar e arrastar = andar na direcao (8 direcoes) pelo
-- mesmo caminho das teclas do game_walking (changeWalkDir + smartWalk), soltar = parar.
-- Toque no chao continua andando (autowalk); o joystick e' para quem prefere controle
-- continuo. Liga/desliga por g_settings "joystick" (padrao: ligado no mobile).

local pad, pointer
local pressed = false
local currentDir = nil
local ticks = 0
local repeatEvent = nil
local DEAD_ZONE = 14        -- px logicos do centro sem direcao
local REPEAT_MS = 50        -- cadencia do "keypress" simulado

local function dirFromOffset(dx, dy)
  if dx * dx + dy * dy < DEAD_ZONE * DEAD_ZONE then return nil end
  local angle = math.deg(math.atan2(-dy, dx)) -- 0 = leste, 90 = norte
  if angle < 0 then angle = angle + 360 end
  local sector = math.floor((angle + 22.5) / 45) % 8
  local dirs = { East, NorthEast, North, NorthWest, West, SouthWest, South, SouthEast }
  return dirs[sector + 1]
end

local function stopRepeat()
  if repeatEvent then removeEvent(repeatEvent) repeatEvent = nil end
end

local function release()
  stopRepeat()
  modules.game_walking.setVirtualWalkPressed(false)
  if currentDir then
    modules.game_walking.changeWalkDir(currentDir, true)
    currentDir = nil
  end
  pressed = false
  ticks = 0
  if pointer then pointer:setMarginLeft(0) pointer:setMarginTop(0) end
end

local function tick()
  repeatEvent = nil
  if not pressed or not currentDir then return end
  if not modules.game_walking.isBlockWalk() then
    ticks = ticks + REPEAT_MS
    modules.game_walking.smartWalk(currentDir, ticks)
  end
  repeatEvent = scheduleEvent(tick, REPEAT_MS)
end

local function setDirection(dir)
  if dir == currentDir then return end
  if currentDir then modules.game_walking.changeWalkDir(currentDir, true) end
  currentDir = dir
  ticks = 0
  stopRepeat()
  if dir then
    if not modules.game_walking.isBlockWalk() then
      modules.game_walking.changeWalkDir(dir)
      modules.game_walking.walk(dir)
    end
    repeatEvent = scheduleEvent(tick, REPEAT_MS)
  end
end

local function updateFromMouse(mousePos)
  local rect = pad:getRect()
  local cx, cy = rect.x + rect.width / 2, rect.y + rect.height / 2
  local dx, dy = mousePos.x - cx, mousePos.y - cy
  -- ponteiro preso ao raio do pad
  local radius = rect.width / 2 - 20
  local dist = math.sqrt(dx * dx + dy * dy)
  local px, py = dx, dy
  if dist > radius then px, py = dx / dist * radius, dy / dist * radius end
  pointer:setMarginLeft(math.floor(px))
  pointer:setMarginTop(math.floor(py))
  setDirection(dirFromOffset(dx, dy))
end

local function create()
  if pad or not g_app.isMobile() or not g_settings.getBoolean("joystick", true) then return end
  g_ui.importStyle("joystick")
  local root = modules.game_interface.getRootPanel()
  pad = g_ui.createWidget("JoystickPad", root)
  pad:setId("joystickPad")
  pad:addAnchor(AnchorLeft, "parent", AnchorLeft)
  pad:addAnchor(AnchorBottom, "parent", AnchorBottom)
  pad:setMarginLeft(72)   -- a direita da coluna USE/ATTACK/... (64px)
  pad:setMarginBottom(52) -- acima da action bar
  pointer = g_ui.createWidget("JoystickPointer", pad)
  pointer:addAnchor(AnchorHorizontalCenter, "parent", AnchorHorizontalCenter)
  pointer:addAnchor(AnchorVerticalCenter, "parent", AnchorVerticalCenter)

  pad.onMousePress = function(_, mousePos, button)
    if button ~= MouseLeftButton and button ~= MouseTouch and button ~= MouseTouch2 then return false end
    pressed = true
    modules.game_walking.setVirtualWalkPressed(true)
    updateFromMouse(mousePos)
    return true
  end
  pad.onMouseMove = function(_, mousePos)
    if pressed then updateFromMouse(mousePos) end
    return pressed
  end
  pad.onMouseRelease = function()
    release()
    return true
  end
end

local function destroy()
  release()
  if pad then pad:destroy() pad = nil pointer = nil end
end

function init()
  connect(g_game, { onGameStart = create, onGameEnd = destroy })
  if g_game.isOnline() then create() end
end

function terminate()
  disconnect(g_game, { onGameStart = create, onGameEnd = destroy })
  destroy()
end

function toggle()
  local on = not g_settings.getBoolean("joystick", true)
  g_settings.set("joystick", on)
  if on then create() else destroy() end
end
