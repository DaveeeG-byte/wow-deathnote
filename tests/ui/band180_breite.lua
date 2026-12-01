-- 1.8.0 band, second fix round (M-2): a client that cannot measure a width (GetStringWidth 0 or nothing) keeps every tab
-- with its word and its number, in every cover; no size is fixed then (the black book's 11 at first, the last fixed one
-- later), and the next layout with widths fixes it. Also: good widths first, then none: the size stays.
-- Call from the project root: luajit tests/ui/band180_breite.lua .   Exit 1 on any finding.
local DIR = (arg[1] or "."):gsub("/+$", "")
local K = dofile(DIR .. "/tests/ui/layout_kit.lua")(DIR, "band180_breite")
-- every shown tab shows its whole text (word and, where there is one, number: GF.TabText); the first one has 3
local function numbers(F, n, ns)
  local ok, all = true, {}
  for _, t in ipairs(F.tabs) do
    if t:IsShown() then
      local txt, want = K.plain(t.text._text or ""), K.plain(ns.UI.JK.GF.TabText(t, false))
      all[#all + 1] = txt
      if txt ~= want then ok = false end
    end
  end
  if not K.plain(F.tabs[1].text._text or ""):find(tostring(n), 1, true) then ok = false end
  return ok, table.concat(all, " | ")
end
for _, id in ipairs({ "notebook", "harbor", "trade", "parchment" }) do
  for _, mode in ipairs({ "zero", "none" }) do
    local ns = K.world("deDE", { before = function(_, BM)
      _G.DeathNoteDB = { version = 4, settings = { firstRun = "done", lang = "deDE", ui = { theme = id } }, enemies = {}, deaths = {} }
      if mode == "zero" then BM.zeroWidth = true else BM.measure = false end
    end })
    for i = 1, 3 do ns.Store.AddManual("Grimwald" .. i, "Beispiel") end
    K.tick(30); K.settle()
    ns:Fire("TOGGLE_UI"); K.tick(); K.settle()
    local F = rawget(K.G, "DeathNoteFrame")
    local tag = ("%s, widths %s"):format(id, mode)
    local ok, txt = numbers(F, 3, ns)
    K.check(tag .. ": every tab keeps word and number", ok, txt)
    if id ~= "notebook" then
      K.check(tag .. ": no size fixed while nothing is measured", F.bandSize == nil, tostring(F.bandSize))
    end
    K.check(tag .. ": no errors", #K.AM.errors + #K.BM.violations == 0, tostring(K.AM.errors[1] or K.BM.violations[1]))
    K.BM.zeroWidth = false
  end
  if id ~= "notebook" then
    -- good widths first, then the client measures 0: the size fixed first stays, the numbers stay
    local ns = K.world("deDE", { before = function()
      _G.DeathNoteDB = { version = 4, settings = { firstRun = "done", lang = "deDE", ui = { theme = id } }, enemies = {}, deaths = {} }
    end })
    for i = 1, 3 do ns.Store.AddManual("Grimwald" .. i, "Beispiel") end
    K.tick(30); K.settle()
    ns:Fire("TOGGLE_UI"); K.tick(); K.settle()
    local F = rawget(K.G, "DeathNoteFrame")
    local first = F.bandSize
    K.check(id .. ": a size fixed with widths", first ~= nil)
    K.BM.zeroWidth = true
    F.bandSize, F.tabSig = nil, nil          -- ask again, as after a layout without the size
    ns.UI.JK.Refresh(); K.tick(); K.settle()
    local ok, txt = numbers(F, 3, ns)
    K.check(id .. ", widths 0 later: every tab keeps word and number", ok, txt)
    local s = ns.UI.JK.GF.BandSize()
    K.check(id .. ", widths 0 later: the size fixed before stays", s == first, tostring(s) .. " / " .. tostring(first))
    K.BM.zeroWidth = false
  end
end
K.done("band180 breite")
