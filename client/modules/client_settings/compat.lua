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

-- g_sounds.getDevices/getCurrentDevice/setDevice/setMasterGain e
-- g_resources.importConfigData agora existem em C++; os stubs sairam daqui.
-- O que sobra e' o que continua sem motor nosso.

if g_sounds and not g_sounds.getDevices then
    -- client antigo (sem o binding novo): so' o device padrao do sistema
    function g_sounds.getDevices()
        return { "None" }
    end
end

if g_sounds and not g_sounds.getCurrentDevice then
    function g_sounds.getCurrentDevice()
        return "None"
    end
end

-- exportar todas as opcoes para um arquivo: nao temos o formato deles
if g_resources and not g_resources.exportAllOptions then
    function g_resources.exportAllOptions()
        return false
    end
end

-- o RubinOT expoe a trava modal em g_client; o nosso binding e' g_ui
if g_client and not g_client.setInputLockWidget then
    function g_client.setInputLockWidget(widget)
        if g_ui.setInputLockWidget then
            g_ui.setInputLockWidget(widget)
        end
    end
end
