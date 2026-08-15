-- Load tables functions
dofile(CORE_DIRECTORY .. "/libs/tables/doors.lua")
dofile(CORE_DIRECTORY .. "/libs/tables/windows.lua")

dofile(CORE_DIRECTORY .. "/libs/tables/doors_rubinot.lua")

-- Retangulos das subareas donaveis do mapa (aba Map da cyclopedia). Usado pelo
-- sistema de doacao (map_donate.lua) para validar area e localizar spawns do boost.
dofile(CORE_DIRECTORY .. "/libs/tables/map_areas.lua")
