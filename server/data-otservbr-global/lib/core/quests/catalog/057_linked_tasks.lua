-- Linked Tasks (port RubinOT): quest log/tracker do sistema de tasks encadeadas.
-- A missao "Active Task" usa o storage de kills como gatilho — cada kill muda o
-- valor e o tracker do client atualiza sozinho (e some quando nao ha task ativa,
-- kills = -1). As demais missoes acompanham cada sala. Storages crus (61310xxx)
-- definidos em lib/core/linked_tasks_data.lua (carregado antes deste arquivo
-- pelo load.lua); sistema em scripts/systems/linked_tasks.lua.

local S = LinkedTasks.Storage
local Rooms = LinkedTasks.Rooms

local function activeDescription(player)
	local room = player:getStorageValue(S.activeRoom)
	local task = player:getStorageValue(S.activeTask)
	if room < 1 or task < 1 or not Rooms[room] or not Rooms[room].tasks[task] then
		return "No active Linked Task. Click an unlocked scroll on Adventurer Isle to start one."
	end
	local data = Rooms[room].tasks[task]
	local kills = math.min(math.max(player:getStorageValue(S.kills), 0), data.kills)
	return string.format("%s (%s): you have killed %d of %d creatures (%s).%s",
		data.name, Rooms[room].name, kills, data.kills, table.concat(data.creatures, ", "),
		kills >= data.kills and " Click the scroll again to claim your reward!" or "")
end

local function roomDescription(room)
	return function(player)
		local mask = math.max(player:getStorageValue(S.roomDoneMask + room), 0)
		local done = 0
		while mask > 0 do
			done = done + (mask % 2)
			mask = math.floor(mask / 2)
		end
		local total = #Rooms[room].tasks
		if done >= total then
			return string.format("You finished all %d tasks of %s. Every task can be repeated for extra rewards.", total, Rooms[room].name)
		end
		local unlocked = math.max(player:getStorageValue(S.roomUnlocked + room), room == 1 and 1 or 0)
		local current = Rooms[room].tasks[math.max(unlocked, 1)]
		return string.format("%s: %d of %d tasks completed. Current task in the chain: %s (%d kills).",
			Rooms[room].name, done, total, current.name, current.kills)
	end
end

local quest = {
	name = "Linked Tasks",
	startStorageId = S.started,
	startStorageValue = 1,
	missions = {
		[1] = {
			name = "Active Task",
			storageId = S.kills,
			missionId = 11040,
			startValue = 0,
			endValue = 100000,
			ignoreendvalue = true,
			states = {
				[0] = activeDescription,
			},
		},
	},
}

for room = 1, 5 do
	quest.missions[room + 1] = {
		name = Rooms[room].name,
		storageId = S.roomUnlocked + room,
		missionId = 11040 + room,
		startValue = 1,
		endValue = 100,
		ignoreendvalue = true,
		states = {
			[1] = roomDescription(room),
		},
	}
end

return quest
