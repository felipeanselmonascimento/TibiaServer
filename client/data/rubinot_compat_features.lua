-- GERADO por gen_features.ps1 (scratchpad) -- NAO EDITAR NA MAO.
--
-- O const.lua do RubinOT numera as features pelo enum do ENGINE DELES; o nosso
-- C++ (src/client/const.h) numera diferente -- ex.: GameSequencedPackets e' 88
-- la e 90 aqui, e o 100 deles (GameCreatureDirectionPassable) e' o nosso
-- GameLoadSprInsteadProtobuf. Todo enable/disable ligava o bit errado: framing
-- de rede quebrado, loader de assets no caminho errado.
--
-- Este arquivo roda DEPOIS do gamelib (dofile no init.lua) e:
--   1. sobrescreve os globais com os numeros do NOSSO const.h;
--   2. da id >= 1000 aos nomes so-deles e roteia por registro Lua (o bitset
--      do engine tem so 137 slots).

-- ===== nomes em comum + so nossos: numeros do C++ =====

GameProtocolChecksum = 1
GameAccountNames = 2
GameChallengeOnLogin = 3
GamePenalityOnDeath = 4
GameNameOnNpcTrade = 5
GameDoubleFreeCapacity = 6
GameDoubleExperience = 7
GameTotalCapacity = 8
GameSkillsBase = 9
GamePlayerRegenerationTime = 10
GameChannelPlayerList = 11
GamePlayerMounts = 12
GameEnvironmentEffect = 13
GameCreatureEmblems = 14
GameItemAnimationPhase = 15
GameMagicEffectU16 = 16
GamePlayerMarket = 17
GameSpritesU32 = 18
GameOfflineTrainingTime = 20
GamePurseSlot = 21
GameFormatCreatureName = 22
GameSpellList = 23
GameClientPing = 24
GameExtendedClientPing = 25
GameDoubleHealth = 28
GameDoubleSkills = 29
GameChangeMapAwareRange = 30
GameMapMovePosition = 31
GameAttackSeq = 32
GameBlueNpcNameColor = 33
GameDiagonalAnimatedText = 34
GameLoginPending = 35
GameNewSpeedLaw = 36
GameForceFirstAutoWalkStep = 37
GameMinimapRemove = 38
GameDoubleShopSellAmount = 39
GameContainerPagination = 40
GameThingMarks = 41
GameLooktypeU16 = 42
GamePlayerStamina = 43
GamePlayerAddons = 44
GameMessageStatements = 45
GameMessageLevel = 46
GameNewFluids = 47
GamePlayerStateU16 = 48
GameNewOutfitProtocol = 49
GamePVPMode = 50
GameWritableDate = 51
GameAdditionalVipInfo = 52
GameBaseSkillU16 = 53
GameCreatureIcons = 54
GameHideNpcNames = 55
GameSpritesAlphaChannel = 56
GamePremiumExpiration = 57
GameBrowseField = 58
GameEnhancedAnimations = 59
GameOGLInformation = 60
GameMessageSizeCheck = 61
GamePreviewState = 62
GameLoginPacketEncryption = 63
GameClientVersion = 64
GameContentRevision = 65
GameExperienceBonus = 66
GameAuthenticator = 67
GameUnjustifiedPoints = 68
GameSessionKey = 69
GameDeathType = 70
GameIdleAnimations = 71
GameKeepUnawareTiles = 72
GameIngameStore = 73
GameIngameStoreHighlights = 74
GameIngameStoreServiceType = 75
GameAdditionalSkills = 76
GameDistanceEffectU16 = 77
GameLevelU16 = 78
GameSoul = 79
GameMapOldEffectRendering = 80
GameMapDontCorrectCorpse = 81
GamePrey = 82
GameThingQuickLoot = 83
GameThingQuiver = 84
GameThingPodium = 85
GameThingUpgradeClassification = 86
GameThingCounter = 87
GameThingClock = 88
GameThingPodiumItemType = 89
GameSequencedPackets = 90
GameUshortSpell = 91
GameTournamentPackets = 92
GameDynamicForgeVariables = 93
GameConcotions = 94
GameAnthem = 95
GameVipGroups = 96
GameBosstiary = 97
GameDoublePlayerGoodsMoney = 98
GameLoadSprInsteadProtobuf = 100
GameItemShader = 101
GameCreatureShader = 102
GameCreatureAttachedEffect = 103
GameCountU16 = 104
GameEffectU16 = 105
GameContainerTypes = 106
GameBosstiaryTracker = 107
GamePlayerStateCounter = 108
GameLeechAmount = 109
GameItemAugment = 110
GameDynamicBugReporter = 111
GameWrapKit = 112
GameContainerFilter = 113
GameEnterGameShowAppearance = 114
GameSmoothWalkElevation = 115
GameNegativeOffset = 116
GameItemTooltipV8 = 117
GameWingsAurasEffectsShader = 118
GameForgeConvergence = 119
GameAllowCustomBotScripts = 120
GameColorizedLootValue = 121
GameAllowPreWalk = 122
GamePlayerFamiliars = 123
GameTileAddThingWithStackpos = 124
GameMapCache = 125
GameForgeSkillStats = 126
GameCharacterSkillStats = 127
GameCreaturePaperdoll = 128
GameMultiSpr = 129
GameVocationMonk = 130
GameLevelPercentU16 = 131
GameEffectSource = 132
GameNpcWindowRedesign = 133
GameTaskboard = 134
GameProficiency = 135
GameTacticsWithoutFightMode = 136
-- New Walking (OTCv8 predictive walk): agora é bit C++ real (const.h GameNewWalking=137),
-- não mais Lua-routed. Ver tools/newwalk/PROTOCOL.md.
GameNewWalking = 137

-- ===== nomes so do RubinOT: registro Lua (id >= 1000) =====

GameDoubleMagicLevel = 1000
GameExtendedOpcode = 1001
GameMinimapLimitedToSingleFloor = 1002
GameSendWorldName = 1003
GameDoubleLevel = 1004
GameDoubleSoul = 1005
GameCreatureWalkthrough = 1006
GameDoubleTradeMoney = 1007
GameTibia12Protocol = 1008
-- GameNewWalking movido para bit C++ real (=137), acima. Ver tools/newwalk/PROTOCOL.md.
GameSlowerManualWalking = 138 -- bit C++ real (gate do +25ms/passo manual); ligar so se o server ligar
GameItemTooltip = 1011
GameBot = 1012
GameBiggerMapCache = 1013
GameForceLight = 1014
GameNoDebug = 1015
GameBotProtection = 1016
GameCreatureDirectionPassable = 1017
GameFasterAnimations = 1018
GameCenteredOutfits = 1019
GameSendIdentifiers = 1020
GameWingsAndAura = 1021
GamePlayerStateU32 = 1022
GameOutfitShaders = 1023
GameForceAllowItemHotkeys = 1024
GameDrawAuraOnTop = 1025
GamePacketSizeU32 = 1026
GamePacketCompression = 1027
GameOldInformationBar = 1028
GameHealthInfoBackground = 1029
GameWingOffset = 1030
GameAuraFrontAndBack = 1031
GameMapDrawGroundFirst = 1032
GameMapIgnoreCorpseCorrection = 1033
GameDontCacheFiles = 1034
GameBigAurasCenter = 1035
GameNewUpdateWalk = 1036
GameNewCreatureStacking = 1037
GameCreaturesMana = 1038
GameQuickLootFlags = 1039
GameDontMergeAnimatedText = 1040
GameMissionId = 1041
GameItemCustomAttributes = 1042
GameAnimatedTextCustomFont = 1043
GameLoadTibiaAssets = 1044
GameGroupInMessage = 1045
GameExevoVisHur = 1046

-- roteia ids >= 1000 (features so-deles) para uma tabela Lua; o resto vai ao C++
do
    local luaFeatures = {}
    local nativeEnable = g_game.enableFeature
    local nativeDisable = g_game.disableFeature
    local nativeGet = g_game.getFeature

    function g_game.enableFeature(feature)
        if type(feature) == 'number' and feature >= 1000 then
            luaFeatures[feature] = true
            return
        end

        return nativeEnable(feature)
    end

    function g_game.disableFeature(feature)
        if type(feature) == 'number' and feature >= 1000 then
            luaFeatures[feature] = false
            return
        end

        return nativeDisable(feature)
    end

    function g_game.getFeature(feature)
        if type(feature) == 'number' and feature >= 1000 then
            return luaFeatures[feature] == true
        end

        return nativeGet(feature)
    end
end
