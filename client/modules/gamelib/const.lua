GOLD_COINS = 3031
REWARD_CHEST = 19250
ITEM_WILD_GROWTH = 2130
HELP_CHANNEL = 7
LOCAL_CHAT_NAME = "Nearby Chat"
SERVER_LOG_NAME = "Server Log"
NPC_NAME_CHAT = "NPCs"
SPELL_CHANNEL_NAME = "Spells"
SPELL_CHANNEL_ID = 65519
RAID_CHANNEL_NAME = "Raids"
RAID_CHANNEL_ID = 65518
RENOWN_PODIUM = 35973
VIGOUR_PODIUM = 38707
TENACITY_PODIUM = 42367
FloorHigher = 0
FloorLower = 15
SkullNone = 0
SkullYellow = 1
SkullGreen = 2
SkullWhite = 3
SkullRed = 4
SkullBlack = 5
SkullOrange = 6
ShieldNone = 0
ShieldWhiteYellow = 1
ShieldWhiteBlue = 2
ShieldBlue = 3
ShieldYellow = 4
ShieldBlueSharedExp = 5
ShieldYellowSharedExp = 6
ShieldBlueNoSharedExpBlink = 7
ShieldYellowNoSharedExpBlink = 8
ShieldBlueNoSharedExp = 9
ShieldYellowNoSharedExp = 10
ShieldGray = 11
uint8Max = 255
uint16Max = 65535
uint32Max = 4294967295
uint64Max = 1.8446744073709552e+19
EmblemNone = 0
EmblemGreen = 1
EmblemRed = 2
EmblemBlue = 3
EmblemMember = 4
EmblemOther = 5
VipIconFirst = 0
VipIconLast = 10
ResourceBank = 0
ResourceInventary = 1
ResourceNpcTrade = 2
ResourcePreyBonus = 10
ResourceReward = 20
ResourceJokerReward = 21
ResourceBoss = 30
ResourceCharmBalance = 30
ResourceEchoeBalance = 31
ResourceMaxCharmBalance = 32
ResourceMaxEchoeBalance = 33
ResourceHuntingTask = 50
ResourceNpcStorageTrade = 60
ResourceForgeDust = 70
ResourceForgeSlivers = 71
ResourceForgeExaltedCore = 72
ResourceWheelPoints = 80
ResourceLesserGem = 81
ResourceRegularGem = 82
ResourceGreaterGem = 83
ResourceLesserFragment = 84
ResourceGreaterFragment = 85
ResourceBirthdayTickets = 201
Directions = {
	SouthEast = 5,
	NorthEast = 4,
	West = 3,
	South = 2,
	East = 1,
	North = 0,
	NorthWest = 7,
	SouthWest = 6
}
Flip = {
	None = 0,
	Vertical = 2,
	Horizontal = 1
}
Skill = {
	AmplificationChance = 17,
	TranscendenceChance = 16,
	MomentumChance = 15,
	RuseChance = 14,
	OnslaughtChance = 13,
	ManaLeechAmount = 12,
	ManaLeechChance = 11,
	LifeLeechAmount = 10,
	LifeLeechChance = 9,
	CriticalDamage = 8,
	CriticalChance = 7,
	Fishing = 6,
	Shielding = 5,
	Distance = 4,
	Axe = 3,
	Sword = 2,
	Club = 1,
	Fist = 0
}
specialTooltips = {
	transcendenceValue = "During combat, you have a +%s%% chance to trigger\nTranscendence, wich transforms your character into a vocation\nspecific avatar for 7 seconds. While in this form, you will benefit\nfrom a 15%% damage reduction and guaranteed critical hits that\ndeal an additional 15%% damage.",
	manaLeech = "You get +%s%% of the damage dealt as mana.",
	momentumValue = "During combat, you have a +%s%% chance to trigger Momentum,\nwich reduced all spell cooldowns by 2 seconds.",
	lifeLeech = "You get +%s%% of the damage dealt as hit points.",
	ruseValue = "When attacked, you have a %s chance to trigger Ruse, which\nwill fully mitigate the damage.",
	convertedDamage = "+%s%% of your attack value will be converted into %s damage.",
	reflectionValue = "You reflect %s of the taken damage to the attacker",
	protection_note = "Note that the damage reduction is calculated from the individual\ndamage reductions of your equipment as well as from bonuses\nunlocked in the Wheel of Destiny. However, these values are not\nsimply added up. It depends on various factors to which extent the\ndamage reduction is added to your overall damage reduction. For\nexample, the benefit of damage reduction diminishes when wearing\nequipment with the same damage resistance.",
	protection = "Any %s damage you receive from attacks is %s by +%s%%.\n%s",
	onslaught = " You have a +%s%% chance to trigger Onslaught, granting you 60%%\nincreased damage for all attacks.",
	criticalDamage = "You have a +%s%% chance to cause +%s%% extra damage",
	amplificationValue = "Effects of tiered items are amplified by +%s%%.",
	criticalChance = "You have a +%s%% chance to cause +%s%% extra damage"
}
CONST_SLOT_WHEREEVER = 0
CONST_SLOT_HEAD = 1
CONST_SLOT_NECKLACE = 2
CONST_SLOT_BACKPACK = 3
CONST_SLOT_ARMOR = 4
CONST_SLOT_RIGHT = 5
CONST_SLOT_LEFT = 6
CONST_SLOT_LEGS = 7
CONST_SLOT_FEET = 8
CONST_SLOT_RING = 9
CONST_SLOT_AMMO = 10
ELEMENTAL_PHYSICAL = 0
ELEMENTAL_FIRE = 1
ELEMENTAL_EARTH = 2
ELEMENTAL_ENERGY = 3
ELEMENTAL_ICE = 4
ELEMENTAL_HOLY = 5
ELEMENTAL_DEATH = 6
ELEMENTAL_HEALING = 7
ELEMENTAL_DROWN = 8
ELEMENTAL_LIFEDRAIN = 9
ELEMENTAL_MANADRAIN = 10
ELEMENTAL_AGONY = 11
ELEMENTAL_UNDEFINED = 12
ELEMENTAL_HEALING2 = 18
WEAPON_NONE = 0
WEAPON_SWORD = 1
WEAPON_AXE = 2
WEAPON_CLUB = 3
WEAPON_FIST = 4
WEAPON_BOW = 5
WEAPON_CROSSBOW = 6
WEAPON_WANDROD = 7
WEAPON_THROW = 8
North = Directions.North
East = Directions.East
South = Directions.South
West = Directions.West
NorthEast = Directions.NorthEast
SouthEast = Directions.SouthEast
SouthWest = Directions.SouthWest
NorthWest = Directions.NorthWest
FightOffensive = 1
FightBalanced = 2
FightDefensive = 3
DontChase = 0
ChaseOpponent = 1
PVPWhiteDove = 0
PVPWhiteHand = 1
PVPYellowHand = 2
PVPRedFist = 3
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
GameTileAddThingWithStackpos = 19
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
GamePrey = 78
GameDoubleMagicLevel = 79
GameExtendedOpcode = 80
GameMinimapLimitedToSingleFloor = 81
GameSendWorldName = 82
GameDoubleLevel = 83
GameDoubleSoul = 84
GameDoublePlayerGoodsMoney = 85
GameCreatureWalkthrough = 86
GameDoubleTradeMoney = 87
GameSequencedPackets = 88
GameTibia12Protocol = 89
GameNewWalking = 137 -- New Walking OTCv8: id do C++ (const.h). rubinot_compat_features tb sobrescreve.
GameSlowerManualWalking = 138 -- id do C++ (o do OTCv8 e' 91); registrada mas NUNCA ligada (igual ao fork)
GameItemTooltip = 93
GameBot = 95
GameBiggerMapCache = 96
GameForceLight = 97
GameNoDebug = 98
GameBotProtection = 99
GameCreatureDirectionPassable = 100
GameFasterAnimations = 101
GameCenteredOutfits = 102
GameSendIdentifiers = 103
GameWingsAndAura = 104
GamePlayerStateU32 = 105
GameOutfitShaders = 106
GameForceAllowItemHotkeys = 107
GameCountU16 = 108
GameDrawAuraOnTop = 109
GamePacketSizeU32 = 110
GamePacketCompression = 111
GameOldInformationBar = 112
GameHealthInfoBackground = 113
GameWingOffset = 114
GameAuraFrontAndBack = 115
GameMapDrawGroundFirst = 116
GameMapIgnoreCorpseCorrection = 117
GameDontCacheFiles = 118
GameBigAurasCenter = 119
GameNewUpdateWalk = 120
GameNewCreatureStacking = 121
GameCreaturesMana = 122
GameQuickLootFlags = 123
GameDontMergeAnimatedText = 124
GameMissionId = 125
GameItemCustomAttributes = 126
GameAnimatedTextCustomFont = 127
GameLoadTibiaAssets = 128
GameGroupInMessage = 129
GameExevoVisHur = 130
LastGameFeature = 131
TextColors = {
	yellowSay = "#F0F000",
	darkblue = "#1f9ffe",
	yellow = "#FFFF00",
	blue = "#9F9DFD",
	orangeChat = "#F6A731",
	white = "#FFFFFF",
	orangeMob = "#FE6500",
	orange = "#F36500",
	red = "#F55E5E",
	lightblue = "#5FF7F7",
	green = "#00EB00"
}
EquipmentPresetSlots = {
	CONST_SLOT_HEAD,
	CONST_SLOT_NECKLACE,
	CONST_SLOT_ARMOR,
	CONST_SLOT_RIGHT,
	CONST_SLOT_LEFT,
	CONST_SLOT_LEGS,
	CONST_SLOT_FEET,
	CONST_SLOT_RING,
	CONST_SLOT_AMMO
}
MessageModes = {
	Yell = 3,
	Whisper = 2,
	Say = 1,
	Thankyou = 39,
	Invalid = 255,
	RaidHalloween = 251,
	Raid = 250,
	GamemasterInterTo = 103,
	GamemasterInterFrom = 102,
	PrivateInterTo = 101,
	PrivateInterFrom = 100,
	Last = 104,
	Potion = 56,
	Transaction = 55,
	OfflineTraining = 54,
	BoostedMessage = 53,
	Attention = 52,
	NpcFromStartBlock = 51,
	GameHighlight = 50,
	RVRContinue = 49,
	Notification = 48,
	RVRChannel = 47,
	Blue = 46,
	Red = 45,
	MonsterSay = 44,
	MonsterYell = 43,
	BeyondLast = 42,
	Mana = 41,
	Market = 40,
	None = 0,
	TutorialHint = 38,
	HotkeyUse = 37,
	Report = 36,
	BarkLoud = 35,
	BarkLow = 34,
	Party = 33,
	PartyManagement = 32,
	Guild = 31,
	TradeNpc = 30,
	Loot = 29,
	Status = 28,
	ExpOthers = 27,
	HealOthers = 26,
	DamageOthers = 25,
	Exp = 24,
	Heal = 23,
	DamageReceived = 22,
	DamageDealed = 21,
	Look = 20,
	Failure = 19,
	Game = 18,
	Warning = 17,
	Login = 16,
	GamemasterPrivateTo = 15,
	GamemasterPrivateFrom = 14,
	GamemasterChannel = 13,
	GamemasterBroadcast = 12,
	NpcTo = 11,
	NpcFrom = 10,
	Spell = 9,
	ChannelHighlight = 8,
	Channel = 7,
	ChannelManagement = 6,
	PrivateTo = 5,
	PrivateFrom = 4
}
-- Chave RSA PRÓPRIA do Elysera (rotacionada 2026-08-20; a default do OT tem a
-- privada pública no GitHub do Canary). A privada mora em server/docker/key.pem
-- (gitignored, montada no container via compose) — trocar um lado exige trocar o outro.
OTSERV_RSA = "1342923028148359364404391086520179055957236962995771455264212735" .. "1504878691756242049556658978584929396644043754290842010178008173" .. "4575400508107636933286268434289396008273165309217604439418355933" .. "9251182109411328459190758342777178447822243730385543038725702495" .. "02239450527151271050265233284061634995210740630563441"
CIPSOFT_RSA = "1321277432058722840622950990822933849527763264961655079678763618" .. "4334395343554449668205332383339435179772895415509701210392836078" .. "6959821132214473291575712138800495033169914814069637740318278150" .. "2907336840325241747827401343576296990629870233111328210165697754" .. "88792221429527047321331896351555606801473202394175817"
PIC_SIGNATURE = 1455807975
OsTypes = {
	OtclientMac = 12,
	Windows = 2,
	OtclientWindows = 11,
	OtclientLinux = 10,
	Flash = 3,
	Linux = 1
}
PathFindResults = {
	Position = 1,
	Ok = 0,
	NoWay = 4,
	TooFar = 3,
	Impossible = 2
}
PathFindFlags = {
	AllowNonWalkable = 8,
	AllowNonPathable = 4,
	AllowCreatures = 2,
	AllowNullTiles = 1
}
VipState = {
	Prestige = 4,
	Training = 3,
	Pending = 2,
	Online = 1,
	Offline = 0
}
ExtendedIds = {
	Activate = 0,
	Game = 4,
	NeedsUpdate = 7,
	MapShader = 6,
	Particles = 5,
	Sound = 3,
	Ping = 2,
	Locale = 1
}
PreviewState = {
	Default = 0,
	Active = 2,
	Inactive = 1
}
Blessings = {
	WisdomOfSolitude = 16,
	FireOfSuns = 8,
	EmbraceOfTibia = 4,
	SpiritualShielding = 2,
	None = 0,
	Adventurer = 1,
	SparkOfPhoenix = 32
}
DeathType = {
	Blessed = 1,
	Regular = 0
}
ProductType = {
	Other = 0,
	NameChange = 1
}
StoreErrorType = {
	Information = 4,
	TransferError = 3,
	HistoryError = 2,
	NetworkError = 1,
	PurchaseError = 0,
	NoError = -1
}
StoreState = {
	New = 1,
	None = 0,
	Timed = 3,
	Sale = 2
}
AccountStatus = {
	Frozen = 1,
	Ok = 0,
	Suspended = 2
}
SubscriptionStatus = {
	Premium = 1,
	Free = 0
}
ChannelEvent = {
	Invite = 2,
	Leave = 1,
	Join = 0,
	Exclude = 3
}
SpeakTypesSettings = {
	none = {},
	consoleYellow = {
		consoleTab = "Nearby Chat",
		color = TextColors.yellowSay
	},
	private = {
		screenTarget = "privateLabel",
		private = true,
		visibleTime = 3000,
		color = TextColors.lightblue
	},
	privateRed = {
		private = true,
		color = TextColors.red
	},
	privatePlayerToPlayer = {
		private = true,
		color = TextColors.blue
	},
	privatePlayerToNpc = {
		private = true,
		npcChat = true,
		color = TextColors.blue
	},
	privateNpcToPlayer = {
		private = true,
		npcChat = true,
		color = TextColors.lightblue
	},
	channelYellow = {
		color = TextColors.yellowSay
	},
	channelWhite = {
		color = TextColors.white
	},
	channelRed = {
		color = TextColors.red
	},
	channelOrange = {
		color = TextColors.orangeChat
	},
	monsterSay = {
		hideInConsole = true,
		color = TextColors.orangeMob
	},
	monsterYell = {
		hideInConsole = true,
		color = TextColors.orangeMob
	},
	rvrAnswerFrom = {
		color = TextColors.orangeMob
	},
	rvrAnswerTo = {
		color = TextColors.orangeMob
	},
	potion = {
		hideInConsole = true,
		color = TextColors.orangeMob
	},
	consoleRed = {
		consoleTab = "Nearby Chat",
		color = TextColors.red
	},
	consoleOrange = {
		hideInConsole = true,
		color = TextColors.orange
	},
	consoleBlue = {
		consoleTab = "Nearby Chat",
		color = TextColors.blue
	},
	centerRed = {
		screenTarget = "lowCenterLabel",
		visibleTime = 30000,
		consoleTab = "Server Log",
		color = TextColors.red
	},
	centerGreen = {
		screenTarget = "highCenterLabel",
		consoleOption = "showInfoMessagesInConsole",
		consoleTab = "Server Log",
		color = TextColors.green
	},
	centerHKGreen = {
		screenTarget = "highCenterLabel",
		consoleOption = "showHotkeyMessagesInConsole",
		consoleTab = "Server Log",
		color = TextColors.green
	},
	centerWhite = {
		screenTarget = "middleCenterLabel",
		consoleOption = "showEventMessagesInConsole",
		consoleTab = "Server Log",
		color = TextColors.white
	},
	bottomWhite = {
		screenTarget = "statusLabel",
		consoleOption = "showEventMessagesInConsole",
		consoleTab = "Server Log",
		color = TextColors.white
	},
	status = {
		screenTarget = "statusLabel",
		consoleOption = "showStatusMessagesInConsole",
		consoleTab = "Server Log",
		color = TextColors.white
	},
	statusOwn = {
		consoleOption = "showStatusMessagesInConsole",
		consoleTab = "Server Log",
		color = TextColors.white
	},
	statusBoosted = {
		screenTarget = "statusLabel",
		consoleOption = "showBoostedMessagesInConsole",
		consoleTab = "Server Log",
		color = TextColors.white
	},
	statusOthers = {
		consoleOption = "showStatusOthersMessagesInConsole",
		consoleTab = "Server Log",
		color = TextColors.white
	},
	statusSmall = {
		screenTarget = "statusLabel",
		color = TextColors.white
	},
	centerWhiteColored = {
		colored = true,
		visibleTime = 8000,
		screenTarget = "middleCenterLabel2",
		consoleTab = "Loot",
		color = TextColors.white
	}
}
MessageTypes = {
	[MessageModes.Say] = SpeakTypesSettings.consoleYellow,
	[MessageModes.Whisper] = SpeakTypesSettings.consoleYellow,
	[MessageModes.Yell] = SpeakTypesSettings.consoleYellow,
	[MessageModes.PrivateFrom] = SpeakTypesSettings.private,
	[MessageModes.PrivateTo] = SpeakTypesSettings.privatePlayerToPlayer,
	[MessageModes.GamemasterPrivateFrom] = SpeakTypesSettings.privateRed,
	[MessageModes.NpcTo] = SpeakTypesSettings.privatePlayerToNpc,
	[MessageModes.NpcFrom] = SpeakTypesSettings.privateNpcToPlayer,
	[MessageModes.Channel] = SpeakTypesSettings.channelYellow,
	[MessageModes.ChannelManagement] = SpeakTypesSettings.channelWhite,
	[MessageModes.GamemasterChannel] = SpeakTypesSettings.channelRed,
	[MessageModes.ChannelHighlight] = SpeakTypesSettings.channelOrange,
	[MessageModes.MonsterSay] = SpeakTypesSettings.monsterSay,
	[MessageModes.MonsterYell] = SpeakTypesSettings.monsterYell,
	[MessageModes.RVRChannel] = SpeakTypesSettings.channelWhite,
	[MessageModes.RVRContinue] = SpeakTypesSettings.consoleYellow,
	[MessageModes.NpcFromStartBlock] = SpeakTypesSettings.privateNpcToPlayer,
	[MessageModes.Spell] = SpeakTypesSettings.consoleYellow,
	[MessageModes.Potion] = SpeakTypesSettings.potion,
	[MessageModes.BarkLow] = SpeakTypesSettings.consoleOrange,
	[MessageModes.BarkLoud] = SpeakTypesSettings.consoleOrange,
	[MessageModes.Failure] = SpeakTypesSettings.statusSmall,
	[MessageModes.Login] = SpeakTypesSettings.bottomWhite,
	[MessageModes.Game] = SpeakTypesSettings.centerWhite,
	[MessageModes.Status] = SpeakTypesSettings.status,
	[MessageModes.Warning] = SpeakTypesSettings.centerRed,
	[MessageModes.Look] = SpeakTypesSettings.centerGreen,
	[MessageModes.Loot] = SpeakTypesSettings.centerWhiteColored,
	[MessageModes.Red] = SpeakTypesSettings.consoleRed,
	[MessageModes.Blue] = SpeakTypesSettings.consoleBlue,
	[MessageModes.GamemasterBroadcast] = SpeakTypesSettings.consoleRed,
	[MessageModes.DamageDealed] = SpeakTypesSettings.statusOwn,
	[MessageModes.DamageReceived] = SpeakTypesSettings.statusOwn,
	[MessageModes.Heal] = SpeakTypesSettings.statusOwn,
	[MessageModes.Exp] = SpeakTypesSettings.statusOwn,
	[MessageModes.DamageOthers] = SpeakTypesSettings.statusOthers,
	[MessageModes.HealOthers] = SpeakTypesSettings.statusOthers,
	[MessageModes.ExpOthers] = SpeakTypesSettings.statusOthers,
	[MessageModes.TradeNpc] = SpeakTypesSettings.centerWhite,
	[MessageModes.Guild] = SpeakTypesSettings.centerWhite,
	[MessageModes.Party] = SpeakTypesSettings.centerGreen,
	[MessageModes.PartyManagement] = SpeakTypesSettings.centerWhite,
	[MessageModes.TutorialHint] = SpeakTypesSettings.centerWhite,
	[MessageModes.BeyondLast] = SpeakTypesSettings.centerWhite,
	[MessageModes.Report] = SpeakTypesSettings.consoleRed,
	[MessageModes.GameHighlight] = SpeakTypesSettings.centerRed,
	[MessageModes.HotkeyUse] = SpeakTypesSettings.centerHKGreen,
	[MessageModes.BoostedMessage] = SpeakTypesSettings.statusBoosted,
	[MessageModes.Attention] = SpeakTypesSettings.statusOwn,
	[MessageModes.OfflineTraining] = SpeakTypesSettings.centerWhite,
	[MessageModes.Transaction] = SpeakTypesSettings.centerWhite,
	[MessageModes.Market] = SpeakTypesSettings.consoleRed,
	[MessageModes.Notification] = SpeakTypesSettings.statusOwn,
	[MessageModes.Raid] = SpeakTypesSettings.centerWhite,
	[MessageModes.RaidHalloween] = SpeakTypesSettings.centerWhite,
	[254] = SpeakTypesSettings.private
}
ControlButtonNames = {
	vipWidget = "VIP List",
	bossslotsDialog = "Boss Slots",
	partyWidget = "Party List",
	bosstiaryTrackerWidget = "Bosstiary Tracker",
	battleListWidget = "Battle List",
	bestiaryTrackerWidget = "Bestiary Tracker",
	skillsWidget = "Skills",
	imbuementTrackerWidget = "Imbuement Tracker",
	bosstiaryDialog = "Bosstiary",
	exaltationForgeDialog = "Exaltation Forge",
	cyclopediaDialog = "Cyclopedia",
	friendsDialog = "Social",
	compendiumDialog = "Compendium",
	lenshelpFunction = "Minimap",
	analyticsSelectorWidget = "Analytics Selector",
	highscoresDialog = "Highscores",
	rewardWallDialog = "Reward Wall",
	helperDialog = "Helper",
	preyWidget = "Kill Tracker",
	playerGuide = "Player Guide",
	preyDialog = "Prey Dialog",
	manageShortcuts = "Manage Buttons",
	unjustifiedPoinsWidget = "Unjustified Points",
	weaponProficiency = "Weapon Proficiency",
	questTrackerWidget = "Quest Tracker",
	taskBoard = "Task Board",
	questDialog = "Quest Log",
	skillWheelDialog = "Wheel of Destiny",
	spellListWidget = "Spell List"
}
ControlButtonTooltips = {
	vipWidget = "%s VIP list (Ctrl+P)",
	bossslotsDialog = "%s Boss Slots Dialog",
	partyWidget = "%s party list",
	bosstiaryTrackerWidget = "%s Bosstiary tracker window",
	battleListWidget = "%s battle list (Ctrl+B)",
	bestiaryTrackerWidget = "%s Bestiary tracker window",
	skillsWidget = "%s skills window (Alt+S)",
	imbuementTrackerWidget = "%s imbuement tracker window",
	bosstiaryDialog = "%s Bosstiary Dialog",
	exaltationForgeDialog = "%s Exaltation Forge",
	cyclopediaDialog = "%s Elysera Cyclopedia",
	friendsDialog = "%s Social dialog",
	compendiumDialog = "%s compendium",
	lenshelpFunction = "%s Minimap",
	analyticsSelectorWidget = "%s analytics selector window",
	highscoresDialog = "%s highscores dialog",
	rewardWallDialog = "%s reward wall",
	helperDialog = "%s Helper window",
	preyWidget = "%s Kill Tracker window",
	playerGuide = "%s Player Guide widget",
	preyDialog = "%s prey dialog",
	manageShortcuts = "%s Manage Control Buttons",
	unjustifiedPoinsWidget = "%s unjustified points window",
	weaponProficiency = "%s Weapon Proficiency",
	questTrackerWidget = "%s quest tracker window",
	taskBoard = "%s Task Board",
	questDialog = "%s quest log",
	skillWheelDialog = "%s Wheel of Destiny",
	spellListWidget = "%s spell list"
}
ANALYZER_HEAL = 0
ANALYZER_DAMAGE_DEALT = 1
ANALYZER_DAMAGE_RECEIVED = 2
PriceTypeEnum = {
	Leader = 1,
	Market = 0
}
CREATURE_BUTTON_SELECTION_TYPES = {
	TARGETING = 1,
	ATTACKING = 8,
	HEALING = 4,
	FOLLOWING = 2
}
ContainerSortType = {
	descendingWeight = 3,
	ascendingWeight = 2,
	descendingName = 1,
	ascendingName = 0,
	descendingStackSize = 7,
	ascendingStackSize = 6,
	descendingExpiry = 5,
	ascendingExpiry = 4
}
smartList = {
	[39233] = 39234,
	[22061] = 22134,
	[23529] = 23530,
	[30344] = 30345,
	[3052] = 3089,
	[3051] = 3088,
	[23533] = 23534,
	[32621] = 32635,
	[3097] = 3099,
	[31557] = 31616,
	[30345] = 30344,
	[3093] = 3096,
	[39180] = 39181,
	[30342] = 30343,
	[23531] = 23532,
	[3053] = 3090,
	[6299] = 6300,
	[24790] = 24717,
	[50150] = 50151,
	[50152] = 50153,
	[6529] = 3549,
	[9019] = 9018,
	[39186] = 39187,
	[50147] = 50148,
	[3050] = 3087,
	[50154] = 50155,
	[23544] = 23528,
	[3091] = 3094,
	[39183] = 39184,
	[23543] = 23527,
	[30403] = 30402,
	[23542] = 23526,
	[2203] = 2166,
	[23477] = 23476,
	[908] = 908,
	[39177] = 39178,
	[24717] = 24790,
	[23474] = 23475,
	[12669] = 12670,
	[16114] = 16264,
	[9392] = 9393,
	[3049] = 3086,
	[3098] = 3100,
	[3092] = 3095
}
carpetIds = {
	22736,
	22737,
	23431,
	23432,
	23433,
	23453,
	23454,
	23455,
	23536,
	23537,
	23707,
	23710,
	23711,
	23712,
	23713,
	23714,
	23715,
	23716,
	23717,
	23718,
	23719,
	23720,
	24416,
	24417,
	24418,
	24419,
	24420,
	24421,
	24422,
	24423,
	24424,
	24425,
	24426,
	24427,
	24428,
	24429,
	24430,
	24431,
	26114,
	26115,
	26116,
	26117,
	26118,
	26119,
	26120,
	26121,
	26122,
	26123,
	26150,
	26151,
	26152,
	26153,
	26154,
	26155,
	31466,
	31467,
	31468,
	31469,
	31470,
	31471,
	31472,
	31473,
	31474,
	31475,
	31476,
	31477,
	31478,
	31479,
	31480,
	31481,
	31482,
	31483,
	31484,
	31485,
	31486,
	31487,
	31488,
	31489,
	35887,
	35888,
	35889,
	35890,
	35891,
	35892,
	35893,
	35894,
	35895,
	35896,
	35897,
	35898,
	35899,
	35900,
	35941,
	35942,
	36496,
	36838,
	36939,
	36940,
	36941,
	36942,
	36943,
	36944,
	36945,
	36946,
	36947,
	36948,
	36949,
	36950,
	36951,
	36952,
	36953,
	36954,
	36955,
	36956,
	37019,
	37020,
	37353,
	37354,
	37355,
	37356,
	37357,
	37358,
	37359,
	37360,
	37361,
	37362,
	37363,
	37364,
	37365,
	37366,
	37367,
	37368,
	37369,
	37370,
	37371,
	37372,
	37373,
	37374,
	37375,
	37376,
	37377,
	37378,
	37379,
	37380,
	37381,
	37382,
	37383,
	37384,
	37385,
	37386,
	37387,
	37388,
	37389,
	37390,
	37391,
	37392,
	37393,
	37394,
	37395,
	37396,
	37763,
	37764,
	37765,
	37766,
	37767,
	37768,
	37769,
	37770,
	37771,
	37772,
	37773,
	37774,
	37846,
	37847,
	39797,
	39798,
	42083,
	42084,
	42085,
	42336,
	42337,
	42338,
	42339,
	42340,
	42341,
	44091,
	44092,
	49215,
	49216,
	49741,
	49742,
	49745,
	49746,
	51222,
	51223,
	52587,
	52588,
	52589,
	53585,
	53586,
	53587,
	53588,
	53589,
	53590,
	61755,
	61767,
	61784,
	61785,
	61786,
	61787,
	61800,
	61807,
	61847,
	61848,
	61849,
	61850,
	61851,
	61852,
	61853,
	61854,
	61855,
	61856,
	61857,
	61858
}
HelperCastTypes = {
	TYPE_SPELL = 1,
	TYPE_RUNE = 2
}
ENumericSoundType = {
	SERVER_MESSAGE = 1018,
	RAID_ANNOUNCEMENT = 1017,
	VIP_LIST = 1016,
	PARTY = 1015,
	CHAT_MESSAGE = 1014,
	WHISPER_WITHOUT_OPEN_CHAT = 1013,
	UI = 1012,
	EVENT = 1011,
	ITEM_MOVEMENT = 1010,
	FOOD_AND_DRINK = 1009,
	AMBIENCE_STREAM = 1008,
	CREATURE_ATTACK = 1007,
	CREATURE_DEATH = 1006,
	CREATURE_NOISE = 1005,
	WEAPON_ATTACK = 1004,
	SPELL_SUPPORT = 1003,
	SPELL_HEALING = 1002,
	SPELL_ATTACK = 1001,
	UNKNOWN = 1000,
	SPELL_GENERIC = 1019
}
GroupTypes = {
	GroupCommunity = 5,
	GroupGameMaster = 4,
	GroupSeniorTutor = 3,
	GroupTutor = 2,
	GroupPlayer = 1,
	GroupNone = 0,
	GroupRecorder = 254,
	GroupAdministrator = 6
}
ConnectionToken = {
	Logout = 0,
	Emac = 4,
	ForceClose = 2
}
