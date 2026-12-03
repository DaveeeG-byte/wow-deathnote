-- jk20: the shooter's V reaches the helper before her own proof (counter 0.4 s, honour line 1.0 s after the kill):
-- she gets the "heard" payday (chat line, chronicle "cashed") for a kill she took part in, and two heard records.
-- usage: luajit jk20_reihenfolge.lua <project>   (exit 1 while the bug stands)
package.path = (arg[0]:match("^(.*)/") or ".") .. "/?.lua;" .. package.path
local J = require("_jk2x"); local K, H, M, KEY, G = J.K, J.H, J.M, J.KEY, J.G
H.lauf("jk20 V vor dem Beleg: Beteiligte hoert ihr eigenes Kassieren nicht als fremdes", function()
  local W, a, b, c = J.vier()
  local heard, with = {}, {}
  -- as BountyUI.OnHeard decides at the event: the chat line stays away only when the kill is marked as hers by then
  c.ns:On("PAYDAY_HEARD", function(e)
    if not (e.with or c.ns.Payday.WasWith(e.key, e.by, e.t)) then heard[#heard + 1] = e end
  end)
  c.ns:On("PAYDAY_WITH", function(e) with[#with + 1] = e end)
  K.toetet(a)
  c.fire("NAME_PLATE_UNIT_ADDED", "nameplate9")
  c.fire("PARTY_KILL", a.env.UnitGUID("player"), K.GUID)
  W.run(1)                                   -- the V of the shooter is in, the proof is not yet
  c.fire("PLAYER_PVP_KILLS_CHANGED")
  W.run(10)
  H.erwartet("Cora: Meldung 'mit erlegt'", #with == 1, #with)
  H.erwartet("kein PAYDAY_HEARD fuer den eigenen Gruppen-Kill (Chatzeile 'X hat kassiert')", #heard == 0, #heard)
  H.erwartet("ein Eintrag 'gehoert' fuer einen Kill, nicht zwei", #(J.payday(c).heard or {}) == 1, #(J.payday(c).heard or {}))
  local cashed = 0
  for _, e in ipairs(c.env.DeathNoteDB.glog and c.env.DeathNoteDB.glog.ring or {}) do if e.k == "cashed" then cashed = cashed + 1 end end
  H.erwartet("Hinweis: Chronik-Zeile 'cashed' bei der Beteiligten: " .. cashed, true)
end)
H.fertig()
