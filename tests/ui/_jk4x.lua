-- Hilfe der Belegtests jk42 bis jk44 (Jagd Kopfgeld, Band): eine Welt je Einband und Sprache mit offenem Buch.
return function(DIR, name)
  local K = dofile(DIR .. "/tests/ui/layout_kit.lua")(DIR, name)
  K.LANGS = { "deDE", "enUS", "frFR", "esES", "itIT", "ptBR", "ruRU", "koKR", "zhCN", "zhTW", "svSE", "nbNO", "daDK",
    "fiFI", "nlNL", "plPL", "csCZ", "huHU", "hrHR", "ukUA", "trTR" }
  K.THEMES = { "notebook", "harbor", "trade", "parchment" }
  local UIF = { "Alert.lua", "UI.lua", "Extras.lua", "Humor.lua", "FeudUI.lua", "BountyUI.lua" }
  -- num: die Zahl an jedem Reiter (nil: keine); gibt ns, das Fenster und die gezeigten Reiter zurueck
  function K.book(theme, lang, num)
    local ns = K.world(lang, { ui = UIF, before = function()
      _G.DeathNoteDB = { version = 4, settings = { firstRun = "done", lang = lang, ui = { theme = theme } },
        enemies = {}, deaths = {} }
    end })
    ns.Store.AddManual("Grimm", "Bart")
    K.tick(30); K.settle()
    ns:Fire("TOGGLE_UI"); K.tick(); K.settle()
    local GF = ns.UI.JK.GF
    if num then
      GF.TabText = function(t) if t.id == "record" then return t.label end return t.label .. GF.TabSep() .. num end
    end
    local F = rawget(K.G, "DeathNoteFrame")
    for _ = 1, 2 do F.tabSig = nil; ns.UI.JK.Refresh(); K.settle() end
    local tabs = {}
    for _, tb in ipairs(F.tabs) do if tb:IsShown() then tabs[#tabs + 1] = tb end end
    return ns, F, tabs
  end
  return K
end
