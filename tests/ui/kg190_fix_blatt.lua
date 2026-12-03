-- 1.9.0 fix round (F3): the target's sheet in Bounties > Posted names level and class when a book knows them, else that
-- no book does; a line "Last seen: ... · zone" (the reader of package 2, ns.Seen.Last, when there is one, else the
-- book's own); the rows show no coin in this tab; the buttons are equally wide in one column. Names made up.
local X = dofile((arg[0]:match("^(.*)/") or ".") .. "/_cu170.lua")
local check = X.check
for _, code in ipairs({ "deDE", "enUS" }) do
  local W = X.world(code)
  local ns, L, F = W.ns, W.L, W.F
  local key = W.kill("Grimm", "Bart")
  local e = ns.Store.Get(key)
  e.level = 40
  W.bounty(key, "Berta", 50)
  W.bounty("Taeter-Lamm", "Carl", 70)
  rawset(ns, "Seen", { Last = function(k) if k == key then return { t = time() - 480, zone = "Schlingendorntal" } end end })
  W.open(); W.tab("bounty"); W.settle()
  local S = select(4, W.frames()).bounty
  ns.BountyUI.sel = key; ns.UI.Refresh(); W.tick()
  check(code .. ": Stufe unter dem Name", tostring(S.who._text):find("40", 1, true) ~= nil, S.who._text)
  check(code .. ": zuletzt gesehen mit Ort", tostring(S.seen._text):find("Schlingendorntal", 1, true) ~= nil, S.seen._text)
  ns.BountyUI.sel = "Taeter-Lamm"; ns.UI.Refresh(); W.tick()
  check(code .. ": in keinem Buch gesagt", S.who._text == L.BU_NO_BOOK, S.who._text)
  local coin = false
  for _, r in ipairs(W.rows()) do if r.coin:IsShown() then coin = true end end
  check(code .. ": keine Muenze in den Zeilen", not coin)
  local xs, ws = {}, {}
  for _, b in ipairs({ S.bA, S.bB, S.bC }) do
    if b:IsShown() then local p = b._points and b._points[1]; xs[#xs + 1] = p and p[4]; ws[#ws + 1] = b:GetWidth() end
  end
  local same = #ws >= 2
  for i = 2, #ws do if ws[i] ~= ws[1] or xs[i] ~= xs[1] then same = false end end
  check(code .. ": Knoepfe gleich breit in einer Flucht", same, table.concat(ws, ","))
  local n, er = W.errs()
  check(code .. ": keine Fehler", n == 0, er)
  rawset(ns, "Seen", nil)
end
X.done("kg190_fix_blatt")
