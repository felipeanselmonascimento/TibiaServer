-- Botao "Import Config" da aba Controls.
--
-- No RubinOT ele importa a config de uma instalacao antiga e manda reiniciar. No
-- nosso client nao existe config de outro lugar para importar: a migracao do
-- config.otml antigo (as hotkeys em /controls/keybinds/*.otml) ja' acontece
-- sozinha, uma vez so', no corelib/keybind_compat.lua.
--
-- Entao aqui o botao faz o que sobra de util com o mesmo contrato deles: REPARA o
-- clientoptions.json quando ele esta' corrompido, restaurando do .bak que o
-- corelib/options.lua guarda no primeiro save de cada sessao. O binding em C++ e'
-- g_resources.importConfigData(), que devolve true se restaurou algo.

Import13 = Import13 or {}

function Import13.importControls()
    -- o import mexe no arquivo que a sessao logada esta' usando: fora do jogo so'
    if g_game.isOnline() then
        closeOptions()
        return displayErrorBox(tr("Import Config"),
            tr("You can't import your config while you are online."))
    end

    if not g_resources.importConfigData() then
        return displayInfoBox(tr("Import Config"),
            tr("Your config file is fine -- there was nothing to repair."))
    end

    closeOptions()

    if EnterGame and EnterGame.hide then
        EnterGame.hide()
    end

    -- o client ja' tem o JSON antigo carregado em memoria; continuar rodando
    -- gravaria por cima do que acabou de ser restaurado
    scheduleEvent(function()
        g_app.exit()
    end, 4000)

    displayInfoBox(tr("Import Config"),
        tr("Your config has been restored from the backup.\n\nYour client will close soon, please restart it."))
end
