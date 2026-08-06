-- RollbackConfig: desfaz o que a previa ja' mexeu no jogo.
--
-- Algumas opcoes mostram o efeito na hora (tempApply) -- opacidade, escala, luz.
-- Se o jogador visitou a aba e apertou Cancel, o TempOptions e' descartado mas o
-- jogo ficou com o valor da previa. Por isso, ao abrir cada aba, o valor de todas
-- as opcoes dela e' fotografado aqui; o Cancel repoe a foto.

if not RollbackConfig then
    RollbackConfig = {
        startRecord = false,
        options = {},
        windows = {}
    }
end

function RollbackConfig:registerWindow(windowId)
    if not self.startRecord or self.windows[windowId] then
        return
    end

    local window = GameOptions:getLoadedWindow(windowId)
    if not window then
        return
    end

    self.windows[windowId] = true

    for _, child in pairs(window:recursiveGetChildren()) do
        local id = child:getId()
        local dataSet = id and GameOptions:getDataSet(id)
        if dataSet and self.options[id] == nil then
            self.options[id] = dataSet.value
        end
    end
end

function RollbackConfig:apply()
    for key, value in pairs(self.options) do
        GameOptions:setOption(key, value)
    end

    self.options = {}
    self.windows = {}
end

function RollbackConfig:reset()
    self.options = {}
    self.windows = {}
    self.startRecord = false
end

function RollbackConfig:startRecording()
    self:reset()
    self.startRecord = true
end
