-- Jagd Kopfgeld jk41: Strafregister aus (fuenf Reiter: Gesucht, Zu klaeren, Todesjournal, Kopfgeld, Gilde & Freunde)
-- und dreistellige Zahlen. GF.BandSize waehlt die Schrift des Bands fuer die Sechserreihe (Beginn 152, Reiter bis 175),
-- GF.LayoutTabs legt fuenf Reiter aber mit den Massen von 1.8.0 (Beginn 184, Reiter bis 150): ein Reitertext wird
-- abgeschnitten. In 1.8.0 hatte derselbe Spieler vier Reiter und nichts war abgeschnitten.
-- Aufruf: luajit jk41_fuenfreiter.lua <projektpfad>      Exit 1 solange der Fehler besteht.
-- 1.9.0 Paket 3 (umgeschrieben): Zu klaeren ist eine Ansicht im Todesjournal, kein Reiter; mit Strafregister aus stehen
-- vier Reiter (Gesucht, Todesjournal, Kopfgeld, Gilde & Freunde), die rote Zahl traegt das Todesjournal. Die Regel bleibt:
-- kein Reitertext mit 999 wird abgeschnitten.
local DIR = (arg[1] or "."):gsub("/+$", "")
local K = dofile(DIR .. "/tests/ui/layout_kit.lua")(DIR, "jk41")
local LANGS = { "deDE", "enUS", "frFR", "esES", "itIT", "ptBR", "ruRU", "koKR", "zhCN", "zhTW", "svSE", "nbNO", "daDK",
  "fiFI", "nlNL", "plPL", "csCZ", "huHU", "hrHR", "ukUA", "trTR" }
local UIF = { "Alert.lua", "UI.lua", "Extras.lua", "Humor.lua", "FeudUI.lua", "BountyUI.lua" }
for _, theme in ipairs({ "notebook", "harbor", "trade", "parchment" }) do
  for _, lang in ipairs(LANGS) do
    local ns = K.world(lang, { ui = UIF, before = function()
      _G.DeathNoteDB = { version = 4, settings = { firstRun = "done", lang = lang, ui = { theme = theme },
        ledger = { enabled = false } }, enemies = {}, deaths = {} }
    end })
    local BM, G = K.BM, K.G
    ns.Store.AddManual("Grimm", "Bart")
    K.tick(30); K.settle()
    ns:Fire("TOGGLE_UI"); K.tick(); K.settle()
    local GF = ns.UI.JK.GF
    GF.TabText = function(t, on)
      if t.id == "record" then return t.label end
      local sep = GF.TabSep and GF.TabSep() or "  "
      if t.id == "journal" then return t.label .. sep .. (on and ns.Look.HEX.tabOnAccent or ns.Look.HEX.accentOnCover) .. "999|r" end
      return t.label .. sep .. "999"
    end
    local F = rawget(G, "DeathNoteFrame")
    for _ = 1, 2 do F.tabSig = nil; ns.UI.JK.Refresh(); K.settle() end
    local id = ("%s %s"):format(theme, lang)
    local shown, worst, what = 0, -999, nil
    for _, tb in ipairs(F.tabs) do
      if tb:IsShown() then
        shown = shown + 1
        local over = (BM.Unbounded(tb.text) or 0) - (tb.text._wset and tb.text._w or tb._w or 0)
        if over > worst then worst, what = over, tb.text._text end
      end
    end
    K.check(id .. ": vier Reiter (Strafregister aus, Zu klaeren im Todesjournal)", shown == 4, shown)
    K.check(id .. ": jeder Reitertext mit 999 passt in sein Feld", worst <= 0.5, ("%.1f zu breit: %s"):format(worst, tostring(what)))
  end
end
K.done("jk41 fuenf Reiter mit dreistelligen Zahlen, 4 Einbaende x 21 Sprachen")
