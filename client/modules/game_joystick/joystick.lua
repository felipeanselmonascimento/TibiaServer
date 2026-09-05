-- Joystick virtual do modo mobile (client web). E' o controle principal do
-- celular: base FIXA na quina inferior esquerda do mapa (o Felipe nao quis a
-- base flutuante — ela "pulava" para o dedo); o dedo encosta na zona e so' o
-- knob segue o dedo; o personagem anda na direcao (8 direcoes) ENQUANTO o dedo
-- estiver pressionado — arrastar muda a direcao sem soltar — e para ao soltar.
-- Anda pelo mesmo caminho das teclas do game_walking (changeWalkDir +
-- smartWalk). Solto = knob volta ao centro e o conjunto fica mais transparente.
-- Arte: data/images/game/mobile/joystick_base.png / joystick_knob.png
-- (tools: gerada com PIL; os keypad*.png antigos do app Android continuam la').
-- Liga/desliga por g_settings "joystick" (padrao: ligado no mobile); toggle().

local zone, base, knob
local pressed = false
local currentDir = nil
local currentSector = nil
local ticks = 0
local repeatEvent = nil
local baseCenter = nil      -- centro da base (coordenadas do root) enquanto pressionado

local ZONE_SIZE = 176        -- base + folga de toque em volta
local BASE_SIZE = 160
local KNOB_SIZE = 64
local DEAD_ZONE = 12        -- px logicos do centro sem direcao
local HYSTERESIS_DEG = 7    -- so' troca de setor depois de sair dele por esta folga
local REPEAT_MS = 50        -- cadencia do "keypress" simulado
local OPACITY_REST = 0.7
local OPACITY_ACTIVE = 0.95

local DIRS = { East, NorthEast, North, NorthWest, West, SouthWest, South, SouthEast }

local function angleOf(dx, dy)
  local angle = math.deg(math.atan2(-dy, dx)) -- 0 = leste, 90 = norte
  if angle < 0 then angle = angle + 360 end
  return angle
end

-- setor de 45 graus (0..7) com histerese em volta do setor atual
local function sectorFromOffset(dx, dy)
  if dx * dx + dy * dy < DEAD_ZONE * DEAD_ZONE then return nil end
  local angle = angleOf(dx, dy)
  if currentSector then
    local center = currentSector * 45
    local diff = math.abs(((angle - center + 180) % 360) - 180)
    if diff <= 22.5 + HYSTERESIS_DEG then return currentSector end
  end
  return math.floor((angle + 22.5) / 45) % 8
end

local function stopRepeat()
  if repeatEvent then removeEvent(repeatEvent) repeatEvent = nil end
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

local function setSector(sector)
  if sector == currentSector then return end
  local dir = sector and DIRS[sector + 1] or nil
  if currentDir then modules.game_walking.changeWalkDir(currentDir, true) end
  currentSector = sector
  currentDir = dir
  ticks = 0
  stopRepeat()
  if _G.JOYDBG then g_logger.warning("[joystick] dir=" .. tostring(dir) .. " blocked=" .. tostring(modules.game_walking.isBlockWalk())) end
  g_logger.debug("[joystick] dir=" .. tostring(dir) .. " blocked=" .. tostring(modules.game_walking.isBlockWalk()))
  if dir then
    if not modules.game_walking.isBlockWalk() then
      modules.game_walking.changeWalkDir(dir)
      modules.game_walking.walk(dir) -- ticks nil = keyDOWN fisico (marca holdStart/activeWalkDir)
    end
    repeatEvent = scheduleEvent(tick, REPEAT_MS)
  end
end

local function updateBaseCenter()
  local br = base:getRect()
  baseCenter = { x = br.x + br.width / 2, y = br.y + br.height / 2 }
end

local function restBase()
  -- descanso: knob no centro, conjunto mais transparente (a base nao se move)
  updateBaseCenter()
  knob:setMarginLeft(0)
  knob:setMarginTop(0)
  base:setOpacity(OPACITY_REST)
  knob:setOpacity(OPACITY_REST + 0.2)
end

local function release()
  stopRepeat()
  modules.game_walking.setVirtualWalkPressed(false)
  if currentDir then
    modules.game_walking.changeWalkDir(currentDir, true)
  end
  currentDir = nil
  currentSector = nil
  pressed = false
  ticks = 0
  if base and knob and zone then restBase() end
end

local updateFromMouse
local function press(mousePos)
  pressed = true
  updateBaseCenter()
  base:setOpacity(OPACITY_ACTIVE)
  knob:setOpacity(1)
  modules.game_walking.setVirtualWalkPressed(true)
  updateFromMouse(mousePos)
end

-- retangulo da zona para o BrowserWindow: toque que comeca nele vira canal proprio
local function registerRect()
  if not g_window.setVirtualJoystickRect then return end
  if zone then
    g_window.setVirtualJoystickRect(zone:getRect())
  else
    g_window.setVirtualJoystickRect({ x = 0, y = 0, width = 0, height = 0 })
  end
end

updateFromMouse = function(mousePos)
  if not baseCenter then return end
  local dx, dy = mousePos.x - baseCenter.x, mousePos.y - baseCenter.y
  -- knob preso ao raio util da base
  local radius = BASE_SIZE / 2 - KNOB_SIZE / 2 + 6
  local dist = math.sqrt(dx * dx + dy * dy)
  local px, py = dx, dy
  if dist > radius then px, py = dx / dist * radius, dy / dist * radius end
  knob:setMarginLeft(math.floor(px))
  knob:setMarginTop(math.floor(py))
  setSector(sectorFromOffset(dx, dy))
end

local function create()
  if zone or not g_app.isMobile() or not g_settings.getBoolean("joystick", true) then return end
  g_ui.importStyle("joystick")
  local root = modules.game_interface.getRootPanel()
  zone = g_ui.createWidget("JoystickZone", root)
  zone:setId("joystickZone")
  zone:addAnchor(AnchorLeft, "parent", AnchorLeft)
  zone:addAnchor(AnchorBottom, "parent", AnchorBottom)
  zone:setMarginLeft(64)   -- colado na coluna USE/ATTACK/... (64px)
  zone:setMarginBottom(48) -- colado na action bar

  base = g_ui.createWidget("JoystickBase", zone)
  base:addAnchor(AnchorHorizontalCenter, "parent", AnchorHorizontalCenter)
  base:addAnchor(AnchorVerticalCenter, "parent", AnchorVerticalCenter)
  knob = g_ui.createWidget("JoystickKnob", base)
  knob:addAnchor(AnchorHorizontalCenter, "parent", AnchorHorizontalCenter)
  knob:addAnchor(AnchorVerticalCenter, "parent", AnchorVerticalCenter)

  -- mouse (PC com ?mobile): pelo sistema de UI. No celular o toque vem por
  -- g_joystick.onTouch (canal proprio do BrowserWindow, ver registerRect).
  zone.onMousePress = function(_, mousePos, button)
    if button ~= MouseLeftButton and button ~= MouseTouch and button ~= MouseTouch2 then return false end
    press(mousePos)
    return true
  end
  zone.onMouseMove = function(_, mousePos)
    if pressed then updateFromMouse(mousePos) end
    return pressed
  end
  zone.onMouseRelease = function()
    release()
    return true
  end
  -- se a zona mudar de lugar (re-layout/zoom das janelas grandes), a base descansa de novo
  zone.onGeometryChange = function()
    -- zona mudou de lugar (re-layout/zoom): o centro da base tem que acompanhar
    -- mesmo com o dedo pressionado, senao a direcao sai do centro velho
    if pressed then updateBaseCenter() else restBase() end
    registerRect()
  end

  restBase()
  registerRect()
end

local function destroy()
  release()
  if zone then zone:destroy() zone = nil base = nil knob = nil baseCenter = nil end
  registerRect()
end

-- chamado pelo BrowserWindow (client web) para o dedo que comecou na zona:
-- phase = "press" | "move" | "release"; x, y em px logicos do root
-- modulo sandboxed: tem que ser no _G de verdade, e' la' que o C++ procura
_G.g_joystick = _G.g_joystick or {}
function _G.g_joystick.onTouch(phase, x, y)
  if _G.JOYDBG then g_logger.warning(string.format("[joystick] touch %s %d,%d zone=%s", phase, x, y, zone and tostring(zone:getRect().x .. "," .. zone:getRect().y .. " " .. zone:getRect().width) or "nil")) end
  if not zone then return end
  local pos = { x = x, y = y }
  if phase == "press" then
    press(pos)
  elseif phase == "move" then
    if pressed then updateFromMouse(pos) end
  else
    release()
  end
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

function isPressed()
  return pressed
end
