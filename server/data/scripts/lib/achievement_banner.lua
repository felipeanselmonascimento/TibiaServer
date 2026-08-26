-- Banner "New Achievement" no client (game_infobanner, extended opcode 118 —
-- mesmo canal do "queststarted" em libs/functions/quests.lua).
--
-- O grant de verdade e' C++ (PlayerAchievement::add, que manda so o texto verde
-- "Congratulations!..."); o C++ nao conhece o opcode do banner, entao o aviso
-- sai daqui: wrapper no bind player:addAchievement — todo grant de script Lua
-- (chegada em Targuna, sand castles, quests...) ganha o banner de graca.
-- O retorno true do bind ja significa "concedido AGORA" (o add() deduplica por
-- isUnlocked), entao nao ha risco de banner repetido.

local INFOBANNER_OPCODE = 118

-- guarda global: num /reload o arquivo roda de novo no mesmo estado Lua e sem
-- isso o wrapper embrulharia a si mesmo (N banners por grant apos N reloads)
ACHIEVEMENT_BANNER_BASE = ACHIEVEMENT_BANNER_BASE or Player.addAchievement
local baseAddAchievement = ACHIEVEMENT_BANNER_BASE

function Player.addAchievement(self, achievement, ...)
	local granted = baseAddAchievement(self, achievement, ...)
	if not granted then
		return granted
	end

	local info = isNumber(achievement) and Game.getAchievementInfoById(achievement)
		or Game.getAchievementInfoByName(achievement)
	local name = info and info.name or tostring(achievement)

	local msg = NetworkMessage()
	msg:addByte(0x32) -- GameServerExtendedOpcode
	msg:addByte(INFOBANNER_OPCODE)
	msg:addString("achievement|" .. name, "achievement_banner - buffer")
	msg:sendToPlayer(self)
	msg:delete()

	return granted
end
