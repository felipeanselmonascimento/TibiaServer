-- GameOptions: o motor das opcoes persistentes.
--
-- Guarda o catalogo (dataset.lua), aplica o efeito de verdade no jogo, grava em
-- g_settings e devolve o valor para a interface -- inclusive de abas que o
-- jogador ainda nao abriu, porque todas as abas ja' existem escondidas desde o
-- init da janela.

if not GameOptions then
    GameOptions = {
        loadedWindows = {},
        -- caminhos relativos a esta pasta (classes/)
        options = dofile("dataset.lua"),
        aliases = dofile("aliases.lua")
    }
    GameOptions.__index = GameOptions
end

function GameOptions:setLoadedWindow(windows)
    self.loadedWindows = windows
end

function GameOptions:getLoadedWindow(id)
    return self.loadedWindows[id]
end

-- id do widget pode ser o nome do RubinOT; a chave gravada e' sempre a nossa
function GameOptions:resolve(key)
    if self.options[key] then
        return key
    end

    return self.aliases[key] or key
end

function GameOptions:getDataSet(key)
    return self.options[self:resolve(key)]
end

function GameOptions:getOptions()
    return self.options
end

function GameOptions:setupStart()
    -- o campo value muda junto com a opcao, entao o valor de fabrica e' guardado
    -- aqui antes de qualquer setOption -- e' dele que vive o botao Reset das abas
    self.defaults = {}

    for key, dataSet in pairs(self.options) do
        self.defaults[key] = dataSet.value
        g_settings.setDefault(key, dataSet.value)
    end
end

function GameOptions:getDefault(key)
    key = self:resolve(key)
    return self.defaults and self.defaults[key]
end

-- empurra o que esta' em g_settings para dentro do jogo e da interface
function GameOptions:loadSettings()
    for key, dataSet in pairs(self.options) do
        local kind = type(dataSet.value)

        if kind == "boolean" then
            self:setOption(key, g_settings.getBoolean(key), true)
        elseif kind == "number" then
            self:setOption(key, g_settings.getNumber(key), true)
        elseif kind == "string" then
            self:setOption(key, g_settings.getString(key), true)
        end
    end
end

function GameOptions:getOption(key)
    local dataSet = self:getDataSet(key)

    if not dataSet then
        return nil
    end

    return dataSet.value
end

-- devolve o valor para o widget correspondente (o id do widget e' a chave, ou um
-- alias dela). Sem isso, mexer numa opcao por codigo deixaria a janela mentindo.
function GameOptions:updateWidget(key, value)
    local dataSet = self:getDataSet(key)
    local ids = { key }

    for alias, canonical in pairs(self.aliases) do
        if canonical == key then
            table.insert(ids, alias)
        end
    end

    for _, window in pairs(self.loadedWindows) do
        for _, id in ipairs(ids) do
            local widget = window:recursiveGetChildById(id)
            if widget then
                if dataSet and dataSet.updateWidget then
                    dataSet.updateWidget(widget, value)
                    return
                end

                local class = widget:getStyle().__class

                if class == "UICheckBox" then
                    widget:setChecked(value and true or false)
                elseif class == "UIScrollBar" then
                    widget:setValue(value)
                elseif class == "UIComboBox" then
                    if type(value) == "string" then
                        widget:setCurrentOption(value, true)
                    else
                        widget:setCurrentOptionByData(value, true)
                    end
                else
                    -- barra com o valor num filho (o padrao das abas deles)
                    local valueBar = widget:recursiveGetChildById("valueBar")
                    if valueBar then
                        valueBar:setValue(value)
                    end
                end

                return
            end
        end
    end
end

function GameOptions:setOption(key, value, force)
    key = self:resolve(key)

    local dataSet = self.options[key]
    if not dataSet then
        -- tolerante de proposito: .otui de outros modulos herdam handlers com ids
        -- que nao sao opcao (checkBoxNotify da vip list, por exemplo)
        g_logger.warning("[GameOptions] opcao desconhecida: " .. tostring(key))
        return
    end

    -- valor que ja' esta' valendo nao reaplica. Isso importa de verdade: modulos
    -- reafirmam a propria opcao durante o init deles, e nessa hora a janela do
    -- modulo ainda nao existe -- aplicar de novo estouraria (foi o que derrubou o
    -- game_cooldown). No boot o loadSettings passa force para empurrar tudo.
    if not force and dataSet.value == value then
        return
    end

    if dataSet.unsupported then
        dataSet.value = value
        g_settings.set(key, value)
        return
    end

    if dataSet.apply and not dataSet.apply(value) then
        g_logger.warning("[GameOptions] nao foi possivel aplicar: " .. key)
        return
    end

    dataSet.value = value
    g_settings.set(key, value)

    self:updateWidget(key, value)
end
