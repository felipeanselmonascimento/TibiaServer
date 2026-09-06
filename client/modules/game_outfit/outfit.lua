local var_0_0
local var_0_1
local var_0_2
local var_0_3
local var_0_4
local var_0_5
local var_0_6
local var_0_7
local var_0_8
local var_0_9
local var_0_10
local var_0_11
local var_0_12
local var_0_13
local var_0_14
local var_0_15
local var_0_16

ignoreNextOutfitWindow = 0

local var_0_17 = {}

OutfitElementIcons = {
	holy = "/images/game/states/dazzled",
	fire = "/images/game/states/burning",
	earth = "/images/game/states/poisoned",
	energy = "/images/game/states/electrified",
	death = "/images/game/states/cursed",
	ice = "/images/game/states/freezing"
}

function setOutfitElement(arg_1_0, arg_1_1)
	if not arg_1_0 then
		return
	end

	local var_1_0 = arg_1_0:getChildById("elementIcon")

	if not var_1_0 then
		return
	end

	local var_1_1 = arg_1_1 and OutfitElementIcons[string.lower(arg_1_1)] or nil

	if var_1_1 then
		var_1_0:setImageSource(var_1_1)
		var_1_0:setVisible(true)
	else
		var_1_0:setVisible(false)
	end
end

local var_0_18 = 0
local var_0_19 = 1
local var_0_20 = 2
local var_0_21 = var_0_18
local var_0_22 = {}
local var_0_23 = {
	type = 0
}
local var_0_24 = {
	currentOutfit = {},
	outfits = {},
	mounts = {},
	familiars = {},
	auras = {}
}
local var_0_25 = {
	"preset",
	"outfit",
	"mount",
	"familiar",
	"aura"
}

function init()
	connect(g_game, {
		onOpenOutfitWindow = create,
		onGameEnd = destroy
	})
end

function terminate()
	disconnect(g_game, {
		onOpenOutfitWindow = create,
		onGameEnd = destroy
	})
	destroy()
end

function onMovementChange(arg_4_0, arg_4_1)
	var_0_10:setAnimate(arg_4_1)
	var_0_10:setIdleAnimate(not arg_4_1)
	var_0_10:setStaticWalking(arg_4_1)
end

function onShowFloorChange(arg_5_0, arg_5_1)
	if arg_5_1 then
		var_0_0.preview.previewoutfit:setImageSource("/images/game/outfit_ground")
	else
		var_0_0.preview.previewoutfit:setImageSource("/game_cyclopedia/images/ui/panel-background")
	end
end

function onShowFamiliarChange(arg_6_0, arg_6_1)
	var_0_11:setVisible(arg_6_1)
	updatePreview()

	if arg_6_1 then
		var_0_10:setMarginRight(63)
	else
		var_0_10:setMarginRight(0)
	end
end

function onShowAuraChange(arg_7_0, arg_7_1)
	updatePreview()
end

function onOnlyMineThings()
	if var_0_0.appearance.outfitCheck:isChecked() then
		showOutfits()
	elseif var_0_0.appearance.mountCheck:isChecked() then
		showMounts()
	end
end

function onMountCheckChange(arg_9_0, arg_9_1)
	var_0_6:setEnabled(arg_9_1)

	if arg_9_1 then
		var_0_8:setChecked(false)
	end

	updatePreview()
end

function onShowOutfitCheckChange(arg_10_0, arg_10_1)
	updatePreview(not arg_10_1)
end

-- O Outfit daqui nao tem cor de montaria nem os tres campos de aura do RubinOT. Sem
-- default a janela quebra logo no "arg_11_0.aura > 0" e depois em "colorBox" .. nil.
local function normalizeOutfit(arg_10_0)
	arg_10_0.addons = arg_10_0.addons or 0
	arg_10_0.mount = arg_10_0.mount or 0
	arg_10_0.familiar = arg_10_0.familiar or 0
	arg_10_0.mountHead = arg_10_0.mountHead or arg_10_0.head
	arg_10_0.mountBody = arg_10_0.mountBody or arg_10_0.body
	arg_10_0.mountLegs = arg_10_0.mountLegs or arg_10_0.legs
	arg_10_0.mountFeet = arg_10_0.mountFeet or arg_10_0.feet
	arg_10_0.aura = arg_10_0.auras or 0
	arg_10_0.auraCategory = arg_10_0.auraCategory or 0
	arg_10_0.auraId = 0

	return arg_10_0
end

-- A lista de auras chega como {id, nome}; o modulo espera {id, categoria, aura, nome}.
-- Primeiro looktype nosso: os assets oficiais do 15.25 param em 1949, entao
-- daqui pra cima e tudo outfit customizado instalado por tools/outfits/.
local CUSTOM_FIRST_LOOKTYPE = 2000

-- As abas Default/Custom/B.Pass filtram por uma categoria em cada entrada da
-- lista (0, 1 e 2). No RubinOT ela vem no proprio pacote da janela de outfit; o
-- nosso protocolo nao manda, entao sem isto tudo cai em Default e as outras
-- duas abas ficam vazias. Deduzir pelo looktype da o mesmo resultado visivel
-- sem mexer no protocolo (nem recompilar servidor); quando o servidor tiver o
-- que dizer -- battle pass, por exemplo -- e melhor ele mandar a categoria.
-- `campo` e onde a categoria mora em cada entrada: 5 na lista de outfit
-- (id, nome, addons, modo, CATEGORIA) e 4 na de montaria (id, nome, modo,
-- CATEGORIA), que nao tem addons.
local function categorize(arg_9_1, arg_9_2)
	for iter_9_0, iter_9_1 in ipairs(arg_9_1 or {}) do
		if not iter_9_1[arg_9_2] then
			iter_9_1[arg_9_2] = iter_9_1[1] >= CUSTOM_FIRST_LOOKTYPE and 1 or 0
		end
	end

	return arg_9_1
end

local function normalizeAuras(arg_10_1)
	local var_10_0 = {}

	for iter_10_0, iter_10_1 in ipairs(arg_10_1 or {}) do
		table.insert(var_10_0, {
			iter_10_1[1],
			0,
			iter_10_1[1],
			iter_10_1[2]
		})
	end

	return var_10_0
end

-- O onOpenOutfitWindow daqui e o do mehah -- (criatura virtual, outfits, criatura da
-- montaria, mounts, familiars, wings, auras, effects, shaders) -- e nao o do RubinOT,
-- que mandava a tabela do outfit e as listas em outra ordem. Traduzir na entrada
-- mantem o resto do modulo igual ao que veio de la.
function create(previewPlayer, outfitList, mountCreature, mountList, familiarList, wingList, auraList, effectList, shaderList)
	-- (O RubinOT devolvia aqui em isMobile(); no celular a janela de 756x565 cabe
	-- porque o gameinterface afasta o zoom enquanto ela esta' aberta.)
	if ignoreNextOutfitWindow and g_clock.millis() < ignoreNextOutfitWindow + 1000 then
		return
	end

	if var_0_0 then
		destroy()
	end

	loadSettings()

	local arg_11_0 = normalizeOutfit(previewPlayer:getOutfit())
	local arg_11_1 = categorize(outfitList, 5)
	local arg_11_2 = categorize(mountList, 4)
	local arg_11_3 = familiarList
	local arg_11_5 = g_game.getLocalPlayer():isMounted()
	local arg_11_6 = false
	local arg_11_7 = normalizeAuras(auraList)

	for iter_11_0 = 1, #arg_11_7 do
		local var_11_0 = arg_11_7[iter_11_0]

		if var_11_0[3] == arg_11_0.aura then
			arg_11_0.auraId = var_11_0[1]

			break
		end
	end

	var_0_24 = {
		currentOutfit = arg_11_0,
		outfits = arg_11_1,
		mounts = arg_11_2,
		familiars = arg_11_3,
		auras = arg_11_7
	}
	var_0_0 = g_ui.displayUI("outfitwindow")

	g_client.setInputLockWidget(var_0_0)

	for iter_11_1, iter_11_2 in ipairs(var_0_25) do
		updateAppearanceText(iter_11_2, "None")
	end

	var_0_10 = var_0_0.preview.previewoutfit.creature
	var_0_11 = var_0_0.preview.previewoutfit.familiar

	var_0_11:setVisible(false)

	if arg_11_0.familiar == 0 and not table.empty(arg_11_3) then
		var_0_23 = {
			type = arg_11_3[1][1]
		}
		arg_11_0.familiar = arg_11_3[1][1]

		var_0_11:setOutfit(var_0_23)
	else
		var_0_23 = {
			type = arg_11_0.familiar
		}

		var_0_11:setOutfit(var_0_23)
	end

	var_0_22 = table.copy(arg_11_0)

	-- showOutfits() copia as cores do preview para as miniaturas, e ele so roda depois
	-- daqui: sem esta linha a lista inteira nasce com a cor 0.
	var_0_10:setOutfit(var_0_22)

	if g_game.getFeature(GamePlayerMounts) then
		local var_11_1 = g_game.getLocalPlayer():isMounted()

		if var_11_1 then
			var_0_0.configure.mount.mountCheck:setEnabled(true)
			var_0_0.configure.mount.mountCheck:setChecked(true)
		else
			var_0_0.configure.mount.mountCheck:setEnabled(#arg_11_2 > 0)
			var_0_0.configure.mount.mountCheck:setChecked(var_11_1 and arg_11_0.mount > 0)
		end
	end

	if arg_11_0.addons == 3 then
		var_0_0.configure.addon1.addon1Check:setChecked(true)
		var_0_0.configure.addon2.addon2Check:setChecked(true)
	elseif arg_11_0.addons == 2 then
		var_0_0.configure.addon1.addon1Check:setChecked(false)
		var_0_0.configure.addon2.addon2Check:setChecked(true)
	elseif arg_11_0.addons == 1 then
		var_0_0.configure.addon1.addon1Check:setChecked(true)
		var_0_0.configure.addon2.addon2Check:setChecked(false)
	end

	var_0_0.configure.addon1.addon1Check.onCheckChange = onAddonChange
	var_0_0.configure.addon2.addon2Check.onCheckChange = onAddonChange

	var_0_0.configure.randommount.randomCheck:setChecked(arg_11_6)

	-- o randomizeMount do 0xD3 sai zerado deste client (protocolgamesend.cpp), entao a
	-- caixa nao teria efeito nenhum no servidor
	var_0_0.configure.randommount.randomCheck:setEnabled(false)

	var_0_13 = arg_11_6
	var_0_0.configure.randommount.randomCheck.onCheckChange = onRandomMountChange

	configureAddons(arg_11_0.addons)

	var_0_4 = var_0_0.preview.movement.movementCheck
	var_0_5 = var_0_0.preview.showfloor.showfloorCheck
	var_0_6 = var_0_0.preview.showoutfit.showoutfitCheck
	var_0_7 = var_0_0.configure.mount.mountCheck
	var_0_16 = var_0_0.preview.showfamiliar.showfamiliarCheck
	var_0_8 = var_0_0.preview.showAura.showAuraCheck
	var_0_9 = var_0_0.configure.aura.auraCheck
	var_0_6.onCheckChange = onShowOutfitCheckChange
	var_0_7.onCheckChange = onMountCheckChange
	var_0_4.onCheckChange = onMovementChange
	var_0_5.onCheckChange = onShowFloorChange
	var_0_16.onCheckChange = onShowFamiliarChange
	var_0_8.onCheckChange = onShowAuraChange

	var_0_4:setChecked(false)
	var_0_5:setChecked(true)
	var_0_16:setEnabled(not table.empty(arg_11_3))

	if table.empty(arg_11_3) then
		var_0_0.appearance.familiarCheck:setEnabled(false)
	else
		var_0_0.appearance.familiarCheck:setEnabled(true)
	end

	var_0_8:setEnabled(not table.empty(arg_11_7))
	var_0_9:setEnabled(not table.empty(arg_11_7))

	if table.empty(arg_11_7) then
		var_0_0.appearance.auraCheck:setEnabled(false)
	else
		var_0_0.appearance.auraCheck:setEnabled(true)
	end

	var_0_6:setChecked(true)
	var_0_7:setChecked(arg_11_5)
	var_0_16:setChecked(false)
	var_0_8:setChecked(arg_11_0.aura > 0)
	var_0_0.configure.aura.auraCheck:setChecked(arg_11_0.aura > 0)

	var_0_3 = UIRadioGroup.create()

	for iter_11_3 = 0, 6 do
		for iter_11_4 = 0, 18 do
			local var_11_2 = g_ui.createWidget("ColorBox", var_0_0.appearance.panelcolor)
			local var_11_3 = getOutfitColor(iter_11_3 * 19 + iter_11_4)

			var_11_2:setBackgroundColor(var_11_3)
			var_11_2:setId("colorBox" .. iter_11_3 * 19 + iter_11_4)

			var_11_2.colorId = iter_11_3 * 19 + iter_11_4

			if var_11_2.colorId == arg_11_0.head then
				var_0_12 = var_11_2

				var_11_2:setChecked(true)
				var_0_12:setBorderWidth(1)
				var_0_12:setBorderColor("white")
			end

			var_0_3:addWidget(var_11_2)
		end
	end

	var_0_6:setEnabled(arg_11_5)

	var_0_3.onSelectionChange = onColorCheckChange
	var_0_1 = UIRadioGroup.create()

	var_0_1:addWidget(var_0_0.appearance.presetCheck)
	var_0_1:addWidget(var_0_0.appearance.outfitCheck)
	var_0_1:addWidget(var_0_0.appearance.mountCheck)
	var_0_1:addWidget(var_0_0.appearance.familiarCheck)
	var_0_1:addWidget(var_0_0.appearance.auraCheck)

	local var_11_4 = getOutfitData(arg_11_0.type)

	var_0_21 = var_0_18

	local var_11_5 = "defaultCategories"

	if var_11_4 then
		var_0_21 = var_11_4[5] or var_0_18

		if var_0_21 == var_0_18 then
			var_11_5 = "defaultCategories"
		elseif var_0_21 == var_0_19 then
			var_11_5 = "customCategories"
		elseif var_0_21 == var_0_20 then
			var_11_5 = "battlepassCategories"
		end
	end

	var_0_1.onSelectionChange = onAppearanceChange

	var_0_1:selectWidget(var_0_0.appearance.outfitCheck)

	var_0_2 = UIRadioGroup.create()

	var_0_2:addWidget(var_0_0.appearance.panelbar.HeadButton)
	var_0_2:addWidget(var_0_0.appearance.panelbar.PrimaryButton)
	var_0_2:addWidget(var_0_0.appearance.panelbar.SecondaryButton)
	var_0_2:addWidget(var_0_0.appearance.panelbar.DetailButton)

	var_0_2.onSelectionChange = onColorModeChange

	var_0_2:selectWidget(var_0_0.appearance.panelbar.HeadButton)
	updatePreview()
	updateAppearanceTexts(arg_11_0)
	setMenuCheck(var_11_5)

	if not table.empty(var_0_24.auras) and arg_11_0.auraId == 0 then
		local var_11_6 = var_0_24.auras[1]

		arg_11_0.aura = var_11_6[3]
		arg_11_0.auraCategory = var_11_6[2]
		arg_11_0.auraId = var_11_6[1]

		updateAppearanceText("aura", var_11_6[4])
	end
end

function destroy()
	if var_0_0 then
		g_client.setInputLockWidget()
		var_0_0:destroy()

		var_0_0 = nil
		var_0_4 = nil
		var_0_5 = nil
		var_0_6 = nil
		var_0_7 = nil
		var_0_16 = nil
		var_0_8 = nil
		var_0_12 = nil

		var_0_1:destroy()

		var_0_1 = nil

		var_0_2:destroy()

		var_0_2 = nil

		var_0_3:destroy()

		var_0_3 = nil
		var_0_24 = {
			currentOutfit = {},
			outfits = {},
			mounts = {},
			auras = {}
		}

		saveSettings()

		settings = {}
	end
end

function configureAddons(arg_13_0)
	local var_13_0 = arg_13_0 == 1 or arg_13_0 == 3
	local var_13_1 = arg_13_0 == 2 or arg_13_0 == 3

	var_0_0.configure.addon1.addon1Check:setEnabled(var_13_0)
	var_0_0.configure.addon2.addon2Check:setEnabled(var_13_1)

	var_0_0.configure.addon1.addon1Check.onCheckChange = nil
	var_0_0.configure.addon2.addon2Check.onCheckChange = nil

	var_0_0.configure.addon1.addon1Check:setChecked(false)
	var_0_0.configure.addon2.addon2Check:setChecked(false)

	if var_0_22.addons == 3 then
		var_0_0.configure.addon1.addon1Check:setChecked(true)
		var_0_0.configure.addon2.addon2Check:setChecked(true)
	elseif var_0_22.addons == 2 then
		var_0_0.configure.addon1.addon1Check:setChecked(false)
		var_0_0.configure.addon2.addon2Check:setChecked(true)
	elseif var_0_22.addons == 1 then
		var_0_0.configure.addon1.addon1Check:setChecked(true)
		var_0_0.configure.addon2.addon2Check:setChecked(false)
	end

	var_0_0.configure.addon1.addon1Check.onCheckChange = onAddonChange
	var_0_0.configure.addon2.addon2Check.onCheckChange = onAddonChange
end

function newPreset()
	local var_14_0 = var_0_17.customiseCharacterPresets

	var_14_0[#var_14_0 + 1] = {
		name = "Preset",
		mount = {
			color = {
				detail = var_0_22.mountFeet,
				head = var_0_22.mountHead,
				legs = var_0_22.mountLegs,
				torso = var_0_22.mountBody
			},
			id = var_0_0.configure.mount.mountCheck:isChecked() and var_0_22.mount or 0
		},
		outfit = {
			color = {
				detail = var_0_22.feet,
				head = var_0_22.head,
				legs = var_0_22.legs,
				torso = var_0_22.body
			},
			id = var_0_22.type,
			firstAddOn = var_0_0.configure.addon1.addon1Check:isChecked(),
			secondAddOn = var_0_0.configure.addon2.addon2Check:isChecked()
		},
		summon = {
			id = var_0_16:isChecked() and var_0_22.familiar or 0
		}
	}

	showPresets()
end

function deletePreset()
	if not var_0_14 then
		return
	end

	local var_15_0 = var_0_14:getActionId()

	table.remove(var_0_17.customiseCharacterPresets, var_15_0)
	var_0_0.presetBar.renameButton:setEnabled(false)
	var_0_0.presetBar.saveButton:setEnabled(false)
	var_0_0.presetBar.deleteButton:setEnabled(false)
	var_0_0.okButton:setEnabled(true)
	var_0_14:setBorderColor("alpha")
	var_0_14:setBorderWidth("0")
	updateAppearanceText("preset", "None")

	var_0_14 = nil

	showPresets()
end

function renamePreset()
	if not var_0_14 then
		return
	end

	var_0_0:hide()

	var_0_15 = g_ui.loadUI("renamePreset", g_ui.getRootWidget())

	var_0_15:setText("Rename Preset")
	var_0_15.contentPanel.text:setVisible(false)
	var_0_15.contentPanel.target:setText(var_0_14.name:getText())

	function var_0_15.contentPanel.okButton.onClick()
		local var_17_0 = var_0_15.contentPanel.target:getText()

		if #var_17_0 == 0 then
			var_17_0 = "Preset"
		end

		updateAppearanceText("preset", var_17_0)
		var_0_14.name:setText(var_17_0)

		var_0_17.customiseCharacterPresets[var_0_14:getActionId()].name = var_17_0

		var_0_15:destroy()
		var_0_0:show()
	end

	function var_0_15.contentPanel.cancelButton.onClick()
		var_0_15:destroy()
		var_0_0:show()
	end
end

function setMenuCheck(arg_19_0)
	local var_19_0 = var_0_0.outfitOptionsTabBar

	var_19_0.defaultCategories:setChecked(arg_19_0 == "defaultCategories")
	var_19_0.customCategories:setChecked(arg_19_0 == "customCategories")
	var_19_0.battlepassCategories:setChecked(arg_19_0 == "battlepassCategories")
end

function loadMenu(arg_20_0)
	setMenuCheck(arg_20_0)

	if arg_20_0 == "defaultCategories" then
		var_0_21 = var_0_18
	elseif arg_20_0 == "customCategories" then
		var_0_21 = var_0_19
	elseif arg_20_0 == "battlepassCategories" then
		var_0_21 = var_0_20
	end

	if var_0_0.appearance.outfitCheck:isChecked() then
		showOutfits()
	elseif var_0_0.appearance.mountCheck:isChecked() then
		showMounts()
	end
end

function onAppearanceChange(arg_21_0, arg_21_1)
	local var_21_0 = arg_21_1:getId()

	var_0_0.filter_outfits.onlyCheck:setChecked(false)

	if var_21_0 == "presetCheck" then
		showPresets()
	elseif var_21_0 == "outfitCheck" then
		showOutfits()
	elseif var_21_0 == "mountCheck" then
		showMounts()
	elseif var_21_0 == "familiarCheck" then
		showFamiliars()
	elseif var_21_0 == "auraCheck" then
		showAuras()
	end
end

function onHidePresetWindow()
	var_0_0.presetBar.renameButton:setEnabled(false)
	var_0_0.presetBar.saveButton:setEnabled(false)
	var_0_0.presetBar.deleteButton:setEnabled(false)
	var_0_0.appearance.grayHover:setVisible(false)
	var_0_0.presetBar:setVisible(false)
	var_0_0.presetList.selectionList:destroyChildren()
	var_0_0.presetList:setVisible(false)
	var_0_0.filter_outfits:setVisible(true)
	var_0_0.ScrollBar:setVisible(true)
	var_0_0.okButton:setEnabled(true)
end

function configurePresetAddons(arg_23_0)
	local var_23_0

	for iter_23_0, iter_23_1 in pairs(var_0_24.outfits) do
		if iter_23_1[1] == arg_23_0.type then
			var_23_0 = iter_23_1

			break
		end
	end

	if not var_23_0 then
		var_0_0.configure.addon1.addon1Check:setEnabled(false)
		var_0_0.configure.addon2.addon2Check:setEnabled(false)
		var_0_0.configure.addon1.addon1Check:setChecked(false)
		var_0_0.configure.addon2.addon2Check:setChecked(false)

		return
	end

	local var_23_1 = var_23_0[3] == 1 or var_23_0[3] == 3
	local var_23_2 = var_23_0[3] == 2 or var_23_0[3] == 3

	var_0_0.configure.addon1.addon1Check:setEnabled(var_23_1)
	var_0_0.configure.addon2.addon2Check:setEnabled(var_23_2)

	if arg_23_0.addons == 3 then
		var_0_0.configure.addon1.addon1Check:setChecked(true)
		var_0_0.configure.addon2.addon2Check:setChecked(true)
	elseif arg_23_0.addons == 2 then
		var_0_0.configure.addon1.addon1Check:setChecked(false)
		var_0_0.configure.addon2.addon2Check:setChecked(true)
	elseif arg_23_0.addons == 1 then
		var_0_0.configure.addon1.addon1Check:setChecked(true)
		var_0_0.configure.addon2.addon2Check:setChecked(false)
	end
end

function showPresets()
	var_0_0.ScrollBar.selectionList:destroyChildren()
	var_0_0.ScrollBar:setVisible(false)
	var_0_0.presetList.selectionList:destroyChildren()
	var_0_0.presetList:setVisible(true)
	var_0_0.filter_outfits:setVisible(false)
	var_0_0.presetBar:setVisible(true)

	local var_24_0 = var_0_17.customiseCharacterPresets

	for iter_24_0, iter_24_1 in pairs(var_24_0) do
		local var_24_1 = g_ui.createWidget("PresetButton", var_0_0.presetList.selectionList)

		var_24_1:setActionId(iter_24_0)
		var_24_1.outfit:setOutfit(getPresetOutfit(iter_24_1))
		var_24_1.name:setText(iter_24_1.name)

		if iter_24_1.summon.id > 0 then
			var_24_1.outfit:setMarginRight(32)
			var_24_1.familiar:setOutfit({
				type = iter_24_1.summon.id
			})
			var_24_1.familiar:setVisible(true)
		end

		local var_24_2 = getStoreMount(var_24_1.outfit:getOutfit().mount)
		local var_24_3 = getStoreOutfit(var_24_1.outfit:getOutfit().type)

		if var_24_2 > 0 or var_24_3 > 0 then
			var_24_1:setImageSource("/images/ui/big-dark-button")
			var_24_1.info:setVisible(true)
		end

		var_24_1.onClick = onPresetSelect
	end

	var_0_0.presetList.selectionList:focusChild(nil)
end

function showOutfits(arg_25_0)
	onHidePresetWindow()

	var_0_0.ScrollBar.selectionList.onChildFocusChange = nil

	var_0_0.ScrollBar.selectionList:destroyChildren()
	var_0_0.filter_outfits.onlyCheck:setEnabled(true)

	local var_25_0 = var_0_0.filter_outfits.onlyCheck:isChecked()
	local var_25_1 = {}
	local var_25_2 = {}

	for iter_25_0, iter_25_1 in pairs(var_0_24.outfits) do
		if (iter_25_1[5] or var_0_18) ~= var_0_21 then
			-- block empty
		elseif iter_25_1[4] == 0 then
			table.insert(var_25_1, iter_25_1)
		else
			table.insert(var_25_2, iter_25_1)
		end
	end

	if not var_25_0 then
		for iter_25_2, iter_25_3 in ipairs(var_25_2) do
			table.insert(var_25_1, iter_25_3)
		end
	end

	local var_25_3

	for iter_25_4, iter_25_5 in ipairs(var_25_1) do
		if arg_25_0 and not matchText(arg_25_0, iter_25_5[2]) then
			-- block empty
		else
			local var_25_4 = g_ui.createWidget("OutfitSelectionButton", var_0_0.ScrollBar.selectionList)

			var_25_4:setId(iter_25_5[1])

			local var_25_5 = table.copy(var_0_10:getOutfit())

			var_25_5.type = iter_25_5[1]
			var_25_5.addons = iter_25_5[3]
			var_25_5.mount = 0

			var_25_4.outfit:setOutfit(var_25_5)
			var_25_4.outfit:setForceCenter(true)
			var_25_4.name:setText(iter_25_5[2])

			if iter_25_5[6] and iter_25_5[6] ~= 0 then
				local var_25_6 = {
					"fire",
					"earth",
					"energy",
					"ice",
					"holy",
					"death"
				}

				setOutfitElement(var_25_4, var_25_6[iter_25_5[6]])
			end

			local var_25_7 = iter_25_5[4]

			if var_25_7 > 0 then
				var_25_4:setImageSource("/images/ui/large_blue_button")
				var_25_4:setActionId(var_25_7)
			end

			if var_0_22.type == iter_25_5[1] then
				var_25_3 = iter_25_5[1]

				configureAddons(iter_25_5[3])
			end
		end
	end

	if var_25_3 then
		local var_25_8 = var_0_0.ScrollBar.selectionList[var_25_3]

		var_25_8:focus()
		var_0_0.ScrollBar.selectionList:ensureChildVisible(var_25_8, {
			y = 196,
			x = 0
		})
	end

	var_0_0.appearance.grayHover:setVisible(false)

	var_0_0.ScrollBar.selectionList.onChildFocusChange = onOutfitSelect

	var_0_0.ScrollBar.selectionList:show()
end

function showMounts(arg_26_0)
	onHidePresetWindow()

	var_0_0.ScrollBar.selectionList.onChildFocusChange = nil

	var_0_0.ScrollBar.selectionList:destroyChildren()
	var_0_0.filter_outfits.onlyCheck:setEnabled(true)

	local var_26_0 = var_0_0.filter_outfits.onlyCheck:isChecked()
	local var_26_1 = {}
	local var_26_2 = {}

	for iter_26_0, iter_26_1 in pairs(var_0_24.mounts) do
		if (iter_26_1[4] or var_0_18) ~= var_0_21 then
			-- block empty
		elseif iter_26_1[3] == 0 then
			table.insert(var_26_1, iter_26_1)
		else
			table.insert(var_26_2, iter_26_1)
		end
	end

	if not var_26_0 then
		for iter_26_2, iter_26_3 in ipairs(var_26_2) do
			table.insert(var_26_1, iter_26_3)
		end
	end

	local var_26_3

	for iter_26_4, iter_26_5 in ipairs(var_26_1) do
		if arg_26_0 and not matchText(arg_26_0, iter_26_5[2]) then
			-- block empty
		else
			local var_26_4 = g_ui.createWidget("OutfitSelectionButton", var_0_0.ScrollBar.selectionList)

			var_26_4:setId(iter_26_5[1])

			-- o RubinOT desligava o center para criatura larga (>2) por causa do
			-- renderizador deles; no nosso o center e' que poe o conteudo no meio
			-- da caixa (Creature::draw), inclusive no canvas 128 da Frozen Vulpes.
			-- setFit escala pelo conteudo: nas criaturas oficiais (canvas <= 64)
			-- degenera no comportamento antigo (escala trava em 1); no canvas 128
			-- amplia ate encher a caixa como as demais
			var_26_4.outfit:setOutfit({
				type = iter_26_5[1]
			})
			var_26_4.outfit:setForceCenter(true)
			var_26_4.outfit:setFit(true)
			var_26_4.name:setText(iter_26_5[2])

			if var_26_4.name:isTextWrap() then
				var_26_4.outfit:setMarginBottom(18)
			end

			local var_26_7 = iter_26_5[3]

			if var_26_7 > 0 then
				var_26_4:setImageSource("/images/ui/large_blue_button")
				var_26_4:setActionId(var_26_7)
			end

			if var_0_22.mount == iter_26_5[1] then
				var_26_3 = iter_26_5[1]

				if not var_26_4.outfit:isColoredMount() then
					var_0_0.appearance.grayHover:setVisible(true)
				end
			end
		end
	end

	if #var_0_24.mounts == 1 then
		var_0_0.ScrollBar.selectionList:focusChild(nil)
	end

	if var_26_3 ~= nil then
		local var_26_8 = var_0_0.ScrollBar.selectionList[var_26_3]

		var_26_8:focus()
		var_0_0.ScrollBar.selectionList:ensureChildVisible(var_26_8, {
			y = 196,
			x = 0
		})
	end

	var_0_0.ScrollBar.selectionList.onChildFocusChange = onMountSelect

	var_0_0.ScrollBar.selectionList:show()
end

function showFamiliars()
	onHidePresetWindow()

	var_0_0.ScrollBar.selectionList.onChildFocusChange = nil

	var_0_0.ScrollBar.selectionList:destroyChildren()
	var_0_0.filter_outfits.onlyCheck:setEnabled(false)

	local var_27_0

	for iter_27_0, iter_27_1 in ipairs(var_0_24.familiars) do
		local var_27_1 = g_ui.createWidget("OutfitSelectionButton", var_0_0.ScrollBar.selectionList)

		var_27_1:setId(iter_27_1[1])
		var_27_1.outfit:setOutfit({
			type = iter_27_1[1]
		})
		var_27_1.name:setText(iter_27_1[2])

		if var_0_22.familiar == iter_27_1[1] then
			var_27_0 = iter_27_1[1]
		end
	end

	if #var_0_24.familiars == 1 then
		var_0_0.ScrollBar.selectionList:focusChild(nil)
	end

	if var_27_0 ~= nil then
		local var_27_2 = var_0_0.ScrollBar.selectionList[var_27_0]

		var_27_2:focus()
		var_0_0.ScrollBar.selectionList:ensureChildVisible(var_27_2, {
			y = 196,
			x = 0
		})
	end

	var_0_0.appearance.grayHover:setVisible(true)

	var_0_0.ScrollBar.selectionList.onChildFocusChange = onFamiliarSelect

	var_0_0.ScrollBar.selectionList:show()
end

function showAuras()
	onHidePresetWindow()

	var_0_0.ScrollBar.selectionList.onChildFocusChange = nil

	var_0_0.ScrollBar.selectionList:destroyChildren()
	var_0_0.filter_outfits.onlyCheck:setEnabled(false)

	local var_28_0

	for iter_28_0, iter_28_1 in ipairs(var_0_24.auras) do
		local var_28_1 = g_ui.createWidget("OutfitSelectionButton", var_0_0.ScrollBar.selectionList)

		var_28_1:setId(iter_28_1[1])

		var_28_1.aura = iter_28_1[3]
		var_28_1.auraCategory = iter_28_1[2]

		local var_28_2 = table.copy(var_0_10:getOutfit())

		var_28_2.aura = iter_28_1[3]
		var_28_2.auraCategory = iter_28_1[2]

		var_28_1.outfit:setOutfit(var_28_2)
		var_28_1.outfit:setAnimate(true)
		var_28_1.name:setText(iter_28_1[4])

		if var_0_22.aura == iter_28_1[3] then
			var_28_0 = iter_28_1[1]
		end
	end

	if #var_0_24.auras == 1 then
		var_0_0.ScrollBar.selectionList:focusChild(nil)
	end

	var_0_0.appearance.grayHover:setVisible(true)

	var_0_0.ScrollBar.selectionList.onChildFocusChange = onAuraSelect

	var_0_0.ScrollBar.selectionList:show()

	if var_28_0 ~= nil then
		local var_28_3 = var_0_0.ScrollBar.selectionList[var_28_0]

		var_28_3:focus()
		var_0_0.ScrollBar.selectionList:ensureChildVisible(var_28_3, {
			y = 196,
			x = 0
		})
	elseif not table.empty(var_0_24.auras) and var_0_22.aura == 0 then
		updateAppearanceText("aura", var_0_24.auras[1][4])
		var_0_0.ScrollBar.selectionList:focusChild(var_0_0.ScrollBar.selectionList:getFirstChild())
	end
end

function onPresetSelect(arg_29_0)
	if not arg_29_0 then
		return true
	end

	if arg_29_0 == var_0_14 then
		return true
	end

	if var_0_14 then
		var_0_14:setBorderColor("alpha")
		var_0_14:setBorderWidth("0")
	end

	var_0_14 = arg_29_0

	var_0_14:setBorderColor("white")
	var_0_14:setBorderWidth("1")

	var_0_22 = table.copy(arg_29_0.outfit:getOutfit())

	if var_0_22.mount > 0 then
		var_0_7:setChecked(true)
	else
		var_0_7:setChecked(false)
	end

	if var_0_22.familiar > 0 then
		var_0_16:setChecked(true)
		var_0_11:setOutfit({
			type = var_0_22.familiar
		})
	else
		var_0_16:setChecked(false)
	end

	if var_0_22.aura > 0 then
		var_0_8:setChecked(true)
		var_0_11:setOutfit({
			type = var_0_22.aura
		})
	else
		var_0_8:setChecked(false)
	end

	configurePresetAddons(var_0_22)

	local var_29_0 = getStoreMount(var_0_22.mount)

	if var_29_0 > 0 then
		var_0_0.appearance.mount:setImageSource("/images/ui/hlarge-blue-button")
		var_0_0.appearance.mount.purse:setVisible(true)

		function var_0_0.appearance.mount.onClick()
			var_0_0:hide()
			g_game.openStore()
			g_game.requestStoreOffers(4, "", var_29_0)
		end
	else
		var_0_0.appearance.mount:setImageSource("/images/ui/pressed-large-button")
		var_0_0.appearance.mount.purse:setVisible(false)

		var_0_0.appearance.mount.onClick = nil
	end

	local var_29_1 = getStoreOutfit(var_0_22.type)

	if var_29_1 > 0 then
		var_0_0.appearance.outfit:setImageSource("/images/ui/hlarge-blue-button")
		var_0_0.appearance.outfit.purse:setVisible(true)

		function var_0_0.appearance.outfit.onClick()
			var_0_0:hide()
			g_game.openStore()
			g_game.requestStoreOffers(4, "", var_29_1)
		end
	else
		var_0_0.appearance.outfit:setImageSource("/images/ui/pressed-large-button")
		var_0_0.appearance.outfit.purse:setVisible(false)

		var_0_0.appearance.outfit.onClick = nil
	end

	var_0_0.okButton:setEnabled(true)

	if var_29_0 > 0 or var_29_1 > 0 then
		var_0_0.okButton:setEnabled(false)
	end

	var_0_0.presetBar.renameButton:setEnabled(true)
	var_0_0.presetBar.saveButton:setEnabled(true)
	var_0_0.presetBar.deleteButton:setEnabled(true)
	var_0_0.appearance.grayHover:setVisible(true)
	updatePreview()
	updateAppearanceTexts(var_0_22)
	updateAppearanceText("preset", arg_29_0.name:getText())
end

function onOutfitSelect(arg_32_0, arg_32_1, arg_32_2, arg_32_3)
	if arg_32_1 then
		local var_32_0 = tonumber(arg_32_1:getId())
		local var_32_1 = arg_32_1.outfit:getOutfit()

		var_0_22.type = var_32_1.type
		var_0_22.addons = var_32_1.addons

		var_0_6:setChecked(true)
		configureAddons(var_32_1.addons)
		updatePreview()
		updateAppearanceText("outfit", arg_32_1.name:getText())
		var_0_0.ScrollBar.selectionList:ensureChildVisible(arg_32_1, {
			y = 2,
			x = 0
		})

		if arg_32_1:getActionId() > 0 then
			var_0_0.appearance.outfit:setImageSource("/images/ui/hlarge-blue-button")
			var_0_0.appearance.outfit.purse:setVisible(true)

			function var_0_0.appearance.outfit.onClick()
				var_0_0:hide()
				g_game.openStore()
				g_game.requestStoreOffers(4, "", arg_32_1:getActionId())
			end

			var_0_0.okButton:setEnabled(false)
		else
			var_0_0.appearance.outfit:setImageSource("/images/ui/pressed-large-button")
			var_0_0.appearance.outfit.purse:setVisible(false)

			var_0_0.appearance.outfit.onClick = nil

			var_0_0.okButton:setEnabled(true)
		end
	end

	var_0_0.appearance.grayHover:setVisible(false)
end

function onMountSelect(arg_34_0, arg_34_1, arg_34_2, arg_34_3)
	if arg_34_1 then
		local var_34_0 = tonumber(arg_34_1:getId())

		var_0_22.mount = var_34_0

		var_0_6:setChecked(true)
		var_0_7:setEnabled(true)

		if var_0_7:isChecked() then
			updatePreview()
		end

		updateAppearanceText("mount", arg_34_1.name:getText())
		var_0_0.ScrollBar.selectionList:ensureChildVisible(arg_34_1, {
			y = 2,
			x = 0
		})

		if arg_34_1:getActionId() > 0 then
			var_0_0.appearance.mount:setImageSource("/images/ui/hlarge-blue-button")
			var_0_0.appearance.mount.purse:setVisible(true)

			function var_0_0.appearance.mount.onClick()
				var_0_0:hide()
				g_game.openStore()
				g_game.requestStoreOffers(4, "", arg_34_1:getActionId())
			end

			var_0_0.okButton:setEnabled(false)
		else
			var_0_0.appearance.mount:setImageSource("/images/ui/pressed-large-button")
			var_0_0.appearance.mount.purse:setVisible(false)

			var_0_0.appearance.mount.onClick = nil

			var_0_0.okButton:setEnabled(true)
		end

		var_0_0.appearance.grayHover:setVisible(false)

		if not arg_34_1.outfit:isColoredMount() then
			var_0_0.appearance.grayHover:setVisible(true)
		end
	end
end

function onFamiliarSelect(arg_36_0, arg_36_1, arg_36_2, arg_36_3)
	if arg_36_1 then
		local var_36_0 = tonumber(arg_36_1:getId())

		var_0_22.familiar = var_36_0
		var_0_23.type = var_36_0

		if var_0_16:isChecked() then
			updatePreview()
		end

		updateAppearanceText("familiar", arg_36_1.name:getText())
	end
end

function onAuraSelect(arg_37_0, arg_37_1, arg_37_2, arg_37_3)
	if arg_37_1 then
		var_0_22.aura = arg_37_1.aura
		var_0_22.auraCategory = arg_37_1.auraCategory
		var_0_22.auraId = tonumber(arg_37_1:getId())

		if var_0_8:isChecked() then
			updatePreview()
		end

		updateAppearanceText("aura", arg_37_1.name:getText())
	end
end

function updateAppearanceText(arg_38_0, arg_38_1)
	if arg_38_0 == "preset" and arg_38_1 == "None" or type(arg_38_1) == number then
		arg_38_1 = "No Preset"
	end

	;(var_0_0.appearance:recursiveGetChildById(arg_38_0).name or var_0_0.appearance:recursiveGetChildById(arg_38_0)):setText(arg_38_1)
end

function updateAppearanceTexts(arg_39_0)
	for iter_39_0, iter_39_1 in pairs(arg_39_0) do
		local var_39_0 = iter_39_0
		local var_39_1 = iter_39_0
		local var_39_2

		if iter_39_0 == "type" then
			var_39_0 = "outfits"
			var_39_2 = "outfit"
		else
			var_39_0 = iter_39_0 .. "s"
			var_39_2 = iter_39_0
		end

		local var_39_3 = var_0_24[var_39_0]

		if var_39_3 then
			for iter_39_2, iter_39_3 in ipairs(var_39_3) do
				if arg_39_0[iter_39_0] == iter_39_3[1] or arg_39_0[iter_39_0] == iter_39_3[2] then
					updateAppearanceText(var_39_2, iter_39_3[2])
				elseif iter_39_3[4] and not tonumber(iter_39_3[4]) then
					updateAppearanceText(var_39_2, iter_39_3[4])
				elseif var_39_2 == "aura" and arg_39_0[iter_39_0] ~= 0 then
					updateAppearanceText(var_39_2, iter_39_3[4])
				end
			end
		end
	end
end

function onAddonChange(arg_40_0, arg_40_1)
	local var_40_0 = arg_40_0:getParent():getId()
	local var_40_1 = var_0_22.addons

	if var_40_0 == "addon1" then
		var_40_1 = arg_40_1 and var_40_1 + 1 or var_40_1 - 1
	elseif var_40_0 == "addon2" then
		var_40_1 = arg_40_1 and var_40_1 + 2 or var_40_1 - 2
	end

	var_0_22.addons = var_40_1

	updatePreview()
end

function onRandomMountChange(arg_41_0, arg_41_1)
	var_0_13 = arg_41_1
end

function onColorModeChange(arg_42_0, arg_42_1)
	local var_42_0 = arg_42_1:getId()

	if var_42_0 == "HeadButton" then
		arg_42_1:getParent():setImageClip("0 0 253 18")

		if var_0_1:getSelectedWidget() == var_0_0.appearance.mountCheck then
			var_0_3:selectWidget(var_0_0.appearance.panelcolor["colorBox" .. var_0_22.mountHead])
		else
			var_0_3:selectWidget(var_0_0.appearance.panelcolor["colorBox" .. var_0_22.head])
		end
	elseif var_42_0 == "PrimaryButton" then
		arg_42_1:getParent():setImageClip("0 18 253 18")

		if var_0_1:getSelectedWidget() == var_0_0.appearance.mountCheck then
			var_0_3:selectWidget(var_0_0.appearance.panelcolor["colorBox" .. var_0_22.mountBody])
		else
			var_0_3:selectWidget(var_0_0.appearance.panelcolor["colorBox" .. var_0_22.body])
		end
	elseif var_42_0 == "SecondaryButton" then
		arg_42_1:getParent():setImageClip("0 36 253 18")

		if var_0_1:getSelectedWidget() == var_0_0.appearance.mountCheck then
			var_0_3:selectWidget(var_0_0.appearance.panelcolor["colorBox" .. var_0_22.mountLegs])
		else
			var_0_3:selectWidget(var_0_0.appearance.panelcolor["colorBox" .. var_0_22.legs])
		end
	elseif var_42_0 == "DetailButton" then
		arg_42_1:getParent():setImageClip("0 54 253 18")

		if var_0_1:getSelectedWidget() == var_0_0.appearance.mountCheck then
			var_0_3:selectWidget(var_0_0.appearance.panelcolor["colorBox" .. var_0_22.mountFeet])
		else
			var_0_3:selectWidget(var_0_0.appearance.panelcolor["colorBox" .. var_0_22.feet])
		end
	end
end

function onColorCheckChange(arg_43_0, arg_43_1)
	local var_43_0 = arg_43_1.colorId

	if var_0_12 then
		var_0_12:setBorderWidth(0)
		var_0_12:setBorderColor("alpha")
		var_0_12:setChecked(false)
	end

	arg_43_1:setBorderWidth(1)
	arg_43_1:setBorderColor("white")

	var_0_12 = arg_43_1

	local var_43_1 = var_0_2:getSelectedWidget():getId()

	if var_43_1 == "HeadButton" then
		if var_0_1:getSelectedWidget() == var_0_0.appearance.mountCheck then
			var_0_22.mountHead = var_43_0
		else
			var_0_22.head = var_43_0
		end
	elseif var_43_1 == "PrimaryButton" then
		if var_0_1:getSelectedWidget() == var_0_0.appearance.mountCheck then
			var_0_22.mountBody = var_43_0
		else
			var_0_22.body = var_43_0
		end
	elseif var_43_1 == "SecondaryButton" then
		if var_0_1:getSelectedWidget() == var_0_0.appearance.mountCheck then
			var_0_22.mountLegs = var_43_0
		else
			var_0_22.legs = var_43_0
		end
	elseif var_43_1 == "DetailButton" then
		if var_0_1:getSelectedWidget() == var_0_0.appearance.mountCheck then
			var_0_22.mountFeet = var_43_0
		else
			var_0_22.feet = var_43_0
		end
	end

	updatePreview()

	if var_0_1:getSelectedWidget() == var_0_0.appearance.outfitCheck then
		showOutfits()
	elseif var_0_1:getSelectedWidget() == var_0_0.appearance.mountCheck then
		showMounts()
	end
end

function updatePreview(arg_44_0)
	local var_44_0 = var_0_10 and var_0_10:getDirection() or 0
	local var_44_1 = var_0_22 and table.copy(var_0_22) or {}
	local var_44_2 = var_0_23 and table.copy(var_0_23) or {}

	if var_0_10 then
		var_0_10:show()
	end

	if var_0_9 then
		var_0_9:setEnabled(not table.empty(var_0_24.auras))
	end

	if var_0_7 and not var_0_7:isChecked() then
		var_44_1.mount = 0
	elseif var_0_7 and var_0_7:isChecked() and var_0_9 then
		var_0_9:setEnabled(false)
	end

	if var_0_16 and var_0_16:isChecked() == false then
		var_44_2.type = 0
		var_44_2.familiar = 0
	elseif var_0_22 then
		local var_44_3 = {
			type = var_0_22.familiar
		}

		if var_0_11 then
			var_0_11:setOutfit(var_44_3)
		end
	end

	if var_0_8 and var_0_8:isChecked() then
		var_44_1.aura = var_0_22.aura
		var_44_1.auraCategory = var_0_22.auraCategory
		var_44_1.auraId = var_0_22.auraId

		if var_0_10 then
			var_0_10:setIdleAnimate(true)
			var_0_10:setAnimate(false)
		end

		if var_0_7 and var_0_7:isChecked() then
			var_0_7:setChecked(false)
		end
	else
		var_44_1.aura = 0
		var_44_1.auraCategory = 0
		var_44_1.auraId = 0
	end

	if arg_44_0 and var_0_10 then
		local var_44_4 = table.copy(var_44_1)

		var_44_4.type = var_44_4.mount
		var_44_4.mount = 0

		var_0_10:setOutfit(var_44_4)
	elseif var_0_10 then
		var_0_10:setOutfit(var_44_1)
	end

	if var_0_10 then
		var_0_10:setDirection(var_44_0)
	end

	if var_0_4 and var_0_10 then
		var_0_10:setAnimate(var_0_4:isChecked())
		var_0_10:setIdleAnimate(not var_0_4:isChecked())
		var_0_10:setStaticWalking(var_0_4:isChecked())
	end

	if var_0_8 and var_0_8:isChecked() and var_0_10 then
		var_0_10:setAnimate(true)
	end
end

function rotate(arg_45_0)
	local var_45_0 = var_0_10:getDirection() + arg_45_0

	if var_45_0 < Directions.North then
		var_45_0 = Directions.West
	elseif var_45_0 > Directions.West then
		var_45_0 = Directions.North
	end

	var_0_10:setDirection(var_45_0)

	if var_0_11:isVisible() then
		var_0_11:setDirection(var_45_0)
	end
end

function onFilterSearch(arg_46_0)
	if var_0_0.appearance.outfitCheck:isChecked() then
		showOutfits(arg_46_0:getText())
	elseif var_0_0.appearance.mountCheck:isChecked() then
		showMounts(arg_46_0:getText())
	end
end

function onClearFilterSearch(arg_47_0)
	var_0_0.filter_outfits.searchfilter:clearText()

	if var_0_0.appearance.outfitCheck:isChecked() then
		showOutfits()
	elseif var_0_0.appearance.mountCheck:isChecked() then
		showMounts()
	end
end

function saveSettings()
	local var_48_0 = g_game.getLocalPlayer()
	local var_48_1 = "/characterdata/" .. var_48_0:getId() .. "/outfitdialog.json"
	local var_48_2, var_48_3 = pcall(function()
		return json.encode(var_0_17, 2)
	end)

	if not var_48_2 then
		return onError("Error while saving outfits profile settings. Data won't be saved. Details: " .. var_48_3)
	end

	if var_48_3:len() > 104857600 then
		return onError("Something went wrong, file is above 100MB, won't be saved")
	end

	g_resources.writeFileContents(var_48_1, var_48_3)
end

function loadSettings()
	local var_50_0 = g_game.getLocalPlayer()
	local var_50_1 = "/characterdata/" .. var_50_0:getId() .. "/outfitdialog.json"

	if g_resources.fileExists(var_50_1) then
		local var_50_2, var_50_3 = pcall(function()
			return json.decode(g_resources.readFileContents(var_50_1))
		end)

		if not var_50_2 then
			return false
		end

		var_0_17 = var_50_3

		return true
	else
		loadDefaultSettings()
	end
end

function loadDefaultSettings()
	var_0_17 = {
		configureShowOffSocketPresets = {},
		customiseCharacterPresets = {}
	}
end

function getPresetOutfit(arg_53_0)
	local var_53_0 = arg_53_0.outfit.firstAddOn
	local var_53_1 = arg_53_0.outfit.secondAddOn
	local var_53_2 = 0

	if var_53_0 and var_53_1 then
		var_53_2 = 3
	elseif var_53_0 and not var_53_1 then
		var_53_2 = 1
	elseif not var_53_0 and var_53_1 then
		var_53_2 = 2
	end

	return {
		type = arg_53_0.outfit.id,
		head = arg_53_0.outfit.color.head,
		body = arg_53_0.outfit.color.torso,
		legs = arg_53_0.outfit.color.legs,
		feet = arg_53_0.outfit.color.detail,
		addons = var_53_2,
		mount = arg_53_0.mount.id,
		mountBody = arg_53_0.mount.color.torso,
		mountHead = arg_53_0.mount.color.head,
		mountLegs = arg_53_0.mount.color.legs,
		mountFeet = arg_53_0.mount.color.detail,
		familiar = arg_53_0.summon.id
	}
end

function getStoreMount(arg_54_0)
	for iter_54_0, iter_54_1 in pairs(var_0_24.mounts) do
		if iter_54_1[3] ~= 0 and iter_54_1[1] == arg_54_0 then
			return iter_54_1[3]
		end
	end

	return 0
end

function getStoreOutfit(arg_55_0)
	for iter_55_0, iter_55_1 in pairs(var_0_24.outfits) do
		if iter_55_1[4] ~= 0 and iter_55_1[1] == arg_55_0 then
			return iter_55_1[4]
		end
	end

	return 0
end

function getOutfitData(arg_56_0)
	for iter_56_0, iter_56_1 in pairs(var_0_24.outfits) do
		if iter_56_1[1] == arg_56_0 then
			return iter_56_1
		end
	end

	return nil
end

function accept()
	if g_game.getFeature(GamePlayerMounts) then
		if not var_0_0.configure.mount.mountCheck:isChecked() then
			var_0_22.mount = 0
		end

		if var_0_22.mount ~= 0 then
			var_0_22.aura = var_0_24.currentOutfit.aura
			var_0_22.auraCategory = var_0_24.currentOutfit.auraCategory
			var_0_22.auraId = var_0_24.currentOutfit.auraId
		end

		if not var_0_0.configure.aura.auraCheck:isChecked() then
			var_0_22.auraId = 0
		elseif var_0_22.auraId == 0 then
			var_0_22.aura = var_0_24.currentOutfit.aura
			var_0_22.auraCategory = var_0_24.currentOutfit.auraCategory
			var_0_22.auraId = var_0_24.currentOutfit.auraId
		end
	end

	-- o cast de Outfit le a aura no campo "auras"; g_game.changeOutfit aqui so recebe o
	-- outfit (o randomizeMount nao trafega)
	var_0_22.auras = var_0_22.aura

	g_game.changeOutfit(var_0_22)
	g_client.setInputLockWidget()
	destroy()
end
