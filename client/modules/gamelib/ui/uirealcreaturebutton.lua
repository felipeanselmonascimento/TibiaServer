-- UIRealCreatureButton -- a linha de criatura das listas (battle list / party list).
--
-- No RubinOT isso e uma classe C++ que desenha tudo sozinha; aqui e Lua por cima
-- dos filhos declarados no estilo (BattleButton, em game_battle/battlebutton.otui).
-- As medidas sairam do rubinot_dx.exe (receita em CLAUDE.md):
--
--   fixed-creature-size  20 20      sprite no canto superior esquerdo
--   spacing              2  0       folga entre o sprite e o resto
--   text-offset          22 1       (creatureWidth * scale + spacing.x, 1)
--   barra de vida        5 px de altura, terminando na ultima linha do sprite (15..19)
--   barra de mana        5 px em 21..25 -- e SO desenha se a altura chegar a 26,
--                                        por isso o botao de party nasce com 26
--   cor do texto         #c0c0c0, e #f7f7f7 com o mouse em cima

UIRealCreatureButton = extends(UIWidget, 'UIRealCreatureButton')

CREATURE_BUTTON_SELECTION_TYPES = CREATURE_BUTTON_SELECTION_TYPES or {
    TARGETING = 1,
    FOLLOWING = 2,
    HEALING = 4,
    ATTACKING = 8
}

-- o draw deles so tem duas cores de texto: hover e normal. Quem marca alvo/follow
-- e a moldura em volta do sprite, nao o nome.
local TEXT_COLOR = '#c0c0c0'
local TEXT_COLOR_HOVER = '#f7f7f7'

local BOX_HOVER = '#ffffff'
local BOX_HOVER_TARGET = '#ff8080'

-- mesma cor do quadrado que o proprio jogo desenha na criatura
local SQUARE_TARGET = '#ff0000'
local SQUARE_FOLLOW = '#00ff00'

-- mesmos degraus do UICreatureButton (e do battle list oficial)
local LIFE_COLORS = {
    { percentAbove = 94, color = '#00c000' },
    { percentAbove = 59, color = '#60c060' },
    { percentAbove = 29, color = '#c0c000' },
    { percentAbove = 9, color = '#c03030' },
    { percentAbove = 3, color = '#c00000' },
    { percentAbove = -1, color = '#600000' }
}

-- so aparece a partir dessa altura (o C++ deles compara com 0x1a)
local MANA_BAR_MIN_HEIGHT = 26

local MAX_ICONS = 4

local function lifeColor(percent)
    for _, step in ipairs(LIFE_COLORS) do
        if percent > step.percentAbove then
            return step.color
        end
    end

    return LIFE_COLORS[#LIFE_COLORS].color
end

function UIRealCreatureButton.create()
    local button = UIRealCreatureButton.internalCreate()

    button:setFocusable(false)

    button.creature = nil
    button.isHovered = false
    button.isTarget = false
    button.isFollowed = false
    button.selectionState = 0
    button.manaBarEnabled = false
    button.icons = {}

    return button
end

function UIRealCreatureButton:onSetup()
    self.creatureWidget = self:getChildById('creature')
    self.selectionBox = self:getChildById('selectionBox')
    self.squareBox = self:getChildById('squareBox')
    self.labelWidget = self:getChildById('label')
    self.lifeBarWidget = self:getChildById('lifeBar')
    self.manaBarWidget = self:getChildById('manaBar')
    self.skullWidget = self:getChildById('skull')
    self.shieldWidget = self:getChildById('shield')
    self.emblemWidget = self:getChildById('emblem')

    self.iconWidgets = {}

    for i = 1, MAX_ICONS do
        self.iconWidgets[i] = self:getChildById('icon' .. i)
    end
end

function UIRealCreatureButton:onHoverChange(hovered)
    self.isHovered = hovered

    self:updateColors()
end

-- ===== API que o RubinOT expoe pro Lua =====

function UIRealCreatureButton:setCreature(creature)
    if self.creature == creature then
        self:update()

        return
    end

    self.creature = creature
    self.outfitKey = nil

    self:updateOutfit()

    self.skullId = nil
    self.shieldId = nil
    self.emblemId = nil
    self.iconsKey = nil

    self:setText(creature and creature:getName() or '')
    self:update()
end

function UIRealCreatureButton:getCreature()
    return self.creature
end

function UIRealCreatureButton:getCreatureId()
    return self.creature and self.creature:getId() or 0
end

function UIRealCreatureButton:setText(text)
    if not self.labelWidget then
        return
    end

    text = text or ''

    -- o C++ deles corta com reticencias; 14 caracteres e o mesmo limite que o
    -- UICreatureButton ja usa e cabe na largura de 130 px que sobra do sprite
    if #text > 14 then
        self.labelWidget:setText(text:sub(1, 14) .. '...')
        self.labelWidget:setTooltip(text)
    else
        self.labelWidget:setText(text)
        self.labelWidget:removeTooltip()
    end
end

function UIRealCreatureButton:setHealthPercent(percent)
    if not self.lifeBarWidget then
        return
    end

    percent = math.max(0, math.min(100, percent or 0))

    self.lifeBarWidget:setPercent(percent)
    self.lifeBarWidget:setBackgroundColor(lifeColor(percent))
end

function UIRealCreatureButton:setManaPercent(percent)
    if not self.manaBarWidget then
        return
    end

    self.manaBarWidget:setPercent(math.max(0, math.min(100, percent or 0)))
end

function UIRealCreatureButton:toggleManaBar(enabled)
    self.manaBarEnabled = enabled and true or false

    self:updateManaBar()
end

function UIRealCreatureButton:updateManaBar()
    if not self.manaBarWidget then
        return
    end

    -- no C++ deles a barra some sozinha quando o botao e baixo demais
    self.manaBarWidget:setVisible(self.manaBarEnabled and self:getHeight() >= MANA_BAR_MIN_HEIGHT)
end

function UIRealCreatureButton:addIcon(path)
    table.insert(self.icons, path)

    self:refreshIcons()
end

function UIRealCreatureButton:removeIcon(path)
    for i, icon in ipairs(self.icons) do
        if icon == path then
            table.remove(self.icons, i)

            break
        end
    end

    self:refreshIcons()
end

function UIRealCreatureButton:clearIcons()
    self.icons = {}

    self:refreshIcons()
end

function UIRealCreatureButton:setSelectionBoxState(state)
    self.selectionState = state or 0

    self:updateColors()
end

function UIRealCreatureButton:toggleSelectionBoxHover(hovered)
    self.isHovered = hovered and true or false

    self:updateColors()
end

function UIRealCreatureButton:attack()
    if self.creature then
        g_game.attack(self.creature)
    end
end

-- ===== atualizacao =====

-- O RubinOT desenha uma COPIA do outfit com direcao fixa, nao a criatura viva:
-- com setCreature o boneco fica virando junto com o personagem no mapa (e o
-- UICreature ainda escreve outfit/marca de volta na criatura de verdade).
function UIRealCreatureButton:updateOutfit()
    if not self.creatureWidget then
        return
    end

    if not self.creature then
        self.outfitKey = nil

        return
    end

    local outfit = self.creature:getOutfit()
    local key = string.format('%d:%d:%d:%d:%d:%d:%d', outfit.type or 0, outfit.auxType or 0, outfit.head or 0,
        outfit.body or 0, outfit.legs or 0, outfit.feet or 0, outfit.addons or 0)

    if key == self.outfitKey then
        return
    end

    self.outfitKey = key

    -- montaria/asas/aura nao entram: a linha e so o personagem
    outfit.mount = 0

    self.creatureWidget:setOutfit(outfit)
end

function UIRealCreatureButton:update()
    if not self.creature or not self.creatureWidget then
        return
    end

    self:updateOutfit()
    self:setHealthPercent(self.creature:getHealthPercent())
    self:setManaPercent(self.creature:getManaPercent())
    self:updateManaBar()
    self:updateSkull()
    self:updateShield()
    self:updateEmblem()
    self:updateIcons()
    self:updateColors()
end

function UIRealCreatureButton:updateColors()
    if not self.labelWidget then
        return
    end

    local state = self.selectionState
    local isTarget = self.isTarget or bit.band(state, CREATURE_BUTTON_SELECTION_TYPES.TARGETING) ~= 0 or
        bit.band(state, CREATURE_BUTTON_SELECTION_TYPES.ATTACKING) ~= 0
    local isFollowed = self.isFollowed or bit.band(state, CREATURE_BUTTON_SELECTION_TYPES.FOLLOWING) ~= 0
    local square = isTarget and SQUARE_TARGET or isFollowed and SQUARE_FOLLOW or nil

    self.labelWidget:setColor(self.isHovered and TEXT_COLOR_HOVER or TEXT_COLOR)

    -- hover: moldura de fora sempre; a do quadrado vai pra dentro dela.
    -- sem hover: so o quadrado, na moldura de fora.
    if self.isHovered then
        self.selectionBox:setBorderColor(isTarget and BOX_HOVER_TARGET or BOX_HOVER)
        self.selectionBox:setVisible(true)

        if square then
            self.squareBox:setBorderColor(square)
        end

        self.squareBox:setVisible(square ~= nil)
    else
        if square then
            self.selectionBox:setBorderColor(square)
        end

        self.selectionBox:setVisible(square ~= nil)
        self.squareBox:setVisible(false)
    end
end

local function setIconImage(widget, path, size)
    if not widget then
        return
    end

    if path then
        widget:setImageSource(path)
        widget:setWidth(size or 11)
    else
        widget:setWidth(0)
    end
end

function UIRealCreatureButton:updateSkull()
    local skull = self.creature:getSkull()

    if skull == self.skullId then
        return
    end

    self.skullId = skull

    setIconImage(self.skullWidget, skull ~= SkullNone and getSkullImagePath(skull) or nil)
end

function UIRealCreatureButton:updateShield()
    local shield = self.creature:getShield()

    if shield == self.shieldId then
        return
    end

    self.shieldId = shield

    setIconImage(self.shieldWidget, shield ~= ShieldNone and getShieldImagePathAndBlink(shield) or nil)
end

function UIRealCreatureButton:updateEmblem()
    local emblem = self.creature:getEmblem()

    if emblem == self.emblemId then
        return
    end

    self.emblemId = emblem

    setIconImage(self.emblemWidget, emblem ~= EmblemNone and getEmblemImagePath(emblem) or nil)
end

function UIRealCreatureButton:updateIcons()
    local icons = self.creature:isMonster() and self.creature:getIcons() or {}
    local key = ''

    for _, icon in ipairs(icons) do
        key = key .. tostring(icon.id) .. (icon.modification and 'm' or 'q') .. ';'
    end

    if key == self.iconsKey then
        return
    end

    self.iconsKey = key
    self.icons = {}

    for _, icon in ipairs(icons) do
        table.insert(self.icons,
            '/images/game/icons/' .. (icon.modification and 'modifications' or 'quests') .. '/' .. icon.id)

        if #self.icons >= MAX_ICONS then
            break
        end
    end

    self:refreshIcons()
end

function UIRealCreatureButton:refreshIcons()
    if not self.iconWidgets then
        return
    end

    for i = 1, MAX_ICONS do
        setIconImage(self.iconWidgets[i], self.icons[i])
    end
end
