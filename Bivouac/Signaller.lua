-- Bivouac: signaller

local ADDON, ns = ...
local KEEP = 200
local EVENTS = {
  CHAT_MSG_GUILD = { "GUILD", "Guild" }, CHAT_MSG_OFFICER = { "OFFICER", "Officer" },
  CHAT_MSG_PARTY = { "PARTY", "Party" }, CHAT_MSG_PARTY_LEADER = { "PARTY_LEADER", "Party" },
  CHAT_MSG_RAID = { "RAID", "Raid" }, CHAT_MSG_RAID_LEADER = { "RAID_LEADER", "Raid" },
  CHAT_MSG_WHISPER = { "WHISPER", "From" }, CHAT_MSG_WHISPER_INFORM = { "WHISPER_INFORM", "To" },
}
local MODES = { { "GUILD", "Guild" }, { "OFFICER", "Officer" }, { "PARTY", "Party" }, { "RAID", "Raid" }, { "WHISPER", "Whisper" } }
local ui, log

local function line(e)
  local kind = EVENTS[e.ev]
  local c = ChatTypeInfo[kind[1]] or { r = 1, g = 1, b = 1 }
  local who = Ambiguate(e.who or "?", "short")
  local stamp = date("%H:%M", e.t)
  return string.format("|cff888888%s|r [%s] |Hplayer:%s|h[%s]|h: %s", stamp, kind[2], e.who or "?", who, e.text), c.r, c.g, c.b
end
local function add(e)
  if not ui then return end
  ui.msg:AddMessage(line(e))
end

local function setMode(m)
  BivouacDB.chatMode = m
  for _, b in ipairs(ui.modes) do b:SetEnabled(b.mode ~= m) end
  ui.to:SetShown(m == "WHISPER")
  ui.input:ClearAllPoints()
  if m == "WHISPER" then ui.input:SetPoint("LEFT", ui.to, "RIGHT", 10, 0) else ui.input:SetPoint("BOTTOMLEFT", 8, 4) end
  ui.input:SetWidth(m == "WHISPER" and 470 or 590)
end

local function sendLine()
  local text = ui.input:GetText()
  if text == "" then ui.input:ClearFocus() return end
  local m = BivouacDB.chatMode or "GUILD"
  local target = m == "WHISPER" and ui.to:GetText() or nil
  if m == "WHISPER" and (not target or target == "") then ns.Say("type a name to whisper first.") return end
  local ok, err = pcall(SendChatMessage, text, m, nil, target)
  if not ok then ns.Say("could not send: " .. tostring(err)) end
  ui.input:SetText("")
  ui.input:ClearFocus()
end

local function build(pg)
  ui = {}
  ui.msg = CreateFrame("ScrollingMessageFrame", nil, pg)
  ui.msg:SetPoint("TOPLEFT", 4, 0)
  ui.msg:SetPoint("BOTTOMRIGHT", -4, 60)
  ui.msg:SetFontObject(GameFontHighlight)
  ns.Font(ui.msg)
  ui.msg:SetJustifyH("LEFT")
  ui.msg:SetFading(false)
  ui.msg:SetMaxLines(KEEP)
  ui.msg:SetHyperlinksEnabled(true)
  ui.msg:EnableMouseWheel(true)
  ui.msg:SetScript("OnMouseWheel", function(self, d) if d > 0 then self:ScrollUp() else self:ScrollDown() end end)
  ui.msg:SetScript("OnHyperlinkClick", function(_, link, text, button)
    local name = link:match("^player:([^:]+)")
    if name and button == "LeftButton" then
      ui.to:SetText(name) setMode("WHISPER") ui.input:SetFocus()
    else
      pcall(SetItemRef, link, text, button)
    end
  end)
  local bg = pg:CreateTexture(nil, "BACKGROUND")
  bg:SetPoint("TOPLEFT", ui.msg, -4, 4) bg:SetPoint("BOTTOMRIGHT", ui.msg, 4, -4)
  bg:SetColorTexture(0, 0, 0, 0.35)

  ui.modes = {}
  for i, m in ipairs(MODES) do
    local b = ns.Button(pg, 84, m[2], function() setMode(m[1]) ui.input:SetFocus() end)
    b:SetPoint("BOTTOMLEFT", 4 + (i - 1) * 88, 32)
    b.mode = m[1]
    ui.modes[i] = b
  end
  ui.to = CreateFrame("EditBox", nil, pg, "InputBoxTemplate")
  ui.to:SetSize(100, 22) ui.to:SetPoint("BOTTOMLEFT", 10, 4) ui.to:SetAutoFocus(false)
  ns.Font(ui.to)
  ui.to:SetScript("OnEnterPressed", function() ui.input:SetFocus() end)
  ui.input = CreateFrame("EditBox", nil, pg, "InputBoxTemplate")
  ui.input:SetHeight(22) ui.input:SetAutoFocus(false) ui.input:SetMaxLetters(255)
  ns.Font(ui.input)
  ui.input:SetScript("OnEnterPressed", sendLine)
  ui.input:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
  local copy = ns.Button(pg, 90, "Copy chat", function()
    local lines = {}
    for _, e in ipairs(log) do lines[#lines + 1] = (line(e)) end
    ns.Copy("Chat", table.concat(lines, "\n"))
  end)
  copy:SetPoint("BOTTOMRIGHT", -4, 32)
  setMode(BivouacDB.chatMode or "GUILD")
  for _, e in ipairs(log) do add(e) end
end

ns.On("PLAYER_LOGIN", function()
  BivouacDB.chat = BivouacDB.chat or {}
  log = BivouacDB.chat
end)
for ev in pairs(EVENTS) do
  ns.On(ev, function(text, who)
    if not log then return end
    local e = { ev = ev, who = who, text = text, t = time() }
    log[#log + 1] = e
    while #log > KEEP do table.remove(log, 1) end
    add(e)
  end)
end

ns.Page("signal", build, function() end)
