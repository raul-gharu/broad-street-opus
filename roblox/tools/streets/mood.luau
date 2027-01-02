--!nocheck
-- How each street is lit, for the pictures look.luau takes. The game's own settings are in src/shared/Mood.luau.
return {
	bullring = { view = { sun = { k = "b8c4ff", b = 1.6, at = { 24, 40, 36 } }, ambient = { k = "8890d8", b = 1.5 } } },
	digbeth = { view = { sun = { k = "b098f0", b = 1.3, at = { -20, 40, 36 } }, ambient = { k = "a088c8", b = 1.3 } } },
	erdington = { view = { sun = { k = "d8e4dc", b = 1.2, at = { 16, 44, 30 } }, ambient = { k = "b4c4bc", b = 1.5 }, fog = { k = "a4b2a8", a = 40, b = 200 } } },
	ladypool = { view = { sun = { k = "ffa8c8", b = 1.3, at = { -24, 40, 36 } }, ambient = { k = "c890c0", b = 1.4 } } },
	broad = { view = { sun = { k = "98b0ff", b = 1.3, at = { 20, 44, 34 } }, ambient = { k = "8c90d8", b = 1.5 } } },
	park = { view = { sun = { k = "ffb070", b = 2.6, at = { -40, 22, 34 } }, ambient = { k = "b8a0b0", b = 1.1 } } },
}
