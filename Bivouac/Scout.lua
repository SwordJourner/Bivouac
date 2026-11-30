-- Bivouac: scout

local ADDON, ns = ...
local PREFIX = "BIVOUAC"
local PEOPLE_KEEP, SIGHT_KEEP = 15 * 60, 30 * 60
local people, sight = {}, nil
ns.people = people
local me, myFaction

local function plain(v) if issecretvalue and issecretvalue(v) then return nil end return v end
local function age(t)
  local s = time() - t
  if s < 60 then return "now" elseif s < 3600 then return math.floor(s / 60) .. " m" else return math.floor(s / 3600) .. " h" end
end
local function myPos()
  local map = C_Map.GetBestMapForUnit("player")
  if not map then return end
  local p = C_Map.GetPlayerMapPosition(map, "player")
  if not p then return end
  local x, y = p:GetXY()
  if not x or (x == 0 and y == 0) then return end
  local info = C_Map.GetMapInfo(map)
  return map, x, y, info and info.name or "?"
end
local function send(msg) if ns.Member and ns.Member() then pcall(C_ChatInfo.SendAddonMessage, PREFIX, msg, "GUILD") end end
local function num(v) return math.floor((v or 0) * 1000 + 0.5) end

local lastSent = { t = 0 }
local function sendPos(force)
  local map, x, y, zone = myPos()
  if not map then return end
  local moved = lastSent.map ~= map or math.abs((lastSent.x or 0) - x) + math.abs((lastSent.y or 0) - y) > 0.004
  if not force and not moved and time() - lastSent.t < 60 then return end
  lastSent.map, lastSent.x, lastSent.y, lastSent.t = map, x, y, time()
  send(table.concat({ "P", map, num(x), num(y), UnitLevel("player"), zone }, "~"))
end

local KIND = { H = "Horde", T = "Targeting", R = "Rare", A = "Attack" }
local function record(s)
  local key = s.kind .. (s.name or "")
  local old = sight[key]
  sight[key] = s
  ns.Refresh("scout")
  return not (old and old.map == s.map and s.t - old.t < 60)
end
local function report(kind, name, lvl, class, race, guild)
  local map, x, y, zone = myPos()
  if not map then return end
  local s = { kind = kind, name = name, lvl = lvl or 0, class = class or "", race = race or "", guild = guild or "",
    map = map, x = x, y = y, zone = zone, t = time(), by = me }
  if record(s) then
    send(table.concat({ "S", kind, name, s.lvl, s.class, s.race, s.guild, map, num(x), num(y), zone }, "~"))
  end
end

local function see(unit)
  local ok, err = pcall(function()
    if not UnitExists(unit) or UnitIsDead(unit) then return end
    if UnitIsPlayer(unit) then
      local fac = plain(UnitFactionGroup(unit))
      if not fac or fac == myFaction or fac == "Neutral" then return end
      local name = plain(GetUnitName(unit, true))
      if not name then return end
      local _, class = UnitClass(unit)
      local _, race = UnitRace(unit)
      report("H", name, plain(UnitLevel(unit)), plain(class), plain(race), plain(GetGuildInfo(unit)))
    else
      local c = plain(UnitClassification(unit))
      if c == "rare" or c == "rareelite" or c == "worldboss" then
        report("R", plain(UnitName(unit)), plain(UnitLevel(unit)), c)
      end
    end
  end)
  return ok
end

local warned = {}
local function watchTargets()
  for _, pl in ipairs(C_NamePlate.GetNamePlates() or {}) do
    local u = pl.namePlateUnitToken
    if u then
      pcall(function()
        if not UnitIsPlayer(u) then return end
        local fac = plain(UnitFactionGroup(u))
        if not fac or fac == myFaction then return end
        local on = plain(UnitIsUnit(u .. "target", "player"))
        if not on then return end
        local name = plain(GetUnitName(u, true))
        if not name or (warned[name] and time() - warned[name] < 20) then return end
        warned[name] = time()
        PlaySound(SOUNDKIT and SOUNDKIT.RAID_WARNING or 8959)
        RaidNotice_AddMessage(RaidWarningFrame, name .. " has you targeted", ChatTypeInfo["RAID_WARNING"])
        local _, class = UnitClass(u)
        local _, race = UnitRace(u)
        report("T", name, plain(UnitLevel(u)), plain(class), plain(race), plain(GetGuildInfo(u)))
      end)
    end
  end
end

function ns.Seen(name)
  if not sight then return end
  local s = sight["T" .. name] or sight["H" .. name]
  if s then s.classLabel = s.class ~= "" and (LOCALIZED_CLASS_NAMES_MALE and LOCALIZED_CLASS_NAMES_MALE[s.class]) or s.class end
  return s
end

local function heard(msg, sender)
  local who = Ambiguate(sender, "short")
  local f = {}
  for part in (msg .. "~"):gmatch("(.-)~") do f[#f + 1] = part end
  if f[1] == "P" then
    people[who] = { map = tonumber(f[2]), x = (tonumber(f[3]) or 0) / 1000, y = (tonumber(f[4]) or 0) / 1000,
      lvl = tonumber(f[5]) or 0, zone = f[6] or "?", t = time() }
  elseif f[1] == "S" and KIND[f[2]] then
    record({ kind = f[2], name = f[3], lvl = tonumber(f[4]) or 0, class = f[5], race = f[6], guild = f[7],
      map = tonumber(f[8]), x = (tonumber(f[9]) or 0) / 1000, y = (tonumber(f[10]) or 0) / 1000, zone = f[11] or "?",
      t = time(), by = who })
  end
  ns.Refresh("scout")
end

local function prune()
  local now = time()
  for k, p in pairs(people) do if now - p.t > PEOPLE_KEEP then people[k] = nil end end
  for k, s in pairs(sight) do if now - s.t > SIGHT_KEEP then sight[k] = nil end end
end

ns.On("PLAYER_LOGIN", function()
  me = UnitName("player")
  myFaction = UnitFactionGroup("player")
  BivouacDB.sight = BivouacDB.sight or {}
  sight = BivouacDB.sight
  prune()
  pcall(C_ChatInfo.RegisterAddonMessagePrefix, PREFIX)
  C_Timer.NewTicker(10, function() pcall(sendPos) prune() end)
  C_Timer.NewTicker(1, watchTargets)
  C_Timer.After(5, function() pcall(sendPos, true) end)
end)
ns.On("ZONE_CHANGED_NEW_AREA", function() C_Timer.After(2, function() pcall(sendPos, true) end) end)
ns.On("CHAT_MSG_ADDON", function(prefix, msg, channel, sender)
  if prefix == PREFIX and channel == "GUILD" then heard(msg, sender) end
end)
ns.On("NAME_PLATE_UNIT_ADDED", function(unit) see(unit) end)
ns.On("PLAYER_TARGET_CHANGED", function() see("target") end)
ns.On("UPDATE_MOUSEOVER_UNIT", function() see("mouseover") end)
ns.On("CHAT_MSG_CHANNEL", function(text, _, _, _, _, _, _, _, base)
  if base == "LocalDefense" and type(text) == "string" and sight then
    local map, x, y, zone = myPos()
    local s = { kind = "A", name = text, lvl = 0, class = "", race = "", guild = "", map = map, x = x or 0, y = y or 0,
      zone = zone or "?", t = time(), by = me }
    if record(s) and map then send(table.concat({ "S", "A", text:gsub("~", " "), 0, "", "", "", map, num(x), num(y), zone }, "~")) end
  end
end)

local function waypoint(map, x, y, label)
  local ok = pcall(function()
    C_Map.SetUserWaypoint(UiMapPoint.CreateFromCoordinates(map, x, y))
    if C_SuperTrack then C_SuperTrack.SetSuperTrackedUserWaypoint(true) end
  end)
  local info = C_Map.GetMapInfo(map)
  ns.Say(string.format("%s, %s %.1f %.1f%s", label, info and info.name or "?", x * 100, y * 100, ok and ", pinned on your map" or ""))
end

local PIN = {
  P = { "Interface\\WorldMap\\WorldMapPartyIcon", 14 },
  H = { "Interface\\TargetingFrame\\UI-RaidTargetingIcon_6", 14 },
  T = { "Interface\\TargetingFrame\\UI-RaidTargetingIcon_7", 16 },
  R = { "Interface\\TargetingFrame\\UI-RaidTargetingIcon_1", 14 },
  A = { "Interface\\TargetingFrame\\UI-RaidTargetingIcon_8", 18 },
}
local pins, pinTimer = {}, 0
local function onMap(map, x, y, shown)
  if map == shown then return x, y end
  local ok, x1, x2, y1, y2 = pcall(C_Map.GetMapRectOnMap, map, shown)
  if not ok or not x1 or x1 == x2 then return end
  return x1 + x * (x2 - x1), y1 + y * (y2 - y1)
end
local function drawPins()
  local canvas = WorldMapFrame.ScrollContainer and WorldMapFrame.ScrollContainer.Child
  if not canvas or not sight then return end
  local shown = WorldMapFrame:GetMapID()
  local w, h = canvas:GetSize()
  local n = 0
  local function put(kind, map, x, y, tip)
    local px, py = onMap(map, x, y, shown)
    if not px or px < 0 or px > 1 or py < 0 or py > 1 then return end
    n = n + 1
    local p = pins[n]
    if not p then
      p = CreateFrame("Frame", nil, canvas)
      p:SetFrameStrata("HIGH")
      p.t = p:CreateTexture(nil, "OVERLAY") p.t:SetAllPoints()
      p:SetScript("OnEnter", function(self) GameTooltip:SetOwner(self, "ANCHOR_RIGHT") GameTooltip:SetText(self.tip) GameTooltip:Show() end)
      p:SetScript("OnLeave", GameTooltip_Hide)
      pins[n] = p
    end
    local scale = 1 / math.max(0.2, canvas:GetScale())
    p.t:SetTexture(PIN[kind][1])
    p:SetSize(PIN[kind][2] * scale, PIN[kind][2] * scale)
    p:ClearAllPoints()
    p:SetPoint("CENTER", canvas, "TOPLEFT", px * w, -py * h)
    p.tip = tip
    p:Show()
  end
  for who, pp in pairs(people) do
    if who ~= me and pp.map then put("P", pp.map, pp.x, pp.y, who .. ", level " .. pp.lvl .. ", " .. age(pp.t)) end
  end
  for _, s in pairs(sight) do
    if s.map then put(s.kind, s.map, s.x, s.y, KIND[s.kind] .. ": " .. s.name .. (s.lvl > 0 and (", level " .. s.lvl) or "")
      .. (s.guild ~= "" and (" <" .. s.guild .. ">") or "") .. ", " .. age(s.t) .. ", seen by " .. (s.by or "?")) end
  end
  for i = n + 1, #pins do pins[i]:Hide() end
end
local mapWatch = CreateFrame("Frame")
mapWatch:SetScript("OnUpdate", function(_, dt)
  if not WorldMapFrame or not WorldMapFrame:IsShown() then return end
  pinTimer = pinTimer + dt
  if pinTimer < 0.5 then return end
  pinTimer = 0
  pcall(drawPins)
end)

local ROWS_P, ROWS_S = 7, 9
local function go(self) if self.go then waypoint(unpack(self.go)) end end
local ui
local function build(pg)
  ui = {}
  local h1 = ns.Text(pg, 1)
  h1:SetPoint("TOPLEFT", 4, 0) h1:SetText("Skirmishers") h1:SetTextColor(1, 0.82, 0)
  ui.people = ns.Rows(pg, ROWS_P, -20, 600, go)
  local h2 = ns.Text(pg, 1)
  h2:SetPoint("TOPLEFT", 4, -20 - ROWS_P * 19 - 8) h2:SetText("Sightings") h2:SetTextColor(1, 0.82, 0)
  ui.sight = ns.Rows(pg, ROWS_S, -20 - ROWS_P * 19 - 28, 600, go)
  ui.hint = ns.Text(pg, -2)
  ui.hint:SetPoint("BOTTOMLEFT", 4, 0) ui.hint:SetTextColor(0.5, 0.5, 0.5)
  ui.hint:SetText("Click a line to pin it on your map. Sightings fade after 30 minutes.")
  C_Timer.NewTicker(5, function() ns.Refresh("scout") end)
end
local function color(class)
  local c = class and RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
  return c and c.colorStr and ("|c" .. c.colorStr) or "|cffffffff"
end
local function refresh()
  if not ui then return end
  prune()
  local list = {}
  for who, p in pairs(people) do if who ~= me then list[#list + 1] = { who, p } end end
  table.sort(list, function(a, b) return a[1] < b[1] end)
  for i, b in ipairs(ui.people) do
    local e = list[i]
    if e then
      local p = e[2]
      b.txt:SetText(string.format("|cff8fbf5a%s|r  level %d   %s %.1f %.1f   |cff888888%s|r", e[1], p.lvl, p.zone, p.x * 100, p.y * 100, age(p.t)))
      b.go = { p.map, p.x, p.y, e[1] }
      b.player = e[1]
      b:Show()
    elseif i == 1 then
      b.txt:SetText("|cff888888No other skirmisher with Bivouac is in the field right now.|r") b.go = nil b.player = nil b:Show()
    else b:Hide() end
  end
  local sl = {}
  for _, s in pairs(sight or {}) do sl[#sl + 1] = s end
  table.sort(sl, function(a, b) return a.t > b.t end)
  for i, b in ipairs(ui.sight) do
    local s = sl[i]
    if s then
      local who = s.kind == "A" and s.name or (color(s.class) .. s.name .. "|r" .. (s.lvl > 0 and (" " .. s.lvl) or "")
        .. (s.race ~= "" and (" " .. s.race) or "") .. (s.guild ~= "" and (" <" .. s.guild .. ">") or ""))
      b.txt:SetText(string.format("|cffd0a060%s|r  %s   %s   |cff888888%s, %s|r", KIND[s.kind], who, s.zone, age(s.t), s.by or "?"))
      b.go = s.map and { s.map, s.x, s.y, KIND[s.kind] .. " " .. s.name } or nil
      b:Show()
    elseif i == 1 then
      b.txt:SetText("|cff888888No sightings in the last 30 minutes.|r") b.go = nil b:Show()
    else b:Hide() end
  end
end
ns.Page("scout", build, refresh)
