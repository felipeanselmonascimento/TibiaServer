BackButton = {}
BackButton.func = nil
BackButton.params = {}
BackButton.backupFunc = nil
BackButton.backupParams = {}

function RegisterBackButton(arg_1_0, ...)
	BackButton.func = BackButton.backupFunc
	BackButton.params = BackButton.backupParams
	BackButton.backupFunc = arg_1_0
	BackButton.backupParams = {
		...
	}

	cyclopediaWindow:recursiveGetChildById("backButton"):setVisible(true)
end

function ExecuteBackButton()
	if BackButton.func then
		BackButton.func(unpack(BackButton.params))

		BackButton.func = nil
		BackButton.params = {}

		cyclopediaWindow:recursiveGetChildById("backButton"):setVisible(false)
	end
end
