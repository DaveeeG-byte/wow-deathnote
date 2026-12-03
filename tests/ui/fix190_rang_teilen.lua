-- 1.9.0 fixer (D4): the switch "Share my rank with guild and friends" sends something to the guild, so it stands on
-- the House Rules sheet Guild, page 1, under SHARING (the cog of the guild tab opens that sheet), below the other
-- sharing switches and above WARN, not on the sheet Rap Sheet. The stored value (ledger.shareRank) is the same: an
-- old "off" stays off, a click writes it. The sheet Rap Sheet has the spacing of 1.8.0 again (rows of 24) and does not
-- scroll. The line news190 and the manual name the sheet Guild. Without Ranking.lua (an update without a client
-- restart, fixer E3) the switch is not there.
-- Usage: luajit tests/ui/fix190_rang_teilen.lua <project>. Names made up.
local J = dofile((arg[0]:match("^(.*)/") or ".") .. "/_mv164.lua")
local check = J.check

local function find(W, pred) for _, f in ipairs(W.BM.frames) do if pred(f) then return f end end end
local function switch(W) return find(W, function(f) return f._kind == "CheckButton" and f.opt and f.opt.path == "ledger.shareRank" end) end
local function openSheet(W, n)
  W.ns.UI.OpenPanel("settings"); W.tick()
  local tab = find(W, function(f) return f.page == n and f._scripts.OnClick end)
  if tab then tab._scripts.OnClick(tab); W.tick(); W.settle() end
  return tab
end

for _, code in ipairs({ "deDE", "enUS", "ruRU" }) do
  local db = { version = 5, settings = { welcomed = true, firstRun = "done", ledger = { shareRank = false } }, enemies = {}, deaths = {} }
  local W = J.world(code, { db = db })
  W.BM.measure = true
  local ns, L = W.ns, W.ns.L
  ns:Fire("TOGGLE_UI"); W.tick(); W.settle()
  openSheet(W, 3)
  local cb = switch(W)
  check(code .. ": Schalter auf Blatt Gilde sichtbar", cb and cb:IsVisible())
  check(code .. ": gespeicherter Wert bleibt (aus)", cb and not cb:GetChecked())
  -- under SHARING: below the last sharing switch, above the head WARN
  local share = find(W, function(f) return f._kind == "CheckButton" and f.opt and f.opt.path == "guild.layerSight" and f:IsVisible() end)
  local warn = find(W, function(f) return f._text and f._text:gsub(" ", "") == L.SET_SEC_WARN:gsub(" ", "") and f:IsVisible() end)
  check(code .. ": unter den Teilen-Schaltern", cb and share and cb:GetTop() < share:GetBottom(), cb and share and (cb:GetTop() .. " / " .. share:GetBottom()))
  check(code .. ": ueber WARNEN", cb and warn and cb:GetBottom() > warn:GetTop(), warn and warn._text)
  if cb then cb:SetChecked(true); cb._scripts.OnClick(cb); W.tick() end   -- the client ticks before OnClick
  check(code .. ": Klick schreibt denselben Wert", ns.Store.Setting("ledger.shareRank") ~= false)
  openSheet(W, 4)
  local on4 = switch(W)
  check(code .. ": nicht mehr auf Blatt Strafregister", not (on4 and on4:IsVisible()))
  -- the rap sheet's switches stand 24 apart again
  local a = find(W, function(f) return f._kind == "CheckButton" and f.opt and f.opt.path == "ledger.enabled" and f:IsVisible() end)
  local b = find(W, function(f) return f._kind == "CheckButton" and f.opt and f.opt.path == "ledger.chat" and f:IsVisible() end)
  check(code .. ": Blatt Strafregister wieder mit Abstand 24", a and b and math.abs((a:GetTop() - b:GetTop()) - 24) < 0.5,
    a and b and (a:GetTop() - b:GetTop()))
  check(code .. ": Neuigkeit nennt Blatt Gilde", ns.Start.NewsLine190():find(L.SHEET_GUILD, 1, true) ~= nil, ns.Start.NewsLine190())
  check(code .. ": Gebrauchsanweisung nennt bei Rang teilen das Blatt Gilde",
    L.MANUAL_RECORD_5:find("{share_rank}[^{]*{sheet_guild}") ~= nil, L.MANUAL_RECORD_5)
  local n, first = W.errors()
  check(code .. ": keine Fehler", n == 0, first)
end

-- fixer E3: without Ranking.lua there is nothing to share, so no switch (sheet Guild nor sheet Rap Sheet)
do
  local W = J.world("deDE", { drop = { ["Ranking.lua"] = true } })
  local ns = W.ns
  check("ohne Ranking.lua: Vorbedingung", ns.Ranking == nil)
  ns:Fire("TOGGLE_UI"); W.tick(); W.settle()
  openSheet(W, 3)
  local cb = switch(W)
  check("ohne Ranking.lua: kein Schalter auf Blatt Gilde", not (cb and cb:IsVisible()))
  openSheet(W, 4)
  cb = switch(W)
  check("ohne Ranking.lua: kein Schalter auf Blatt Strafregister", not (cb and cb:IsVisible()))
end
J.done("fix190 rang teilen")
