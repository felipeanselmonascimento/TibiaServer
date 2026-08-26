-- E2E da aba Raids: dispara a raid Zulazza com !raidtest (talkaction temporario
-- do server) e confere que o announce chega como MessageModes.Raid (250) e cai
-- na aba "Raids" do console (alem do Server Log).
-- Resultados: <user-dir>/probe_results.json + <user-dir>/raid_probe_shots/*.png
-- Rodar via tools/e2e/run_raid_probe.ps1 (conta @test2, NUNCA @god).

local results = {}
local SHOTS = '/raid_probe_shots/'

local function record(name, ok, detail)
	table.insert(results, { name = name, ok = ok and true or false, detail = detail or '' })
	g_logger.error(string.format('[raid_probe] %s ok=%s %s', name, tostring(ok), detail or ''))
end

local function flush(done)
	local out = {}
	for _, r in ipairs(results) do
		table.insert(out, string.format('{"name":"%s","ok":%s,"detail":"%s"}',
			r.name, tostring(r.ok), tostring(r.detail):gsub('["\\]', "'")))
	end
	if done then
		table.insert(out, '{"name":"done","ok":true,"detail":""}')
	end
	g_resources.writeFileContents('/probe_results.json', '[' .. table.concat(out, ',') .. ']')
end

local function shot(name)
	pcall(function()
		g_app.doScreenshot(SHOTS .. name .. '.png')
	end)
end

local function poll(condFn, timeoutMs, onOk, onFail)
	local start = g_clock.millis()
	local function tick()
		local ok, val = pcall(condFn)
		if ok and val then
			onOk()
			return
		end
		if g_clock.millis() - start > timeoutMs then
			onFail(ok and 'timeout' or ('erro: ' .. tostring(val)))
			return
		end
		scheduleEvent(tick, 500)
	end
	tick()
end

local function finish(doneOk)
	flush(doneOk)
	pcall(function()
		if g_game.isOnline() then
			g_game.safeLogout()
		end
	end)
end

-- ===== captura do onTextMessage =====

local raidMsg = nil -- { mode, text }

local function onTextMessage(mode, text)
	if text and text:find('Zzaion') and not raidMsg then
		raidMsg = { mode = mode, text = text }
	end
end

-- tab "Raids" contem 'Zzaion' em algum label?
local function raidsTabHasMessage()
	local chat = modules.game_console.g_chat
	local tab = chat:getTabByName(RAID_CHANNEL_NAME)
	if not tab or not tab.messages then
		return false
	end
	for _, label in ipairs(tab.messages) do
		local ok, txt = pcall(function()
			return label:getText()
		end)
		if ok and txt and txt:find('Zzaion') then
			return true
		end
	end
	return false
end

-- ===== cadeia de testes =====

local function testRaid()
	-- a aba Raids deve existir (opcao showRaidChat default true)
	local chat = modules.game_console.g_chat
	local tab = chat:getTabByName(RAID_CHANNEL_NAME)
	record('raids_tab_exists', tab ~= nil, tab and 'aba aberta' or 'aba nao encontrada')

	g_game.talk('!raidtest')
	-- 1o announce vem 1s depois do start
	poll(function()
		return raidMsg ~= nil
	end, 25000, function()
		local okMode = raidMsg.mode == MessageModes.Raid
		record('announce_mode_250', okMode,
			string.format('mode=%s text=%s', tostring(raidMsg.mode), raidMsg.text:sub(1, 60)))
		poll(raidsTabHasMessage, 10000, function()
			record('raids_tab_message', true, 'announce presente na aba Raids')
			shot('01_raids_tab')
			finish(true)
		end, function(why)
			record('raids_tab_message', false, why)
			shot('01_raids_tab_FAIL')
			finish(true)
		end)
	end, function(why)
		record('announce_arrived', false, why)
		finish(true)
	end)
end

local function afterLogin()
	record('ingame', true, '')
	connect(g_game, { onTextMessage = onTextMessage })
	scheduleEvent(testRaid, 2000)
end

local function doCharLogin()
	local L = modules.client_login
	local c = L.G.characters[1]
	record('charlist', true, tostring(c.name))
	L.CharacterList.doLoginNeutral(c.vocation or 0, {
		worldIp = c.worldIp,
		worldPort = c.worldPort,
		worldName = c.worldName,
		worldId = c.worldId,
		characterName = c.name
	})
	poll(function()
		return g_game.isOnline() and g_game.getLocalPlayer() ~= nil
	end, 30000, function()
		scheduleEvent(afterLogin, 3000)
	end, function(why)
		record('ingame', false, why)
		finish(true)
	end)
end

local function startLogin()
	pcall(function()
		g_resources.makeDir(SHOTS)
	end)
	local L = modules.client_login
	L.CharacterList.exitLagLoaded = true
	L.EnterGame.doLogin('@test2', 'test')
	poll(function()
		return L.G.characters and #L.G.characters > 0
	end, 20000, doCharLogin, function(why)
		record('charlist', false, why)
		finish(true)
	end)
end

function init()
	scheduleEvent(startLogin, 8000)
end

function terminate()
	pcall(function()
		disconnect(g_game, { onTextMessage = onTextMessage })
	end)
end
