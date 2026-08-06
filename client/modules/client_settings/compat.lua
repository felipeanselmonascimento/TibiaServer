-- Ambiente que as abas portadas esperam encontrar.
--
-- Os .otui do RubinOT chamam funcoes de engine que o client deles tem e o nosso
-- nao (som por device, limite de efeitos, exportar config). Elas aparecem em
-- @onSetup, ou seja, rodam na hora de criar o widget -- sem isto a aba inteira
-- morre no boot. Aqui elas ganham uma versao inofensiva, aditiva: se um dia o
-- binding existir de verdade, este arquivo nao encosta nele.
--
-- Mesma receita do game_helper/compat.lua.

if g_map and not g_map.getLimitEffects then
    -- nosso engine nao limita a quantidade de efeitos na tela
    function g_map.getLimitEffects()
        return 400
    end
end

if g_sounds then
    if not g_sounds.getDevices then
        -- so' existe o device padrao do sistema
        function g_sounds.getDevices()
            return { "None" }
        end
    end

    if not g_sounds.getCurrentDevice then
        function g_sounds.getCurrentDevice()
            return "None"
        end
    end

    if not g_sounds.setDevice then
        function g_sounds.setDevice() end
    end

    if not g_sounds.setMasterGain then
        function g_sounds.setMasterGain() end
    end
end

if g_resources and not g_resources.exportAllOptions then
    function g_resources.exportAllOptions()
        return false
    end
end

if g_resources and not g_resources.importConfigData then
    function g_resources.importConfigData()
        return false
    end
end

if g_client and not g_client.setInputLockWidget then
    -- travar o input do jogo enquanto a janela esta' aberta: a MainWindow da
    -- nossa skin ja' segura o foco, entao aqui e' no-op
    function g_client.setInputLockWidget() end
end
