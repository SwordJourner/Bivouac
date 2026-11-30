-- Bivouac: recruiter

local ADDON, ns = ...
local ROLE = { WARRIOR = "Brawn", PALADIN = "Brawn", SHAMAN = "Brawn", MAGE = "Mystic", PRIEST = "Mystic", DRUID = "Mystic",
  ROGUE = "Scoundrel", WARLOCK = "Scoundrel", HUNTER = "Scoundrel" }
local ROLE_COLOR = { Brawn = "ffc0503a", Mystic = "ff6fa8dc", Scoundrel = "ffffd100" }
local ROWS, REQ_ROWS = 6, 3
local ui, roster, offset, picked = nil, {}, 0, nil

local function typeIt(cmd)
  ChatFrame_OpenChat(cmd .. " ")
end

local function fits(unit)
  if not UnitExists(unit) or not UnitIsPlayer(unit) then return false, "Target a player to invite." end
  if UnitFactionGroup(unit) ~= UnitFactionGroup("player") then return false, "Not of our faction." end
  if GetGuildInfo(unit) then return false, "Already in a guild." end
  local _, class = UnitClass(unit)
  local _, race = UnitRace(unit)
  if class == "ROGUE" or race == "NightElf" then return true, "Fits the rule. Press the button, then Enter." end
  return false, "Not a Rogue nor a Night Elf."
end

local function lastSeen(i)
  local ok, y, m, d, h = pcall(GetGuildRosterLastOnline, i)
  if not ok or not y then return "" end
  if y > 0 then return y .. " y ago" elseif m > 0 then return m .. " mo ago" elseif d > 0 then return d .. " d ago" else return (h or 0) .. " h ago" end
end

local function read()
  roster = {}
  for i = 1, GetNumGuildMembers() do
    local name, rank, rankIndex, level, _, zone, _, _, online, _, class = GetGuildRosterInfo(i)
    if name and (online or BivouacDB.showOffline) then
      roster[#roster + 1] = { name = Ambiguate(name, "short"), full = name, rank = rank, ri = rankIndex, level = level,
        zone = zone or "", online = online, role = ROLE[class or ""] or "?", seen = online and "" or lastSeen(i) }
    end
  end
  table.sort(roster, function(a, b) if a.ri ~= b.ri then return a.ri < b.ri end return a.name < b.name end)
end

local CHAN, JPREFIX = "BushwhackCamp", "BIVOUACJ"
local KEEP_REQ = 3 * 86400
local asked, told = 0, {}
function ns.Member() local g = GetGuildInfo("player") return g and g:lower():find("bushwhack", 1, true) and true or false end
local function chanId() local id = GetChannelName(CHAN) return (id and id > 0) and id or nil end
local function joinChannel()
  if not chanId() then pcall(JoinTemporaryChannel, CHAN) end
  for i = 1, (NUM_CHAT_WINDOWS or 10) do
    local cf = _G["ChatFrame" .. i]
    if cf then pcall(ChatFrame_RemoveChannel, cf, CHAN) end
  end
end
local function selfFits()
  local _, class = UnitClass("player")
  local _, race = UnitRace("player")
  return class == "ROGUE" or race == "NightElf"
end
local function askToJoin()
  local id = chanId()
  if not id then joinChannel() id = chanId() end
  if not id then ns.Say("the camp channel is not ready yet. Try again in a moment.") return end
  local _, class = UnitClass("player")
  local _, race = UnitRace("player")
  pcall(C_ChatInfo.SendAddonMessage, JPREFIX, table.concat({ "J", UnitLevel("player"), class or "", race or "" }, "~"), "CHANNEL", id)
  asked = time()
  ns.Say("your request is out. A Bushwhack recruiter will invite you when one is online.")
  if ns.GateRefresh then ns.GateRefresh() end
end
ns.AskToJoin = askToJoin
ns.SelfFits = selfFits
function ns.AskedAt() return asked end
local function requests()
  BivouacDB.requests = BivouacDB.requests or {}
  return BivouacDB.requests
end
ns.On("PLAYER_LOGIN", function()
  pcall(C_ChatInfo.RegisterAddonMessagePrefix, JPREFIX)
  C_Timer.After(10, joinChannel)
end)
ns.On("CHAT_MSG_ADDON", function(prefix, msg, channel, sender)
  if prefix ~= JPREFIX or channel ~= "CHANNEL" or not ns.Member() then return end
  local kind, lvl, class, race = strsplit("~", msg)
  if kind ~= "J" then return end
  local name = Ambiguate(sender, "none")
  requests()[name] = { t = time(), lvl = tonumber(lvl) or 0, class = class or "", race = race or "" }
  if CanGuildInvite() and (not told[name] or time() - told[name] > 600) then
    told[name] = time()
    PlaySound(SOUNDKIT and SOUNDKIT.TELL_MESSAGE or 3081)
    ns.Say(Ambiguate(name, "short") .. " asks to join Bushwhack. Open the camp, Recruiter post, to invite.")
  end
  ns.Refresh("recruit")
end)

local function refresh()
  if not ui then return end
  if not ns.Member() then return end
  read()
  local onRoster = {}
  for i = 1, GetNumGuildMembers() do local n = GetGuildRosterInfo(i) if n then onRoster[Ambiguate(n, "none")] = true end end
  local req = {}
  for name, r in pairs(requests()) do
    if onRoster[name] or time() - r.t > KEEP_REQ then requests()[name] = nil else req[#req + 1] = { name, r } end
  end
  table.sort(req, function(a, b) return a[2].t > b[2].t end)
  ui.reqHead:SetText(#req > 0 and ("Asking to join: " .. #req .. ". Click one to invite.") or "|cff888888No one is asking to join right now.|r")
  for i, b in ipairs(ui.req) do
    local e = req[i]
    if e then
      local r = e[2]
      local fit = r.class == "ROGUE" or r.race == "NightElf"
      local cls = LOCALIZED_CLASS_NAMES_MALE and LOCALIZED_CLASS_NAMES_MALE[r.class] or r.class
      b.txt:SetText(string.format("|cffffd100%s|r  level %d  %s %s   %s   |cff888888%s|r", Ambiguate(e[1], "short"), r.lvl, r.race, cls or "",
        fit and "fits the rule" or "|cffff5040does not fit the rule|r", date("%d %b %H:%M", r.t)))
      b.name = e[1]
      b.player = e[1]
      b:Show()
    else b:Hide() end
  end
  offset = math.max(0, math.min(offset, #roster - ROWS))
  for i, b in ipairs(ui.rows) do
    local r = roster[i + offset]
    if r then
      local bw = ns.people and ns.people[r.name] and " |cffffd100Bivouac|r" or ""
      b.txt:SetText(string.format("|c%s%s|r  %s  %s  level %d  %s%s", ROLE_COLOR[r.role] or "ffffffff", r.name, r.role, r.rank, r.level or 0,
        r.online and r.zone or ("|cff888888" .. r.seen .. "|r"), bw))
      b.r = r
      b.player = r.online and r.full or nil
      b.sel:SetShown(picked and picked.full == r.full)
      b:Show()
    else b:Hide() end
  end
  ui.count:SetText(string.format("%d shown. Scroll for more.", #roster))
  local ok, why = fits("target")
  ui.invite:SetEnabled((ok and CanGuildInvite()) and true or false)
  ui.why:SetText(CanGuildInvite() and why or "Your rank may not invite yet. Ask the First Shot.")
  local p = picked ~= nil
  ui.whisper:SetEnabled(p) ui.party:SetEnabled(p)
  ui.promote:SetEnabled((p and CanGuildPromote()) and true or false)
  ui.demote:SetEnabled((p and CanGuildDemote()) and true or false)
  ui.remove:SetEnabled((p and CanGuildRemove()) and true or false)
  ui.offline:SetChecked(BivouacDB.showOffline and true or false)
end

local function build(pg)
  ui = {}
  local rule = ns.Text(pg, 6)
  rule:SetPoint("TOP", 0, 0)
  rule:SetText("|cffff5040ROGUES AND NIGHT ELVES ONLY|r")

  ui.invite = ns.Button(pg, 150, "Invite your target", function()
    if fits("target") then typeIt("/ginvite " .. GetUnitName("target", true)) end
  end)
  ui.invite:SetPoint("TOPLEFT", 4, -34)
  ui.why = ns.Text(pg, -1)
  ui.why:SetPoint("LEFT", ui.invite, "RIGHT", 10, 0)
  ui.why:SetTextColor(0.5, 0.5, 0.5)

  ui.reqHead = ns.Text(pg, -1)
  ui.reqHead:SetPoint("TOPLEFT", 4, -62) ui.reqHead:SetTextColor(1, 0.82, 0)
  ui.req = ns.Rows(pg, REQ_ROWS, -80, 600, function(self) if self.name then typeIt("/ginvite " .. self.name) end end)
  local TOP = -80 - REQ_ROWS * 19 - 8
  ui.rows = ns.Rows(pg, ROWS, TOP, 600, function(self) picked = self.r refresh() end)
  for _, b in ipairs(ui.rows) do b:EnableMouseWheel(true) b:SetScript("OnMouseWheel", function(_, d) offset = offset - d * 3 refresh() end) end

  ui.count = ns.Text(pg, -2)
  ui.count:SetPoint("TOPLEFT", 4, TOP - ROWS * 19 - 4) ui.count:SetTextColor(0.5, 0.5, 0.5)
  ui.offline = CreateFrame("CheckButton", nil, pg, "UICheckButtonTemplate")
  ui.offline:SetSize(22, 22)
  ui.offline:SetPoint("TOPRIGHT", -232, TOP - ROWS * 19 - 1)
  ui.offline:SetScript("OnClick", function(self) BivouacDB.showOffline = self:GetChecked() or nil offset = 0 refresh() end)
  local ol = ns.Text(pg, -2) ol:SetPoint("LEFT", ui.offline, "RIGHT", 2, 0) ol:SetText("Show offline")
  local copy = ns.Button(pg, 110, "Copy names", function()
    local names = {}
    for _, r in ipairs(roster) do names[#names + 1] = r.name end
    ns.Copy("Skirmisher names", table.concat(names, "\n"))
  end)
  copy:SetPoint("TOPRIGHT", -4, TOP - ROWS * 19 - 1)

  local x = 4
  local function act(w, label, fn)
    local b = ns.Button(pg, w, label, function() if picked then fn(picked.full) end end)
    b:SetPoint("BOTTOMLEFT", x, 0)
    x = x + w + 6
    return b
  end
  ui.whisper = act(90, "Whisper", function(n) ChatFrame_SendTell(n) end)
  ui.party = act(110, "Party invite", function(n) typeIt("/invite " .. n) end)
  ui.promote = act(90, "Promote", function(n) typeIt("/gpromote " .. n) end)
  ui.demote = act(90, "Demote", function(n) typeIt("/gdemote " .. n) end)
  ui.remove = act(90, "Remove", function(n) typeIt("/gremove " .. n) end)
  pcall(C_GuildInfo and C_GuildInfo.GuildRoster or GuildRoster)
end

ns.On("GUILD_ROSTER_UPDATE", function() ns.Refresh("recruit") end)
ns.On("PLAYER_GUILD_UPDATE", function() ns.Refresh("recruit") end)
ns.On("PLAYER_TARGET_CHANGED", function() ns.Refresh("recruit") end)
ns.Page("recruit", build, refresh)
