-- 2.0.0 reach bounty: the button and the sheet "Bounty on X" in all four covers: only on a Most Wanted, every reason of
-- RealmBounty.CanPost has its sentence, the field takes nothing wrong (letters, zeros, more than the free gold), raising,
-- taking back, the own list, Esc, nothing touched while a refresh comes in.
local B = dofile((arg[0]:match("^(.*)/") or ".") .. "/_reachb200.lua")
local check = B.check
for _, theme in ipairs(B.THEMES) do
  local T = theme .. ": "
  local W = B.world(theme, "deDE", { gold = 120 })
  local ns, L, F, ui = W.ns, W.L, W.ns.F, W.ui
  W.gank("Nur Gesucht", 5, 3, 2); W.pass()
  W.open(); W.settle()
  for _, r in ipairs(W.rows()) do if r.item.key == "Nur-Gesucht" then W.click(r) end end
  W.settle()
  check(T .. "a wanted player: no button, one sentence why", W.button(L.REACHB_POST) == nil and W.has(L.REACHB_ONLY_MOST))
  for _, r in ipairs(W.rows()) do if r.item.key == B.KEY then W.click(r) end end
  W.settle()
  check(T .. "a Most Wanted: the button, no such sentence", W.button(L.REACHB_POST) ~= nil and not W.has(L.REACHB_ONLY_MOST))
  -- in the own book: the same button, one way only
  ns.Store.AddManual("Taeter", "Lamm"); W.pass()
  local E = W.P().enemy
  check(T .. "from the own book too, without the word for guild and friends", W.button(L.REACHB_POST) ~= nil and not E.postBounty:IsVisible())
  ns.UI.SetFilter("wanted"); W.tick(); W.settle()
  check(T .. "in Wanted the poster is as ever", W.button(L.REACHB_POST) == nil and not E.reachBounty:IsVisible() and not E.reachHide:IsVisible()
    and W.button(L.ACT_PARDON) ~= nil and E.strike:IsVisible())
  ns.UI.SetFilter("reach"); W.tick(); W.settle()

  -- the field
  W.press(L.REACHB_POST)
  local R = ui.post
  check(T .. "sheet: head, field with focus, pale 50, a button that takes it", R:IsVisible() and R.head._text == F(L.BU_POST_HEAD_ON, { name = "Taeter Lamm" })
    and R.gold:HasFocus() and R.hint:IsVisible() and R.hint._text == "50" and R.go._alpha == 1)
  check(T .. "empty: the button names the amount the page offers", R.go.text._text == F(L.BU_POST_GO_GOLD, { gold = "50g" }) and R.msg._text == "" and #W.B.OwnList() == 0, R.go.text._text)
  check(T .. "letters, signs, a leading zero are not taken", W.type("a-0x,7 g") == "7")
  check(T .. "0 alone is nothing", (function() R.gold:SetText(""); return W.type("000") end)() == "")
  check(T .. "never above the own gold, and it says so", W.type("999") == "120" and R.msg._text == L.REACHB_MAX, R.msg._text)
  check(T .. "quick picks above it are off", R.quick[4].off and not R.quick[3].off)
  W.click(R.quick[4]); check(T .. "an off pick does nothing", R.gold._text == "120")
  W.click(R.quick[1])
  check(T .. "a pick fills the field, the line goes", R.gold._text == "10" and R.msg._text == "" and R.go._alpha == 1 and R.go.text._text == F(L.BU_POST_GO_GOLD, { gold = "10g" }))
  W.bounty("Anna Apfel", 30)
  check(T .. "news meanwhile: sheet, text and focus stay", R:IsVisible() and R.gold._text == "10" and R.gold:HasFocus())
  -- the events of in1100_fokus.lua (every one refreshes the book) and those of the reach
  for _, ev in ipairs({
    { "a sighting", function() ns:Fire("ENEMY_UPDATED", B.KEY, "seen") end },
    { "GUILD_UPDATED", function() ns:Fire("GUILD_UPDATED") end },
    { "CLAIMS_CHANGED", function() ns:Fire("CLAIMS_CHANGED", {}) end },
    { "EARNED_CHANGED", function() ns:Fire("EARNED_CHANGED", {}, "sent") end },
    { "PAYDAY_HELP", function() ns:Fire("PAYDAY_HELP", B.KEY, "Anna Wurst", "Bert Wurst", _G.time()) end },
    { "a death", function() W.kill("Cora", "Zorn", 1) end },
    { "the book changed", function() ns:Fire("ENEMY_UPDATED", B.KEY, "edit") end },
    { "an alarm", function() ns.Alert.Test() end },
    { "the list of the reach", function() W.gank("Noch Einer", 5, 3, 2); W.pass() end },
    { "REALM_STATE", function() ns:Fire("REALM_STATE", "live") end },
  }) do
    ev[2](); W.tick(1)
    check(T .. "after " .. ev[1] .. ": box, focus, text stay", W.BM.focus == R.gold and R.gold:IsVisible() and R.gold._text == "10",
      tostring(R.gold:IsVisible()) .. " " .. tostring(R.gold._text))
  end
  R.gold._scripts.OnEscapePressed(R.gold); W.settle()
  check(T .. "Esc closes the sheet, the book stays", not R:IsVisible() and W.shown("DeathNoteFrame") and W.button(L.REACHB_POST) ~= nil and #W.B.OwnList() == 0)
  W.press(L.REACHB_POST)
  R.gold:ClearFocus(); W.esc(); W.settle()
  check(T .. "Esc without the focus: the same", not R:IsVisible() and W.shown("DeathNoteFrame"))
  W.press(L.REACHB_POST)
  check(T .. "opened again: empty", R.gold._text == "")
  W.type("20"); R.gold._scripts.OnEnterPressed(R.gold); W.settle()
  check(T .. "Enter posts", W.B.OwnList()[1] and W.B.OwnList()[1].g == 20 and not R:IsVisible())

  -- raise, not lower
  W.press(L.POSTER_BOUNTY_CHANGE)
  check(T .. "change: picks up to the own amount are off", R.quick[1].off and not R.quick[2].off and R.take:IsVisible())
  W.type("15")
  check(T .. "lower: the sentence, the button does nothing", R.msg._text == F(L.REACHB_ERR_LOWER, { gold = "20g" }))
  W.click(R.go); check(T .. "still 20", W.B.OwnList()[1].g == 20 and R:IsVisible())
  R.gold:SetText(""); W.type("60"); W.press(F(L.BU_POST_CHANGE_GOLD, { gold = "60g" }))
  check(T .. "raised", W.B.OwnList()[1].g == 60)

  -- my bounties: the row, the sheet, taking back
  W.view()
  local own = W.row("own")
  check(T .. "my own list", own and own.price._text == "60g")
  W.click(own); W.settle()
  check(T .. "its sheet: raise and take back", W.button(L.REACHB_RAISE) ~= nil and W.button(L.BU_TAKEBACK) ~= nil and W.has(L.REACHB_OWN_HEAD))
  W.press(L.BU_TAKEBACK); W.settle()
  check(T .. "taken back, the row is gone", #W.B.OwnList() == 0 and W.row("own") == nil and W.row("target") ~= nil)

  -- every reason: the sentence, no way to post
  W.press(L.REACHB_POST)
  local real = W.B.CanPost
  local want = { off = L.REACHB_ERR_OFF, key = L.REACHB_ERR_NAME, me = L.REACHB_ERR_ME, ours = L.BU_ERR_OURS, tier = L.REACHB_ONLY_MOST,
    cap = F(L.REACHB_ERR_CAP, { count = 3 }), money = L.REACHB_ERR_NOGOLD, debt = F(L.REACHB_ERR_DEBT, { days = 7 }) }
  for why, text in pairs(want) do
    W.B.CanPost = function() return false, why end
    ui.FillPost()
    check(T .. "reason " .. why .. ": its sentence, no field, no button", W.has(text) and not R.gold:IsVisible() and not R.go:IsVisible() and R.back:IsVisible(), W.words())
  end
  check(T .. "reason debt: the way to the debts", (function() W.B.CanPost = function() return false, "debt" end; ui.FillPost(); return W.button(L.DEBT_SHOW) end)() ~= nil)
  W.B.CanPost = function(_, g) return g < 5, g >= 5 and "money" or nil end
  ui.FillPost(); R.gold:SetText(""); W.type("50")
  check(T .. "a reason that depends on the amount: under the field", R.msg._text == L.REACHB_ERR_NOGOLD and R.gold:IsVisible())
  W.B.CanPost = real
  ns.UI.ClosePanel(); W.settle()

  -- the real reasons: the cap and the money
  for i, n in ipairs({ "Eins Ziel", "Zwei Ziel", "Drei Ziel" }) do W.gank(n, 10, 5, 3); W.pass(); local ok, w = W.B.Post(ns.Util.KeyFor(n:match("^(%S+) (%S+)$")), 30); check(T .. "bounty " .. i, ok, w) end
  W.pass()
  ns.RealmUI.Open("wanted", B.KEY); W.settle()
  W.press(L.REACHB_POST)
  check(T .. "three are up: the sentence and the way to mine", W.has(F(L.REACHB_ERR_CAP, { count = 3 })) and W.button(L.REACHB_MINE) ~= nil)
  W.press(L.REACHB_MINE); W.settle()
  check(T .. "leads to one of them", W.has(L.REACHB_OWN_HEAD) and W.button(L.BU_TAKEBACK) ~= nil)
  W.press(L.BU_TAKEBACK); W.settle()
  ns.RealmUI.Open("wanted", B.KEY); W.settle(); W.press(L.REACHB_POST)
  check(T .. "free gold is what is not promised yet", R.unit._text == F(L.REACHB_FREE, { max = "60" }), R.unit._text)
  W.gold = 60; ui.FillPost()
  check(T .. "no free gold at all: the sentence", W.has(L.REACHB_ERR_MONEY) and not R.gold:IsVisible())
  W.gold = nil; ui.FillPost()
  check(T .. "a client without the figure: the field stands", R.gold:IsVisible())
  check(T .. "nothing was asked of the client", #W.calls == 0)
  check(T .. "no error", W.errors() == 0, select(2, W.errors()))
end
B.done("reachb200 aushang")
