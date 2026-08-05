-- Reward Wall — layout e fluxo portados do cliente do RubinOT (mods/game_dailyreward),
-- rodando sobre o protocolo/API deste cliente (mehah). A UI (.otui + arte) e' a deles;
-- as chamadas de rede sao as nossas: sendOpenRewardWall / requestOpenRewardHistory /
-- requestGetRewardDaily.
rewardWallController = Controller:new()

-- ATENCAO ao estado da parede: no protocolo DESTE cliente quem diz se o dia ja'
-- foi coletado e' o wasDailyRewardTaken (uint8); o errorMessage que vem junto e'
-- TEXTO do servidor (std::string, vazio quando nao coletou), nao um codigo.
-- O port original comparava errorMessage com um enum numerico herdado do
-- protocolo do RubinOT — em Lua string nunca e' igual a numero, entao todos os
-- ramos de estado caiam no else e a parede nunca saia do "por coletar".
-- Ver ProtocolGame::parseOpenRewardWall em src/client/protocolgameparse.cpp.

-- 1 = veio de uma reward shrine (coleta gratis), 0 = veio do botao do painel
local OPEN_FROM = { PANEL = 0, SHRINE = 1 }

local BUNDLE = { ITEMS = 1, PREY = 2, XPBOOST = 3 }

local DAYS = 7
local BONUSES = 6  -- escudos de bonus da area de descanso (bonusStreak_0..5)

local COLORS = { ROW_ODD = "#414141", ROW_EVEN = "#484848" }

-- Miolo do botao de cada dia: diz que TIPO de recompensa aquele dia da'.
local DAY_ICON = {
    PICK = "/images/dailyreward/icon-reward-pickitems",
    FIXED = "/images/dailyreward/icon-reward-fixeditems",
    XPBOOST = "/images/dailyreward/icon-reward-xpboost"
}

-- Medalha da streak: troca de metal conforme os dias consecutivos.
local STREAK_ICON = {
    { 100, "icon-rewardstreak-gold" },
    { 50,  "icon-rewardstreak-silver" },
    { 25,  "icon-rewardstreak-bronze" },
    { 0,   "icon-rewardstreak-default" }
}

-- globais que os .otui referenciam nos @onClick
dailyRewardWindow = nil
dailyRewardHistory = nil
selectRewardWindow = nil

local ButtonRewardWall = nil
local dailyData = nil     -- ultimo onDailyReward
local wall = {}           -- ultimo onOpenRewardWall
local bonusShrine = OPEN_FROM.PANEL
local pickedItems = {}    -- itemId -> quantidade
local pickLimit = 0
local pickRows = {}

local function player()
    return g_game.getLocalPlayer()
end

local function jokerCount()
    local p = player()
    return p and p:getResourceBalance(ResourceTypes.DAILYREWARD_JOKERS) or 0
end

local function isPremium()
    local p = player()
    return p and p:isPremium() or false
end

local function clockText(seconds)
    if seconds < 0 then seconds = 0 end
    return string.format("%02d:%02d", math.floor(seconds / 3600), math.floor(seconds % 3600 / 60))
end

-- /*=============================================
-- =            Descricao das recompensas        =
-- =============================================*/

-- Constroi o texto de um dia a partir do formato de dados DESTE cliente
-- (o RubinOT monta o mesmo texto a partir do formato deles).
local function describeReward(reward)
    if not reward then return "" end

    if reward.selectableItems and next(reward.selectableItems) ~= nil then
        -- sem quebra manual: o label tem text-wrap e a coluna e' larga o bastante
        local names = ""
        for i, item in ipairs(reward.selectableItems) do
            if i > 3 then
                names = names .. "..."
                break
            end
            names = names == "" and item.name or (names .. ", " .. item.name)
        end
        return string.format("\nPick %d item from the list. Among other items it contains: %s",
            reward.itemsToSelect or 1, names)
    end

    local bundle = reward.bundleItems and reward.bundleItems[1]
    if not bundle then return "" end

    -- sem tags: este cliente nao tem setFormatedText, o texto vai cru no setText
    if bundle.bundleType == BUNDLE.XPBOOST then
        return string.format("\n%d minutes 50%% XP Boost", bundle.count or bundle.itemId or 0)
    end
    return string.format("\n%dx Prey Wildcard", bundle.count or 0)
end

-- Qual dos tres icones o dia mostra (mesma regra da parede oficial:
-- escolha de itens > xp boost > pacote fixo).
local function rewardIcon(reward)
    if not reward then return "" end
    if reward.selectableItems and next(reward.selectableItems) ~= nil then
        return DAY_ICON.PICK
    end
    local bundle = reward.bundleItems and reward.bundleItems[1]
    if bundle and bundle.bundleType == BUNDLE.XPBOOST then
        return DAY_ICON.XPBOOST
    end
    return DAY_ICON.FIXED
end

-- O quadro de baixo tem DOIS conteudos sobrepostos na mesma area: as duas colunas
-- (free/premium) e o tooltipTodo, que ocupa o painel inteiro. So um pode estar
-- escrito por vez, senao o texto de um sai por cima do outro.
local function clearDescription()
    if not dailyRewardWindow then return end
    local desc = dailyRewardWindow.Description
    if not desc then return end
    desc.tooltipTodo:setText("")
    desc.freeDesc.freeDescLabel:setText("")
    desc.premDesc.premiumDescLabel:setText("")
end

local function setDayDescriptions(dayIndex)
    if not dailyRewardWindow or not dailyData then return end
    local desc = dailyRewardWindow.Description
    if not desc then return end

    clearDescription()

    local free = dailyData.freeRewards and dailyData.freeRewards[dayIndex]
    local premium = dailyData.premiumRewards and dailyData.premiumRewards[dayIndex]

    desc.freeDesc.freeDescLabel:setText(
        string.format("Rewards for Free Account: %s", describeReward(free)))
    desc.premDesc.premiumDescLabel:setText(
        string.format("Rewards for Premium Account: %s", describeReward(premium)))
end

-- volta o quadro pro estado padrao (descricao do dia corrente)
local function restoreDescription()
    setDayDescriptions((wall.dayStreakDay or 0) + 1)
end

-- unico indicador confiavel de "ja coletei hoje" (ver o bloco no topo)
local function isClaimed()
    return (wall.wasDailyRewardTaken or 0) ~= 0
end

-- texto do quadro de baixo, igual ao setupBonusLabelDesc deles
local function setStreakTooltip(hovered)
    if not dailyRewardWindow then return end
    local label = dailyRewardWindow.Description.tooltipTodo
    if not hovered then
        restoreDescription()
        return
    end
    clearDescription()

    local text
    if isClaimed() then
        -- quando ja' coletou, o proprio servidor manda a explicacao em
        -- errorMessage; so' cai no texto local se vier vazio
        text = wall.errorMessage
        if not text or text == "" then
            text = "Congratulations! You claimed your daily reward in time. Come back after\n" ..
                       "the next regular server save for more rewards.\n" ..
                       "Raise your reward streak to benefit from bonuses in resting areas."
        end
    elseif (wall.tokens or 0) > 0 then
        text = string.format(
            "Hurry! Claim your daily reward before the next regular server save to raise\n" ..
            "your reward streak by one.\n" ..
            "To prevent a reset of your reward streak, %d Daily Reward Jokers will be used.\n" ..
            "Raise your reward streak to benefit from bonuses in resting areas.", wall.tokens)
    else
        text = "Hurry! Claim your daily reward before the next regular server save to raise\n" ..
                   "your reward streak by one.\n" ..
                   "To prevent a reset of your reward streak.\n" ..
                   "Raise your reward streak to benefit from bonuses in resting areas."
    end
    label:setText(text)
end

-- /*=============================================
-- =            Janela de escolha de itens       =
-- =============================================*/

function closeSelectReward()
    if selectRewardWindow then
        selectRewardWindow:destroy()
        selectRewardWindow = nil
    end
    pickedItems = {}
    pickRows = {}
    if dailyRewardWindow then
        dailyRewardWindow:show(true)
        dailyRewardWindow:raise()
        dailyRewardWindow:focus()
    end
end

local function pickedTotal()
    local total = 0
    for _, count in pairs(pickedItems) do
        total = total + count
    end
    return total
end

-- Troca a arte da seta entre a versao normal e a "-disabled". Nao usa
-- setEnabled: o $disabled do Button ainda aplica opacidade por cima, e a arte
-- ja' e' a apagada. Clicar numa seta apagada nao faz nada porque o changeAmount
-- limita o valor de qualquer jeito.
local function setArrow(button, icon, enabled)
    button:setIcon("/images/dailyreward/" .. icon .. (enabled and "" or "-disabled"))
end

local function refreshPickWindow()
    if not selectRewardWindow then return end
    local total = pickedTotal()
    local complete = total >= pickLimit

    selectRewardWindow.selectLabel:parseColoredText(
        string.format("You have selected [color=%s]%d[/color] of %d reward items.",
            complete and "#0B8A0A" or "#F75F5F", total, pickLimit), "#c0c0c0")

    local weight = 0
    for _, row in ipairs(pickRows) do
        local count = pickedItems[row.itemId] or 0
        row.countEdit:setText(tostring(count))
        row.oz:setText(string.format("%.2f oz", count * (row.unitWeight or 0)))
        weight = weight + count * (row.unitWeight or 0)

        -- as setas da direita SOMAM: travam quando o total bate o limite (vale
        -- pra todas as linhas). as da esquerda SUBTRAEM: travam so' na linha
        -- que esta' em zero.
        setArrow(row.rightSkip, "icon-arrowright", not complete)
        setArrow(row.rightSkipPlus, "icon-arrowskipright", not complete)
        setArrow(row.leftSkip, "icon-arrow", count > 0)
        setArrow(row.leftSkipPlus, "icon-arrowskip", count > 0)
    end

    if selectRewardWindow.totalWeightLabel then
        selectRewardWindow.totalWeightLabel:setText(string.format("Total Weight: %.2f oz", weight))
    end
    selectRewardWindow.ok:setEnabled(total > 0)
end

local function changeAmount(row, delta)
    local current = pickedItems[row.itemId] or 0
    local room = pickLimit - pickedTotal() + current
    local value = math.max(0, math.min(room, current + delta))
    pickedItems[row.itemId] = value > 0 and value or nil
    refreshPickWindow()
end

local function openPickWindow(reward)
    pickedItems = {}
    pickRows = {}
    pickLimit = reward.itemsToSelect or 1

    dailyRewardWindow:hide()
    selectRewardWindow = g_ui.createWidget("MainWindowSelect", modules.game_interface.getRootPanel())

    for i, item in ipairs(reward.selectableItems) do
        local row = g_ui.createWidget("RewardSelectLabel", selectRewardWindow.itemPanel)
        row.item:setItemId(item.itemId)
        row.name:setText(item.name)
        row.oz:setText("0.00 oz")
        row:setBackgroundColor(i % 2 == 0 and COLORS.ROW_EVEN or COLORS.ROW_ODD)

        row.itemId = item.itemId
        row.unitWeight = (item.weight or 0) / 100

        row.leftSkipPlus.onClick = function() changeAmount(row, -pickLimit) end
        row.leftSkip.onClick = function() changeAmount(row, -1) end
        row.rightSkip.onClick = function() changeAmount(row, 1) end
        row.rightSkipPlus.onClick = function() changeAmount(row, pickLimit) end

        table.insert(pickRows, row)
    end

    local p = player()
    selectRewardWindow.freeCapacityLabel:setText(
        string.format("Free Capacity: %d oz", p and math.floor(p:getFreeCapacity()) or 0))
    selectRewardWindow.closeButton.onClick = closeSelectReward
    selectRewardWindow.ok.onClick = function()
        g_game.requestGetRewardDaily(bonusShrine == OPEN_FROM.SHRINE and 0 or 1, pickedItems)
        closeSelectReward()
        -- o closeSelectReward reabre a parede, e ela ainda esta' com o estado de
        -- antes da coleta; pede o novo pra virar "ja coletado"
        g_game.sendOpenRewardWall()
    end

    refreshPickWindow()
end

-- /*=============================================
-- =            Coleta                           =
-- =============================================*/

local function onClaimReward()
    if not player() then return end

    local dayIndex = (wall.dayStreakDay or 0) + 1 -- os dados vem 1-based
    local rewards = isPremium() and dailyData and dailyData.premiumRewards or
                        (dailyData and dailyData.freeRewards)
    local reward = rewards and rewards[dayIndex]

    if reward and reward.selectableItems and next(reward.selectableItems) ~= nil then
        openPickWindow(reward)
        return
    end

    -- recompensa fixa: manda direto
    g_game.requestGetRewardDaily(bonusShrine == OPEN_FROM.SHRINE and 0 or 1, {})
    hide()
end

-- /*=============================================
-- =            Montagem da parede               =
-- =============================================*/

-- Preenche o miolo dos 7 botoes. Depende do pacote onDailyReward, que pode
-- chegar antes ou depois do onOpenRewardWall — por isso roda a partir dos dois.
local function applyDayIcons()
    if not dailyRewardWindow or not dailyData then return end

    local grid = dailyRewardWindow.miniWindowDailyReward.dailyReward
    local rewards = isPremium() and dailyData.premiumRewards or dailyData.freeRewards

    for i = 0, DAYS - 1 do
        local button = grid:recursiveGetChildById("dailyButton_" .. i)
        if button then
            button:setIcon(rewardIcon(rewards and rewards[i + 1]))
        end
    end
end

-- Escudos de bonus da area de descanso. O texto de cada um vem no proprio
-- pacote onDailyReward (data.bonuses, {name, id}) — o modulo nunca lia esse
-- campo, e por isso o hover nao mostrava nada.
local function applyBonusTooltips()
    if not dailyRewardWindow or not dailyData then return end

    local panel = dailyRewardWindow.miniWindowBonuses.preyBonus
    local bonuses = dailyData.bonuses or {}

    for i = 0, BONUSES - 1 do
        local shield = panel:recursiveGetChildById("bonusStreak_" .. i)
        if shield then
            local bonus = bonuses[i + 1]
            shield.bonusText = bonus and bonus.name or ""
            shield.onHoverChange = function(widget, hovered)
                if hovered and widget.bonusText ~= "" then
                    clearDescription()
                    dailyRewardWindow.Description.tooltipTodo:setText(widget.bonusText)
                else
                    restoreDescription()
                end
            end
        end
    end
end

local function buildWall()
    if not dailyRewardWindow then return end

    local grid = dailyRewardWindow.miniWindowDailyReward.dailyReward
    local streak = wall.dayStreakDay or 0
    local claimed = isClaimed()
    local cost = wall.tokens or 0
    local jokers = jokerCount()

    for i = 0, DAYS - 1 do
        local button = grid:recursiveGetChildById("dailyButton_" .. i)
        local panel = grid:recursiveGetChildById("dailyPanel_" .. i)
        local arrow = grid:recursiveGetChildById("processArrow_" .. i)

        -- botao: so o dia corrente fica clicavel, e so se der pra coletar
        if button then
            if i ~= streak then
                button:setImageSource("/images/dailyreward/nextbg")
                button.blocked:setImageSource("/images/ui/ditherpattern64")
                button.blocked:setMargin(1)
                button:mergeStyle({ ["$pressed"] = { ["image-clip"] = "0 0 66 66" } })
                button.onClick = nil
            elseif not claimed then
                button:setImageSource("/images/dailyreward/buttonbg")
                button:mergeStyle({
                    ["$pressed"] = { ["icon-offset"] = "1 1", ["image-clip"] = "0 66 66 66" }
                })
                button.blocked:setImageSource("")
                button.onClick = onClaimReward
            else
                button:setImageSource("/images/dailyreward/nextbg")
                button.blocked:setImageSource("")
                button:mergeStyle({ ["$pressed"] = { ["image-clip"] = "0 0 66 66" } })
                button.onClick = nil
            end

            button.onHoverChange = function(_, hovered)
                if hovered then
                    setDayDescriptions(i + 1)
                else
                    restoreDescription()
                end
            end
        end

        -- painel de baixo: check / cadeado / relogio
        if panel then
            panel.dailyPanelProgress:setVisible(false)
            panel.dailyIconLabel:setVisible(false)
            panel.dailyBlocked:setVisible(false)
            panel.dailyPanelLabel:setVisible(true)
            panel.dailyPanelLabel:setIcon("")
            panel.dailyPanelLabel:setText("")

            if i < streak then
                panel.dailyPanelLabel:setText(" ")
                panel.dailyPanelLabel:setIcon("/images/dailyreward/icon-checkmark")
            elseif i > streak then
                panel.dailyPanelLabel:setVisible(false)
                panel.dailyBlocked:setVisible(true)
            elseif claimed then
                -- ja' coletou: no lugar do custo entra a contagem ate' o proximo
                local left = (wall.nextRewardTime or os.time()) - os.time()
                panel.dailyPanelProgress:setVisible(true)
                panel.dailyPanelProgress:setText(clockText(left))
                panel.dailyPanelProgress:setMinimum((wall.nextRewardTime or 0) - 86400)
                panel.dailyPanelProgress:setValue(os.time(), 0, wall.nextRewardTime or 0)
                panel.dailyPanelProgress:updateBackground()
            else
                panel.dailyPanelLabel:setText(cost > 0 and tostring(cost) or "1")
                panel.dailyPanelLabel:setColor(cost > jokers and "#d33c3c" or "#ffffff")
                panel.dailyIconLabel:setVisible(true)
            end
        end

        if arrow and i < streak then
            arrow:setImageSource("/images/dailyreward/icon-rewardarrow-active")
        elseif arrow then
            arrow:setImageSource("/images/dailyreward/icon-rewardarrow-inactive")
        end
    end
end

local function updateStreakPanel()
    local bonuses = dailyRewardWindow.miniWindowBonuses
    local info = bonuses.jokerInfo
    local claimed = isClaimed()
    local cost = wall.tokens or 0
    local jokers = jokerCount()

    local level = wall.dayStreakLevel or 0
    info.streakWidget:setText(level)
    for _, tier in ipairs(STREAK_ICON) do
        if level >= tier[1] then
            info.streakWidget:setImageSource("/images/dailyreward/" .. tier[2])
            break
        end
    end
    info.jokers.jokerInfoLabel:setText(cost > 3 and ">3" or tostring(cost))
    info.jokers.jokerInfoLabel:setColor(jokers < cost and "#d33c3c" or "#c0c0c0")
    dailyRewardWindow.jokers.jokersLabel:setText(math.min(3, jokers))

    local timer = info.timerStreakPanel
    timer.timerStreakProgress:setVisible(false)
    timer.timerStreakLabel:setVisible(true)
    timer.timerStreakLabel:setText("")
    timer.timerStreakCheck:setVisible(claimed)

    if claimed then
        timer.timerStreakLabel:setVisible(false)
        bonuses.bonusLabel:parseColoredText("You already claimed your daily reward.", "#c0c0c0")
    else
        bonuses.bonusLabel:parseColoredText(
            "Claim your daily reward before server save.\n If you don't claim your reward now, your [color=#d33c3c]streak will be reset[/color].",
            "#c0c0c0")

        local deadline = wall.timeLeft or 0
        if deadline > 0 then
            local text = clockText(deadline - os.time())
            timer.timerStreakProgress:setVisible(true)
            timer.timerStreakProgress:setText(text)
            timer.timerStreakProgress:setMinimum(deadline - 86400)
            timer.timerStreakProgress:setValue(os.time(), 0, deadline)
            timer.timerStreakProgress:updateBackground()
            timer.timerStreakLabel:setVisible(false)
        end
    end

    bonuses.bonusLabel.onHoverChange = function(_, hovered) setStreakTooltip(hovered) end
end

-- /*=============================================
-- =            Pacotes                          =
-- =============================================*/

local function onOpenRewardWall(bonusShrines, nextRewardTime, dayStreakDay, wasDailyRewardTaken,
    errorMessage, tokens, timeLeft, dayStreakLevel)
    if not player() then return end

    bonusShrine = bonusShrines
    wall = {
        nextRewardTime = nextRewardTime,
        dayStreakDay = dayStreakDay,
        wasDailyRewardTaken = wasDailyRewardTaken,
        errorMessage = errorMessage,
        tokens = tokens,
        timeLeft = timeLeft,
        dayStreakLevel = dayStreakLevel
    }

    updateStreakPanel()
    buildWall()
    applyDayIcons()
    applyBonusTooltips()
    setDayDescriptions(dayStreakDay + 1)

    dailyRewardWindow:show(true)
    dailyRewardWindow:raise()
    dailyRewardWindow:focus()
    if ButtonRewardWall then ButtonRewardWall:setOn(true) end
end

local function onDailyReward(data)
    dailyData = data
    applyDayIcons()
    applyBonusTooltips()
    if dailyRewardWindow and dailyRewardWindow:isVisible() then
        restoreDescription()
    end
end

local function onRewardHistory(history)
    if dailyRewardHistory then
        dailyRewardHistory:destroy()
        dailyRewardHistory = nil
    end

    dailyRewardHistory = g_ui.displayUI("styles/history")
    dailyRewardHistory:focus()
    dailyRewardHistory.instantAcess.instantLabel:setText(
        player() and player():getResourceBalance(ResourceTypes.DAILYREWARD_STREAK) or 0)
    dailyRewardHistory.jokers.jokersLabel:setText(jokerCount())

    for i, entry in ipairs(history) do
        local row = g_ui.createWidget("HistoryDescription",
            dailyRewardHistory.historyPanel.historyListPanel)
        row.date:setText(os.date("%Y.%m.%d, %X", entry[1]))
        row.streak:setText(entry[4])
        row.description:setText(entry[3])
        row:setBackgroundColor(i % 2 == 0 and COLORS.ROW_ODD or COLORS.ROW_EVEN)
    end
end

-- Icone de area de descanso no HUD (comportamento do modulo antigo). Os dois ids
-- sao diferentes de proposito: o processIcon procura o widget pelo id (string) e,
-- se precisar criar, indexa Icons[] pelo valor do PlayerState (numerico).
local ZONE = {
    LAST = -1,
    RESTING = 1,
    ICON_ID = "condition_Rewards",
    NUMERIC_ICON_ID = PlayerStates.Rewards
}
local function onRestingAreaState(zone, state, message)
    if ZONE.LAST == zone then return end
    ZONE.LAST = zone
    local gameInterface = modules.game_interface
    if zone == ZONE.RESTING then
        gameInterface.processIcon(ZONE.NUMERIC_ICON_ID, function(icon)
            icon:setTooltip(message)
        end, true)
    else
        gameInterface.processIcon(ZONE.ICON_ID, function(icon) icon:destroy() end)
    end
end

-- /*=============================================
-- =            Janela                           =
-- =============================================*/

function show()
    if not dailyRewardWindow then return end
    g_game.sendOpenRewardWall()
    dailyRewardWindow:show(true)
    dailyRewardWindow:raise()
    dailyRewardWindow:focus()
    if ButtonRewardWall then ButtonRewardWall:setOn(true) end
end

function hide()
    if not dailyRewardWindow then return end
    dailyRewardWindow:hide()
    if ButtonRewardWall then ButtonRewardWall:setOn(false) end
end

function toggle()
    if not dailyRewardWindow then return end
    if dailyRewardWindow:isVisible() then hide() else show() end
end

function closeDaily()
    hide()
    if selectRewardWindow then
        selectRewardWindow:destroy()
        selectRewardWindow = nil
    end
    if dailyRewardHistory then
        dailyRewardHistory:destroy()
        dailyRewardHistory = nil
    end
end

function requestHistory()
    hide()
    g_game.requestOpenRewardHistory()
end

function closeHistory()
    closeDaily()
end

function backHistory()
    if dailyRewardHistory then
        dailyRewardHistory:destroy()
        dailyRewardHistory = nil
    end
    dailyRewardWindow:show(true)
    dailyRewardWindow:raise()
    dailyRewardWindow:focus()
end

-- /*=============================================
-- =            Controller                       =
-- =============================================*/

function rewardWallController:onInit()
    g_ui.importStyle("styles/selectreward.otui")
    g_ui.importStyle("styles/history.otui")
    rewardWallController:loadUI("game_rewardwall")
    dailyRewardWindow = rewardWallController.ui
    dailyRewardWindow:hide()

    rewardWallController:registerEvents(g_game, {
        onOpenRewardWall = onOpenRewardWall,
        onDailyReward = onDailyReward,
        onRewardHistory = onRewardHistory,
        onRestingAreaState = onRestingAreaState
    })
end

function rewardWallController:onTerminate()
    if selectRewardWindow then selectRewardWindow:destroy() end
    if dailyRewardHistory then dailyRewardHistory:destroy() end
    if ButtonRewardWall then ButtonRewardWall:destroy() end
    selectRewardWindow, dailyRewardHistory, ButtonRewardWall = nil, nil, nil
    dailyRewardWindow = nil
end

function rewardWallController:onGameStart()
    if g_game.getClientVersion() > 1140 then
        if not ButtonRewardWall then
            ButtonRewardWall = modules.game_mainpanel.addToggleButton("rewardWall",
                tr("Open rewardWall"), "/images/options/rewardwall", toggle, false, 21)
        end
    else
        scheduleEvent(function() g_modules.getModule("game_rewardwall"):unload() end, 100)
    end
end

function rewardWallController:onGameEnd()
    closeDaily()
    if ButtonRewardWall then ButtonRewardWall:setOn(false) end
end
