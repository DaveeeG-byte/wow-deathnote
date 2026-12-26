-- Hunt 200 funktion 05 (mittel): two letters with the same gold by the same poster, taken one after the other. A letter
-- that is emptied leaves the inbox, the next one moves to its number: index, sender and copper are the same, and
-- RealmBounty.lua (onLetter, C.LETTER_SAME = 10 s, "two clicks on one letter") drops the second payment. The second
-- record stays "reported", no R goes out, nothing is confirmed. The sheet "prepare a letter" writes one letter per
-- claim, and the quick amounts (10, 50, 100, 500) make equal amounts the usual case.
-- luajit tests/jagd200/funktion_05_zwei_briefe.lua
local F = dofile((arg[0]:match("^(.*)/") or ".") .. "/_funktion.lua")
local soll, KEY = F.soll, F.KEY
F.lauf("zwei gleiche Briefe", function()
  local W, X, a, b = F.runde(2)
  F.wanted(a, F.KEY2); F.wanted(b, F.KEY2); W.run(6)
  soll("Vorbedingung: zwei Kopfgelder zu 50g", b.B.Post(KEY, 50) == true and b.B.Post(F.KEY2, 50) == true)
  W.run(10)
  F.toetet(a); W.run(5); F.toetet(a, F.K.GUID2); W.run(90)
  local cl = b.B.Claims()
  soll("Vorbedingung: zwei Ansprueche", #cl == 2 and #a.B.Earned() == 2)
  for _ = 1, 2 do b.mailCopper = 50 * 10000; b.De.OnSendMail(a.full); b.fire("MAIL_SEND_SUCCESS"); W.run(5) end
  W.run(30)
  soll("Vorbedingung: Berta hat beide als bezahlt gebucht", cl[1].state == "paid" and cl[2].state == "paid")
  a.inbox = { { from = b.full, copper = 500000 }, { from = b.full, copper = 500000 } }
  F.nimmt(a, 1); table.remove(a.inbox, 1); W.run(3)       -- the emptied letter is gone, the next one is number 1
  F.nimmt(a, 1); table.remove(a.inbox, 1); W.run(60)
  local e = a.B.Earned()
  soll("beide Zahlungen erkannt", e[1].state == "paid" and e[2].state == "paid", e[1].state .. " / " .. e[2].state)
  soll("beide bei Berta bestaetigt", cl[1].conf ~= nil and cl[2].conf ~= nil)
end)
F.fertig()
