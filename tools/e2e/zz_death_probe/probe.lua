-- E2E da janela de morte: morre com !e2edie (talkaction temporario do server),
-- clica Store (respawn 0x0F + store abre) e depois Ok (respawn 0x0F).
-- Resultados: <user-dir>/probe_results.json + <user-dir>/death_probe_shots/*.png
-- Rodar via tools/e2e/run_death_probe.ps1 (conta @test2, NUNCA @god).

local results = {}
local SHOTS = '/death_probe_shots/'

local function record(name, ok, detail)
	table.insert(results, { name = name, ok = ok and true or false, detail = detail or '' })
	g_logger.error(string.format('[death_probe] %s ok=%s %s', name, tostring(ok), detail or ''))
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

-- poll ate' cond() dar verdadeiro (cond roda sob pcall)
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

local function deathWin()
	return modules.game_playerdeath and modules.game_playerdeath.deathWindow
end

local function clickDeathButton(id)
	local dw = deathWin()
	local btn = dw:getChildById(id)
	btn.onClick(btn)
end

local function aliveInGame()
	local p = g_game.getLocalPlayer()
	return g_game.isOnline() and p and p:getHealth() > 0 and deathWin() == nil
end

-- ===== cadeia de testes =====

local function testOkButton()
	g_game.talk('!e2edie')
	poll(function()
		return deathWin() ~= nil
	end, 20000, function()
		record('death2_window', true, '')
		shot('04_deathwindow2')
		scheduleEvent(function()
			clickDeathButton('buttonOk')
			poll(aliveInGame, 20000, function()
				record('ok_respawn', true, 'vivo apos Ok, online=' .. tostring(g_game.isOnline()))
				shot('05_after_ok')
				finish(true)
			end, function(why)
				record('ok_respawn', false, why)
				shot('05_after_ok_FAIL')
				finish(true)
			end)
		end, 1000)
	end, function(why)
		record('death2_window', false, why)
		finish(true)
	end)
end

local function testStoreButton()
	g_game.talk('!e2edie')
	poll(function()
		return deathWin() ~= nil
	end, 20000, function()
		record('death1_window', true, '')
		shot('02_deathwindow')
		scheduleEvent(function()
			clickDeathButton('buttonStore')
			poll(function()
				local st = modules.game_store
				return aliveInGame() and st and st.StoreWindow and st.StoreWindow:isVisible()
			end, 25000, function()
				record('store_respawn', true, 'vivo + store aberto')
				shot('03_after_store')
				-- fecha o store e parte para o teste do Ok
				pcall(function()
					modules.game_store.StoreWindow:hide()
				end)
				scheduleEvent(testOkButton, 3000)
			end, function(why)
				local p = g_game.getLocalPlayer()
				local st = modules.game_store
				record('store_respawn', false, string.format('%s | online=%s hp=%s store=%s',
					why, tostring(g_game.isOnline()),
					p and tostring(p:getHealth()) or 'nil',
					st and st.StoreWindow and tostring(st.StoreWindow:isVisible()) or 'nil'))
				shot('03_after_store_FAIL')
				finish(true)
			end)
		end, 1000)
	end, function(why)
		record('death1_window', false, why)
		finish(true)
	end)
end

local function afterLogin()
	record('ingame', true, 'hp=' .. tostring(g_game.getLocalPlayer():getHealth()))
	shot('01_ingame')
	scheduleEvent(testStoreButton, 2000)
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
end
