-- 2.0.0 reach: does the band carry a sixth tab? Every cover, all 21 languages, the five older tabs with their numbers at
-- the worst (Wanted, Death Log, Bounties, Guild with 999): no word cut, nothing over another tab, the "?" or the title. The
-- report prints the narrowest rooms.  luajit tests/ui/reach200_band.lua . [-v]
local Q = dofile((arg[0]:match("^(.*)/") or ".") .. "/_reach200.lua")
local check = Q.check
local tight = {}
for _, theme in ipairs(Q.THEMES) do
  for _, lang in ipairs(Q.LANGS) do
    local W = Q.world(theme, lang, { join = true })
    local GF = W.ns.UI.Kit.GF
    local UX = W.ns.UI.Kit.UX
    for _, n in ipairs({ 99, 999, 9 }) do
      -- 9: something waits for me: the tab in reach carries its digit, the others three
      local waits = n == 9
      if waits then n = 999; W.ru.Waiting = function() return 12 end end
      UX.TabCount = function(id) return (id == "record" or id == "reach" or id == "open") and 0 or n end
      if not W.shown("DeathNoteFrame") then W.ns:Fire("TOGGLE_UI") end
      W.frame("DeathNoteFrame").tabSig = nil
      W.ns.UI.Refresh(); W.tick(); W.settle()
      local F = W.frame("DeathNoteFrame")
      local list = {}
      for _, t in ipairs(F.tabs) do if t:IsVisible() then list[#list + 1] = t end end
      table.sort(list, function(a, b) return a.pos < b.pos end)
      local id = ("%s %s %d%s: "):format(theme, lang, n, waits and " waits" or "")
      check(id .. "six tabs", #list == 6, #list)
      local worst, what, over = -99, nil, nil
      for i, t in ipairs(list) do
        local d = (W.BM.Unbounded(t.text) or 0) - (t.text._w or 0)
        if d > worst then worst, what = d, t.text._text end
        local l, _, r = W.rect(t)
        local nl = list[i + 1] and W.rect(list[i + 1]) or W.rect(F.help)
        if r > nl + 0.5 then over = t.text._text end
        if i == 1 then
          local tl = W.rect(F.bookTitle)
          if tl + W.BM.Unbounded(F.bookTitle) * (select(3, W.rect(F)) - W.rect(F)) / F:GetWidth() > l + 0.5 then over = "title" end
        end
      end
      check(id .. "no word cut", worst <= 0.5, ("%s by %.1f"):format(tostring(what), worst))
      check(id .. "nothing over anything", over == nil, over)
      local reach = W.tab("reach")
      check(id .. "the tab stands between Guild and the Rap Sheet, no number, or one digit when something waits", list[5] == reach and list[4].id == "guild"
        and (waits and reach.text._text:find("9", 1, true) ~= nil and reach.text._text ~= W.L.TAB_REACH or not waits and reach.text._text == W.L.TAB_REACH), reach.text._text)
      if n == 999 then tight[#tight + 1] = { worst, theme .. " " .. lang, reach.text._fontSize } end
    end
  end
end
table.sort(tight, function(a, b) return a[1] > b[1] end)
if arg[2] == "-v" then for i = 1, 12 do io.write(("  %-20s %.1f px free, %d pt\n"):format(tight[i][2], -tight[i][1], tight[i][3])) end end
Q.done("reach200 band")
