-- Comandos de guild (estilo RubinOT):
--   !b <mensagem> - manda uma mensagem vermelha para todos os membros online (líder/vice)
--   !outfit       - copia o outfit de quem falou para todos os membros online (líder/vice, cooldown de 5 min)
--   !target       - marca o alvo atual com uma moldura amarela visível só para a guild
--
-- O !target manda o id da criatura pelo extended opcode 111; o módulo
-- game_guildtarget do client desenha a moldura (showStaticSquare). Mensagem
-- crua via NetworkMessage, como o huntfinder (opcode 110): o helper
-- Player.sendExtendedOpcode recusaria, porque o nosso client se apresenta
-- com OS de cliente oficial (ver huntfinder_monster_info.lua).

local GUILD_RANK_VICE = 2
local GUILD_TARGET_OPCODE = 111
local GUILD_OUTFIT_COOLDOWN = 5 * 60 -- segundos

local function getGuildAndOnlineMembers(player)
	local guild = player:getGuild()
	if not guild then
		player:sendCancelMessage("You are not in a guild.")
		return nil, nil
	end
	return guild, guild:getMembersOnline()
end

-- !b <mensagem>
local guildBroadcast = TalkAction("!b")

function guildBroadcast.onSay(player, words, param)
	local guild, members = getGuildAndOnlineMembers(player)
	if not guild then
		return true
	end

	if player:getGuildLevel() < GUILD_RANK_VICE then
		player:sendCancelMessage("Only the guild leadership can broadcast messages.")
		return true
	end

	if param == "" then
		player:sendCancelMessage("Usage: !b <message>.")
		return true
	end

	local message = string.format("[Guild] %s: %s", player:getName(), param)
	for _, member in ipairs(members) do
		member:sendTextMessage(MESSAGE_GAME_HIGHLIGHT, message)
	end
	return true
end

guildBroadcast:separator(" ")
guildBroadcast:groupType("normal")
guildBroadcast:register()

-- !outfit
local guildOutfitLastUse = {} -- [guildId] = os.time() do último uso

local guildOutfit = TalkAction("!outfit")

function guildOutfit.onSay(player, words, param)
	local guild, members = getGuildAndOnlineMembers(player)
	if not guild then
		return true
	end

	if player:getGuildLevel() < GUILD_RANK_VICE then
		player:sendCancelMessage("Only the guild leadership can change the guild outfit.")
		return true
	end

	local guildId = guild:getId()
	local elapsed = os.time() - (guildOutfitLastUse[guildId] or 0)
	if elapsed < GUILD_OUTFIT_COOLDOWN then
		player:sendCancelMessage(string.format("The guild outfit was changed recently. Wait %d minute(s).", math.ceil((GUILD_OUTFIT_COOLDOWN - elapsed) / 60)))
		return true
	end
	guildOutfitLastUse[guildId] = os.time()

	local outfit = player:getOutfit()
	for _, member in ipairs(members) do
		-- copia o visual mas preserva a montaria de cada membro
		local memberOutfit = member:getOutfit()
		memberOutfit.lookType = outfit.lookType
		memberOutfit.lookHead = outfit.lookHead
		memberOutfit.lookBody = outfit.lookBody
		memberOutfit.lookLegs = outfit.lookLegs
		memberOutfit.lookFeet = outfit.lookFeet
		memberOutfit.lookAddons = outfit.lookAddons
		member:setOutfit(memberOutfit)
		if member ~= player then
			member:sendTextMessage(MESSAGE_ATTENTION, string.format("%s changed the guild outfit.", player:getName()))
		end
	end
	return true
end

guildOutfit:groupType("normal")
guildOutfit:register()

-- !target
local guildTarget = TalkAction("!target")

function guildTarget.onSay(player, words, param)
	local guild, members = getGuildAndOnlineMembers(player)
	if not guild then
		return true
	end

	local target = player:getTarget()
	if not target then
		player:sendCancelMessage("You need to be attacking a target to mark it.")
		return true
	end

	if player:getExhaustion("guild-target") > 0 then
		return true
	end
	player:setExhaustion("guild-target", 2)

	local payload = tostring(target:getId())
	for _, member in ipairs(members) do
		local msg = NetworkMessage()
		msg:addByte(0x32) -- GameServerExtendedOpcode
		msg:addByte(GUILD_TARGET_OPCODE)
		msg:addString(payload, "guildTarget - payload")
		msg:sendToPlayer(member)
		msg:delete()
	end
	return true
end

guildTarget:groupType("normal")
guildTarget:register()
