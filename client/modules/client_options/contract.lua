-- client_options: a API que o resto do client conhece.
--
-- A janela mesmo mora no modulo client_settings (a de opcoes portada do RubinOT);
-- aqui fica so' o contrato que ~24 arquivos consomem ha' muito tempo --
-- getOption/setOption, os paineis injetados pelo game_healthcircle e companhia, e
-- o botao de opcoes do mainpanel.
--
-- As chaves continuam sendo as nossas: nada no config.otml dos jogadores muda de
-- nome. Os ids do RubinOT que aparecem nas abas portadas chegam ate' aqui e sao
-- resolvidos pelo classes/aliases.lua do client_settings.

-- ids das abas por tras dos textos que os modulos antigos usam
local CATEGORY_BY_TEXT = {
    ["Controls"] = "controls",
    ["Interface"] = "interface",
    ["Graphics"] = "graphics",
    ["Sound"] = "sound",
    ["Misc."] = "misc",
    ["Misc"] = "misc",
    ["HUD"] = "hud",
    ["Console"] = "console",
    ["Action Bars"] = "actionsBars",
    ["Effects"] = "effects"
}

-- painel de cada aba, pelo nome que o modulo antigo usava
local PANEL_ALIAS = {
    interfaceHUD = "hud",
    interfaceConsole = "console",
    actionbars = "actionsBars",
    generalPanel = "controls",
    graphicsPanel = "graphics",
    graphicsEffectsPanel = "effects",
    soundPanel = "sound",
    interface = "interface",
    misc = "misc",
    miscHelp = "misc"
}

-- panels[<nome antigo>] devolve a aba nova correspondente. O statusiconbar do
-- game_healthcircle le panels.interfaceHUD para achar a lista de condicoes.
panels = setmetatable({}, {
    __index = function(_, name)
        local settings = modules.client_settings
        if not settings then
            return nil
        end

        return settings.getWindow(PANEL_ALIAS[name] or name)
    end
})

local function settings()
    return modules.client_settings
end

--------------------------------------------------------------------------------
-- opcoes
--------------------------------------------------------------------------------

function setOption(key, value, force)
    -- o client_options carrega antes do game_interface: aplicar opcao de mapa
    -- aqui daria erro. O setup() da janela reaplica tudo depois.
    if not modules.game_interface then
        return
    end

    local mod = settings()
    if not mod then
        return
    end

    mod.setOption(key, value, force)
end

function getOption(key)
    local mod = settings()
    if not mod then
        return nil
    end

    return mod.getOption(key)
end

function saveOptions()
    g_settings.save()
end

--------------------------------------------------------------------------------
-- janela
--------------------------------------------------------------------------------

function show()
    local mod = settings()
    if mod then
        mod.openOptions()
    end
end

function hide()
    local mod = settings()
    if mod then
        mod.closeOptions()
    end
end

function toggle()
    local mod = settings()
    if mod then
        mod.toggle()
    end
end

-- container onde os modulos externos fazem g_ui.loadUI. Chamado com ':' pelos
-- consumidores (modules.client_options:getPanel()), dai o parametro ignorado.
function getPanel(_)
    local mod = settings()
    return mod and mod.getContentPanel() or nil
end

function addButton(categoryText, buttonText, panel, callback)
    local mod = settings()
    if not mod then
        return
    end

    mod.addDynamicTab(CATEGORY_BY_TEXT[categoryText] or categoryText, buttonText, panel, callback)
end

function removeButton(categoryText, buttonText)
    local mod = settings()
    if not mod then
        return
    end

    mod.removeDynamicTab(CATEGORY_BY_TEXT[categoryText] or categoryText, buttonText)
end

function openOptionsCategory(categoryText, subcategoryText)
    local mod = settings()
    if not mod then
        return false
    end

    return mod.openCategory(CATEGORY_BY_TEXT[categoryText] or categoryText, subcategoryText)
end

-- o game_mainpanel chama isso no init dele (ele carrega depois desta janela)
function setupOptionsMainButton()
    local mod = settings()
    if mod then
        mod.setupMainButton()
    end
end

--------------------------------------------------------------------------------
-- compatibilidade
--------------------------------------------------------------------------------

-- ja' eram stubs na janela antiga: quem precisa de aba propria usa
-- getPanel() + addButton()
function addTab(name, panel, icon)
    g_logger.warning("[client_options] addTab e' legado: use getPanel() + addButton()")
end

function removeTab(tab)
    g_logger.warning("[client_options] removeTab e' legado: use removeButton()")
end

function createCategory(text, icon, openPanel, subCategories)
    g_logger.warning("[client_options] createCategory nao existe na janela nova")
end

function removeCategory(categoryText, subcategoryText)
    if subcategoryText then
        removeButton(categoryText, subcategoryText)
    end
end

function getPanelName(panel)
    local mod = settings()
    return mod and mod.getPanelName(panel) or nil
end

-- global de proposito: o @onLoad do options.otmod chama controller:init()
controller = Controller:new()

function controller:onInit()
    g_ui.importStyle("legacy_styles")
end

function controller:onTerminate()
    g_settings.save()
end
