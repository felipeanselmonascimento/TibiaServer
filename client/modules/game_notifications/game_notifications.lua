notificationsController = Controller:new()
function notificationsController:onInit()
    self:registerEvents(g_game, {
        onClientEvent = function(...)
            self:onClientEvent(...)
        end,
    })
end

-- O controller de screenshot saiu daqui: os prints (manual e os 17 automaticos)
-- agora sao do client_settings/classes/screenshot.lua, com as opcoes no
-- clientoptions.json em vez de chaves soltas no g_settings.
function notificationsController:onTerminate()
    infoBanner_onTerminate()
end
