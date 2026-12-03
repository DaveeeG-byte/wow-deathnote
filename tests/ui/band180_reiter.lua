-- 1.8.0 band fixer (B-3, B-5): the tabs of every cover in all 21 languages, with four and with five tabs, without a
-- number, with a two-digit and with a three-digit number in every tab (widths of the UI mock, set at the wide end of the
-- fonts):
--   * no tab is cut that is not cut in the same cover without its band: the cover with `face` and `band` taken out is
--     the layout of 1.8.0 before the band (and of c2f1146), same words, same client fonts;
--   * a band of its own writes every tab in one size, and that size is the same for four and five tabs and for every
--     number (fixed once per book, GF.BandSize).
-- Prints the fixed size per cover and language. Call from the project root: luajit tests/ui/band180_reiter.lua .
local DIR = (arg[1] or "."):gsub("/+$", "")
local K = dofile(DIR .. "/tests/ui/layout_kit.lua")(DIR, "band180_reiter")
local LANGS = { "deDE", "enUS", "frFR", "esES", "itIT", "ptBR", "ruRU", "koKR", "zhCN", "zhTW", "svSE", "nbNO", "daDK",
  "fiFI", "nlNL", "plPL", "csCZ", "huHU", "hrHR", "ukUA", "trTR" }
local THEMES = { "harbor", "trade", "parchment" }
-- the tabs of one book: per number, per tab id { cut, text, size }
local function run(code, theme, five, strip)
  local ns = K.world(code, { before = function()
    _G.DeathNoteDB = { version = 4, settings = { firstRun = "done", lang = code, ui = { theme = theme } }, enemies = {}, deaths = {} }
  end })
  if strip then
    local d = ns.Theme.Get(theme)
    d.face, d.band = nil, nil
    ns.Theme.Fill(ns.Look)
  end
  if not five then ns.Ledger.Enabled = function() return false end end     -- four tabs: no rap sheet
  ns.Store.AddManual("Grimwald", "Beispiel")
  K.tick(30); K.settle()
  ns:Fire("TOGGLE_UI"); K.tick(); K.settle()
  local F = rawget(K.G, "DeathNoteFrame")
  local GF = ns.UI.JK.GF
  local plain, out = GF.TabText, {}
  for _, n in ipairs({ 0, 15, 123 }) do
    GF.TabText = function(t, on)
      if n == 0 or t.id == "record" then return t.label end
      -- 1.9.0 package 3: the red number of the open cases stands on the Death Log (Unsolved is a view there)
      if t.id == "journal" then return t.label .. "  " .. (on and ns.Look.HEX.tabOnAccent or ns.Look.HEX.accentOnCover) .. n .. "|r" end
      return t.label .. "  " .. n
    end
    F.tabSig = nil
    ns.UI.JK.Refresh(); K.tick(); K.settle()
    local r = { shown = 0 }
    for _, t in ipairs(F.tabs) do
      if t:IsShown() then
        r.shown = r.shown + 1
        local w, field = K.BM.Unbounded(t.text) or 0, t.text._w or 0
        r[t.id] = { cut = w > field + 0.5, w = w, field = field, text = K.plain(t.text._text), size = t.text._fontSize }
      end
    end
    out[n] = r
  end
  GF.TabText = plain
  out.bandN = GF.BandN and GF.BandN() or 5
  return out
end
local sizes = {}
for _, theme in ipairs(THEMES) do
  sizes[theme] = {}
  for _, code in ipairs(LANGS) do
    local seen = {}
    for _, five in ipairs({ false, true }) do
      local new, old = run(code, theme, five, false), run(code, theme, five, true)
      for _, n in ipairs({ 0, 15, 123 }) do
        local tag = ("%s %s %s tabs n=%d"):format(theme, code, five and "five" or "four", n)
        -- 1.9.0 package 3: the band carries GF.BandN tabs (Unsolved none), one fewer without the rap sheet
        K.check(tag .. ": tabs shown", new[n].shown == (five and new.bandN or new.bandN - 1) and old[n].shown == new[n].shown, new[n].shown)
        local one = {}
        for id, a in pairs(new[n]) do
          if type(a) == "table" then
            local b = old[n][id]
            K.check(tag .. ": tab " .. id .. " not cut where it fits without the band", not a.cut or (b and b.cut),
              ("%.1f in %.1f: %s (without the band %s)"):format(a.w, a.field, a.text, b and ("%.1f in %.1f"):format(b.w, b.field) or "-"))
            one[a.size or 0] = true
          end
        end
        local n1 = 0
        for s in pairs(one) do n1 = n1 + 1; seen[s] = true end
        K.check(tag .. ": one size in the band", n1 == 1, n1)
      end
    end
    do
      local list = {}
      for s in pairs(seen) do list[#list + 1] = s end
      table.sort(list)
      K.check(("%s %s: the same size for four and five tabs and every number"):format(theme, code), #list == 1, table.concat(list, ","))
      sizes[theme][code] = table.concat(list, ",")
    end
  end
end
for _, theme in ipairs(THEMES) do
  do
    local by = {}
    for _, code in ipairs(LANGS) do
      local s = sizes[theme][code]
      by[s] = by[s] or {}
      table.insert(by[s], code)
    end
    local parts = {}
    for s, codes in pairs(by) do parts[#parts + 1] = s .. ": " .. table.concat(codes, " ") end
    table.sort(parts)
    print(("  %-10s %s"):format(theme, table.concat(parts, " | ")))
  end
end
K.done("band180 reiter")
