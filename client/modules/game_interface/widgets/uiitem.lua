-- ============================================================================
-- Feedback de arrasto sobre o preset de equipamento.
--
-- Porte do 'UIItem.onDragMoveEquipment' do gamelib/ui/uiitem.lua do RubinOT: enquanto o
-- item e arrastado, o slot sob o cursor ganha contorno VERDE se aceita e VERMELHO se
-- recusa, com o motivo (o segundo retorno de isValidEquipSlot) numa etiqueta que segue o
-- mouse. O equipSlot3 (mochila) fica de fora -- o preset nao deixa edita-lo.
-- ============================================================================

local EQUIP_DROP_OK = '#44ad25'  -- $var-text-cip-color-green deles
local EQUIP_DROP_BAD = '#D33C3C' -- $var-text-cip-store-red deles

local equipDropTip
local equipDropSlot

-- ARMADILHA: o UIDragIcon fica na raiz, EXATAMENTE sob o cursor e com 'phantom: true' --
-- e recursiveGetChildByPos(pos, true) inclui phantom. Sem pular ele, o hit-test durante o
-- arrasto devolve o icone no lugar do slot e o drop nao acontece. Como ele so gruda no
-- cursor no primeiro onMouseMove, o sintoma e intermitente ("na 1a vez nao vai").
local function widgetUnder(mousePos)
    local dragIcon = UIDragIcon and UIDragIcon:getWidget()

    for _, candidate in ipairs(rootWidget:recursiveGetChildrenByPos(mousePos)) do
        if candidate ~= dragIcon and candidate:getId() ~= 'equipDropTip' then
            return candidate
        end
    end
end

local function isPresetSlot(widget)
    if not widget then
        return false
    end

    local id = widget:getId() or ''

    return string.find(id, 'equipSlot') ~= nil and id ~= 'equipSlot3'
end

local function hideEquipDropTip()
    if equipDropTip then
        equipDropTip:destroy()
        equipDropTip = nil
    end
end

local function clearEquipDropFeedback()
    hideEquipDropTip()

    if equipDropSlot then
        if not equipDropSlot:isDestroyed() then
            equipDropSlot:setBorderWidth(0)
        end

        equipDropSlot = nil
    end
end

local function showEquipDropTip(reason, mousePos)
    if not equipDropTip then
        equipDropTip = g_ui.createWidget('UILabel', rootWidget)
        equipDropTip:setId('equipDropTip')
        equipDropTip:setTextAlign(AlignNone)
        equipDropTip:setTextOffset(topoint('3 2'))
        equipDropTip:setFont('Verdana Bold-11px')
        equipDropTip:setBackgroundColor('#c0c0c0')
        equipDropTip:setColor('#3f3f3f')
        equipDropTip:setBorderWidth(1)
        equipDropTip:setBorderColor('#000000')
    end

    equipDropTip:setText(reason or '')
    equipDropTip:resizeToText()
    equipDropTip:resize(equipDropTip:getWidth() + 8, equipDropTip:getHeight() + 4)
    equipDropTip:setX(mousePos.x + 12)
    equipDropTip:setY(mousePos.y + 46)
    equipDropTip:raise()
end

-- IMPORTANTE: sempre 'false'. O uimanager.cpp faz `if m_draggingWidget->onDragMove(...)
-- break;` -- devolver true corta a propagacao do onMouseMove, e e por ela que o UIDragIcon
-- (que escuta em rootWidget) acompanha o cursor. Retornando true o icone congela onde foi
-- criado. O client deles pode devolver true porque move o proprio clone aqui dentro.
function UIItem:onDragMove(mousePos, mouseMoved)
    local actionbar = modules.game_actionbar
    local under = widgetUnder(mousePos)

    if not actionbar or not isPresetSlot(under) then
        clearEquipDropFeedback()
        return false
    end

    local item = self:getItem()
    if not item then
        return false
    end

    if equipDropSlot and equipDropSlot ~= under and not equipDropSlot:isDestroyed() then
        equipDropSlot:setBorderWidth(0)
    end
    equipDropSlot = under

    local slotIndex = tonumber(string.match(under:getId(), '%d+'))
    local valid, reason = actionbar.isValidEquipSlot(item, slotIndex)

    if valid then
        hideEquipDropTip()
    else
        showEquipDropTip(reason, mousePos)
    end

    under:setBorderWidth(1)
    under:setBorderColor(valid and EQUIP_DROP_OK or EQUIP_DROP_BAD)

    return false
end

function UIItem:onDragEnter(mousePos)
    if self:isVirtual() then
        return false
    end

    local item = self:getItem()
    if not item then
        return false
    end

    UIDragIcon:display(item)
    self:setBorderWidth(1)
    self.currentDragThing = item
    -- Use native cursor when enabled, otherwise use custom cursor
    if modules.client_options and modules.client_options.getOption('nativeCursor') then
        g_window.setSystemCursor('cross')
    else
        g_mouse.pushCursor('target')
    end
    return true
end

function UIItem:onDragLeave(droppedWidget, mousePos)
    if self:isVirtual() then
        return false
    end
    self.currentDragThing = nil
    -- Restore cursor
    if modules.client_options and modules.client_options.getOption('nativeCursor') then
        g_window.restoreMouseCursor()
    else
        g_mouse.popCursor('target')
    end
    UIDragIcon:hide()
    self:setBorderWidth(0)
    self.hoveredWho = nil
    clearEquipDropFeedback()
    return true
end

function UIItem:onDrop(widget, mousePos, forced)
    self:setBorderWidth(0)
    clearEquipDropFeedback()

    if not self:canAcceptDrop(widget, mousePos) and not forced then
        return false
    end

    local item = widget.currentDragThing
    if not item or not item:isItem() then
        return false
    end

    if self:isVirtual() then
        UIDragIcon:hide()
    end

    local itemPos = item:getPosition()
    local itemTile = item:getTile()
    local toPos = self.position
    if not (toPos) and self:getParent() and self:getParent().slotPosition then
        toPos = self:getParent().slotPosition
    end
    -- Despacho do actionbar portado do RubinOT (o gamelib/ui/uiitem.lua deles faz isto):
    -- soltar um item num botao da barra, num slot de multi-acao ou num slot do preset de
    -- equipamento. O gancho anterior chamava tryAssignActionButtonFromDrop, que era do
    -- actionbar do mehah e nao existe mais -- ou seja, arrastar item estourava aqui.
    local actionbar = modules.game_actionbar
    if actionbar then
        local under = widgetUnder(mousePos)

        -- botao da barra: os botoes ficam sob um widget de id 'tabBar'
        local barTarget = self:backwardsGetWidgetById('tabBar') and self or under
        if barTarget and barTarget:backwardsGetWidgetById('tabBar') then
            local bar = barTarget:getParent() and barTarget:getParent():getParent()
            if bar and bar.locked then
                return false
            end

            actionbar.assignItem(barTarget:getParent(), item:getId(), item:getTier(), true)
            return true
        end

        if under and under:getParent() then
            -- slot de multi-acao: o pai tem id 'actionButton1'..'actionButton3'
            local slotIndex = tonumber(string.match(under:getParent():getId() or '', 'actionButton(%d)'))
            if slotIndex and slotIndex >= 1 and slotIndex <= 3 then
                local multi = under:getParent():getParent()
                if multi and multi.button then
                    actionbar.assignMultiItem(multi.button, slotIndex, item:getId(), item:getTier(), true)
                    return true
                end
            end
        end

        -- slot do preset de equipamento
        if under and string.find(under:getId() or '', 'equipSlot') then
            actionbar.onDropPresetItem(under, item)
            return true
        end
    end

    if self.selectable then
        if item:isPickupable() then
            self:setItem(Item.create(item:getId(), item:getCountOrSubType()))
            return true
        end
        return false
    end

    if not itemPos then
        return false
    end

    if itemPos.x ~= 65535 and not itemTile then
        return false
    end

    if itemPos.x == toPos.x and itemPos.y == toPos.y and itemPos.z == toPos.z then
        return false
    end

    if item:getCount() > 1 then
        modules.game_interface.moveStackableItem(item, toPos)
    else
        g_game.move(item, toPos, 1)
    end

    return true
end

function UIItem:onDestroy()
    if self == g_ui.getDraggingWidget() and self.hoveredWho then
        self.hoveredWho:setBorderWidth(0)
    end

    if self:isVirtual() then
        UIDragIcon:hide()
    end

    if self.hoveredWho then
        self.hoveredWho = nil
    end
end

function UIItem:onHoverChange(hovered)
    UIWidget.onHoverChange(self, hovered)

    if self:isVirtual() or not self:isDraggable() then
        local draggingWidget = g_ui.getDraggingWidget()
        if not draggingWidget or draggingWidget == self then
            UIDragIcon:hide()
        end
        return
    end

    local draggingWidget = g_ui.getDraggingWidget()
    if draggingWidget and self ~= draggingWidget then
        local gotMap = draggingWidget:getClassName() == 'UIGameMap'
        local gotItem = draggingWidget:getClassName() == 'UIItem' and not draggingWidget:isVirtual()
        if hovered and (gotItem or gotMap) then
            self:setBorderWidth(1)
            draggingWidget.hoveredWho = self
        else
            self:setBorderWidth(0)
            draggingWidget.hoveredWho = nil
        end
    end

    if g_game.getFeature(GameItemTooltipV8) then
        local tooltip = ""
        local function splitTextIntoLines(text, maxLineLength)
            local words = {}
            for word in text:gmatch("%S+") do
                table.insert(words, word)
            end

            local lines = {}
            local currentLine = words[1]
            for i = 2, #words do
                if currentLine:len() + 1 + words[i]:len() > maxLineLength then
                    table.insert(lines, currentLine)
                    currentLine = words[i]
                else
                    currentLine = currentLine .. " " .. words[i]
                end
            end
            table.insert(lines, currentLine)

            return table.concat(lines, "\n")
        end

        if self:getItem() and self:getItem():getTooltip():len() > 0 then
            tooltip = splitTextIntoLines(self:getItem():getTooltip(), 80)
            if tooltip then
                self:setTooltip(tooltip)
            end
        end
    end
end

function UIItem:onMouseRelease(mousePosition, mouseButton)
    if self.cancelNextRelease then
        self.cancelNextRelease = false
        return true
    end

    if self:isVirtual() then
        UIDragIcon:hide()
        return false
    end

    local item = self:getItem()
    if not item or not self:containsPoint(mousePosition) then
        return false
    end

    if modules.client_options.getOption('classicControl') and not g_platform.isMobile() and
        ((g_mouse.isPressed(MouseLeftButton) and mouseButton == MouseRightButton) or
            (g_mouse.isPressed(MouseRightButton) and mouseButton == MouseLeftButton)) then
        g_game.look(item)
        self.cancelNextRelease = true
        return true
    elseif modules.game_interface.processMouseAction(mousePosition, mouseButton, nil, item, item, nil, nil) then
        return true
    end
    return false
end

function UIItem:canAcceptDrop(widget, mousePos)
    -- Os slots do preset de equipamento sao 'virtual: true' e 'draggable: false', entao a
    -- regra geral abaixo os recusaria e o item nunca chegaria no onDrop. O client do
    -- RubinOT tem a mesma liberacao explicita -- menos o equipSlot3 (mochila), que o
    -- preset nao deixa editar.
    local under = widgetUnder(mousePos)
    if under and string.find(under:getId() or '', 'equipSlot') and under:getId() ~= 'equipSlot3' then
        return true
    end

    if not self.selectable and (self:isVirtual() or not self:isDraggable()) then
        return false
    end

    if not widget or not widget.currentDragThing then
        return false
    end

    local children = rootWidget:recursiveGetChildrenByPos(mousePos)
    for i = 1, #children do
        local child = children[i]
        if child == self then
            return true
        elseif not child:isPhantom() then
            return false
        end
    end

    error('Widget ' .. self:getId() .. ' not in drop list.')
    return false
end

function UIItem:onClick(mousePos)
    if not self.selectable or not self.editable then
        return
    end

    if modules.game_itemselector then
        modules.game_itemselector.show(self)
    end
end

function UIItem:onItemChange()
    local tooltip = ""
    if self:getItem() and self:getItem():getTooltip():len() > 0 then
        tooltip = self:getItem():getTooltip()
    end
    self:setTooltip(tooltip)
end
