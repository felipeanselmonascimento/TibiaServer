-- Minlevel and multiplier are MANDATORY
-- Maxlevel is OPTIONAL, but is considered infinite by default
-- Create a stage with minlevel 1 and no maxlevel to disable stages
--
-- Elysera: curva alta no inicio (100x) caindo suavemente ate 2x no level 500
-- e 1x a partir do 1000. Quanto mais degraus, menos o jogador sente o "tranco"
-- de mudar de faixa. Exige rateUseStages = true (config-overrides.lua).
experienceStages = {
	{
		minlevel = 1,
		maxlevel = 20,
		multiplier = 100,
	},
	{
		minlevel = 21,
		maxlevel = 40,
		multiplier = 80,
	},
	{
		minlevel = 41,
		maxlevel = 60,
		multiplier = 65,
	},
	{
		minlevel = 61,
		maxlevel = 80,
		multiplier = 50,
	},
	{
		minlevel = 81,
		maxlevel = 100,
		multiplier = 40,
	},
	{
		minlevel = 101,
		maxlevel = 130,
		multiplier = 32,
	},
	{
		minlevel = 131,
		maxlevel = 160,
		multiplier = 26,
	},
	{
		minlevel = 161,
		maxlevel = 200,
		multiplier = 20,
	},
	{
		minlevel = 201,
		maxlevel = 250,
		multiplier = 15,
	},
	{
		minlevel = 251,
		maxlevel = 300,
		multiplier = 11,
	},
	{
		minlevel = 301,
		maxlevel = 350,
		multiplier = 8,
	},
	{
		minlevel = 351,
		maxlevel = 400,
		multiplier = 6,
	},
	{
		minlevel = 401,
		maxlevel = 450,
		multiplier = 4,
	},
	{
		minlevel = 451,
		maxlevel = 499,
		multiplier = 3,
	},
	{
		minlevel = 500,
		maxlevel = 700,
		multiplier = 2,
	},
	{
		minlevel = 701,
		maxlevel = 999,
		multiplier = 1.5,
	},
	{
		minlevel = 1000,
		multiplier = 1,
	},
}

-- Skills e magic level acompanham a curva de experiencia: com exp 100x e
-- skill baixa o jogador vira "level alto que nao acerta nada".
skillsStages = {
	{
		minlevel = 10,
		maxlevel = 60,
		multiplier = 50,
	},
	{
		minlevel = 61,
		maxlevel = 80,
		multiplier = 30,
	},
	{
		minlevel = 81,
		maxlevel = 100,
		multiplier = 20,
	},
	{
		minlevel = 101,
		maxlevel = 110,
		multiplier = 12,
	},
	{
		minlevel = 111,
		maxlevel = 125,
		multiplier = 8,
	},
	{
		minlevel = 126,
		maxlevel = 135,
		multiplier = 4,
	},
	{
		minlevel = 136,
		maxlevel = 144,
		multiplier = 2,
	},
	{
		-- teto classico: chega um pouco depois do 1x de experiencia (lvl 1000),
		-- entao ainda sobra objetivo para quem ja parou de subir de level
		minlevel = 145,
		multiplier = 1,
	},
}

magicLevelStages = {
	{
		minlevel = 0,
		maxlevel = 60,
		multiplier = 40,
	},
	{
		minlevel = 61,
		maxlevel = 80,
		multiplier = 25,
	},
	{
		minlevel = 81,
		maxlevel = 100,
		multiplier = 15,
	},
	{
		minlevel = 101,
		maxlevel = 110,
		multiplier = 10,
	},
	{
		minlevel = 111,
		maxlevel = 125,
		multiplier = 6,
	},
	{
		minlevel = 126,
		maxlevel = 135,
		multiplier = 3,
	},
	{
		minlevel = 136,
		maxlevel = 149,
		multiplier = 2,
	},
	{
		-- ML sobe mais alto que skill no fim do jogo, entao o 1x vem um pouco
		-- depois para as vocacoes magicas nao baterem no muro antes das outras
		minlevel = 150,
		multiplier = 1,
	},
}
