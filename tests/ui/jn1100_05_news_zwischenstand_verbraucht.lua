-- jn05: an update while the game runs (/reload: the client knows only the files it had loaded, Notice.lua, Debt.lua
-- and DebtUI.lua come with the restart). Start.News prints the line with the sentence of the input alone and sets
-- news1100 for good: after the restart the sentences about the notice board and the debts (the round's main things)
-- are never shown (hunt L6 asked: set news1100 only once no part was left out for a missing file).
-- usage: luajit jn1100_05_news_zwischenstand_verbraucht.lua <project>   (exit 1 while it stands)
local DIR = assert(arg and arg[1], "usage: luajit <file> <project>"):gsub("/+$", "")
local X = dofile(DIR .. "/tests/ui/_an1100.lua")
local check = X.check
local function flag(t, seen)
  seen = seen or {}
  if type(t) ~= "table" or seen[t] then return nil end
  seen[t] = true
  if rawget(t, "news1100") ~= nil then return rawget(t, "news1100") end
  for _, v in pairs(t) do local r = flag(v, seen); if r ~= nil then return r end end
  return nil
end
local W = X.world("deDE", { noNotice = true })
local ns, L = W.ns, W.L
check("Vorbedingung: Zwischenstand (kein Notice, kein Debt)", ns.Notice == nil and ns.DebtUI == nil)
W.BM.Load(X.DIR .. "/DeathNote/Start.lua", ns)
local st = ns.Store.DB().settings
st.news1100 = nil
check("Vorbedingung: news1100 offen", st.news1100 == nil)
local okN, errN = pcall(ns.Start.News); W.tick(1)
check("Vorbedingung: Start.News laeuft", okN, errN)
local line = ns.Start.NewsLine1100()
check("Vorbedingung: die Zeile nennt im Zwischenstand nur die Eingabe",
  type(line) == "string" and not line:find(L.NEWS1100_ANNOUNCE, 1, true) and not line:find(L.NEWS1100_DEBTS, 1, true), line)
check("Vorbedingung: die Zeile ging hinaus", W.chatHas(L.NEWS1100_INPUT))
check("news1100 ist im Zwischenstand noch nicht verbraucht (die fehlenden Saetze kommen nach dem Neustart)",
  st.news1100 == nil, tostring(st.news1100))
X.done("jn05 news zwischenstand verbraucht")
