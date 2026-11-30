-- Bivouac: stores

local ADDON, ns = ...
local ui

local function hasBank() return type(GetNumGuildBankTabs) == "function" and type(GetGuildBankItemInfo) == "function" end

local function readBank()
  if not hasBank() then return end
  local snap = { t = time(), items = {} }
  local ok, n = pcall(GetNumGuildBankTabs)
  for tab = 1, (ok and n or 0) do
    for slot = 1, 98 do
      local okI, _, count = pcall(GetGuildBankItemInfo, tab, slot)
      local link = okI and GetGuildBankItemLink and GetGuildBankItemLink(tab, slot)
      local name = link and link:match("%[(.-)%]")
      if name then snap.items[name] = (snap.items[name] or 0) + (count or 1) end
    end
  end
  BivouacDB.bank = snap
  ns.Refresh("stores")
end

local function refresh()
  if not ui then return end
  if not hasBank() then
    ui.bank:SetText("|cff888888This client has no guild bank.|r")
  else
    local s = BivouacDB.bank
    if not s then
      ui.bank:SetText("This client has a guild bank. Open it at a guild vault once and its stock shows here.")
    else
      local list = {}
      for name, n in pairs(s.items) do list[#list + 1] = name .. " " .. n end
      table.sort(list)
      ui.bank:SetText("Read " .. date("%d %b %H:%M", s.t) .. "\n" .. (#list > 0 and table.concat(list, ", ") or "empty"))
    end
  end
  ui.mailHint:SetText(MailFrame and MailFrame:IsShown() and "Mailbox open." or "|cff888888Open a mailbox first.|r")
end

local function build(pg)
  ui = {}
  local h1 = ns.Text(pg, 1) h1:SetPoint("TOPLEFT", 4, 0) h1:SetText("Guild bank") h1:SetTextColor(1, 0.82, 0)
  ui.bank = ns.Text(pg, -1) ui.bank:SetPoint("TOPLEFT", 8, -22) ui.bank:SetWidth(596) ui.bank:SetJustifyH("LEFT")
  local h2 = ns.Text(pg, 1) h2:SetPoint("TOPLEFT", 4, -170) h2:SetText("Mail a skirmisher") h2:SetTextColor(1, 0.82, 0)
  ui.to = CreateFrame("EditBox", nil, pg, "InputBoxTemplate")
  ui.to:SetSize(160, 22) ui.to:SetPoint("TOPLEFT", 10, -194) ui.to:SetAutoFocus(false)
  ns.Font(ui.to)
  local fill = ns.Button(pg, 120, "Fill the mail", function()
    if not (MailFrame and MailFrame:IsShown()) then ns.Say("open a mailbox first.") return end
    pcall(MailFrameTab_OnClick, nil, 2)
    if SendMailNameEditBox then SendMailNameEditBox:SetText(ui.to:GetText()) end
    if SendMailSubjectEditBox then SendMailSubjectEditBox:SetText("From the Quartermaster") SendMailSubjectEditBox:SetFocus() end
  end)
  fill:SetPoint("LEFT", ui.to, "RIGHT", 10, 0)
  ui.mailHint = ns.Text(pg, -2) ui.mailHint:SetPoint("LEFT", fill, "RIGHT", 10, 0)
end

ns.On("GUILDBANKFRAME_OPENED", function() C_Timer.After(1.5, readBank) end)
ns.On("GUILDBANKBAGSLOTS_CHANGED", function() C_Timer.After(1.5, readBank) end)
ns.On("PLAYER_INTERACTION_MANAGER_FRAME_SHOW", function(kind)
  if Enum and Enum.PlayerInteractionType and kind == Enum.PlayerInteractionType.GuildBanker then C_Timer.After(1.5, readBank) end
end)
ns.On("MAIL_SHOW", function() ns.Refresh("stores") end)
ns.On("MAIL_CLOSED", function() ns.Refresh("stores") end)
ns.Page("stores", build, refresh)
