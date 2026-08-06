-- TempOptions: o buffer que da' semantica Ok/Apply/Cancel a' janela.
--
-- Mexer num controle nao aplica nada de verdade: chama tempApply (a previa, quando
-- a opcao tem uma) e guarda o valor aqui. So no Apply/Ok e' que TUDO vai de uma vez
-- para o GameOptions -- e o Cancel simplesmente joga o buffer fora.

if not TempOptions then
    TempOptions = { options = {} }
    TempOptions.__index = TempOptions
end

function TempOptions:setOption(key, value)
    local dataSet = GameOptions:getDataSet(key)

    if not dataSet then
        g_logger.warning("[TempOptions] opcao desconhecida: " .. tostring(key))
        return
    end

    if dataSet.unsupported then
        return
    end

    -- tempApply pode recusar o valor (devolvendo falso): nesse caso nem entra no buffer
    if dataSet.tempApply and not dataSet.tempApply(value) then
        g_logger.debug("[TempOptions] previa recusou o valor de " .. key)
        return
    end

    self.options[key] = value
end

function TempOptions:getOption(key)
    return self.options[key]
end

function TempOptions:hasOption(key)
    return self.options[key] ~= nil
end

function TempOptions:resetOption(key)
    self.options[key] = nil
end

function TempOptions:resetAllOptions()
    self.options = {}
end

function TempOptions:applyOptions()
    for key, value in pairs(self.options) do
        GameOptions:setOption(key, value)
    end

    self:resetAllOptions()
end
