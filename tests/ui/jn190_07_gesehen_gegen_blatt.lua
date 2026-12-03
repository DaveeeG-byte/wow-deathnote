-- jn07 (seam of the merge): a target with a bounty that is in no own book, but that the ring "Seen" of package 2 knows
-- (seen 5 minutes ago, level 46, mage). The sheet of package 1 reads only time and place from ns.Seen.Last: it says
-- "In no book: class and level unknown." right above "Last seen: 5 min ago · <zone>", while the view Seen shows level
-- and class of the same player. And the row in the list Posted has no "seen ..." although the sheet next to it has.
-- usage: luajit jn07_gesehen_gegen_blatt.lua <project>   (exit 1 while the bug stands)
local J = dofile((arg[0]:match("^(.*)/") or ".") .. "/_jk.lua")
local check = J.check
local W = J.world("deDE")
local ns, BU, L = W.ns, W.ns.BountyUI, W.L
local KEY = "Hugo-Hecht"
W.bounty(KEY, "Berta", 60); W.tick(1)
-- the tracker had him in sight (open world, other faction)
ns.Tracker.NoteSeen({ key = KEY, name = "Hugo", surname = "Hecht", class = "MAGE", classLoc = "Magier", level = 46,
  faction = "Alliance" }, _G.GetTime())
W.tick(300)
local last = ns.Seen.Last(KEY)
local ring
for _, x in ipairs(ns.Tracker.Seen()) do if x.key == KEY then ring = x end end
check("Vorbedingung: der Ring kennt ihn mit Stufe und Klasse", last ~= nil and ring and ring.level == 46 and ring.class == "MAGE")
W.open(); W.tab("bounty"); W.settle()
local it
for _, x in ipairs(BU.Posted()) do if x.key == KEY then it = x end end
check("Vorbedingung: das Kopfgeld steht in Ausgelobt", it ~= nil)
BU.Select(it); W.tick(); W.settle()
local texts = {}
for _, f in ipairs(W.BM.frames) do
  if f.IsVisible and f:IsVisible() and type(f._text) == "string" then texts[#texts + 1] = f._text end
end
local all = table.concat(texts, "\n")
local seenLine = all:find(L.BU_SEEN_LINE:match("^[^{]+"), 1, true) ~= nil
check("Vorbedingung: das Blatt zeigt 'Zuletzt gesehen' aus dem Ring", seenLine)
check("das Blatt sagt nicht 'Klasse und Stufe unbekannt', wenn der Ring beides kennt", not all:find(L.BU_NO_BOOK, 1, true), L.BU_NO_BOOK)
check("die Zeile in Ausgelobt traegt dieselbe Sichtung wie das Blatt", it and it.seen ~= nil, "Zeile ohne 'gesehen'")
J.done("jn07_gesehen_gegen_blatt")
