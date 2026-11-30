-- Bivouac: bivouac

local ADDON, ns = ...
ns.ICON = "Interface\\Icons\\"
ns.CAMP = "ability_racial_makecamp"
ns.ABOUT = "Bushwhack is a roleplay faction of bold, clever skirmishers, Rogues and Night Elves sworn to the ambush and the gambit. "
  .. "In character we scheme, bargain and deceive at the table, then strike from the brush in the field, fearless but never reckless. "
  .. "A council of nine runs the Faction, and ranks keep moving, won and lost through gambits rather than gear. "
  .. "Defeat is welcome, boldness is its own reward, and there is no room for out of character drama."

ns.POSTS = {
  { id = "scout", name = "Vell Nightbrook", title = "Scout", job = "Eyes on the field. Where our skirmishers are and who else is out there.",
    face = "achievement_character_nightelf_female" },
  { id = "signal", name = "Garran Ninefingers", title = "Signaller", job = "Guild, officer, party and whisper chat in one place.",
    face = "achievement_character_nightelf_male" },
  { id = "drill", name = "Dovra Kettlehand", title = "Drillmaster", job = "Musters, battlegrounds, group quests, ambush grounds and gambits.",
    face = "achievement_character_human_female" },
  { id = "recruit", name = "Tamsin Rook", title = "Recruiter", job = "The roster and new blood.",
    face = "ability_mage_studentofthemind" },
  { id = "stores", name = "Brannoc Ashgrove", title = "Quartermaster", job = "Stores, wishes, surplus and where to get things.",
    face = "achievement_character_dwarf_male" },
  { id = "scribe", name = "Ilsa Quillmoss", title = "Scribe", job = "The guild's word, its ranks and the kill tally. Nothing is ever erased.",
    face = "achievement_character_gnome_female" },
}

local W, H, TOP = 631, 484, 66
local f, tabs, head, body
local pages, builders, refreshers = {}, {}, {}

function ns.Page(id, build, refresh) builders[id], refreshers[id] = build, refresh end
function ns.IsOpen(id) return f and f:IsShown() and not BivouacDB.min and BivouacDB.tab and ns.POSTS[BivouacDB.tab].id == id end
function ns.Refresh(id) if ns.Member and not ns.Member() then return end if ns.IsOpen(id) and refreshers[id] then pcall(refreshers[id], pages[id]) end end
function ns.Say(msg) DEFAULT_CHAT_FRAME:AddMessage("|cffffd100Bivouac:|r " .. msg) end

local function fontFor(delta)
  delta = delta or 0
  if delta >= 6 then return "GameFontNormalHuge" end
  if delta >= 3 then return "GameFontNormalLarge" end
  if delta >= 1 then return "GameFontNormal" end
  if delta >= -1 then return "GameFontHighlight" end
  return "GameFontHighlightSmall"
end
function ns.Font(fs, delta)
  local obj = _G[fontFor(delta)] or GameFontHighlight
  if fs.SetFontObject then fs:SetFontObject(obj) end
  return fs
end
function ns.Text(parent, delta, layer)
  local fs = parent:CreateFontString(nil, layer or "OVERLAY", fontFor(delta))
  fs:SetJustifyH("LEFT")
  return fs
end

function ns.Button(parent, w, label, onClick)
  local b = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
  b:SetSize(w, 22)
  b:SetText(label)
  if b:GetFontString() then ns.Font(b:GetFontString(), -1) end
  b:SetScript("OnClick", onClick)
  return b
end

-- game window frames: the portrait frame (bronze metal, round portrait) for the camp, the plain panel for the rest
local function made(kind, name, parent, template)
  local ok, fr = pcall(CreateFrame, kind, name, parent, template)
  if ok and fr then return fr end
end
local function setTitle(fr, text)
  if fr.SetTitle then pcall(fr.SetTitle, fr, text) end
  local t = fr.TitleText or (fr.TitleContainer and fr.TitleContainer.TitleText)
  if t then t:SetText(text) end
  fr.TitleLabel = t
  return t
end
function ns.Window(name, w, h, portrait)
  local fr = made("Frame", name, UIParent, portrait and "PortraitFrameTemplate" or "DefaultPanelTemplate")
  local native = fr and (fr.NineSlice or fr.TitleContainer)
  if not native then
    if fr then fr:Hide() end
    fr = made("Frame", name and name .. "Basic", UIParent, "BasicFrameTemplateWithInset") or CreateFrame("Frame", name, UIParent)
  end
  fr:SetSize(w, h)
  fr:SetToplevel(true)
  fr:SetClampedToScreen(true)
  fr:SetMovable(true) fr:EnableMouse(true) fr:RegisterForDrag("LeftButton")
  fr:SetScript("OnDragStart", fr.StartMoving)
  fr:SetScript("OnDragStop", fr.StopMovingOrSizing)
  if not fr.CloseButton then
    local x = made("Button", nil, fr, "UIPanelCloseButtonDefaultAnchors") or made("Button", nil, fr, "UIPanelCloseButton")
    if x and not x:GetPoint() then x:SetPoint("TOPRIGHT", -2, 1) end
    fr.CloseButton = x
  end
  if fr.CloseButton then fr.CloseButton:SetScript("OnClick", function() fr:Hide() end) end
  local inset = made("Frame", nil, fr, "InsetFrameTemplate")
  if inset and native then
    inset:SetPoint("TOPLEFT", portrait and 4 or 9, -24 - (portrait and 36 or 0))
    inset:SetPoint("BOTTOMRIGHT", -6, 4)
    inset:SetFrameLevel(fr:GetFrameLevel() + 1)
    fr.Inset = inset
  elseif inset then inset:Hide() end
  if not fr.TitleLabel then setTitle(fr, "") end
  if name then tinsert(UISpecialFrames, fr:GetName()) end
  fr:Hide()
  return fr
end
ns.SetTitle = setTitle

local copyBox
local function plainText(s)
  return ((s or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|H.-|h(.-)|h", "%1"):gsub("|T.-|t", ""))
end
function ns.Copy(title, text)
  if not copyBox then
    copyBox = ns.Window("BivouacCopyFrame", 460, 260)
    copyBox:SetPoint("CENTER")
    copyBox:SetFrameStrata("FULLSCREEN_DIALOG")
    copyBox.title = copyBox.TitleLabel
    local hint = ns.Text(copyBox, -2) hint:SetPoint("TOPRIGHT", -12, -32) hint:SetTextColor(0.5, 0.5, 0.5) hint:SetText("Select text, then Ctrl+C")
    local sf = CreateFrame("ScrollFrame", nil, copyBox, "UIPanelScrollFrameTemplate")
    sf:SetPoint("TOPLEFT", 16, -48) sf:SetPoint("BOTTOMRIGHT", -34, 14)
    copyBox.edit = CreateFrame("EditBox", nil, sf)
    copyBox.edit:SetMultiLine(true) copyBox.edit:SetAutoFocus(false) copyBox.edit:SetWidth(400)
    copyBox.edit:SetFontObject(GameFontHighlight)
    copyBox.edit:SetScript("OnEscapePressed", function() copyBox:Hide() end)
    sf:SetScrollChild(copyBox.edit)
  end
  copyBox.title:SetText(title or "Copy")
  copyBox.edit:SetText(plainText(text))
  copyBox:Show()
  copyBox.edit:ClearFocus()
  copyBox.edit:HighlightText(0, 0)
end
local function pageText(frame, out)
  out = out or {}
  for _, r in ipairs({ frame:GetRegions() }) do
    if r.GetText and r:IsShown() and r:GetText() and r:GetText() ~= "" then out[#out + 1] = { r:GetTop() or 0, r:GetLeft() or 0, r:GetText() } end
  end
  for _, c in ipairs({ frame:GetChildren() }) do
    if c:IsShown() then
      if c.GetText and c:GetObjectType() == "EditBox" and c:GetText() ~= "" then out[#out + 1] = { c:GetTop() or 0, c:GetLeft() or 0, c:GetText() }
      elseif c:GetObjectType() ~= "Button" or c.txt then pageText(c, out) end
    end
  end
  return out
end
function ns.CopyPage(frame, title)
  local list = pageText(frame)
  table.sort(list, function(a, b) if math.abs(a[1] - b[1]) > 3 then return a[1] > b[1] end return a[2] < b[2] end)
  local lines = {}
  for _, e in ipairs(list) do lines[#lines + 1] = e[3] end
  ns.Copy(title, table.concat(lines, "\n"))
end

function ns.PlayerMenu(fullName)
  local name, realm = fullName:match("^([^%-]+)%-?(.*)$")
  local ok = pcall(function()
    UnitPopup_OpenMenu("FRIEND", { name = name, server = realm ~= "" and realm or nil, chatTarget = fullName })
  end)
  if not ok then ok = pcall(FriendsFrame_ShowDropdown, fullName, true) end
  if not ok then ns.Copy("Name", fullName) end
end
function ns.Rows(parent, n, top, width, onClick)
  local list = {}
  for i = 1, n do
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(width or 600, 18)
    b:SetPoint("TOPLEFT", 4, top - (i - 1) * 19)
    b:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
    b.sel = b:CreateTexture(nil, "BACKGROUND") b.sel:SetAllPoints() b.sel:SetColorTexture(1, 0.82, 0, 0.15) b.sel:Hide()
    b.txt = ns.Text(b, -1)
    b.txt:SetPoint("LEFT", 4, 0) b.txt:SetJustifyH("LEFT") b.txt:SetWidth((width or 600) - 8) b.txt:SetWordWrap(false)
    b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    b:SetScript("OnClick", function(self, button)
      if button == "RightButton" then
        if self.player then ns.PlayerMenu(self.player) else ns.Copy("Line", self.txt:GetText()) end
      elseif onClick then onClick(self, button) end
    end)
    list[i] = b
  end
  return list
end

local function icon(parent, size, tex)
  local b = CreateFrame("Button", nil, parent)
  b:SetSize(size, size)
  b.t = b:CreateTexture(nil, "ARTWORK")
  b.t:SetAllPoints()
  b.t:SetTexture(ns.ICON .. tex)
  b.t:SetTexCoord(0.07, 0.93, 0.07, 0.93)
  b:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
  return b
end
ns.IconButton = icon

local function openPost(i)
  BivouacDB.tab = i
  local p = ns.POSTS[i]
  head.face:SetTexture(ns.ICON .. p.face)
  head.name:SetText(p.name)
  head.role:SetText(p.title)
  head.job:SetText(p.job)
  for j, t in ipairs(tabs) do t:SetChecked(j == i) end
  for _, pg in pairs(pages) do pg:Hide() end
  local pg = pages[p.id]
  if not pg then
    pg = CreateFrame("Frame", nil, body)
    pg:SetPoint("TOPLEFT", 18, -TOP - 56)
    pg:SetPoint("BOTTOMRIGHT", -18, 64)
    pages[p.id] = pg
    pg:EnableMouse(true)
    pg:SetScript("OnMouseUp", function(self, button) if button == "RightButton" then ns.CopyPage(self, p.title) end end)
    if builders[p.id] then
      local ok, err = pcall(builders[p.id], pg)
      if not ok then ns.Say("the " .. p.title .. " page failed to build: " .. tostring(err)) end
    else
      local soon = ns.Text(pg, 2)
      soon:SetPoint("CENTER")
      soon:SetTextColor(0.5, 0.5, 0.5)
      soon:SetText("Post not manned yet.")
    end
  end
  pg:Show()
  ns.Refresh(p.id)
end

local function setMin(on)
  BivouacDB.min = on or nil
  body:SetShown(not on)
  f:SetHeight(on and 64 or H)
  if f.Inset then f.Inset:SetShown(not on) end
  for _, t in ipairs(tabs) do t:SetShown(not on) end
  f.minBtn:SetNormalTexture(on and "Interface\\Buttons\\UI-Panel-BiggerButton-Up" or "Interface\\Buttons\\UI-Panel-SmallerButton-Up")
  f.minBtn:SetPushedTexture(on and "Interface\\Buttons\\UI-Panel-BiggerButton-Down" or "Interface\\Buttons\\UI-Panel-SmallerButton-Down")
  if not on then ns.Refresh(ns.POSTS[BivouacDB.tab].id) end
  if ns.GateRefresh then ns.GateRefresh() end
end

local function build()
  f = ns.Window("BivouacFrame", W, H, true)
  f:SetPoint("TOP", UIParent, "TOP", 0, -120)
  f:SetFrameStrata("MEDIUM")
  ns.SetTitle(f, "Bivouac")
  local portrait = f.portrait or f.Portrait or (f.PortraitContainer and f.PortraitContainer.portrait)
  if portrait and portrait.SetTexture then
    if SetPortraitToTexture then pcall(SetPortraitToTexture, portrait, ns.ICON .. "ability_hunter_camouflage")
    else portrait:SetTexture(ns.ICON .. "ability_hunter_camouflage") end
  end
  local guild = ns.Text(f, 1)
  guild:SetPoint("TOP", 0, -34)
  guild:SetText("Bushwhack Guild")
  local alpha = ns.Text(f, 9)
  alpha:SetPoint("BOTTOM", f, "TOP", 0, 4)
  alpha:SetText("|cffff2020ALPHA|r  |cffffd100UNDER CONSTRUCTION|r")
  local close = f.CloseButton
  f.minBtn = CreateFrame("Button", nil, f)
  f.minBtn:SetSize(24, 24)
  f.minBtn:SetPoint("RIGHT", close, "LEFT", 4, 0)
  f.minBtn:SetFrameLevel(close:GetFrameLevel())
  f.minBtn:SetHighlightTexture("Interface\\Buttons\\UI-Panel-MinimizeButton-Highlight", "ADD")
  f.minBtn:SetScript("OnClick", function() setMin(not BivouacDB.min) end)
  local about = icon(f, 18, "inv_letter_15")
  about:SetPoint("TOPRIGHT", -12, -32)
  about:SetScript("OnClick", function() ns.Copy("About Bushwhack", ns.ABOUT) end)
  about:SetScript("OnEnter", function(self) GameTooltip:SetOwner(self, "ANCHOR_BOTTOM") GameTooltip:SetText("About") GameTooltip:Show() end)
  about:SetScript("OnLeave", GameTooltip_Hide)
  f.update = icon(f, 18, "ability_evoker_rewind2")
  f.update:SetPoint("RIGHT", about, "LEFT", -6, 0)
  f.update:SetScript("OnClick", function() ns.ShowUpdate() end)
  f.update:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
    GameTooltip:SetText(ns.newer and ("Update available: " .. ns.newer) or "Check for updates")
    GameTooltip:Show()
  end)
  f.update:SetScript("OnLeave", GameTooltip_Hide)
  f.update.glow = f.update:CreateTexture(nil, "OVERLAY")
  f.update.glow:SetTexture("Interface\\Buttons\\CheckButtonHilight")
  f.update.glow:SetBlendMode("ADD")
  f.update.glow:SetAllPoints()
  f.update.glow:SetShown(ns.newer ~= nil)

  body = CreateFrame("Frame", nil, f)
  body:SetAllPoints()
  body:SetFrameLevel(f:GetFrameLevel() + 5)

  local big = made("Button", nil, body, "SharedButtonLargeTemplate") or made("Button", nil, body, "UIPanelButtonTemplate")
  big:SetSize(300, 42)
  big:SetPoint("BOTTOMRIGHT", -18, 16)
  big:SetScript("OnClick", function() ns.ShowUpdate() end)
  big:SetScript("OnEnter", f.update:GetScript("OnEnter"))
  big:SetScript("OnLeave", GameTooltip_Hide)
  big:SetText("CHECK FOR UPDATES")
  big:SetNormalFontObject(GameFontNormalLarge)
  big:SetHighlightFontObject(GameFontHighlightLarge)
  local hourglass = big:CreateTexture(nil, "OVERLAY")
  hourglass:SetSize(30, 30)
  hourglass:SetPoint("LEFT", 10, 0)
  hourglass:SetTexture(ns.ICON .. "ability_evoker_rewind2")
  hourglass:SetTexCoord(0.07, 0.93, 0.07, 0.93)
  big.glow = big:CreateTexture(nil, "OVERLAY")
  big.glow:SetTexture("Interface\\Buttons\\UI-Panel-Button-Glow")
  big.glow:SetTexCoord(0, 0.625, 0, 0.6875)
  big.glow:SetBlendMode("ADD")
  big.glow:SetPoint("TOPLEFT", -12, 9)
  big.glow:SetPoint("BOTTOMRIGHT", 12, -9)
  local pulse = big.glow:CreateAnimationGroup()
  local fade = pulse:CreateAnimation("Alpha")
  fade:SetFromAlpha(0.15) fade:SetToAlpha(1) fade:SetDuration(0.8)
  pulse:SetLooping("BOUNCE")
  pulse:Play()
  f.bigUpdate = big
  if ns.newer then big:SetText("UPDATE NOW") end
  local note = ns.Text(body, 1)
  note:SetPoint("LEFT", body, "BOTTOMLEFT", 20, 37)
  note:SetWidth(280) note:SetJustifyH("LEFT")
  note:SetText("Bivouac is under construction and improves constantly. Check for updates often.")

  -- side tabs down the right edge, like the character and profession windows
  tabs = {}
  for i, p in ipairs(ns.POSTS) do
    local t = CreateFrame("CheckButton", nil, f)
    t:SetSize(55, 55)
    t:SetPoint("TOPLEFT", f, "TOPRIGHT", 0, -30 - (i - 1) * 57)
    local function art(layer, atlas)
      local x = t:CreateTexture(nil, layer)
      x:SetAtlas(atlas)
      x:SetSize(55, 60)
      x:SetPoint("TOPLEFT", 0, 2.5)
      return x
    end
    art("BACKGROUND", "common-sidetab")
    t.Icon = t:CreateTexture(nil, "ARTWORK")
    t.Icon:SetSize(50, 50)
    t.Icon:SetPoint("TOPLEFT", -1.5, -2.5)
    t.Icon:SetTexture(ns.ICON .. p.face)
    local mask = t:CreateMaskTexture()
    mask:SetAtlas("common-sidetab-mask")
    mask:SetSize(55, 60)
    mask:SetPoint("TOPLEFT", 0, 2.5)
    t.Icon:AddMaskTexture(mask)
    t:SetCheckedTexture(art("OVERLAY", "common-sidetab-selected"))
    t:SetHighlightTexture(art("HIGHLIGHT", "common-sidetab-hover"))
    t:SetScript("OnClick", function() openPost(i) end)
    t:SetScript("OnEnter", function(self)
      GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
      GameTooltip:SetText(p.title)
      GameTooltip:Show()
    end)
    t:SetScript("OnLeave", GameTooltip_Hide)
    tabs[i] = t
  end

  head = CreateFrame("Frame", nil, body)
  head:SetPoint("TOPLEFT", 22, -TOP)
  head:SetSize(W - 44, 50)
  head:EnableMouse(true)
  head:SetScript("OnMouseUp", function(self, button) if button == "RightButton" then ns.CopyPage(self, "Post") end end)
  head.face = head:CreateTexture(nil, "ARTWORK")
  head.face:SetSize(46, 46)
  head.face:SetPoint("LEFT")
  head.face:SetTexCoord(0.07, 0.93, 0.07, 0.93)
  head.name = ns.Text(head, 3)
  head.name:SetPoint("TOPLEFT", head.face, "TOPRIGHT", 12, -2)
  head.role = ns.Text(head, -2)
  head.role:SetPoint("LEFT", head.name, "RIGHT", 10, 0)
  head.role:SetTextColor(0.5, 0.5, 0.5)
  head.job = ns.Text(head, -1)
  head.job:SetPoint("TOPLEFT", head.name, "BOTTOMLEFT", 0, -6)
  head.job:SetWidth(W - 120) head.job:SetJustifyH("LEFT")
  f:Hide()
end

local gate
local function gateRefresh()
  if not f then return end
  local member = ns.Member and ns.Member()
  for _, t in ipairs(tabs or {}) do t:SetShown(member and not BivouacDB.min) end
  if member then
    if gate then gate:Hide() end
    if not BivouacDB.min then body:Show() end
    return
  end
  body:Hide()
  if not gate then
    gate = CreateFrame("Frame", nil, f)
    gate:SetPoint("TOPLEFT", 18, -70) gate:SetPoint("BOTTOMRIGHT", -18, 16)
    gate:SetFrameLevel(f:GetFrameLevel() + 5)
    local rule = ns.Text(gate, 6) rule:SetPoint("TOP", 0, 0) rule:SetText("|cffff5040ROGUES AND NIGHT ELVES ONLY|r")
    local about = ns.Text(gate, 0)
    about:SetPoint("TOP", rule, "BOTTOM", 0, -18) about:SetWidth(W - 80) about:SetTextColor(1, 1, 1)
    about:SetText(ns.ABOUT)
    gate.btn = icon(gate, 64, "ability_druid_prowl")
    gate.btn:SetPoint("TOP", about, "BOTTOM", 0, -30)
    gate.btn:SetScript("OnClick", function() if ns.AskToJoin then ns.AskToJoin() end end)
    gate.btn:SetScript("OnEnter", function(self) GameTooltip:SetOwner(self, "ANCHOR_RIGHT") GameTooltip:SetText("Join the Gambit") GameTooltip:Show() end)
    gate.btn:SetScript("OnLeave", GameTooltip_Hide)
    local label = ns.Text(gate, 4) label:SetPoint("TOP", gate.btn, "BOTTOM", 0, -8) label:SetText("|cffffd100Join the Gambit|r")
    gate.why = ns.Text(gate, -1) gate.why:SetPoint("TOP", label, "BOTTOM", 0, -10) gate.why:SetTextColor(0.5, 0.5, 0.5)
  end
  local fit = ns.SelfFits and ns.SelfFits()
  local at = ns.AskedAt and ns.AskedAt() or 0
  local wait = time() - at < 300
  gate.btn:SetEnabled(fit and not wait)
  gate.btn.t:SetDesaturated(not fit or wait)
  gate.why:SetText(not fit and "Bushwhack takes Rogues and Night Elves only."
    or wait and ("Request sent at " .. date("%H:%M", at) .. ". A Bushwhack recruiter will invite you.")
    or "Press to send your request to every Bushwhack recruiter online.")
  gate:SetShown(not BivouacDB.min)
end
ns.GateRefresh = gateRefresh

local function toggle()
  if not f then build() openPost(BivouacDB.tab or 1) setMin(BivouacDB.min) end
  f:SetShown(not f:IsShown())
  if f:IsShown() then gateRefresh() ns.Refresh(ns.POSTS[BivouacDB.tab].id) end
end
ns.Toggle = toggle

local mm
local function placeMinimap()
  local a = math.rad(BivouacDB.mmAngle or 225)
  local r = Minimap:GetWidth() / 2 + 5
  mm:ClearAllPoints()
  mm:SetPoint("CENTER", Minimap, "CENTER", math.cos(a) * r, math.sin(a) * r)
end
local function buildMinimap()
  if mm or not Minimap then return end
  mm = CreateFrame("Button", "BivouacMinimapButton", Minimap)
  mm:SetSize(31, 31)
  mm:SetFrameStrata("MEDIUM") mm:SetFrameLevel(8)
  local disc = mm:CreateTexture(nil, "BACKGROUND")
  disc:SetTexture("Interface\\Minimap\\UI-Minimap-Background")
  disc:SetSize(20, 20) disc:SetPoint("TOPLEFT", 6, -6)
  local ic = mm:CreateTexture(nil, "ARTWORK")
  ic:SetTexture(ns.ICON .. "ability_hunter_camouflage")
  ic:SetSize(18, 18) ic:SetPoint("TOPLEFT", 7, -7)
  pcall(ic.SetMask, ic, "Interface\\CharacterFrame\\TempPortraitAlphaMask")
  local ring = mm:CreateTexture(nil, "OVERLAY")
  ring:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
  ring:SetSize(53, 53) ring:SetPoint("TOPLEFT")
  mm:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
  mm:RegisterForClicks("LeftButtonUp")
  mm:RegisterForDrag("LeftButton")
  mm:SetScript("OnClick", toggle)
  mm:SetScript("OnDragStart", function(self)
    self:SetScript("OnUpdate", function()
      local mx, my = Minimap:GetCenter()
      local px, py = GetCursorPosition()
      local s = Minimap:GetEffectiveScale()
      BivouacDB.mmAngle = math.deg(math.atan2(py / s - my, px / s - mx))
      placeMinimap()
    end)
  end)
  mm:SetScript("OnDragStop", function(self) self:SetScript("OnUpdate", nil) end)
  mm:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_LEFT")
    GameTooltip:SetText("Bivouac, Bushwhack Guild")
    GameTooltip:Show()
  end)
  mm:SetScript("OnLeave", GameTooltip_Hide)
  placeMinimap()
end

local evf, handlers = CreateFrame("Frame"), {}
function ns.On(e, fn)
  if not handlers[e] then
    if not pcall(evf.RegisterEvent, evf, e) then return false end
    handlers[e] = {}
  end
  table.insert(handlers[e], fn)
  return true
end
evf:SetScript("OnEvent", function(_, e, ...)
  for _, fn in ipairs(handlers[e]) do
    local ok, err = pcall(fn, ...)
    if not ok and not ns.reported then ns.reported = true ns.Say("an error in " .. e .. ": " .. tostring(err)) end
  end
end)

ns.On("ADDON_LOADED", function(name)
  if name ~= ADDON then return end
  BivouacDB = BivouacDB or {}
  if not ns.POSTS[BivouacDB.tab or 1] then BivouacDB.tab = 1 end
end)
ns.On("PLAYER_LOGIN", function() buildMinimap() end)
ns.On("PLAYER_GUILD_UPDATE", function() if ns.GateRefresh then ns.GateRefresh() end end)

ns.VERSION = "0.3.2"
ns.LINK = "https://raw.githubusercontent.com/SwordJourner/Bivouac/main/Bivouac.zip"
local VPREFIX = "BIVOUACV"
local function newer(a, b)
  local x, y = {}, {}
  for n in tostring(a):gmatch("%d+") do x[#x + 1] = tonumber(n) end
  for n in tostring(b):gmatch("%d+") do y[#y + 1] = tonumber(n) end
  for i = 1, math.max(#x, #y) do
    if (x[i] or 0) ~= (y[i] or 0) then return (x[i] or 0) > (y[i] or 0) end
  end
  return false
end
local SETUP = "The new version was not installed yet.\n\n"
  .. "If automatic updates are on, the download can take a minute. Wait, then click Install again.\n\n"
  .. "If they are not on yet, set them up once:\n"
  .. "1. Close the game.\n2. Open World of Warcraft\\_forever_\\Interface\\AddOns\\Bivouac\n"
  .. "3. Double click Update.bat and answer Y to turn on automatic updates.\n\n"
  .. "This is needed only once. After that the Update button installs new versions with one click.\n\n"
  .. "Manual download: " .. ns.LINK
StaticPopupDialogs.BIVOUAC_UPDATE = {
  text = "%s", button1 = OKAY, button2 = CANCEL, timeout = 0, whileDead = 1, hideOnEscape = 1,
  OnAccept = function(self, data)
    if data then BivouacDB.installing = data ReloadUI() end
  end,
}
function ns.ShowUpdate()
  if ns.newer then
    local d = StaticPopup_Show("BIVOUAC_UPDATE", "Bivouac " .. ns.newer .. " is available.\nYou have " .. ns.VERSION .. ".\n\nInstall now? Your interface will reload.")
    if d then d.data = ns.newer if d.button1 then d.button1:SetText("Install") end if d.button2 then d.button2:Show() end end
  else
    local d = StaticPopup_Show("BIVOUAC_UPDATE", "Bivouac " .. ns.VERSION .. "\n\nYou're up to date.")
    if d then d.data = nil if d.button1 then d.button1:SetText(OKAY) end if d.button2 then d.button2:Hide() end end
  end
end
-- after an Install click: if the version did not change, the updater is not running on this PC
ns.On("PLAYER_LOGIN", function()
  local want = BivouacDB.installing
  BivouacDB.installing = nil
  if want and newer(want, ns.VERSION) then
    C_Timer.After(3, function() ns.Copy("Update failed", SETUP) end)
  elseif want then
    C_Timer.After(3, function() ns.Say("updated to " .. ns.VERSION .. ".") end)
  end
end)
local lastAnswer = 0
local function sayVersion() if IsInGuild() then pcall(C_ChatInfo.SendAddonMessage, VPREFIX, ns.VERSION, "GUILD") end end
ns.On("PLAYER_LOGIN", function()
  pcall(C_ChatInfo.RegisterAddonMessagePrefix, VPREFIX)
  C_Timer.After(8, sayVersion)
end)
ns.On("CHAT_MSG_ADDON", function(prefix, msg, channel)
  if prefix ~= VPREFIX or channel ~= "GUILD" then return end
  if newer(msg, ns.VERSION) and (not ns.newer or newer(msg, ns.newer)) then
    ns.newer = msg
    ns.Say("update available: " .. msg .. " (you have " .. ns.VERSION .. "). Click Update in the Bivouac window, or type /bivouac update.")
    if f and f.update then f.update.glow:Show() end
    if f and f.bigUpdate then f.bigUpdate:SetText("UPDATE NOW") end
  elseif newer(ns.VERSION, msg) and time() - lastAnswer > 300 then
    lastAnswer = time()
    sayVersion()
  end
end)

SLASH_BIVOUAC1 = "/bivouac"
SLASH_BIVOUAC2 = "/biv"
SlashCmdList.BIVOUAC = function(arg)
  if arg and arg:lower():match("update") then ns.ShowUpdate() else toggle() end
end
