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

#pragma once

#include "thing.h"

 // @bindclass
class Effect final : public Thing
{
public:
    // contagem global de efeitos vivos, para o "Effects Limits" do Options.
    // Par ctor/dtor: qualquer caminho de remocao (fim da animacao, clean do
    // mapa, tile destruido no relog) decrementa junto com o shared_ptr.
    Effect() { ++s_activeCount; }
    ~Effect() override { --s_activeCount; }
    static int getActiveCount() { return s_activeCount; }

    void draw(const Point& /*dest*/, bool drawThings = true, LightView* = nullptr) override;
    void setId(uint32_t id) override;
    void setPosition(const Position& position, uint8_t stackPos = 0) override;
    void setSource(Otc::MagicEffectSources source) { m_source = source; }
    void setPermanent(bool permanent) { m_permanent = permanent; }

    bool isEffect() const override { return true; }
    bool isPermanent() const { return m_permanent; }
    bool waitFor(const EffectPtr&);

    // efeitos 304..309: animacao de golpe do auto-attack melee (oficial 15.12).
    // Pattern 3x3 = orientacao (alvo - atacante) + 1; o centro (1,1) e vazio.
    bool isMeleeAttackAnimation() const { return m_clientId >= 304 && m_clientId <= 309; }

    EffectPtr asEffect() { return static_self_cast<Effect>(); }

protected:
    void onAppear() override;
    ThingType* getThingType() const override;

private:
    Timer m_animationTimer;

    uint16_t m_duration{ 0 };
    uint16_t m_timeToStartDrawing{ 0 };
    Otc::MagicEffectSources m_source{ Otc::ME_SOURCE_DEFAULT };
    bool m_permanent{ false };

    // orientacao do golpe melee, escolhida em setPosition() pela posicao do local
    // player em relacao ao alvo; -1 = nao e animacao de golpe (usa o pattern por
    // posicao de sempre)
    int8_t m_meleePatternX{ -1 };
    int8_t m_meleePatternY{ -1 };

    static inline int s_activeCount{ 0 };
};
