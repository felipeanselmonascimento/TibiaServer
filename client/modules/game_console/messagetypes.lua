-- SpeakTypesSettings / MessageTypes -- moram no gamelib/const.lua do RubinOT; o nosso
-- gamelib nao tem. O Chat/Message/TabMessages indexam MessageTypes[mode] para saber cor,
-- aba de destino e alvo na tela.
--
-- ARMADILHA: quatro modos deles nao existem no nosso const.h (BoostedMessage,
-- Notification, Raid, RaidHalloween). Escrever a tabela como literal daria
-- 'table index is nil' -- por isso ela e montada por nome, pulando o que nao existe.

-- cores que faltam no nosso TextColors
local yellowSay = '#F0F000'
local orangeChat = '#F6A731'
local orangeMob = '#FE6500'

SpeakTypesSettings = {
    none = {},
    consoleYellow = { consoleTab = 'Nearby Chat', color = yellowSay },
    private = {
        screenTarget = 'privateLabel',
        private = true,
        visibleTime = 3000,
        color = TextColors.lightblue
    },
    privateRed = { private = true, color = TextColors.red },
    privatePlayerToPlayer = { private = true, color = TextColors.blue },
    privatePlayerToNpc = { private = true, npcChat = true, color = TextColors.blue },
    privateNpcToPlayer = { private = true, npcChat = true, color = TextColors.lightblue },
    channelYellow = { color = yellowSay },
    channelWhite = { color = TextColors.white },
    channelRed = { color = TextColors.red },
    channelOrange = { color = orangeChat },
    monsterSay = { hideInConsole = true, color = orangeMob },
    monsterYell = { hideInConsole = true, color = orangeMob },
    rvrAnswerFrom = { color = orangeMob },
    rvrAnswerTo = { color = orangeMob },
    potion = { hideInConsole = true, color = orangeMob },
    consoleRed = { consoleTab = 'Nearby Chat', color = TextColors.red },
    consoleOrange = { hideInConsole = true, color = TextColors.orange },
    consoleBlue = { consoleTab = 'Nearby Chat', color = TextColors.blue },
    centerRed = {
        screenTarget = 'lowCenterLabel',
        visibleTime = 30000,
        consoleTab = 'Server Log',
        color = TextColors.red
    },
    centerGreen = {
        screenTarget = 'highCenterLabel',
        consoleOption = 'showInfoMessagesInConsole',
        consoleTab = 'Server Log',
        color = TextColors.green
    },
    centerHKGreen = {
        screenTarget = 'highCenterLabel',
        consoleOption = 'showHotkeyMessagesInConsole',
        consoleTab = 'Server Log',
        color = TextColors.green
    },
    centerWhite = {
        screenTarget = 'middleCenterLabel',
        consoleOption = 'showEventMessagesInConsole',
        consoleTab = 'Server Log',
        color = TextColors.white
    },
    bottomWhite = {
        screenTarget = 'statusLabel',
        consoleOption = 'showEventMessagesInConsole',
        consoleTab = 'Server Log',
        color = TextColors.white
    },
    status = {
        screenTarget = 'statusLabel',
        consoleOption = 'showStatusMessagesInConsole',
        consoleTab = 'Server Log',
        color = TextColors.white
    },
    statusOwn = {
        consoleOption = 'showStatusMessagesInConsole',
        consoleTab = 'Server Log',
        color = TextColors.white
    },
    statusBoosted = {
        screenTarget = 'statusLabel',
        consoleOption = 'showBoostedMessagesInConsole',
        consoleTab = 'Server Log',
        color = TextColors.white
    },
    statusOthers = {
        consoleOption = 'showStatusOthersMessagesInConsole',
        consoleTab = 'Server Log',
        color = TextColors.white
    },
    statusSmall = { screenTarget = 'statusLabel', color = TextColors.white },
    centerWhiteColored = {
        colored = true,
        visibleTime = 8000,
        screenTarget = 'middleCenterLabel2',
        consoleTab = 'Loot',
        color = TextColors.white
    }
}

local modeToSetting = {
    { 'Say', 'consoleYellow' },
    { 'Whisper', 'consoleYellow' },
    { 'Yell', 'consoleYellow' },
    { 'PrivateFrom', 'private' },
    { 'PrivateTo', 'privatePlayerToPlayer' },
    { 'GamemasterPrivateFrom', 'privateRed' },
    { 'NpcTo', 'privatePlayerToNpc' },
    { 'NpcFrom', 'privateNpcToPlayer' },
    { 'Channel', 'channelYellow' },
    { 'ChannelManagement', 'channelWhite' },
    { 'GamemasterChannel', 'channelRed' },
    { 'ChannelHighlight', 'channelOrange' },
    { 'MonsterSay', 'monsterSay' },
    { 'MonsterYell', 'monsterYell' },
    { 'RVRChannel', 'channelWhite' },
    { 'RVRContinue', 'consoleYellow' },
    { 'NpcFromStartBlock', 'privateNpcToPlayer' },
    { 'Spell', 'consoleYellow' },
    { 'Potion', 'potion' },
    { 'BarkLow', 'consoleOrange' },
    { 'BarkLoud', 'consoleOrange' },
    { 'Failure', 'statusSmall' },
    { 'Login', 'bottomWhite' },
    { 'Game', 'centerWhite' },
    { 'Status', 'status' },
    { 'Warning', 'centerRed' },
    { 'Look', 'centerGreen' },
    { 'Loot', 'centerWhiteColored' },
    { 'Red', 'consoleRed' },
    { 'Blue', 'consoleBlue' },
    { 'GamemasterBroadcast', 'consoleRed' },
    { 'DamageDealed', 'statusOwn' },
    { 'DamageReceived', 'statusOwn' },
    { 'Heal', 'statusOwn' },
    { 'Exp', 'statusOwn' },
    { 'DamageOthers', 'statusOthers' },
    { 'HealOthers', 'statusOthers' },
    { 'ExpOthers', 'statusOthers' },
    { 'TradeNpc', 'centerWhite' },
    { 'Guild', 'centerWhite' },
    { 'Party', 'centerGreen' },
    { 'PartyManagement', 'centerWhite' },
    { 'TutorialHint', 'centerWhite' },
    { 'BeyondLast', 'centerWhite' },
    { 'Report', 'consoleRed' },
    { 'GameHighlight', 'centerRed' },
    { 'HotkeyUse', 'centerHKGreen' },
    { 'BoostedMessage', 'statusBoosted' },
    { 'Market', 'consoleRed' },
    { 'Notification', 'statusOwn' },
    { 'Raid', 'centerWhite' },
    { 'RaidHalloween', 'centerWhite' }
}

MessageTypes = {
    [254] = SpeakTypesSettings.private
}

for _, entry in ipairs(modeToSetting) do
    local mode = MessageModes[entry[1]]

    if mode ~= nil then
        MessageTypes[mode] = SpeakTypesSettings[entry[2]]
    end
end
