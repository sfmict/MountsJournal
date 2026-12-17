local addon, ns = ...
local L = ns.L
local type, tremove, next, strconcat, AbbreviateNumbers, issecretvalue = type, tremove, next, string.concat, AbbreviateNumbers, issecretvalue
local C_MountJournal, C_UnitAuras, UnitExists, IsInRaid, IsInGroup, IsSpellKnown, IsSpellInSpellBook, IsMounted = C_MountJournal, C_UnitAuras, UnitExists, IsInRaid, IsInGroup, C_SpellBook.IsSpellKnown, C_SpellBook.IsSpellInSpellBook, IsMounted
local events, eventsMixin, dot = {}, {}, "."


-- removing shifts indexes, so the list is replaced by a copy
-- and an event being dispatched keeps iterating its own list
local function copyList(list)
	local newList = {}
	for k, v in next, list do
		newList[k] = v
	end
	return newList
end


function eventsMixin:on(event, func)
	if type(event) ~= "string" or type(func) ~= "function" then return self end
	local event, name = dot:split(event, 2)

	local handlerList = events[event]
	if not handlerList then
		handlerList = {}
		events[event] = handlerList
	end

	local k = name or func
	if handlerList[k] then
		handlerList = copyList(handlerList)
		events[event] = handlerList
		for i = #handlerList, 1, -1 do
			if handlerList[i] == handlerList[k] then
				tremove(handlerList, i)
				break
			end
		end
	end

	local handler = function(...) func(self, ...) end
	handlerList[#handlerList + 1] = handler
	handlerList[k] = handler
	return self
end


function eventsMixin:off(event, func)
	if type(event) ~= "string" then return self end
	local event, name = dot:split(event, 2)

	local handlerList = events[event]
	if handlerList then
		if name or func then
			local k = name or func
			local handler = handlerList[k]
			if handler then
				handlerList = copyList(handlerList)
				events[event] = handlerList
				for i = #handlerList, 1, -1 do
					if handlerList[i] == handler then
						tremove(handlerList, i)
						break
					end
				end
				handlerList[k] = nil
				if #handlerList == 0 then
					events[event] = nil
				end
			end
		else
			events[event] = nil
		end
	end
	return self
end


function eventsMixin:event(event, ...)
	local handlerList = events[event]
	if handlerList then
		for i = 1, #handlerList do
			handlerList[i](...)
		end
	end
	return self
end


local util = {}
MountsJournalUtil = util
ns.util = util
util.addonName = ("%s_ADDON_"):format(addon:upper())
util.expansion = tonumber(GetBuildInfo():match("(.-)%."))
util.secureButtonNameMount = addon.."_Mount"
util.secureButtonNameSecondMount = addon.."_SecondMount"


-- 1 FLY, 2 GROUND, 3 SWIMMING
util.mountTypes = setmetatable({
	[242] = 1,
	[247] = 1,
	[402] = 1,
	[407] = {1, 3},
	[411] = 1,
	[424] = 1,
	[426] = 1,
	[430] = 1,
	[436] = {1, 3},
	[437] = 1,
	[442] = 1,
	[444] = 1,
	[445] = 1,
	[446] = 1,
	[447] = 1,
	[230] = 2,
	[241] = 2,
	[284] = 2,
	[408] = 2,
	[412] = {2, 3},
	[231] = 3,
	[232] = 3,
	[254] = 3,
}, {
	__index = function(self, key)
		if type(key) == "number" then
			self[key] = 1
			return self[key]
		end
	end
})


function util.setMixin(obj, mixin)
	for k, v in next, mixin do
		obj[k] = v
	end
	return obj
end


function util.createFromEventsMixin()
	return util.setMixin({}, eventsMixin)
end


function util.setEventsMixin(frame)
	return util.setMixin(frame, eventsMixin)
end


function util.setClickButtonUp(frame, owner)
	frame:SetAttribute("clickbutton", owner)
	SecureHandlerWrapScript(frame, "OnClick", owner, [[owner:SetAttribute("useOnKeyDown", false);return nil, "post"]], [[owner:SetAttribute("useOnKeyDown", nil)]])
end


function util.getMapFullNameInfo(mapID)
	local mapInfo = C_Map.GetMapInfo(mapID)

	local mapGroupID = C_Map.GetMapGroupID(mapID)
	if mapGroupID then
		local mapGroupInfo = C_Map.GetMapGroupMembersInfo(mapGroupID)
		if mapGroupInfo then
			for _, mapGroupMemberInfo in ipairs(mapGroupInfo) do
				if mapGroupMemberInfo.mapID == mapID then
					mapInfo.name = ("%s (%s)"):format(mapInfo.name, mapGroupMemberInfo.name)
					break
				end
			end
		end
	end

	return mapInfo
end


function util:copyTable(t)
	local n = {}
	for k, v in next, t do
		n[k] = type(v) == "table" and self:copyTable(v) or v
	end
	return n
end


function util.getGroupType()
	return IsInRaid() and "raid" or IsInGroup() and "group"
end


function util.getMountInfo(mount)
	-- isMount, name, spellID, icon, active, isUsable, sourceType, isFavorite, isFactionSpecific, faction, shouldHideOnChar, isCollected, _, isForDragonriding
	if type(mount) == "number" then
		return true, C_MountJournal.GetMountInfoByID(mount)
	else
		return false, mount.name, mount.spellID, mount.icon, mount:isActive(), mount:isUsable(), 0, mount:getIsFavorite(), false, nil, not mount.isShown, mount:isCollected()
	end
end


function util.getMountInfoExtra(mount)
	-- expansion, familyID, rarity, creatureDisplayID, descriptionText, sourceText, isSelfMount, mountType, modelSceneID, animID, spellVisualKitID, disablePlayerMountPreview
	if type(mount) == "number" then
		local mountDB = ns.mountsDB[mount]
		return mountDB[1], mountDB[2], mountDB[3], C_MountJournal.GetMountInfoExtraByID(mount)
	else
		return mount.expansion, mount.familyID, nil, mount.creatureID, mount.description, mount.sourceText, mount.selfMount, mount.mountType, mount.modelSceneID, mount.animID or 0, 0
	end
end


function util.getUnitMount(unit)
	if not UnitExists(unit) or C_Secrets.ShouldAurasBeSecret() then return end
	local GetAuraSlots, GetAuraDataBySlot, ctok, a,b,c,d,e = C_UnitAuras.GetAuraSlots, C_UnitAuras.GetAuraDataBySlot
	local filter = unit == "player" and "HELPFUL PLAYER" or "HELPFUL"
	repeat
		ctok, a,b,c,d,e = GetAuraSlots(unit, filter, 5, ctok)
		while a do
			local data = GetAuraDataBySlot(unit, a)
			if data and not issecretvalue(data.spellId) then
				local auraID = data.spellId
				if ns.additionalMountBuffs[auraID] then
					return ns.additionalMountBuffs[auraID].spellID, nil, data.auraInstanceID
				else
					local mountID = C_MountJournal.GetMountFromSpell(auraID)
					if mountID then return auraID, mountID, data.auraInstanceID end
				end
			end
			a,b,c,d,e = b,c,d,e
		end
	until not ctok
end


function util.isMounted()
	return ns.mounts.trackableID ~= nil or IsMounted()
end


function util.isChatRestricted()
	return ns.mounts.st[Enum.AddOnRestrictionType.Chat] ~= Enum.AddOnRestrictionState.Inactive
end


function util.getRarityColor(mountID)
	local rarity = ns.mountsDB[mountID][3]
	if rarity > 50 then
		return ITEM_QUALITY_COLORS[1].color
	elseif rarity > 20 then
		return ITEM_QUALITY_COLORS[2].color
	elseif rarity > 10 then
		return ITEM_QUALITY_COLORS[3].color
	elseif rarity > 1 then
		return ITEM_QUALITY_COLORS[4].color
	else
		return ITEM_QUALITY_COLORS[5].color
	end
end


do
	local compressedCache, encodeForWoWAddonChannel, decodeForWoWAddonChannel

	function encodeForWoWAddonChannel(str)
		local encode_translate = {
			["\000"] = "\001\002",
			["\001"] = "\001\003",
		}
		function encodeForWoWAddonChannel(str)
			return str:gsub("[%z\001]", encode_translate)
		end
		return encodeForWoWAddonChannel(str)
	end

	function decodeForWoWAddonChannel(str)
		local decode_translate = {
			["\001\002"] = "\000",
			["\001\003"] = "\001",
		}
		function decodeForWoWAddonChannel(str)
			return str:gsub("\001[\002\003]", decode_translate)
		end
		return decodeForWoWAddonChannel(str)
	end

	function util.getStringFromData(data, forPrint)
		local serialized = C_EncodingUtil.SerializeCBOR(data)
		local serverTime, compressed = GetServerTime()
		compressedCache = compressedCache or {}

		-- get from / add to cache
		if compressedCache[serialized] then
			compressed = compressedCache[serialized].compressed
			compressedCache[serialized].lastAccess = serverTime
		else
			compressed = C_EncodingUtil.CompressString(serialized, Enum.CompressionMethod.Deflate, Enum.CompressionLevel.OptimizeForSize)
			compressedCache[serialized] = {
				compressed = compressed,
				lastAccess = serverTime,
			}
		end

		-- remove cache after 5 min
		local expiredTime = serverTime - 300
		for k, v in next, compressedCache do
			if v.lastAccess < expiredTime then compressedCache[k] = nil end
		end

		if forPrint then
			return C_EncodingUtil.EncodeBase64(compressed, Enum.Base64Variant.StandardUrlSafe)
		else
			return encodeForWoWAddonChannel(compressed)
		end
	end

	function util.getDataFromString(str, fromPrint)
		local decoded, success, decompressed, data
		if fromPrint then
			decoded = C_EncodingUtil.DecodeBase64(str, Enum.Base64Variant.StandardUrlSafe)
		else
			decoded = decodeForWoWAddonChannel(str)
		end
		success, decompressed = pcall(C_EncodingUtil.DecompressString, decoded, Enum.CompressionMethod.Deflate)
		if not success then return end
		success, data = pcall(C_EncodingUtil.DeserializeCBOR, decompressed)
		if success then return data end
	end
end


-- WORKAROUND
-- Blizzard in its infinite wisdom did:
-- * Force enable the profanity filter for the chinese region
-- * Add a realm name's part to the profanity filter
function util.obfuscateName(name)
	if GetCurrentRegion() == 5 then
		local result = string.char(name:byte(1))
		for i = 2, #name do
			local b = name:byte(i)
			if b >= 196 then
				-- UTF8 Start byte
				result = result..string.char(46, b)
			else
				result = result..string.char(b)
			end
		end
		return result
	else
		return name
	end
end


function util.deobfuscateName(name)
	if GetCurrentRegion() == 5 then
		local result = ""
		local i = #name
		while i > 1 do
			local b = name:byte(i)
			if b >= 196 and name:byte(i - 1) == 46 then
				i = i - 1
			end
			result = string.char(b)..result
			i = i - 1
		end
		return string.char(name:byte(1))..result
	else
		return name
	end
end


do
	local fullName
	local function getFullName()
		local name, realm = UnitFullName("player")
		fullName = realm and name.."-"..util.obfuscateName(realm) or name
		return fullName
	end

	local linked
	function util.getLink(dataType, id, characterName)
		local playerName = fullName or getFullName()
		if not characterName or playerName == characterName then
			linked = linked or {}
			linked[dataType..":"..id] = GetServerTime()
		end
		return ("[MountsJournal:%s:%s:%s:MJ]"):format(characterName or playerName, dataType, util.obfuscateName(id))
	end

	function util.isLinkValid(dataType, id)
		if not linked then return false end
		local expiredLinkTime = GetServerTime() - 300
		for linkID, time in next, linked do
			if time < expiredLinkTime then linked[linkID] = nil end
		end
		return not not linked[dataType..":"..id]
	end
end


function util.insertChatLink(...)
	if util.isChatRestricted() then
		print(addon..":", NORMAL_FONT_COLOR:WrapTextInColorCode(L["Chat is restricted due to secrets."]))
		return
	end
	local editBox = ChatFrameUtil.GetActiveWindow() or GetCurrentKeyBoardFocus()
	if editBox then
		editBox:Insert(util.getLink(...))
		editBox:SetFocus()
	end
end


function util.openJournalTab(tab1, tab2)
	if InCombatLockdown() then return end
	if not C_AddOns.IsAddOnLoaded("Blizzard_Collections") then
		C_AddOns.LoadAddOn("Blizzard_Collections")
	end
	ShowUIPanel(CollectionsJournal)
	CollectionsJournal_SetTab(CollectionsJournal, COLLECTIONS_JOURNAL_TAB_INDEX_MOUNTS)
	if ns.mounts.config.useDefaultJournal then
		if ns.journal.useMountsJournalButton:IsProtected() then
			ns.journal._s:SetAttribute("useDefaultJournal", false)
			ns.journal._s:Execute(ns.journal._s:GetAttribute("update"))
		end
		ns.journal.useMountsJournalButton:Click()
	end
	ns.journal.bgFrame.setTab(tab1)
	ns.journal._s:SetAttribute("tab", tab1)
	ns.journal._s:Execute(ns.journal._s:GetAttribute("tabUpdate"))
	if tab1 == 1 and tab2 then
		ns.journal.bgFrame.settingsBackground.Tabs[tab2]:Click()
	end
end


do
	local bankPlayer = Enum.SpellBookSpellBank.Player
	local bankPet = Enum.SpellBookSpellBank.Pet

	function util.isPlayerSpell(spellID)
		return IsSpellKnown(spellID, bankPlayer)
	end

	function util.isSpellKnown(spellID, isPet)
		return IsSpellInSpellBook(spellID, isPet and bankPet or bankPlayer, false)
	end
end


do
	local red, abbr = "|cffee2222"
	local options = {
		breakpointData = {
			{
				breakpoint = 1e-9,
				fractionDivisor = 10,
				abbreviation = "",
				abbreviationIsGlobal = false,
			}
		}
	}

	if GetLocale() == "enUS" then
		options.breakpointData[1].significandDivisor = 176 / 3600
		abbr = " "..L["ABBR_MILE"].."/"..L["ABBR_HOUR"]
	else
		options.breakpointData[1].significandDivisor = 100 / (3600 * .9144)
		abbr = " "..L["ABBR_KILOMETER"].."/"..L["ABBR_HOUR"]
	end

	local bp = options.breakpointData[1]
	local factor = 1 / (bp.significandDivisor * bp.fractionDivisor)

	function util.getFormattedSpeed(speed, noThrill)
		local text
		-- breakpoints must be > 0 (12.2.0): a speed below it (0, negative while gliding) skips the conversion
		if not issecretvalue(speed) and speed < bp.breakpoint then
			text = ("%.1f"):format(speed * factor)
		else
			text = AbbreviateNumbers(speed, options)
		end
		return strconcat(noThrill and red or "", text, abbr)
	end
end


function util.doEmote(...)
	if util.isChatRestricted() then return end
	C_ChatInfo.PerformEmote(...)
end


function util.escapeString(str)
	return (str:gsub("['\n\\]", "\\%1"))
end
