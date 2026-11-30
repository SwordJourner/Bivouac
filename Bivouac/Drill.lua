-- Bivouac: drill

local ADDON, ns = ...
local ACTIVE_DAYS = 7
local ui

local function bracket(l) if l < 10 then return "none yet" end local lo = math.floor(l / 10) * 10 return lo .. " to " .. (lo + 9) end

local function bgLines()
  local out = {}
  local ok, n = pcall(GetNumBattlegroundTypes)
  if not ok or not n or n == 0 then return "|cff888888This client lists no battlegrounds.|r" end
  for i = 1, n do
    local okI, name, canEnter, isHoliday = pcall(GetBattlegroundInfo, i)
    if okI and name then
      out[#out + 1] = (canEnter and "|cffffd100" or "|cff888888") .. name .. "|r" .. (canEnter and "  open to you" or "  not at your level")
        .. (isHoliday and "  |cffffd100holiday weekend|r" or "")
    end
  end
  return #out > 0 and table.concat(out, "\n") or "|cff888888No battleground info yet.|r"
end

local function active()
  local list = {}
  for i = 1, GetNumGuildMembers() do
    local name, _, _, level, _, _, _, _, online = GetGuildRosterInfo(i)
    local okL, y, m, d = pcall(GetGuildRosterLastOnline, i)
    local recent = online or (okL and (y or 0) == 0 and (m or 0) == 0 and (d or 0) < ACTIVE_DAYS)
    if name and recent then list[#list + 1] = { Ambiguate(name, "short"), level or 0 } end
  end
  table.sort(list, function(a, b) return a[2] > b[2] end)
  local sum, names = 0, {}
  for _, e in ipairs(list) do sum = sum + e[2] names[#names + 1] = e[1] .. " " .. e[2] end
  return #list, #list > 0 and math.floor(sum / #list + 0.5) or 0, table.concat(names, ", ")
end

local function refresh()
  if not ui then return end
  local l = UnitLevel("player")
  ui.bracket:SetText("Your level " .. l .. ", battleground bracket " .. bracket(l))
  ui.bgs:SetText(bgLines())
  local n, avg, names = active()
  ui.active:SetText(string.format("%d active skirmishers, average level %d", n, avg))
  ui.names:SetText(names)
end

local function build(pg)
  ui = {}
  local h1 = ns.Text(pg, 1) h1:SetPoint("TOPLEFT", 4, 0) h1:SetText("Battlegrounds") h1:SetTextColor(1, 0.82, 0)
  ui.bracket = ns.Text(pg, -1) ui.bracket:SetPoint("TOPLEFT", 8, -22)
  ui.bgs = ns.Text(pg, -1) ui.bgs:SetPoint("TOPLEFT", 8, -42) ui.bgs:SetJustifyH("LEFT")
  local note = ns.Text(pg, -2) note:SetPoint("TOPLEFT", 8, -110) note:SetTextColor(0.5, 0.5, 0.5)
  note:SetText("Queue at a battlemaster. As party leader, choose Join as Group to bring your skirmishers.")
  local h2 = ns.Text(pg, 1) h2:SetPoint("TOPLEFT", 4, -140) h2:SetText("Active in the last 7 days") h2:SetTextColor(1, 0.82, 0)
  ui.active = ns.Text(pg, -1) ui.active:SetPoint("TOPLEFT", 8, -162)
  ui.names = ns.Text(pg, -2) ui.names:SetPoint("TOPLEFT", 8, -182) ui.names:SetWidth(596) ui.names:SetJustifyH("LEFT")
  pcall(C_GuildInfo and C_GuildInfo.GuildRoster or GuildRoster)
end

ns.On("GUILD_ROSTER_UPDATE", function() ns.Refresh("drill") end)
ns.On("PVPQUEUE_ANYWHERE_SHOW", function() ns.Refresh("drill") end)
ns.Page("drill", build, refresh)
