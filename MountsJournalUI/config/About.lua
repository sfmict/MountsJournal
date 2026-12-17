local addon, ns = ...
local L, util = ns.L, ns.util
local aboutConfig = CreateFrame("FRAME", "MountsJournalConfigAbout")
ns.aboutConfig = aboutConfig
aboutConfig:Hide()


aboutConfig:SetScript("OnShow", function(self)
	self:SetScript("OnShow", function(self)
		self.model:PlayAnimKit(1371)
	end)

	self.model = CreateFrame("PlayerModel", nil, self)
	self.model:SetSize(220, 220)
	self.model:SetPoint("TOPLEFT", 25, 20)
	self.model:SetDisplayInfo(55907)
	self.model:SetRotation(.4)
	self.model:PlayAnimKit(1371)

	self.model2 = CreateFrame("PlayerModel", nil, self)
	local model2 = self.model2
	model2:SetFrameLevel(self:GetFrameLevel())
	model2:SetPoint("TOPRIGHT", -3, -3)
	model2:SetPoint("BOTTOMRIGHT", -3, 3)

	local function setModel2Width()
		local width = (self:GetHeight() - 6) * .715953307393
		if width > self:GetWidth() - 6 then
			width = self:GetWidth() - 6
		end
		model2:SetWidth(width)
	end
	setModel2Width()
	ns.journal:on("JOURNAL_RESIZED.about", setModel2Width)

	model2:SetScript("OnModelLoaded", function(model2)
		model2:SetModelScale(1)
		model2:SetPosition(0, 0, 0)
		model2:RefreshCamera()
		model2:MakeCurrentCameraCustom()

		local ok, has = pcall(model2.HasAnimation, model2, 1262)
		if ok and has then
			model2:SetPosition(1.2, .26, .35)
			model2:SetFacing(-math.pi / 2.1)
			model2:SetAnimation(1262)
		else
			-- model2:SetPosition(1.2, 0, .2)
			-- model2:SetFacing(-math.pi / 7)
			-- model2:SetAnimation(732)
			model2:SetPosition(1.2, -.03, .7)
			model2:SetFacing(-math.pi / 13)
			model2:SetAnimation(97)
		end
	end)
	model2:SetDisplayInfo(121956)

	-- ADDON NAME
	local addonName = self:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
	addonName:SetPoint("TOP", 0, -48)
	addonName:SetText(ns.addon)
	local font, size, flags = addonName:GetFont()
	addonName:SetFont(font, 30, flags)

	-- AUTHOR
	local author = self:CreateFontString(nil, "ARTWORK", "GameFontNormal")
	author:SetPoint("TOPRIGHT", addonName, "BOTTOM", -2, -48)
	author:SetText(L["author"])

	local authorName = self:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
	authorName:SetPoint("LEFT", author, "RIGHT", 4, 0)
	authorName:SetText(C_AddOns.GetAddOnMetadata(addon, "Author"))

	-- VERSION
	local versionText = self:CreateFontString(nil, "ARTWORK", "GameFontNormal")
	versionText:SetPoint("TOPRIGHT", author, "BOTTOMRIGHT", 0, -8)
	versionText:SetText(GAME_VERSION_LABEL)

	local version = self:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
	version:SetPoint("LEFT", versionText, "RIGHT", 4, 0)
	version:SetText(C_AddOns.GetAddOnMetadata(addon, "Version"))
	util.setCopyBox(version)

	-- HELP TRANSLATION
	local helpText = self:CreateFontString(nil, "ARTWORK", "GameFontNormal")
	helpText:SetPoint("TOP", version, "BOTTOM", 0, -48)
	helpText:SetPoint("LEFT", 32, 0)
	helpText:SetText(L["Help with translation of %s. Thanks."]:format(ns.addon))

	local link = self:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
	link:SetPoint("TOPLEFT", helpText, "BOTTOMLEFT", 8, -4)
	link:SetText("https://www.curseforge.com/wow/addons/mountsjournal/localization")
	util.setCopyBox(link)

	-- TRANSLATORS
	local translators = self:CreateFontString(nil, "ARTWORK", "GameFontNormal")
	translators:SetPoint("TOPLEFT", helpText, "BOTTOMLEFT", 0, -70)
	translators:SetText(L["Localization Translators:"])

	local langs, last = {
		{"deDE", "SlayerEGT, EinPallux , Flammenengel92, scienetic, fredundaunted"},
		{"esES", "VirgilioEsparda"},
		{"esMX", "Pedrorco"},
		{"frFR", "idrael17, 6urvan, EinPallux, macumbafeh, Zazou, Braincell1980"},
		{"koKR", "jusuya"},
		{"ptBR", "LutzPS, Thayron147"},
		{"zhCN", "萌丶汉丶纸, LvWind, gjfleo"},
		{"zhTW", "BNS333, Bright009"},
	}

	for _, l in ipairs(langs) do
		local sl = self:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
		if last then
			sl:SetPoint("TOPRIGHT", last, "BOTTOMLEFT", -5, -10)
		else
			sl:SetPoint("TOP", translators, "BOTTOM", 0, -16)
			sl:SetPoint("RIGHT", self, "LEFT", 136, 0)
		end
		sl:SetJustifyH("RIGHT")
		sl:SetText("|cff82c5ff"..l[1]..":|r")

		local st = self:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
		st:SetPoint("LEFT", sl, "RIGHT", 5, 0)
		st:SetPoint("RIGHT", -96, 0)
		st:SetJustifyH("LEFT")
		st:SetText("|cffffff9a"..l[2].."|r")

		last = st
	end
end)