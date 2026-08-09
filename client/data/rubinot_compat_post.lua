-- Lacunas de engine que so podem ser definidas DEPOIS do corelib do RubinOT:
-- o keyboard.lua deles comeca com `g_keyboard = {}`, entao stub anterior morre.
-- Carregado pelo init.lua logo apos ensureModuleLoaded('corelib').

-- combo "reservado" e' conceito do engine deles (teclas que a UI nao pode roubar);
-- aqui nenhum combo e' reservado
if not g_keyboard.unreservedCombo then
    function g_keyboard.unreservedCombo()
        return true
    end
end

-- ===== UIRealMinimap =====
--
-- No engine deles e' classe C++ (minimapa real do game_realminimap). Aqui vira
-- classe Lua sobre o nosso UIMinimap; o gamelib/ui/uirealminimap.lua deles pendura
-- os metodos em cima.

if not UIRealMinimap then
    UIRealMinimap = extends(UIMinimap, 'UIRealMinimap')
end

-- ===== UISpellPreview =====
--
-- Widget C++ deles que renderiza o preview animado de magia no tooltip. Sem
-- equivalente; painel vazio mantem o tooltip inteiro funcionando.

if not UISpellPreview then
    UISpellPreview = extends(UIWidget, 'UISpellPreview')

    function UISpellPreview:clearAll()
    end

    function UISpellPreview:setSpell()
    end
end

-- ===== UICreatureButtonList =====
--
-- Lista de botoes de criatura (party list) -- classe C++ deles. Painel simples
-- cobre a criacao; o partyClass.lua deles gerencia os filhos por conta propria.

if not UICreatureButtonList then
    UICreatureButtonList = extends(UIWidget, 'UICreatureButtonList')

    -- metodos C++ da lista deles usados por battle/party list
    function UICreatureButtonList:setFilter()
    end

    function UICreatureButtonList:setIsParty()
    end

    function UICreatureButtonList:setSortType()
    end

    function UICreatureButtonList:setSortOrder()
    end
end

-- ===== g_settings: acessores extras (tabela Lua criada pelo settings.lua deles) =====

if not g_settings.setDefault then
    function g_settings.setDefault(key, value)
        if not g_settings.exists(key) then
            g_settings.set(key, value)
            return true
        end

        return false
    end
end

if not g_settings.getPoint then
    function g_settings.getPoint(key, default)
        local v = g_settings.getString(key)

        if not v or v == '' then
            return default
        end

        local x, y = v:match('^(-?%d+)%s+(-?%d+)$')

        if x then
            return { x = tonumber(x), y = tonumber(y) }
        end

        return default
    end
end

if not g_settings.getList then
    function g_settings.getList(key)
        return g_settings.getNode(key) or {}
    end

    function g_settings.setList(key, list)
        g_settings.setNode(key, list)
    end
end

if not g_settings.mergeNode then
    function g_settings.mergeNode(key, node)
        local current = g_settings.getNode(key) or {}

        for k, v in pairs(node) do
            current[k] = v
        end

        g_settings.setNode(key, current)
    end
end
