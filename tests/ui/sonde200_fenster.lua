-- 1.11.0 net: the window of /dn probe net (NetProbeUI.lua): readable and without overlap in every cover and language, on
-- both pages; the buttons run the steps, the results stand beside them (today and an earlier day), closing it leaves
-- the channel, hiding the whole interface does not. The other tester is a stand-in that answers. All names are made up.
-- Call from the project root: luajit tests/ui/sonde200_fenster.lua .
local DIR = (arg[1] or "."):gsub("/+$", "")
local K = dofile(DIR .. "/tests/ui/layout_kit.lua")(DIR, "sonde200_fenster")
local check = K.check
local LANGS = { "deDE", "enUS", "frFR", "esES", "itIT", "ptBR", "ruRU", "koKR", "zhCN", "zhTW", "svSE", "nbNO", "daDK",
  "fiFI", "nlNL", "plPL", "csCZ", "huHU", "hrHR", "ukUA", "trTR" }

-- a world with a channel and one other tester who answers after 0.2 s (S.partner = false: nobody there)
local function world(lang, theme, probe)
  local S = { partner = true, slots = { "General", "Trade" }, joins = 0, sent = 0 }
  local ns = K.world(lang, { ui = { "Alert.lua", "UI.lua", "Extras.lua", "NetProbeUI.lua" }, before = function(AM)
    AM.FILES[#AM.FILES + 1] = "NetProbe.lua"
    _G.DeathNoteDB = { version = 4, settings = { firstRun = "done", lang = lang, ui = { theme = theme } },
      enemies = {}, deaths = {}, probe = probe and { net = probe } or nil }
    _G.date = _G.date or os.date
    _G.JoinTemporaryChannel = function(n) S.joins = S.joins + 1; S.slots[3] = n end
    _G.LeaveChannelByName = function(n) if S.slots[3] == n then S.slots[3] = nil end end
    _G.GetChannelName = function(q)
      for i, n in pairs(S.slots) do if i == tonumber(q) or n == q then return i, n end end
      return 0
    end
    _G.SetChannelPassword = function(_, pw) S.pw = pw end
    _G.C_ChatInfo.SendAddonMessage = function(prefix, text, channel, target)
      if channel ~= "CHANNEL" and channel ~= "YELL" then return 0 end
      S.sent = S.sent + 1
      if S.code then return S.code end
      if channel == "CHANNEL" and target ~= "3" then return 7 end
      local n, session = text:match("^P1\t[NEG]\t(%d+)\t(%d+)")
      if S.partner and n then
        AM.timers[#AM.timers + 1] = { at = AM.now + 0.2, fn = function()
          AM.FireEvent("CHAT_MSG_ADDON", prefix, table.concat({ "P1", "A", n, session, "Varorak Narenmar-Forever", "Horde", "PvP", "1", "" }, "\t"),
            channel, "Berta Senf-Forever")
        end }
      end
      return 0
    end
  end })
  ns.HandleSlash("probe net")
  return ns, S, ns.NetProbeUI.Frame()
end

local function rect(f) return K.BM.RectUI(f) end
-- the visible texts and buttons of the window: inside of it, no two on each other, no button, head or note cut
local function layout(id, W)
  local list = {}
  for _, o in ipairs(K.BM.frames) do
    if o ~= W and K.under(o, W) and o:IsVisible() then
      local isText = type(o._text) == "string" and o._text ~= "" and o._parent and not (o._parent.text == o)
      local isButton = o.text and o._scripts and o._scripts.OnClick
      if isText or isButton then list[#list + 1] = o end
    end
  end
  local wl, wb, wr, wt = rect(W)
  local bad
  local r = {}
  for i, o in ipairs(list) do
    local l, b, rr, t = rect(o)
    if o._text and not o.text then
      -- the text's own height (lines in its size)
      local lines = K.BM.Lines(o)
      b = t - lines * (o._fontSize or 11) * K.BM.LINE
    end
    r[i] = { l, b, rr, t }
    if l < wl - 0.5 or rr > wr + 0.5 or b < wb - 0.5 or t > wt + 0.5 then bad = "ausserhalb: " .. tostring(o._text or o.text._text) end
  end
  for i = 1, #list do
    for j = i + 1, #list do
      local p, q = r[i], r[j]
      if p[1] < q[3] - 0.5 and q[1] < p[3] - 0.5 and p[2] < q[4] - 0.5 and q[2] < p[4] - 0.5 then
        bad = ("%s / %s"):format(tostring(list[i]._text or list[i].text._text), tostring(list[j]._text or list[j].text._text))
      end
    end
  end
  check(id .. ": nichts ueberlappt, alles im Fenster (" .. #list .. ")", #list > 10 and not bad, bad or #list)
  local cut
  for _, o in ipairs(list) do
    local fs = o.text or o
    if fs.cut then
      if W.steps:IsVisible() then cut = fs.full or fs._text
      elseif not fs.tipOwner then cut = "ohne Tipp: " .. tostring(fs._text) end
    end
  end
  check(id .. ": nichts abgeschnitten", not cut, cut)
end

-- contrast of a text on the paper of the cover (WCAG), its alpha mixed in
local function lum(c)
  local function f(v) return v <= 0.03928 and v / 12.92 or ((v + 0.055) / 1.055) ^ 2.4 end
  return 0.2126 * f(c[1]) + 0.7152 * f(c[2]) + 0.0722 * f(c[3])
end
local function contrast(ink, a, paper)
  local m = {}
  for i = 1, 3 do m[i] = ink[i] * a + paper[i] * (1 - a) end
  local x, y = lum(m), lum(paper)
  if x < y then x, y = y, x end
  return (x + 0.05) / (y + 0.05)
end

-- the longest results: every step of an earlier day, all kinds of reasons
local function longProbe()
  local d = {}
  local kinds = { { "go" }, { "no", "oneway" }, { "unclear", "noack" }, { "no", "refused", "NOT_ALLOWED_IN_CHANNEL" }, { "no", "code", "7" } }
  for i = 1, 12 do
    local k = kinds[(i - 1) % #kinds + 1]
    d["s" .. i] = { res = k[1], why = k[2], info = k[3] or "0.31 s, Berta Senf-Forever, code 0", at = 1 }
  end
  d.s7 = { res = "unclear", why = "states", info = "combat 0/0, instance 0/0, reload 0/0, zone 0/0", at = 1 }
  return { days = { ["2001-01-01"] = d } }
end

for _, theme in ipairs({ "notebook", "harbor", "trade", "parchment" }) do
  for _, lang in ipairs(LANGS) do
    local id = theme .. " " .. lang
    local ns, S, W = world(lang, theme, longProbe())
    check(id .. ": Fenster offen, kein Beitritt", W and W:IsVisible() and S.joins == 0 and S.sent == 0)
    layout(id .. " leer", W)
    local rows = W.steps.rows
    -- every hint and every reason in the note
    S.partner = false
    for i = 1, 12 do
      K.ns.NetProbe.DB().days[ns.NetProbe.Day()] = nil
      rows[i].button._scripts.OnClick(rows[i].button)
      if i == 1 or i == 7 or i == 8 then layout(id .. " laeuft " .. i, W) end
      K.tick(3); K.tick(60); K.tick(15)
      layout(id .. " Schritt " .. i, W)
    end
    W.flip._scripts.OnClick(W.flip)
    layout(id .. " Ergebnis", W)
    W.close._scripts.OnClick(W.close)
    check(id .. ": zu und Kanal verlassen", not W:IsShown() and S.slots[3] == nil and not ns.NetProbe.IsOpen())
    check(id .. ": keine Fehler", #K.AM.errors == 0 and #K.BM.violations == 0, K.AM.errors[1] or K.BM.violations[1])
  end
  local Look = K.ns.Look
  local fb = { Look.FB("paper") }
  local paper = type(fb[1]) == "table" and fb[1] or fb
  check(theme .. ": Tinte lesbar", contrast(Look.INK, 0.75, paper) >= 4.5, contrast(Look.INK, 0.75, paper))
  check(theme .. ": rote Tinte lesbar", contrast(Look.RED_INK, 1, paper) >= 4.5, contrast(Look.RED_INK, 1, paper))
end

-- the buttons run the steps
do
  local ns, S, W = world("deDE", "notebook", { days = { ["2001-01-01"] = { s1 = { res = "no", why = "code", info = "7", at = 1 } } } })
  local L, N, rows = ns.L, ns.NetProbe, W.steps.rows
  check("frueherer Tag steht daneben", rows[1].earlier._text == L.NP_NO and W.steps.earlier._text == "2001-01-01", rows[1].earlier._text)
  rows[1].button._scripts.OnClick(rows[1].button)
  check("laeuft: steht unten", W.steps.note._text:find("1  " .. L.NP_S1, 1, true) ~= nil, W.steps.note._text)
  rows[2].button._scripts.OnClick(rows[2].button)
  check("waehrenddessen kein zweiter Schritt", N.Busy() == 1)
  K.tick(3); K.tick(1)
  check("Schritt 1 geht", rows[1].today._text == L.NP_GO, rows[1].today._text)
  check("Kanal mit Nummer", W.steps.channel._text == "RevengeBookNet1 (/3)", W.steps.channel._text)
  check("beide Tage nebeneinander", rows[1].earlier._text == L.NP_NO)
  check("naechster Schritt steht unten", W.steps.note._text:find("2  " .. L.NP_S2, 1, true) ~= nil, W.steps.note._text)
  S.code = 7
  rows[3].button._scripts.OnClick(rows[3].button); K.tick(1)
  check("Ablehnung steht als 'geht nicht' mit Code", rows[3].today._text == L.NP_NO and W.steps.note._text:find("7", 1, true) ~= nil, W.steps.note._text)
  check("Tipp nennt den Code", K.hover(rows[3].button):find("7", 1, true) ~= nil, K.hover(rows[3].button))
  S.code = nil
  W.steps.pass._scripts.OnClick(W.steps.pass); K.tick(1.5)
  check("Passwort gesetzt", S.pw == "probe", S.pw)
  K.tick(6)
  check("Passwort wieder weg", S.pw == "", S.pw)
  K.tick(5)
  W.flip._scripts.OnClick(W.flip)
  check("Ergebnis: Zeile je Schritt, Weiche, Satz", W.report.lines[12]._text ~= "" and W.report.switch._text == L.NP_YELLOW
    and W.report.suggest._text == L.NP_SUGGEST and L.NP_SUGGEST == "Vorschlag, die Entscheidung trifft der Mensch.", W.report.switch._text)
  -- Alt+Z hides everything: the window stays, the channel too; Esc closes it (UISpecialFrames hides it)
  local onHide = W._scripts.OnHide
  onHide(W)
  check("Alt+Z ist kein Schliessen", N.IsOpen() and S.slots[3] ~= nil)
  local listed = false
  for _, n in ipairs(rawget(K.G, "UISpecialFrames") or {}) do if n == "DeathNoteNetProbe" then listed = true end end
  check("Esc kennt das Fenster", listed)
  W:Hide()
  check("Esc verlaesst den Kanal", not N.IsOpen() and S.slots[3] == nil)
  ns.HandleSlash("probe net")
  check("wieder offen: Seite der Schritte, Ergebnis noch da", W.steps:IsVisible() and rows[1].today._text == L.NP_GO and S.slots[3] == nil)
  check("keine Fehler", #K.AM.errors == 0 and #K.BM.violations == 0, K.AM.errors[1] or K.BM.violations[1])
end
K.done("window of the channel test, 4 covers x 21 languages")
