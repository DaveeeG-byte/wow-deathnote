-- 1.9.0 fix round (F3 follow-up): the small print on the sheet of a target in no own book (the book pays nothing,
-- then the whole sentence about the alarm) stands without "..." in 21 languages and four covers; the room above it (five lines
-- of posters) is measured with the real fonts in the image hunt, scene kg-ausgelobt-voll. Names made up.
local X = dofile((arg[0]:match("^(.*)/") or ".") .. "/_cu170.lua")
local check = X.check
local CODES = { "enUS", "deDE", "frFR", "esES", "itIT", "ptBR", "ruRU", "ukUA", "koKR", "zhCN", "zhTW", "svSE",
  "nbNO", "daDK", "fiFI", "nlNL", "plPL", "csCZ", "huHU", "hrHR", "trTR" }
for _, code in ipairs(CODES) do
  for _, cover in ipairs({ "notebook", "parchment", "harbor", "trade" }) do
    local W = X.world(code, { db = { version = 4, settings = { firstRun = "done", lang = code, ui = { theme = cover } },
      enemies = {}, deaths = {} } })
    local ns, L = W.ns, W.L
    W.kill("Grimm", "Bart")
    for i, who in ipairs({ "Berta", "Carl", "Dora", "Emil", "Frida", "Gustav" }) do
      W.bounty("Taeter-Lamm", who, 10 * i)
      if i == 5 then W.tick(700) end   -- at most 5 new in 10 minutes
    end
    W.open(); W.tab("bounty"); W.settle()
    local S = select(4, W.frames()).bounty
    ns.BountyUI.sel = "Taeter-Lamm"; ns.UI.Refresh(); W.tick(); W.settle()
    local tag = code .. "/" .. cover
    check(tag .. ": Kleindruck nennt den Alarm", tostring(S.tiny.full):find(L.BU_NOTE_ALARM, 1, true) ~= nil, S.tiny.full)
    check(tag .. ": Kleindruck ohne Schnitt", not S.tiny.cut, S.tiny:GetText())
    -- the client wraps every paragraph (after "\n") on its own: count the lines per paragraph at the fitted size
    local full, width, need = S.tiny:GetText(), S.tiny:GetWidth(), 0
    for par in (full .. "\n"):gmatch("([^\n]*)\n") do
      S.tiny:SetText(par)
      need = need + math.max(1, math.ceil((ns.Look.TextW(S.tiny) or 0) / width - 0.001))
    end
    S.tiny:SetText(full)
    local max = ns.BountyUI.FIT_TINY.lines
    check(tag .. ": Kleindruck braucht hoechstens " .. max .. " Zeilen", need <= max, need .. " Zeilen: " .. full)
    local shownN = 0
    for _, l in ipairs(S.lines) do if l:IsShown() then shownN = shownN + 1 end end
    check(tag .. ": so viele Auslober-Zeilen wie das Blatt zeigt", shownN == ns.BountyUI.POSTERS_SHOWN, shownN)
    local n, er = W.errs()
    check(tag .. ": keine Fehler", n == 0, er)
  end
end
X.done("kg190_fix_kleindruck")
