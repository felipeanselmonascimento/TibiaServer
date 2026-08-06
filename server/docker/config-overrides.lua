-- TIBIASERVER-OVERRIDES-BEGIN
-- Overrides do config.lua aplicados pelo entrypoint do compose a cada boot:
-- o bloco anterior é removido e este arquivo é anexado ao fim do config.lua.
-- Como o config.lua é executado de cima para baixo, o que está aqui vence.
-- NÃO editar dentro do container — editar este arquivo e recriar o serviço
-- (docker compose up -d server).

-- false: magia libera pelo level/vocação, sem precisar comprar/aprender no NPC
toggleLearnSpells = false

-- usa as faixas de data/stages.lua (100x no inicio -> 2x no 500 -> 1x no 1000)
rateUseStages = true

-- ambiente local: todo mundo premium (magias premium como Haste funcionam)
freePremium = true
