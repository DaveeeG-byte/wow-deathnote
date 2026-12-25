-- 2.0.0 reach: the rows `gated` of tests/ui/manual_inventar.lua (they count for everybody only once Realm.GATE is on)
-- against the chapters of the tab "in reach": every row names a version, a chapter and a paragraph of that chapter; every
-- paragraph of these chapters is named; off, none of the chapters is there.   luajit tests/ui/reach200_inventar.lua .
local Q = dofile((arg[0]:match("^(.*)/") or ".") .. "/_reach200.lua")
local check = Q.check
local list = dofile(Q.J.WT .. "/tests/ui/manual_inventar.lua")
local W = Q.world("notebook", "enUS", { join = true })
W.ns.UI.Manual(true)
local at, free = {}, {}
for _, c in ipairs(W.ns.UI.MANUAL_DATA.chapters) do
  if c.id:find("^reach") then for _, p in ipairs(c.paras) do at[p[2]] = c.id; free[p[2]] = true end end
end
local bad = {}
for _, r in ipairs(list.gated) do
  if type(r[1]) ~= "string" or r[1] == "" or r[2] ~= "2.0.0" or at[r[4]] ~= r[3] then bad[#bad + 1] = tostring(r[4]) end
  free[r[4]] = nil
end
check("every row names a paragraph of its chapter", #list.gated > 0 and #bad == 0, table.concat(bad, ", "))
check("every paragraph has a row", next(free) == nil, tostring(next(free)))
local O = Q.world("notebook", "enUS", { off = true })
local n = 0
for _, c in ipairs(O.ns.UI.Manual(true).chapters) do if c.id:find("^reach") then n = n + 1 end end
check("off: no chapter of the tab", n == 0, n)
Q.done("reach200 inventar")
