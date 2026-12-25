-- Most Wanted, channel: the real channel under the real bounty (RealmBounty.lua) and the board of the avengers
-- (RealmHonor.lua), instead of their stand-ins. A bounty, the kill, the claim as a whisper, the word of the avenger.
package.path = (arg[0]:match("^(.*)/") or ".") .. "/?.lua;" .. package.path
local N = require("_kanal200")
local M, test, eq, ok, no = N.M, N.test, N.eq, N.ok, N.no
local FILES, have = {}, {}
for _, f in ipairs(N.FILES) do FILES[#FILES + 1] = f; have[f] = true end
for _, f in ipairs({ "RealmBounty.lua", "RealmHonor.lua", "Debt.lua", "API.lua" }) do if not have[f] then FILES[#FILES + 1] = f end end
N.FILES = FILES
local KEY, GUID = "Taeter-Lamm", "Player-93-0000BEEF"

local function wanted(c)
  for i = 1, 10 do
    local good, why = c.ns.Realm.Hear("V" .. string.char(96 + i) .. " Opfer", { name = "Taeter Lamm", class = "ROGUE", level = 60, guild = "Nacht",
      t = time() - 60 - (i % 3) * N.DAY, map = 1434, vl = 40, vg = "Gilde " .. string.char(97 + i % 5), vk = 9, fe = 0, cr = 0, rp = 0 }, { level = 60 })
    if not good then error(tostring(why)) end
  end
end

test("all kinds stand on the channel; bounty, claim by whisper and the avenger's word arrive", function()
  local W, X, a, b, c = N.world(3, { before = function(_, cs)
    for _, x in ipairs(cs) do x.env.GetMoney = function() return 1e9 end end
  end })
  W.guids = true
  for _, x in ipairs({ a, b, c }) do
    wanted(x)
    for k in ("DBbCQRNAWT"):gmatch(".") do local good, why = N.net(x).Register(k, { encode = print, decode = print, handle = print }); no(good); eq(why, "taken", k) end
  end
  M.AddEnemy("nameplate9", { name = "Taeter", surname = "Lamm", guid = GUID, level = 60 })
  ok(b.ns.RealmBounty.Post(KEY, 50)); W.run(10)
  ok(a.ns.RealmBounty.Has(KEY), "the bounty is heard"); ok(c.ns.RealmBounty.Has(KEY))
  W.run(60)
  a.fire("NAME_PLATE_UNIT_ADDED", "nameplate9"); a.fire("PARTY_KILL", a.env.UnitGUID("player"), GUID)
  W.run(20)
  eq(#b.ns.RealmBounty.Claims(), 1, "claim"); eq(b.ns.RealmBounty.Claims()[1].by, "Anton Wurst"); eq(#c.ns.RealmBounty.Claims(), 0)
  eq(a.ns.RealmBounty.Earned()[1].state, "open", "the receipt came back"); ok((a.whispers or 0) >= 1); ok((b.whispers or 0) >= 1)
  W.run(70)
  eq(N.count(a, "sent.A"), 1); eq(N.count(b, "heard.A"), 1); eq(N.count(c, "heard.A"), 1)
  ok(c.env.DeathNoteDB.realm.honor.av["Anton-Wurst"], "the avenger is known")
  -- whispers refused: the same over the channel, still nobody else's business
  a.whisperResult = 7; b.whisperResult = 7
  W.run(1200); eq(#c.ns.RealmBounty.Claims(), 0)
  for _, x in ipairs({ a, b, c }) do eq(N.count(x, "mutes"), 0); eq(N.count(x, "drop.broken"), 0) end
end)

M.done("test_kanal200_zusammen")
