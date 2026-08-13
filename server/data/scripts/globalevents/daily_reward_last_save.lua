-- O relogio da reward wall (e o reset diario dela) sai de UM valor: a global
-- storage 14110, "ultimo server save". Quem escreve nela e' o globalevent do
-- server save -- que so' roda se o servidor estiver DE PE' na hora marcada
-- (globalServerSaveTime, 06:00 + os 5 min de aviso). Como globalServerSaveShutdown
-- e' true, o servidor se derruba nesse horario; se ele nao voltar antes do
-- proximo, a data congela.
--
-- Congelada, duas coisas quebram: o "proximo premio em HH:MM" fica no passado e o
-- cliente mostra 00:00 (foi o sintoma que apareceu), e o isRewardTaken -- que
-- compara o storage do jogador com esse mesmo valor -- nunca deixa de ser
-- verdadeiro, entao NINGUEM consegue coletar de novo ate' um save acontecer.
--
-- Aqui no boot a gente recalcula qual foi a ultima ocorrencia do horario de save
-- e adianta a global storage se ela ficou para tras. So' anda para frente, e so'
-- ate' um limite que ja' passou de verdade -- nao inventa reset.

local function lastScheduledServerSave()
	local saveTime = configManager.getString(configKeys.GLOBAL_SERVER_SAVE_TIME) or "06:00:00"
	local hour, minute = saveTime:match("^(%d+):(%d+)")
	if not hour then
		return nil
	end

	-- o save efetivo acontece depois da contagem de aviso (em minutos)
	local notifyDuration = configManager.getNumber(configKeys.GLOBAL_SERVER_SAVE_NOTIFY_DURATION) or 0

	local now = os.time()
	local today = os.date("*t", now)
	local occurrence = os.time({
		year = today.year,
		month = today.month,
		day = today.day,
		hour = tonumber(hour),
		min = tonumber(minute),
		sec = 0,
	}) + notifyDuration * 60

	if occurrence > now then
		occurrence = occurrence - 86400 -- o de hoje ainda nao chegou: vale o de ontem
	end

	return occurrence
end

local dailyRewardLastSave = GlobalEvent("DailyRewardLastServerSave")

function dailyRewardLastSave.onStartup()
	local occurrence = lastScheduledServerSave()
	if not occurrence then
		return true
	end

	local stored = GetDailyRewardLastServerSave()
	if stored >= occurrence then
		return true
	end

	UpdateDailyRewardGlobalStorage(DailyReward.storages.lastServerSave, occurrence)
	logger.info("Daily reward: last server save was {}, behind the scheduled {} - updated (wall timer and daily reset were stuck)", stored, occurrence)
	return true
end

dailyRewardLastSave:register()
