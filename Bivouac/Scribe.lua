-- Bivouac: scribe

local ADDON, ns = ...
local ui

local KEY = { { "Invite Member", "invite" }, { "Promote", "promote" }, { "Demote", "demote" }, { "Remove Member", "remove" },
  { "Set MOTD", "MOTD" }, { "Officerchat Speak", "officer chat" }, { "Modify Guild Info", "guild info" } }
local function rankLines()
  local out = {}
  local ok, n = pcall(GuildControlGetNumRanks)
  if not ok or not n then return "Ranks are not readable on this client." end
  for i = 1, n do
    local name = GuildControlGetRankName(i) or ("Rank " .. i)
    local have = {}
    local okF, flags = pcall(function() return C_GuildInfo.GuildControlGetRankFlags(i) end)
    if okF and type(flags) == "table" then
      for k, on in ipairs(flags) do
        local label = _G["GUILDCONTROL_OPTION" .. k]
        if on and label then have[label] = true end
      end
    end
    local can = {}
    for _, kk in ipairs(KEY) do if have[kk[1]] then can[#can + 1] = kk[2] end end
    out[#out + 1] = "|cffffd100" .. name .. "|r  " .. (#can > 0 and table.concat(can, ", ") or "|cff888888chat only|r")
  end
  return table.concat(out, "\n")
end

local HELP = "How the tally is counted\n\n"
  .. "Left: honorable kills of the whole guild, every skirmisher who runs Bivouac. A kill counts when the game itself calls it an honorable kill, the line that says "
  .. "a player dies, honorable kill. Kills on players far below your level never count, the game gives them no honor.\n\n"
  .. "Right: honorable deaths. Deaths to the world (PvE) and deaths to players above your level don't count.\n\n"
  .. "Only honorable deaths count.\n\n"
  .. "Click the skull to see who made the kills."
local function charKey() return UnitName("player") .. "-" .. (GetRealmName() or "") end
local function tally()
  BivouacDB.tally = BivouacDB.tally or {}
  local k = charKey()
  BivouacDB.tally[k] = BivouacDB.tally[k] or {}
  return BivouacDB.tally[k]
end
local honorPattern
local function victimOf(msg)
  if not honorPattern then
    local g = COMBATLOG_HONORGAIN or "%s dies, honorable kill Rank: %s (Estimated Honor Points: %d)"
    honorPattern = "^" .. g:gsub("([%(%)%.%+%-%*%?%[%]%^%$])", "%%%1"):gsub("%%s", "(.-)"):gsub("%%d", "%%d+") .. "$"
  end
  return msg:match(honorPattern)
end
ns.On("CHAT_MSG_COMBAT_HONOR_GAIN", function(msg)
  local name = victimOf(msg or "")
  if not name or name == "" then return end
  local s = ns.Seen and ns.Seen(name)
  table.insert(tally(), { when = date("%d %b %H:%M"), name = name, lvl = s and s.lvl or nil,
    what = s and ((s.race or "") .. " " .. (s.classLabel or s.class or "")) or "" })
  if ns.SendKills then ns.SendKills("K") end
  ns.Refresh("scribe")
end)
ns.On("PLAYER_LOGIN", function()
  local list = tally()
  if BivouacDB.seeded or UnitName("player") ~= "Szan" or type(BushwhackPvP) ~= "table" or type(BushwhackPvP.kills) ~= "table" then return end
  for _, e in ipairs(BushwhackPvP.kills) do
    table.insert(list, { when = e[1], name = e[2], lvl = e[3], what = e[4] or "" })
  end
  BivouacDB.seeded = true
end)
local KPREFIX = "BIVOUACK"
local function ledger()
  if BivouacDB.ledgerV ~= 2 then BivouacDB.ledger, BivouacDB.ledgerV = {}, 2 end
  BivouacDB.ledger = BivouacDB.ledger or {}
  return BivouacDB.ledger
end
local function isMe(who, guid)
  if guid and guid ~= "" then return guid == UnitGUID("player") end
  local me = UnitName("player")
  return who == me or who:sub(1, #me + 1) == me .. " "
end
local function myName()
  for i = 1, GetNumGuildMembers() or 0 do
    local name = GetGuildRosterInfo(i)
    if name and select(17, GetGuildRosterInfo(i)) == UnitGUID("player") then return Ambiguate(name, "short") end
  end
  return UnitName("player")
end
local function sendKills(kind)
  if not (ns.Member and ns.Member()) then return end
  pcall(C_ChatInfo.SendAddonMessage, KPREFIX, (kind or "K") .. "~" .. #tally() .. "~" .. (UnitGUID("player") or ""), "GUILD")
end
ns.SendKills = sendKills
local answered = false
ns.On("PLAYER_LOGIN", function()
  pcall(C_ChatInfo.RegisterAddonMessagePrefix, KPREFIX)
  C_Timer.After(15, function() sendKills("Q") end)
end)
ns.On("CHAT_MSG_ADDON", function(prefix, msg, channel, sender)
  if prefix ~= KPREFIX or channel ~= "GUILD" then return end
  local kind, n, guid = strsplit("~", msg or "")
  local who = Ambiguate(sender or "", "short")
  if isMe(who, guid) then return end
  n = tonumber(n)
  if n then ledger()[who] = { n = n, t = time() } end
  if kind == "Q" and not answered then
    answered = true
    C_Timer.After(2 + math.random() * 8, function() sendKills("K") end)
  end
  ns.Refresh("scribe")
end)
local function guildTotal()
  local total = #tally()
  for who, e in pairs(ledger()) do
    if not isMe(who) then total = total + (e.n or 0) end
  end
  return total
end
local function details()
  local list = {}
  if #tally() > 0 then list[1] = { myName(), #tally() } end
  for who, e in pairs(ledger()) do if (e.n or 0) > 0 and not isMe(who) then list[#list + 1] = { who, e.n } end end
  table.sort(list, function(a, b) return a[2] > b[2] end)
  local out = {}
  for i, e in ipairs(list) do out[#out + 1] = string.format("%d.  %s   %d %s", i, e[1], e[2], e[2] == 1 and "kill" or "kills") end
  ns.Copy("Who killed", #out > 0 and table.concat(out, "\n") or "No kills yet.")
end

local function refresh()
  if not ui then return end
  local guild = GetGuildInfo("player")
  ui.guild:SetText(guild and ("|cffffd100" .. guild .. "|r  " .. (GetNumGuildMembers() or 0) .. " skirmishers on the roll") or "You are not in a guild.")
  if not ui.motd:HasFocus() then ui.motd:SetText(GetGuildRosterMOTD() or "") end
  if not ui.info:HasFocus() then ui.info:SetText(GetGuildInfoText() or "") end
  ui.motdSave:SetShown(CanEditMOTD()) ui.motd:SetEnabled(CanEditMOTD())
  ui.infoSave:SetShown(CanEditGuildInfo()) ui.info:SetEnabled(CanEditGuildInfo())
  ui.ranks:SetText(rankLines())
  ui.score:SetText(guildTotal() .. "-0")
end

local function label(pg, text, y)
  local l = ns.Text(pg, 0) l:SetPoint("TOPLEFT", 4, y) l:SetText(text) l:SetTextColor(1, 0.82, 0)
  return l
end

local function build(pg)
  ui = {}
  ui.guild = ns.Text(pg, 1) ui.guild:SetPoint("TOPLEFT", 4, 0)

  label(pg, "Message of the day", -24)
  ui.motd = CreateFrame("EditBox", nil, pg, "InputBoxTemplate")
  ui.motd:SetSize(500, 22) ui.motd:SetPoint("TOPLEFT", 10, -42) ui.motd:SetAutoFocus(false) ui.motd:SetMaxLetters(128)
  ns.Font(ui.motd)
  ui.motd:SetScript("OnEscapePressed", function(self) self:ClearFocus() refresh() end)
  ui.motdSave = ns.Button(pg, 80, "Save", function() pcall(GuildSetMOTD, ui.motd:GetText()) ui.motd:ClearFocus() end)
  ui.motdSave:SetPoint("LEFT", ui.motd, "RIGHT", 8, 0)

  label(pg, "Guild info", -70)
  local box = CreateFrame("ScrollFrame", nil, pg, "UIPanelScrollFrameTemplate")
  box:SetPoint("TOPLEFT", 8, -88) box:SetSize(490, 54)
  ui.info = CreateFrame("EditBox", nil, box)
  ui.info:SetMultiLine(true) ui.info:SetAutoFocus(false) ui.info:SetWidth(490) ui.info:SetMaxLetters(500)
  ui.info:SetFontObject(GameFontHighlight) ns.Font(ui.info, -1)
  ui.info:SetScript("OnEscapePressed", function(self) self:ClearFocus() refresh() end)
  box:SetScrollChild(ui.info)
  local bg = pg:CreateTexture(nil, "BACKGROUND")
  bg:SetPoint("TOPLEFT", box, -4, 4) bg:SetPoint("BOTTOMRIGHT", box, 4, -4) bg:SetColorTexture(0, 0, 0, 0.35)
  ui.infoSave = ns.Button(pg, 80, "Save", function() pcall(SetGuildInfoText, ui.info:GetText()) ui.info:ClearFocus() end)
  ui.infoSave:SetPoint("TOPLEFT", box, "TOPRIGHT", 30, 0)

  label(pg, "Ranks and what each may do", -152)
  ui.ranks = ns.Text(pg, -2)
  ui.ranks:SetPoint("TOPLEFT", 8, -170) ui.ranks:SetWidth(596) ui.ranks:SetJustifyH("LEFT")

  local skull = ns.IconButton(pg, 30, "ability_hunter_assassinate2")
  skull:SetPoint("BOTTOMLEFT", 4, 0)
  skull:SetScript("OnClick", details)
  skull:SetScript("OnEnter", function(self) GameTooltip:SetOwner(self, "ANCHOR_TOP") GameTooltip:SetText("Who killed") GameTooltip:Show() end)
  skull:SetScript("OnLeave", GameTooltip_Hide)
  ui.score = ns.Text(pg, 10)
  ui.score:SetPoint("LEFT", skull, "RIGHT", 10, 0)
  ui.score:SetTextColor(1, 0.82, 0)
  local help = CreateFrame("Button", nil, pg)
  help:SetSize(20, 20)
  help:SetPoint("LEFT", ui.score, "RIGHT", 8, 4)
  help:SetNormalTexture("Interface\\Common\\help-i")
  help:SetHighlightTexture("Interface\\Common\\help-i", "ADD")
  help:SetScript("OnClick", function() ns.Copy("The tally", HELP) end)
  help:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    for line in (HELP .. "\n"):gmatch("(.-)\n") do GameTooltip:AddLine(line, 1, 1, 1, true) end
    GameTooltip:Show()
  end)
  help:SetScript("OnLeave", GameTooltip_Hide)
  local saying = ns.Text(pg, -2) saying:SetPoint("LEFT", help, "RIGHT", 12, -4) saying:SetTextColor(0.5, 0.5, 0.5)
  saying:SetText("Only honorable deaths count.")
end

ns.On("GUILD_MOTD", function() ns.Refresh("scribe") end)
ns.On("GUILD_ROSTER_UPDATE", function() ns.Refresh("scribe") end)
ns.On("GUILD_RANKS_UPDATE", function() ns.Refresh("scribe") end)
ns.On("PLAYER_PVP_KILLS_CHANGED", function() ns.Refresh("scribe") end)
ns.Page("scribe", build, refresh)
