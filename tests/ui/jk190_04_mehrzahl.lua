-- jk04: "Sehen 2 in der Gilde und 1 Freunde mit Revenge Book." (BU_SEES_BOTH ohne Mehrzahlform fuer {friends};
-- BU_SEES_GUILD und BU_SEES_FRIENDS haben sie). enUS: "1 friends".
local J = dofile((arg[0]:match("^(.*)/") or ".") .. "/_jk.lua")
local check = J.check
for _, c in ipairs({ { "deDE", "1 Freunde" }, { "enUS", "1 friends" } }) do
  local W = J.world(c[1])
  local s = W.F(W.L.BU_SEES_BOTH, { guild = 2, friends = 1 })
  check(c[1] .. ": ein Freund steht in der Einzahl", not s:find(c[2], 1, true), s)
end
J.done("jk04_mehrzahl")
