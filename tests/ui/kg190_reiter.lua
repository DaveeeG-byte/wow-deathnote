-- 1.9.0 bounty (package 1, K1 to K5, K10): the tab Bounties. Shown fourth in the band, always; its number counts the
-- targets with a standing bounty, red only with an open claim on an own bounty. Posted: one row per target, the sheet
-- with the sum and three buttons ("Into my book" takes a target known only by a bounty into the own book). "Post a
-- bounty": a name in no book goes into the own book by hand; every refusal says why. Claims moved here (Unsolved keeps
-- Open | Filed); the slips open Bounties > Claims. Cashed with the own balance. "?" opens the chapter Bounty. The notice
-- "Bounty cashed": stamp, the sum, the button, the coins. All names are made up.
local X = dofile((arg[0]:match("^(.*)/") or ".") .. "/_cu170.lua")
local check = X.check
local KEY = "Taeter-Lamm"

local function rows(W)
  local out = {}
  for _, r in ipairs(W.rows()) do out[#out + 1] = r end
  return out
end
local function tabOf(W, id)
  local F = W.frames()
  for _, t in ipairs(F.tabs) do if t.id == id then return t end end
end

for _, code in ipairs({ "deDE", "enUS" }) do
  local W = X.world(code)
  local ns, L, Fm = W.ns, W.L, W.F
  local BU = ns.BountyUI
  local Kit = ns.UI.Kit
  check(code .. ": BountyUI geladen", BU ~= nil)
  W.open()
  local F, LP, RP, P = W.frames()
  local t = tabOf(W, "bounty")
  check(code .. ": Reiter da, auch leer", t and t:IsShown())
  -- the band order: Wanted, Death Log, Bounties, Guild (& Friends) (1.9.0 package 3: Unsolved is a view of the Death Log)
  local order = {}
  local shown = {}
  for _, x in ipairs(F.tabs) do if x:IsShown() then shown[#shown + 1] = x end end
  table.sort(shown, function(a, b) return select(4, a:GetPoint(1)) < select(4, b:GetPoint(1)) end)
  for _, x in ipairs(shown) do order[#order + 1] = x.id end
  check(code .. ": Reihenfolge im Band", table.concat(order, ","):sub(1, 27) == "wanted,journal,bounty,guild", table.concat(order, ","))
  check(code .. ": leer: Zahl 0", Kit.UX.TabCount("bounty") == 0)
  W.tab("bounty"); W.settle()
  check(code .. ": leer: die leere Seite sagt, was hier steht", W.find(L.EMPTY_BUPOSTED_HEAD) ~= nil)
  check(code .. ": Knopf Kopfgeld ausloben oben links", LP.buPost and LP.buPost:IsVisible())
  check(code .. ": kein Suchfeld im Reiter", not LP.search:IsVisible())
  check(code .. ": Ansichten oben", LP.buViews and LP.buViews:IsVisible())
  check(code .. ": ? oeffnet Kapitel Kopfgeld", Kit.GF.ManualContext() == ns.UI.MANUAL_DATA.chapters[10].index
    and ns.UI.MANUAL_DATA.chapters[10].id == "bounty")

  -- a bounty of a guildmate on a target in no book
  W.bounty(KEY, "Berta", 50)
  W.tick(1); ns.UI.Refresh(); W.tick()
  check(code .. ": Zahl am Reiter 1", Kit.UX.TabCount("bounty") == 1, Kit.UX.TabCount("bounty"))
  check(code .. ": nicht rot ohne Anspruch", not tostring(t.text._text):find("|c", 1, true), t.text._text)
  local r = rows(W)
  check(code .. ": eine Zeile", #r == 1 and r[1].item.key == KEY, #r)
  local S = P.bounty
  check(code .. ": Blatt mit Summe", S and S:IsVisible() and S.sum._text == Kit.GF.Gold(50), S and S.sum._text)
  check(code .. ": Knopf Ins eigene Buch", S.bC:IsVisible() and S.bC.text._text == L.ACT_TO_OWN_BOOK, S.bC.text._text)
  check(code .. ": Knopf ausloben da", S.bA:IsVisible() and S.bA.text._text == L.ACT_POST_BOUNTY)
  check(code .. ": kein Zuruecknehmen (nicht meins)", not S.bB:IsVisible())
  W.click(S.bC); W.tick()
  check(code .. ": jetzt im eigenen Buch", ns.Store.Get(KEY) ~= nil)
  -- fix B3: "Undo" for a few seconds, then the button says he is in the book
  check(code .. ": erst Rueckgaengig", S.bC.text._text == L.ACT_UNDO, S.bC.text._text)
  W.tick(1); W.click(S.bC); W.tick()
  check(code .. ": Rueckgaengig nimmt ihn wieder heraus", ns.Store.Get(KEY) == nil)
  W.click(S.bC); W.tick()
  W.tick(9); ns.UI.Refresh(); W.tick()
  check(code .. ": der Knopf sagt es jetzt", S.bC.text._text == L.ACT_OPEN_OWN, S.bC.text._text)

  -- post on a name in no book
  BU.OpenPost(); W.tick()
  local R = RP.bountyPost
  check(code .. ": Blatt Ausloben offen", R and R:IsVisible())
  check(code .. ": wer es sieht steht da", R.sees._text ~= nil and R.sees._text ~= "", R.sees._text)
  check(code .. ": das Buch zahlt nichts steht da", R.note._text == L.BU_NOTE_PAYS)
  R.name:SetText("Grimm Bart"); R.gold:SetText("0"); W.tick()
  BU.DoPost()
  -- fix jk06: 0 takes back only an own bounty; on a name without one it says so
  check(code .. ": 0 Gold abgelehnt mit Grund", R.msg._text == L.BU_ERR_ZERO, R.msg._text)
  check(code .. ": unbekannter Name: Hinweis Buch", R.new._text == Fm(L.BU_POST_NEW, { name = "Grimm Bart" }), R.new._text)
  R.gold:SetText("40")
  check(code .. ": ausloben klappt", BU.DoPost() == true)
  check(code .. ": Grimm im eigenen Buch", ns.Store.Get("Grimm-Bart") ~= nil)
  check(code .. ": Kopfgeld steht", ns.Bounty.Own("Grimm-Bart") == 40)
  check(code .. ": Zahl am Reiter 2", Kit.UX.TabCount("bounty") == 2, Kit.UX.TabCount("bounty"))
  -- refusals
  BU.OpenPost(); W.tick()
  local me = ns.Util.PlayerFullName()
  R.name:SetText(me); R.gold:SetText("10"); BU.DoPost()
  check(code .. ": eigener Char abgelehnt", R.msg._text == L.BU_ERR_SELF, R.msg._text)
  R.name:SetText("Emil1"); BU.DoPost()
  check(code .. ": Ziffer im Namen abgelehnt", R.msg._text == L.BU_ERR_NAME, R.msg._text)
  ns.Store.SetStatus("Grimm-Bart", "pardoned")
  ns.Bounty.Set("Grimm-Bart", 0)
  R.name:SetText("Grimm Bart"); R.gold:SetText("10"); BU.DoPost()
  check(code .. ": Begnadigter abgelehnt", R.msg._text == L.BU_ERR_PARDONED, R.msg._text)
  Kit.ClosePanel()

  -- claims: moved from Unsolved; red number on the tab while one is open
  local c = ns.Feud.AddClaim(KEY, "Taeter Lamm", "Carl Kraut", time() - 60, 30, ns.Util.PlayerFullName())
  check(code .. ": Vorbedingung Anspruch", c ~= nil)
  ns.Guild.SetBounty(KEY, 30)
  ns.UI.Refresh(); W.tick()
  check(code .. ": rote Zahl mit offenem Anspruch", tostring(t.text._text):find("|c", 1, true) ~= nil, t.text._text)
  W.tab("open"); W.settle()
  check(code .. ": Zu klaeren zeigt keine Ansprueche", not (LP.fdOpen and LP.fdOpen:IsVisible() and W.find(L.VIEW_CLAIMS .. "  1")))
  ns.FeudUI.ShowClaims(); W.tick(); W.settle()
  check(code .. ": Zettel fuehrt zu Kopfgeld > Ansprueche", Kit.state.filter == "bounty" and BU.view == "claims")
  local cr = rows(W)
  check(code .. ": Anspruch als Zeile", #cr >= 1 and cr[1].item.fdItem == "claim", #cr)
  check(code .. ": Blatt des Anspruchs mit Bezahlt", W.find(L.ACT_PAID) ~= nil)
  ns.FeudUI.SetOpenView("claims"); W.tick()
  check(code .. ": alter Weg Zu klaeren > Ansprueche fuehrt hierher", Kit.state.filter == "bounty" and BU.view == "claims")

  -- cashed: the balance line
  BU.SetView("cashed"); W.settle()
  check(code .. ": Kassiert: Zeile des Anspruchs", #rows(W) == 1, #rows(W))
  check(code .. ": Bilanzzeile", LP.buBal:IsVisible() and LP.buBal._text ~= "", LP.buBal._text)

  -- the notice
  local played = {}
  local psf = W.G.PlaySoundFile
  W.G.PlaySoundFile = function(f, ch) played[#played + 1] = f; return true end
  local x = { key = KEY, name = "Taeter Lamm", owner = "Berta Wurst", char = ns.Util.PlayerFullName(), t = time(), g = 50,
    state = "sent" }
  check(code .. ": Meldung angenommen", BU.PaydayNotice({ x }, 50, x) == true)
  W.tick(0.5)
  local b = W.G.DeathNoteBanner
  check(code .. ": Meldung steht, gross", b and b:IsShown() and b.payday == true and b:GetHeight() > 64)
  check(code .. ": Summe gross", b.name._text == Kit.GF.Gold(50), b.name._text)
  check(code .. ": Stempel KOPFGELD KASSIERT", b.stampText._shown and b.stampText._text ~= nil, b.stampText._text)
  check(code .. ": Knopf Im Gildenchat ansagen", b.dnSay and b.dnSay:IsShown() and b.dnSay.text._text == L.ACT_PAYDAY_SAY)
  local coin = false
  for _, f in ipairs(played) do if tostring(f):find("muenzen_", 1, true) then coin = true end end
  check(code .. ": Muenzen-Ton", coin, played[1])
  W.G.PlaySoundFile = psf
  local n, first = W.errs()
  check(code .. ": keine Fehler", n == 0, first)
end

X.done("kg190_reiter")
