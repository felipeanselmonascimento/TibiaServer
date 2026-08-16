/*
 * Copyright (c) 2010-2026 OTClient <https://github.com/edubart/otclient>
 *
 * Permission is hereby granted, free of charge, to any person obtaining a copy
 * of this software and associated documentation files (the "Software"), to deal
 * in the Software without restriction, including without limitation the rights
 * to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
 * copies of the Software, and to permit persons to whom the Software is
 * furnished to do so, subject to the following conditions:
 *
 * The above copyright notice and this permission notice shall be included in
 * all copies or substantial portions of the Software.
 *
 * THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
 * IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
 * FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
 * AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
 * LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
 * OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN
 * THE SOFTWARE.
 */

#include "uicreature.h"

#include "attachedeffectmanager.h"
#include "creature.h"
#include "game.h"
#include "gameconfig.h"
#include "framework/otml/otmlnode.h"

void UICreature::drawSelf(const DrawPoolType drawPane)
{
    if (drawPane != DrawPoolType::FOREGROUND)
        return;

    UIWidget::drawSelf(drawPane);

    if (m_creature) {
        if (m_creature->getOutfit() != m_outfit) {
            m_creature->setOutfit(m_outfit, false);
        }

        m_creature->setMarked(m_imageColor);
        m_creature->draw(m_fit ? getFitRect() : getPaddingRect(), m_creatureSize, m_center);
    }
}

/* Creature::draw desenha um framebuffer de getUIDrawTileCount() tiles (2 para
 * criatura oficial; mais para canvas grande, ex. Frozen Vulpes 4x4) dentro do
 * rect pedido, entao a criatura sai ENCOLHIDA em relacao a caixa. Pedir o
 * framebuffer num rect maior, centrado na caixa, poe o desenho no tamanho certo:
 * com creature-center o conteudo (getExactSize) fica no meio dele.
 *
 * O cliente do RubinOT arredonda esse tamanho para 32 ou 64 px antes de dividir,
 * o que joga quem passa de 32 (outfit com chapeu/arma sai da celula) para a metade
 * do tamanho -- eles compensam com uma tabela de recorte por looktype que nao
 * temos. Sem ela o arredondamento so faz uns bonecos ficarem grandes e outros
 * pequenos, entao aqui cada um e escalado pelo proprio tamanho: todos cabem
 * inteiros no quadradinho e ficam do mesmo tamanho. O teto de 1.0 e deles --
 * caixa maior que o sprite nao amplia. */
Rect UICreature::getFitRect()
{
    const auto& rect = getPaddingRect();
    const int base = g_gameConfig.getSpriteSize();
    const auto& content = m_creature->getUIContentRect();
    const int drawn = std::max<int>(content.isValid()
                                    ? std::max<int>(content.width(), content.height())
                                    : m_creature->getExactSize(), base);

    const float scale = std::min<float>({ rect.width() / static_cast<float>(drawn),
                                          rect.height() / static_cast<float>(drawn), 1.f });

    const int side = static_cast<int>(base * m_creature->getUIDrawTileCount() * scale);

    return { rect.x() + (rect.width() - side) / 2, rect.y() + (rect.height() - side) / 2, side, side };
}

void UICreature::setCreature(const CreaturePtr& creature) {
    m_creature = creature;
    if (m_creature) {
        m_direction = m_creature->getDirection();
        m_outfit = m_creature->getOutfit();
    } else
        m_outfit = {};
}

void UICreature::setOutfit(const Outfit& outfit)
{
    m_outfit = outfit;

    if (!m_creature)
        m_creature = std::make_shared<Creature>();

    // Aura no PREVIEW (Customize Character, pódio...): o engine não desenha aura a
    // partir do campo do outfit — em jogo ela chega como attached effect que o
    // servidor empurra (0x34, id do attachedeffects.xml). Preview não tem servidor,
    // então a ponte é aqui: o campo vira o attached effect registrado de mesmo id
    // (mods/game_attachedeffects/auras.lua). O espelho local zera os campos como o
    // Creature::setOutfit zera, senão o drawSelf via a diferença e re-aplicava o
    // outfit a cada frame.
    uint16_t aura = 0;
    if (g_game.getFeature(Otc::GameWingsAurasEffectsShader)) {
        aura = m_outfit.getAura();
        m_outfit.setWing(0);
        m_outfit.setAura(0);
        m_outfit.setEffect(0);
        m_outfit.setShader("Outfit - Default");
    }

    m_creature->setDirection(m_direction);
    m_creature->setOutfit(m_outfit);

    if (aura != m_auraEffectId) {
        if (m_auraEffectId > 0)
            m_creature->detachEffectById(m_auraEffectId);
        if (aura > 0) {
            if (const auto& effect = g_attachedEffects.getById(aura))
                m_creature->attachEffect(effect);
        }
        m_auraEffectId = aura;
    }

    m_creature->setShader(m_shaderName);
}

Otc::Direction UICreature::getDirection() {
    if (m_creature != nullptr) {
        return m_creature->getDirection();
    }
    return Otc::InvalidDirection;
}

void UICreature::setDirection(Otc::Direction dir) {
    m_direction = dir;
    if (m_creature)
        m_creature->setDirection(dir);
}

Outfit UICreature::getOutfit() { if (!m_creature) setOutfit({}); return m_creature->getOutfit(); }

void UICreature::onStyleApply(const std::string_view styleName, const OTMLNodePtr& styleNode)
{
    for (const auto& node : styleNode->children()) {
        if (node->tag() == "creature-center") {
            m_center = node->value<bool>();
        } else if (node->tag() == "creature-fit") {
            m_fit = node->value<bool>();
        } else if (node->tag() == "creature-size") {
            setCreatureSize(node->value<int>());
        } else if (node->tag() == "outfit-id") {
            auto outfit = getOutfit();
            outfit.setCategory(ThingCategoryCreature);
            outfit.setId(node->value<int>());
            setOutfit(outfit);
        } else if (node->tag() == "outfit-head") {
            getOutfit().setHead(node->value<int>());
        } else if (node->tag() == "outfit-body") {
            getOutfit().setBody(node->value<int>());
        } else if (node->tag() == "outfit-legs") {
            getOutfit().setLegs(node->value<int>());
        } else if (node->tag() == "outfit-feet") {
            getOutfit().setFeet(node->value<int>());
        } else if (node->tag() == "outfit-direction") {
            m_direction = static_cast<Otc::Direction>(node->value<int>());
        }
    }
    UIWidget::onStyleApply(styleName, styleNode);
}

void UICreature::setShader(std::string_view name) {
    m_shaderName = name;
    if (getCreature()) getCreature()->setShader(name);
}

bool UICreature::hasShader() { return getCreature() ? getCreature()->getShader() != nullptr : false; }