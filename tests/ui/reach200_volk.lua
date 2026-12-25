-- 2.0.0 reach: the photo of a stranger shows race and sex when the client knows his GUID (row and poster); another name
-- behind the GUID, a client that knows nothing or keeps it secret: the class picture. The own book goes first.
--   luajit tests/ui/reach200_volk.lua .
local Q = dofile((arg[0]:match("^(.*)/") or ".") .. "/_reach200.lua")
local check, H = Q.check, Q.H
local W = Q.world("notebook", "deDE", { join = true })
local ns, Look = W.ns, W.ns.Look
H.client(W, { sheet = true })
local GUID = "Player-93-0000BBBB"
local answer, asked = nil, 0
local function client(guid) asked = asked + 1; if guid == GUID and answer then return unpack(answer, 1, 7) end end
rawset(_G, "GetPlayerInfoByGUID", client); rawset(W.G, "GetPlayerInfoByGUID", client)
W.gank("Grimm Zorn", 5, 3, 2, { guid = GUID }); W.gank("Rabe Schwarz", 5, 3, 2); W.pass(); W.open()

local function row(key) for _, r in ipairs(W.rows()) do if r.item.key == key then return r end end end
local function look()            -- the stages of the row and of the poster
  ns:Fire("REALM_LIST_CHANGED"); W.pass()
  W.click(row("Grimm-Zorn")); W.settle()
  return row("Grimm-Zorn").face.stage, W.P().enemy.face.stage
end
local function is(what, stage)
  local a, b = look()
  check(what, a == stage and b == stage, a .. " " .. b)
end
is("the client does not know him (yet): the class picture", "class")
answer = { "Schurke", "ROGUE", "Ork", "Orc", 3, "Grimm", "" }
is("known: his race in the row and on the poster", "race")
check("and his sex: the woman's tile", row("Grimm-Zorn").face.icon._tex == Look.RACE_SHEET and W.P().enemy.icon._tcoord[3] > 0.5,
  table.concat(W.P().enemy.icon._tcoord, " "))
check("without a GUID: the class picture", row("Rabe-Schwarz").face.stage == "class")
answer[6] = "Fremder"; is("the GUID belongs to somebody else: no race", "class")
answer[6] = "Grimm"; answer[5] = 1; is("sex unknown: no race", "class")
answer[5] = 2; answer[4] = W.AM.Secret("race", "string"); is("a secret race: no race", "class")
answer[4] = "Orc"; answer[6] = W.AM.Secret("name", "string"); is("a secret name: no race", "class")
rawset(_G, "GetPlayerInfoByGUID", nil); rawset(W.G, "GetPlayerInfoByGUID", nil)
is("a client without the function: the class picture", "class")
rawset(_G, "GetPlayerInfoByGUID", client); rawset(W.G, "GetPlayerInfoByGUID", client)
answer = nil; W.kill("Grimm", "Zorn", 1, { race = "Troll", sex = 2 }); asked = 0
is("in the own book: its race, the client is not asked", "race")
check("(not asked)", asked == 0, asked)
check("no error", W.errors() == 0, select(2, W.errors()))
Q.done("reach200 volk")
