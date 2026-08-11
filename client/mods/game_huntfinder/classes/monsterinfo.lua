-- Receptor do "onMonsterInfo": o server (huntfinder_monster_info.lua) manda a tabela de stats
-- em chunks de extended opcode; aqui os chunks sao juntados e o sinal g_game.onMonsterInfo e
-- disparado com o formato que o huntinfopanel espera:
--   monsters[raceId] = { hp, exp, speed, armor, mitigation, { [0..7] = % de dano por elemento } }
if not MonsterInfoReceiver then
	MonsterInfoReceiver = {
		OPCODE = 110,
		parts = {},
		received = 0,
		total = 0
	}
	MonsterInfoReceiver.__index = MonsterInfoReceiver
end

local function buildMonsters(payload)
	local monsters = {}

	for entry in payload:gmatch("[^;]+") do
		local raceId, values = entry:match("^(%d+):(.+)$")

		if raceId then
			local v = {}

			for num in values:gmatch("[^,]+") do
				v[#v + 1] = tonumber(num)
			end

			-- hp, exp, speed, armor, mitigation + 8 elementos
			if #v == 13 then
				local elements = {}

				for i = 0, 7 do
					elements[i] = v[6 + i]
				end

				monsters[tonumber(raceId)] = {
					comma_value(v[1]),
					comma_value(v[2]),
					tostring(v[3]),
					tostring(v[4]),
					string.format("%.2f", v[5]),
					elements
				}
			end
		end
	end

	return monsters
end

function MonsterInfoReceiver.onOpcode(arg_protocol, arg_opcode, buffer)
	local index, total, payload = buffer:match("^(%d+)/(%d+)|(.*)$")

	if not index then
		return
	end

	index = tonumber(index)
	total = tonumber(total)

	local r = MonsterInfoReceiver

	if r.total ~= total then
		r.parts = {}
		r.received = 0
		r.total = total
	end

	if not r.parts[index] then
		r.parts[index] = payload
		r.received = r.received + 1
	end

	if r.received == r.total then
		local monsters = buildMonsters(table.concat(r.parts, ";"))

		r:reset()
		signalcall(g_game.onMonsterInfo, monsters)
	end
end

function MonsterInfoReceiver.reset(arg_1_0)
	arg_1_0.parts = {}
	arg_1_0.received = 0
	arg_1_0.total = 0
end

-- pedido explicito no onGameStart (modelo pull: push no login se perde no takeover
-- de sessao fantasma, e pedindo aqui o dado chega quando o client esta pronto)
function MonsterInfoReceiver.request(arg_2_0)
	local protocol = g_game.getProtocolGame()

	if protocol then
		protocol:sendExtendedOpcode(arg_2_0.OPCODE, "get")
	end
end
