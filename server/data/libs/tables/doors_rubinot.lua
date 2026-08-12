-- GERADO por tools/rubinot_doors.py — nao editar a mao.
-- Portas custom do RubinOT importadas em tools/add_rubinot_items.py.
-- O par sai do proprio dat deles: fechada tem `usable`+`unpass`, aberta
-- e o id seguinte com `usable`+`top`.
for _, porta in ipairs({
	{ closedDoor = 54454, openDoor = 54455 },  -- RubinOT 62500/62501
	{ closedDoor = 54456, openDoor = 54457 },  -- RubinOT 62506/62507
	{ closedDoor = 54678, openDoor = 54679 },  -- RubinOT 63057/63058
	{ closedDoor = 54680, openDoor = 54681 },  -- RubinOT 63059/63060
	{ closedDoor = 54683, openDoor = 54684 },  -- RubinOT 63065/63066
}) do
	table.insert(CustomDoorTable, porta)
end
