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

-- ===== table.remove_if (compat REVERSA) =====
--
-- O corelib do RubinOT nao tem, mas o NOSSO modulelib (controller/watchlist, que
-- continua nosso) usa. Remove da lista todo item que o predicado aprovar.

if not table.remove_if then
    function table.remove_if(t, predicate)
        for i = #t, 1, -1 do
            if predicate(t[i], i) then
                table.remove(t, i)
            end
        end

        return t
    end
end

-- ===== adaptacao do g_http =====
--
-- O C++ deles entrega a resposta como TABELA ({body=..., error=...}); o nosso
-- entrega o corpo como STRING (protocolhttp.cpp: onPost(op, url, error, body)).
-- Sem isto o handler deles le response.body de uma string, ve corpo vazio e o
-- callback do login recebe nil -- mesmo com o server respondendo 200.

do
    local origOnGet = g_http.onGet
    local origOnPost = g_http.onPost

    if origOnGet then
        g_http.onGet = function(op, url, err, body)
            if type(body) == 'string' then
                body = { body = body, error = err }
            end

            return origOnGet(op, url, err, body)
        end
    end

    if origOnPost then
        g_http.onPost = function(op, url, err, body)
            if type(body) == 'string' then
                body = { body = body, error = err }
            end

            return origOnPost(op, url, err, body)
        end
    end
end

-- ===== sonda de login para teste headless =====
--
-- Com ELYSERA_PROBE_LOGIN=email:senha no ambiente, dispara o doLogin do
-- client_login sozinho apos o boot -- e' como os testes automatizados logam sem
-- clicar na UI (o fluxo do launcher de producao vira' depois).

do
    local probe = os.getenv('ELYSERA_PROBE_LOGIN')

    if probe and probe ~= '' then
        local email, password = probe:match('^([^:]+):(.+)$')

        if email then
            scheduleEvent(function()
                local login = modules.client_login

                if login and login.EnterGame then
                    g_logger.info('probe: doLogin ' .. email)
                    login.EnterGame.doLogin(email, password)
                else
                    g_logger.error('probe: client_login indisponivel')
                end
            end, 6000)

            -- segundo estagio: entrar no mundo com o personagem selecionado da
            -- character list (ELYSERA_PROBE_ENTER=1)
            if os.getenv('ELYSERA_PROBE_ENTER') == '1' then
                scheduleEvent(function()
                    local login = modules.client_login

                    if login and login.CharacterList and login.CharacterList.isVisible() then
                        g_logger.info('probe: CharacterList.doLogin')
                        login.CharacterList.doLogin()
                    else
                        g_logger.error('probe: character list nao visivel')
                    end
                end, 14000)
            end
        end
    end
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
