-- E2E: confere os looktypes custom instalados pelo tools/outfits/add_outfit.py.
--
-- Nao precisa logar: a checagem e do lado do CLIENT (o thingtype tem que existir
-- no appearances e a arte tem que estar nas folhas do catalog). Alem do veredito
-- por looktype no otclient.log, monta um mural de UICreature para o screenshot
-- do run_outfit_probe.ps1 -- e o mural que pega arte trocada/vazia, que os
-- metadados sozinhos nao pegam.

local LOOKS = { 2502, 2501, 2504, 2503, 2512, 2538, 2517, 2522, 2519, 2525, 2520, 2526, 2521, 2527, 2536, 2537, 2555, 2556, 2557, 2560, 2561, 2564, 2565, 2566, 2567, 2568, 2569, 2570, 2571, 2572, 2573, 2574, 2575, 2576, 2577, 2578, 2579, 2580, 2581, 2582, 2583, 2584, 2585, 2586, 2587, 2588, 2589, 2590, 2591, 2608, 2609, 2610, 2611, 2612, 2613, 2614, 2615, 2616, 2617, 2618, 2619, 2620, 2621, 2622, 2623, 2624, 2625, 2626, 2627, 2630, 2631, 2632, 2633, 2634, 2635, 2636, 2637, 2638, 2639, 2673, 2674, 2675, 2676, 2677, 2678, 2679, 2680, 2681, 2682, 2683, 2684, 2685, 2686, 2687, 2688, 2691, 2692, 2693, 2694, 2695, 2696, 2697, 2698, 2699, 2700, 2701, 2702, 2703, 2704, 2737, 2738, 2739, 2740, 2741, 2742, 2743, 2744, 2745, 2746, 2747, 2748, 2749, 2750, 2751, 2752, 2753, 2754, 2755, 2756, 2757, 2758, 2759, 2760, 2761, 2762, 2763, 2764 }

local COLS, CELL = 14, 64

function init()
    scheduleEvent(check, 6000)
end

function terminate() end

function check()
    local ok, ruins = 0, {}
    for _, look in ipairs(LOOKS) do
        local t = g_things.getThingType(look, ThingCategoryCreature)
        local why
        if not t or t:getId() ~= look then
            why = "sem thingtype"
        elseif t:getLayers() ~= 2 then
            why = "layers=" .. t:getLayers()
        elseif t:getNumPatternX() ~= 4 or t:getNumPatternY() ~= 3 or t:getNumPatternZ() ~= 2 then
            why = string.format("padroes %dx%dx%d", t:getNumPatternX(),
                                t:getNumPatternY(), t:getNumPatternZ())
        elseif t:getAnimationPhases() < 1 then
            why = "sem fases"
        end
        if why then
            ruins[#ruins + 1] = look .. " (" .. why .. ")"
        else
            ok = ok + 1
        end
    end
    g_logger.error(string.format("OUTFIT-PROBE] %d/%d looktypes ok", ok, #LOOKS))
    for _, r in ipairs(ruins) do
        g_logger.error("OUTFIT-PROBE] RUIM " .. r)
    end

    local mural = g_ui.createWidget("UIWidget", rootWidget)
    mural:setId("outfitProbeMural")
    mural:setBackgroundColor("#101014")
    local linhas = math.ceil(#LOOKS / COLS)
    mural:setSize({ width = COLS * CELL, height = linhas * CELL })
    mural:setPosition({ x = 0, y = 0 })
    for i, look in ipairs(LOOKS) do
        local w = g_ui.createWidget("UICreature", mural)
        w:setSize({ width = CELL, height = CELL })
        w:setPosition({ x = ((i - 1) % COLS) * CELL,
                        y = math.floor((i - 1) / COLS) * CELL })
        w:setOutfit({ type = look, addons = 3, head = 78, body = 88,
                      legs = 115, feet = 95, mount = 0 })
        w:setDirection(2)
    end
    mural:raise()   -- senao a tela de login (que sobe a si mesma) cobre o mural
    mural:focus()
    g_logger.error("OUTFIT-PROBE] DONE")
end
