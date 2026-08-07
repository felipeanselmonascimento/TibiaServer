UIDragIcon = {}
local uiIcon = nil

function UIDragIcon:display(item)
    if modules.client_options.getOption('showDragIcon') then
        if uiIcon == nil then
            uiIcon = g_ui.createWidget('UIDragIcon', rootWidget)
            uiIcon:setVirtual(true)
            uiIcon:setShowCount(false)
        end
        
        uiIcon:setItem(item)
        uiIcon:show()
        
        connect(rootWidget, { onMouseMove = onMouseMove })
    end
end

-- O icone fica na raiz, na posicao exata do cursor e com phantom: true. Quem faz hit-test
-- durante o arrasto (o UIItem:onDrop/onDragMove) precisa saber pular ele, senao acha o
-- icone no lugar do alvo de verdade.
function UIDragIcon:getWidget()
    return uiIcon
end

function UIDragIcon:hide()
    if uiIcon ~= nil then
        uiIcon:hide()
        disconnect(rootWidget, { onMouseMove = onMouseMove })
    end
end

function UIDragIcon:destroy()
    if uiIcon ~= nil then
        disconnect(rootWidget, { onMouseMove = onMouseMove })
        uiIcon:destroy()
        uiIcon = nil
    end
end

function onMouseMove(self, mousePos, mouseMoved)
    if uiIcon ~= nil then
        uiIcon:setPosition(mousePos)
    end
end