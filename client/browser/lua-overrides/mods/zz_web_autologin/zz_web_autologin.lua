-- Build web (browser/lua-overrides): faz o login sozinho quando a pagina veio com
-- ?autologin=email:senha (build_web.py poe isso em TIBIASERVER_AUTOLOGIN). So'
-- automatiza o que o usuario digitaria; sem a env nao faz nada. Usado pela
-- sonda headless (tools/web/headless_probe.mjs) para chegar em jogo.
local spec = os.getenv("TIBIASERVER_AUTOLOGIN")
local tries = 0

local function log(msg) g_logger.error("WEBPROBE: " .. tostring(msg)) end

local function poll()
  tries = tries + 1
  local L = modules.client_login
  if g_game.isOnline() then
    local p = g_game.getLocalPlayer()
    local pos = p and p:getPosition()
    if tries % 10 == 0 or not L.__loggedOnline then
      local first = not L.__loggedOnline
      L.__loggedOnline = true
      log(string.format("ONLINE t=%d name=%s pos=%s", tries, p and p:getName() or "?",
        pos and (pos.x .. "," .. pos.y .. "," .. pos.z) or "?"))
      if first and os.getenv("TIBIASERVER_AUTOLOGIN_OPEN") then
        -- ?open=modulo.funcao[,...]: abre janelas para a sonda fotografar (2 s
        -- depois de entrar, para o onGameStart dos modulos ja ter rodado)
        local spec = os.getenv("TIBIASERVER_AUTOLOGIN_OPEN")
        scheduleEvent(function()
          for item in spec:gmatch("[^,]+") do
            local m, f = item:match("^([%w_]+)%.([%w_]+)$")
            -- g_game.funcao tambem serve (ex.: ?open=g_game.requestOutfit abre o Customise Character)
            local ok, err = pcall(function() if m == "g_game" then g_game[f](0) else modules[m][f]() end end)
            log("open " .. item .. " ok=" .. tostring(ok) .. " err=" .. tostring(err))
          end
        end, 2000)
      end
      -- arvore rasa do gameRootPanel: id + rect + visivel (diagnostico de layout)
      local function dumpTree(tag)
        local root = modules.game_interface.getRootPanel()
        local function r(w) local q = w:getRect() return string.format("%d,%d %dx%d", q.x, q.y, q.width, q.height) end
        log(tag .. " window=" .. g_window.getWidth() .. "x" .. g_window.getHeight() .. " density=" .. tostring(g_window.getDisplayDensity())
          .. " mobile=" .. tostring(g_app.isMobile()) .. " root=" .. r(root))
        for _, c in ipairs(root:getChildren()) do
          log(string.format("  %-28s %-20s vis=%s class=%s style=%s phantom=%s", tostring(c:getId()), r(c), tostring(c:isVisible()), tostring(c:getClassName()), tostring(c:getStyleName()), tostring(c:isPhantom())))
          if c:getId() == "gameMapPanel" or c:getId() == "gameBottomPanel" then
            for _, cc in ipairs(c:getChildren()) do
              log(string.format("      %-24s %-20s vis=%s", tostring(cc:getId()), r(cc), tostring(cc:isVisible())))
            end
          end
        end
      end
      if first and os.getenv("TIBIASERVER_AUTOLOGIN_LUA") then
        -- ?lua=<codigo>[@seg]: roda Lua no ambiente deste mod N s depois de entrar (diagnostico
        -- da sonda: ler geometria, chamar handler). So' no client do proprio jogador.
        local spec = os.getenv("TIBIASERVER_AUTOLOGIN_LUA")
        local code, at = spec:match("^(.*)@(%d+)$")
        code = code or spec
        scheduleEvent(function()
          local f, err = loadstring(code)
          if not f then log("lua: erro de sintaxe: " .. tostring(err)) return end
          local ok, res = pcall(f)
          log("lua: ok=" .. tostring(ok) .. " -> " .. tostring(res))
        end, tonumber(at or 4) * 1000)
      end
      if first and os.getenv("TIBIASERVER_AUTOLOGIN_DUMPAT") then
        -- ?dumpat=seg: a mesma arvore, N segundos depois de entrar (depois de um toque da sonda)
        scheduleEvent(function() dumpTree("dumpat") end, tonumber(os.getenv("TIBIASERVER_AUTOLOGIN_DUMPAT")) * 1000)
      end
      if first and os.getenv("TIBIASERVER_AUTOLOGIN_DUMP") then
        dumpTree("dump")
      end
    end
  else
    local chars = L and L.G and L.G.characters
    if chars and #chars > 0 and not L.__probeEntered and not os.getenv("TIBIASERVER_AUTOLOGIN_STAY") then -- ?stay: fica na lista de personagens
      L.__probeEntered = true
      local c = chars[1]
      local ok, err = pcall(function()
        L.CharacterList.doLoginNeutral(c.vocation or c.vocationName or 0, {
          worldIp = c.worldIp or c.worldHost, worldPort = c.worldPort,
          worldName = c.worldName or c.gameworldName, worldId = c.worldId,
          characterName = c.name or c.characterName })
      end)
      log("doLoginNeutral ok=" .. tostring(ok) .. " err=" .. tostring(err))
    end
  end
  if tries < 300 then scheduleEvent(poll, 1000) end
end

-- ?stats: fps / ping / tamanho do canvas a cada 2 s (diagnostico de travadas no
-- celular: ver no ?console). Independe do autologin.
local function statsTick()
  local fps = g_app.getFps and g_app.getFps() or -1
  local ping = g_game.isOnline() and g_game.getPing() or -1
  local heap = g_platform.getMemoryUsage and (g_platform.getMemoryUsage() / 1048576) or -1 -- MB alocados no heap WASM (fixo de 1 GB)
  local brk = g_platform.getTotalSystemMemory and (g_platform.getTotalSystemMemory() / 1048576) or -1 -- MB ja' tomados do heap (sbrk): OOM quando passa de 1024
  local lua = collectgarbage("count") / 1024 -- MB do estado Lua (dentro do heap acima)
  local gpu = g_graphics and g_graphics.getTextureMemory and (g_graphics.getTextureMemory() / 1048576) or -1 -- MB em texturas (GPU)
  local compose = g_things.getComposeStats and g_things.getComposeStats() or ""
  g_logger.warning(string.format("[stats] fps=%d ping=%d canvas=%dx%d density=%.2f heap=%dMB brk=%dMB lua=%dMB gpu=%dMB %s", -- warning: info nao chega ao console/?console
    fps, ping, g_window.getWidth(), g_window.getHeight(), g_window.getDisplayDensity(), heap, brk, lua, gpu, compose))
  scheduleEvent(statsTick, 2000)
end

function init()
  if os.getenv("TIBIASERVER_JOYDBG") then _G.JOYDBG = true end -- ?joydbg: log do joystick (toque/direcao)
  if os.getenv("TIBIASERVER_WEB_STATS") then scheduleEvent(statsTick, 3000) end
  if not spec or spec == "" then return end
  local email, password = spec:match("^(.-):(.*)$")
  if not email then log("TIBIASERVER_AUTOLOGIN sem ':' (email:senha)") return end
  local function tryStart(n)
    if g_game.getClientVersion() == 0 and n < 30 then
      scheduleEvent(function() tryStart(n + 1) end, 1000)
      return
    end
    local L = modules.client_login
    if not L then log("modules.client_login ausente") return end
    L.CharacterList.exitLagLoaded = true
    local ok, err = pcall(function() L.EnterGame.doLogin(email, password) end)
    log("doLogin(" .. email .. ") ok=" .. tostring(ok) .. " err=" .. tostring(err))
    scheduleEvent(poll, 1000)
  end
  scheduleEvent(function() tryStart(0) end, 8000)
end

function terminate() end
