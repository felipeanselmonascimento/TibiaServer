-- UISpellPreview — o painel animado do tooltip de magia.
--
-- Widget C++ no engine do RubinOT, sem equivalente aqui. Os DADOS ja' vieram no port
-- (mods/game_cyclopedia/classes/magical_archive/spells-preview.json, 198 magias) e o
-- corelib/ui/tooltip.lua ja' agenda a animacao inteira; o que faltava era so' quem
-- desenha. Com o stub antigo (clearAll/setSpell vazios) o tooltip abria com a moldura,
-- o separador e o texto — e um retangulo de 100 px vazio no lugar do efeito.
--
-- Aqui e' Lua puro sobre widgets que o nosso engine ja' tem: UICreature (o personagem),
-- UIEffect (efeito de campo), UIMissile (projetil) e UIItem (objeto criado no chao).
-- Nao precisa de C++.
--
-- A API e o comportamento saem do binario deles (rubinot_dx.exe): o bloco de registro
-- em 0x1408ea380 da' a lista de metodos, o construtor em 0x1406c9e30 da' os padroes e o
-- draw em 0x1406cb5c0 mostra o desenho. O que se copiou de la':
--
--   * tile = min(largura/colunas, altura/linhas), teto de 32 px e SEM piso — magia larga
--     encolhe ate' caber (0x1406cb470, o `minss` com 32.0 em 0x142bf1d64);
--   * chao desenhado em TODOS os tiles do grid (item 8284, `setGroundId`), que e' o laco
--     linha x coluna do draw. Era o que mais faltava aqui: sem ele a cena flutua sobre a
--     textura do painel;
--   * o alvo e' um ITEM (5787, `setTargetId`), nao uma mira desenhada.
--
-- API completa registrada por eles: create, setGridBounds, setPlayerOutfit,
-- setPlayerDirection, setGroundId, setTargetId, addEffect, addMissile, addObject,
-- removeObject, addTargetPosition, setTargetPosition, clearEffects, clearMissiles,
-- clearAll, getGroundId.

if UISpellPreview and UISpellPreview.addEffect then
    return
end

UISpellPreview = extends(UIWidget, 'UISpellPreview')

local MAX_TILE = 32       -- 0x142bf1d64
local GROUND_ID = 8284    -- padrao do construtor deles (+0xcdc)
local TARGET_ID = 5787    -- padrao do construtor deles (+0xce0)
local MISSILE_STEPS = 8
local MISSILE_STEP_MS = 30

local function tileKey(x, y)
    return x .. ',' .. y
end

-- Otc::Direction a partir de um deslocamento em tiles
local function directionOf(dx, dy)
    if dx > 0 then
        return dy > 0 and 5 or (dy < 0 and 4 or 1)
    elseif dx < 0 then
        return dy > 0 and 6 or (dy < 0 and 7 or 3)
    end

    return dy > 0 and 2 or 0
end

function UISpellPreview.create()
    local self = UISpellPreview.internalCreate()

    self:setPhantom(true)
    self.minX, self.minY, self.maxX, self.maxY = 0, 0, 0, 0
    self.tileSize = MAX_TILE
    self.groundId = GROUND_ID
    self.targetId = TARGET_ID
    self.ground = {}
    self.objects = {}
    self.transient = {}
    self.missileEvents = {}

    return self
end

-- ===== geometria =====

function UISpellPreview:updateLayout()
    local size = self:getSize()
    local cols = self.maxX - self.minX + 1
    local rows = self.maxY - self.minY + 1

    if cols < 1 or rows < 1 or size.width < 1 or size.height < 1 then
        return
    end

    -- sem piso: magia larga encolhe ate' caber, como no layout deles
    local tile = math.min(math.floor(size.width / cols), math.floor(size.height / rows))

    self.tileSize = math.min(MAX_TILE, tile)

    if self.tileSize < 1 then
        self.tileSize = 1
    end
    -- centraliza o grid no painel; o resto sobra igual dos dois lados
    self.originX = math.floor((size.width - cols * self.tileSize) / 2)
    self.originY = math.floor((size.height - rows * self.tileSize) / 2)
end

function UISpellPreview:tilePos(x, y)
    return self.originX + (x - self.minX) * self.tileSize,
           self.originY + (y - self.minY) * self.tileSize
end

function UISpellPreview:placeAt(widget, x, y)
    widget:setSize({ width = self.tileSize, height = self.tileSize })

    local px, py = self:tilePos(x, y)

    widget:setMarginLeft(px)
    widget:setMarginTop(py)
end

function UISpellPreview:newChild(class, x, y)
    local child = g_ui.createWidget(class, self)

    child:setPhantom(true)
    child:addAnchor(AnchorTop, 'parent', AnchorTop)
    child:addAnchor(AnchorLeft, 'parent', AnchorLeft)
    self:placeAt(child, x, y)

    return child
end

function UISpellPreview:onGeometryChange()
    self:updateLayout()
    self:rebuildGround()
    self:refreshPlacement()
end

-- O chao e' um item repetido em TODOS os tiles do grid (o laco linha x coluna do draw
-- deles). Fica embaixo de tudo, e o clearAll nao mexe nele — la' e' membro do widget,
-- redesenhado todo frame, entao nao some entre uma animacao e outra.
function UISpellPreview:rebuildGround()
    for _, w in ipairs(self.ground) do
        if not w:isDestroyed() then
            w:destroy()
        end
    end

    self.ground = {}

    if not self.groundId or self.groundId == 0 or self.tileSize < 1 then
        return
    end

    for y = self.minY, self.maxY do
        for x = self.minX, self.maxX do
            local w = self:newChild('UIItem', x, y)

            w:setVirtual(true)
            w:setShowCount(false)
            w:setItemId(self.groundId)
            w:lower()

            table.insert(self.ground, w)
        end
    end
end

-- reposiciona o que ja' esta' na tela quando o painel muda de tamanho
function UISpellPreview:refreshPlacement()
    if self.player then
        self:placeAt(self.player, 0, 0)
        self.player:setCreatureSize(self.tileSize)
    end

    if self.targetMark then
        self:placeAt(self.targetMark, self.targetX, self.targetY)
    end

    for _, entry in pairs(self.objects) do
        self:placeAt(entry.widget, entry.x, entry.y)
    end

    for _, entry in ipairs(self.transient) do
        if not entry.widget:isDestroyed() and not entry.moving then
            self:placeAt(entry.widget, entry.x, entry.y)
        end
    end
end

-- ===== API =====

function UISpellPreview:clearAll()
    for _, id in ipairs(self.missileEvents) do
        removeEvent(id)
    end

    self.missileEvents = {}

    for _, entry in ipairs(self.transient) do
        if not entry.widget:isDestroyed() then
            entry.widget:destroy()
        end
    end

    self.transient = {}

    for key, entry in pairs(self.objects) do
        if not entry.widget:isDestroyed() then
            entry.widget:destroy()
        end

        self.objects[key] = nil
    end

    if self.targetMark then
        self.targetMark:destroy()
        self.targetMark = nil
    end
end

function UISpellPreview:setGridBounds(x1, y1, x2, y2)
    self.minX = math.min(x1, x2)
    self.minY = math.min(y1, y2)
    self.maxX = math.max(x1, x2)
    self.maxY = math.max(y1, y2)

    self:updateLayout()
    self:rebuildGround()
    self:refreshPlacement()
end

function UISpellPreview:setGroundId(id)
    self.groundId = id
    self:rebuildGround()
    self:refreshPlacement()
end

function UISpellPreview:getGroundId()
    return self.groundId
end

function UISpellPreview:setTargetId(id)
    self.targetId = id
end

function UISpellPreview:setPlayerOutfit(outfit)
    if not self.player then
        self.player = self:newChild('UICreature', 0, 0)
        self.player:setCenter(true)
    end

    self.player:setOutfit(outfit)
    self.player:setCreatureSize(self.tileSize)
    self:placeAt(self.player, 0, 0)
end

function UISpellPreview:setPlayerDirection(dir)
    if self.player then
        self.player:setDirection(dir)
    end
end

function UISpellPreview:setTargetPosition(x, y)
    self.targetX, self.targetY = x, y

    if not self.targetMark then
        self.targetMark = self:newChild('UIItem', x, y)
        self.targetMark:setVirtual(true)
        self.targetMark:setShowCount(false)
        self.targetMark:setItemId(self.targetId)
    end

    self:placeAt(self.targetMark, x, y)
end

-- eles tem os dois; o addTargetPosition acumula, mas o tooltip so' usa um alvo
function UISpellPreview:addTargetPosition(x, y)
    self:setTargetPosition(x, y)
end

function UISpellPreview:addEffect(x, y, effectId)
    local widget = self:newChild('UIEffect', x, y)

    widget:setVirtual(true)
    widget:setEffectId(effectId)

    table.insert(self.transient, { widget = widget, x = x, y = y })
end

function UISpellPreview:addMissile(missileId, fromX, fromY, toX, toY)
    fromX, fromY = fromX or 0, fromY or 0

    local widget = self:newChild('UIMissile', fromX, fromY)

    widget:setVirtual(true)
    widget:setMissileId(missileId)
    widget:setDirection(directionOf(toX - fromX, toY - fromY))

    local entry = { widget = widget, x = toX, y = toY, moving = true }

    table.insert(self.transient, entry)

    -- o UIMissile e' um quadro so'; o deslocamento por evento e' o que da' o voo
    local startX, startY = self:tilePos(fromX, fromY)
    local endX, endY = self:tilePos(toX, toY)

    for step = 1, MISSILE_STEPS do
        local t = step / MISSILE_STEPS

        table.insert(self.missileEvents, scheduleEvent(function()
            if widget:isDestroyed() then
                return
            end

            widget:setMarginLeft(math.floor(startX + (endX - startX) * t))
            widget:setMarginTop(math.floor(startY + (endY - startY) * t))

            if step == MISSILE_STEPS then
                entry.moving = false
            end
        end, step * MISSILE_STEP_MS))
    end
end

function UISpellPreview:addObject(x, y, itemId)
    local key = tileKey(x, y)
    local old = self.objects[key]

    if old and not old.widget:isDestroyed() then
        old.widget:destroy()
    end

    local widget = self:newChild('UIItem', x, y)

    widget:setVirtual(true)
    widget:setItemId(itemId)
    widget:setShowCount(false)

    self.objects[key] = { widget = widget, x = x, y = y, itemId = itemId }
end

function UISpellPreview:removeObject(x, y)
    local key = tileKey(x, y)
    local entry = self.objects[key]

    if not entry then
        return
    end

    if not entry.widget:isDestroyed() then
        entry.widget:destroy()
    end

    self.objects[key] = nil
end

function UISpellPreview:clearEffects()
    for i = #self.transient, 1, -1 do
        local entry = self.transient[i]

        if not entry.moving then
            if not entry.widget:isDestroyed() then
                entry.widget:destroy()
            end

            table.remove(self.transient, i)
        end
    end
end

function UISpellPreview:clearMissiles()
    for _, id in ipairs(self.missileEvents) do
        removeEvent(id)
    end

    self.missileEvents = {}

    for i = #self.transient, 1, -1 do
        local entry = self.transient[i]

        if entry.moving then
            if not entry.widget:isDestroyed() then
                entry.widget:destroy()
            end

            table.remove(self.transient, i)
        end
    end
end

-- o tooltip antigo chamava setSpell(); manter para nao estourar em quem ainda usa
function UISpellPreview:setSpell()
end
