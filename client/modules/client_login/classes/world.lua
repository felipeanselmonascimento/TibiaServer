if not World then
	World = {
		name = "Bellum",
		grandopening = 0,
		externalport = 7172,
		externaladdressprotected = "127.0.0.1",
		externaladdressunprotected = "127.0.0.1",
		istournamentworld = false,
		externaladdress = "127.0.0.1",
		externalportprotected = 7172,
		externalportunprotected = 7172,
		currenttournamentphase = 0,
		anticheatprotection = false,
		id = 17,
		previewstate = 0,
		restrictedstore = false,
		location = "BRA",
		pvptype = 3,
		proxies = {}
	}
end

function World.new(arg_1_0, arg_1_1)
	local var_1_0 = setmetatable({}, {
		__index = arg_1_0
	})

	var_1_0.pvptype = arg_1_1.pvptype or arg_1_0.pvptype
	var_1_0.location = arg_1_1.location or arg_1_0.location
	var_1_0.restrictedstore = arg_1_1.restrictedstore or arg_1_0.restrictedstore
	var_1_0.previewstate = arg_1_1.previewstate or arg_1_0.previewstate
	var_1_0.name = arg_1_1.name or arg_1_0.name
	var_1_0.id = arg_1_1.id or arg_1_0.id
	var_1_0.anticheatprotection = arg_1_1.anticheatprotection or arg_1_0.anticheatprotection
	var_1_0.currenttournamentphase = arg_1_1.currenttournamentphase or arg_1_0.currenttournamentphase
	var_1_0.externalportunprotected = arg_1_1.externalportunprotected or arg_1_0.externalportunprotected
	var_1_0.externalportprotected = arg_1_1.externalportprotected or arg_1_0.externalportprotected
	var_1_0.externaladdress = arg_1_1.externaladdress or arg_1_0.externaladdress
	var_1_0.istournamentworld = arg_1_1.istournamentworld or arg_1_0.istournamentworld
	var_1_0.externaladdressunprotected = arg_1_1.externaladdressunprotected or arg_1_0.externaladdressunprotected
	var_1_0.externaladdressprotected = arg_1_1.externaladdressprotected or arg_1_0.externaladdressprotected
	var_1_0.externalport = arg_1_1.externalport or arg_1_0.externalport
	var_1_0.grandopening = arg_1_1.grandopening or arg_1_0.grandopening

	local var_1_1 = arg_1_1.proxies or arg_1_0.proxies

	var_1_0.proxies = {}

	for iter_1_0, iter_1_1 in pairs(var_1_1) do
		local var_1_2 = Proxy:new(iter_1_1)

		table.insert(var_1_0.proxies, var_1_2)
	end

	return var_1_0
end

function World.getProtectedPort(arg_2_0)
	if arg_2_0.externalportprotected and arg_2_0.externalportprotected > 0 then
		return arg_2_0.externalportprotected
	end

	return arg_2_0.externalport
end

function World.getPvPType(arg_3_0)
	return arg_3_0.pvptype
end

function World.getLocation(arg_4_0)
	return arg_4_0.location
end

function World.isRestrictedStore(arg_5_0)
	return arg_5_0.restrictedstore
end

function World.getPreviewState(arg_6_0)
	return arg_6_0.previewstate
end

function World.getName(arg_7_0)
	return arg_7_0.name
end

function World.getId(arg_8_0)
	return arg_8_0.id
end

function World.getGrandOpening(arg_9_0)
	return arg_9_0.grandopening
end

function World.isAnticheatProtectionEnabled(arg_10_0)
	return arg_10_0.anticheatprotection
end

function World.getCurrentTournamentPhase(arg_11_0)
	return arg_11_0.currenttournamentphase
end

function World.getExternalPortUnprotected(arg_12_0)
	return arg_12_0.externalportunprotected
end

function World.getExternalAddress(arg_13_0)
	return arg_13_0.externaladdress
end

function World.isTournamentWorld(arg_14_0)
	return arg_14_0.istournamentworld
end

function World.getExternalAddressUnprotected(arg_15_0)
	return arg_15_0.externaladdressunprotected
end

function World.getExternalAddressProtected(arg_16_0)
	return arg_16_0.externaladdressprotected
end

function World.getExternalPort(arg_17_0)
	return arg_17_0.externalport
end

function World.getExternalPortProtected(arg_18_0)
	return arg_18_0.externalportprotected
end

function World.getProxies(arg_19_0)
	return arg_19_0.proxies
end

if not Worlds then
	Worlds = {
		list = {}
	}
end

function Worlds.loadWorlds(arg_20_0, arg_20_1)
	arg_20_0.list = {}

	for iter_20_0, iter_20_1 in pairs(arg_20_1.worlds) do
		local var_20_0 = World:new(iter_20_1)

		arg_20_0.list[var_20_0:getId()] = var_20_0
	end
end

function Worlds.getProtectedPort(arg_21_0, arg_21_1)
	local var_21_0 = arg_21_0.list[arg_21_1]

	if var_21_0 then
		return var_21_0:getProtectedPort()
	end

	return 0
end

function Worlds.getWorldByName(arg_22_0, arg_22_1)
	for iter_22_0, iter_22_1 in pairs(arg_22_0.list) do
		if iter_22_1:getName() == arg_22_1 then
			return iter_22_1
		end
	end

	return nil
end

function Worlds.getWorldById(arg_23_0, arg_23_1)
	return arg_23_0.list[arg_23_1] or nil
end
