-- 1.10.0 announce: shared world of the tests an1100_*.lua: the real logic (tests/mock_wow.lua) in a guild, the UI files
-- with BountyUI.lua and the new Notice.lua through the UI mock, the width estimate of the proof tests. Messages of
-- guildmates come as real addon messages (B, J), so the events BOUNTY_ARRIVED and HUNT_ARRIVED come from Bounty.lua and
-- Sync.lua themselves. Usage: luajit tests/ui/an1100_x.lua <project copy>. All names are made up.
local X = {}
local DIR = assert(arg and arg[1], "Aufruf: luajit <datei> <Projektkopie>"):gsub("/+$", "")
X.DIR = DIR
package.path = DIR .. "/tests/ui/?.lua;" .. DIR .. "/tests/belege/?.lua;" .. DIR .. "/tests/?.lua;" .. package.path
local K = dofile(DIR .. "/tests/belege/_kopf_ui.lua")
X.K = K

local pass, fail = 0, 0
function X.check(name, cond, info)
  if cond then pass = pass + 1 else
    fail = fail + 1
    io.write("ROT ", name, info ~= nil and ("  -> " .. tostring(info)) or "", "\n")
  end
end
function X.done(title)
  io.write(("%s: %d ok, %d rot\n"):format(title, pass, fail))
  os.exit(fail == 0 and 0 or 1)
end

-- opts.noNotice: without Notice.lua (an update while the game ran: the client knows only the files it loaded);
-- opts.theme: the stored cover; opts.db: saved data to start from
function X.world(code, opts)
  opts = opts or {}
  package.loaded.mock_wow, package.loaded.mock = nil, nil
  local AM = require("mock_wow")
  local BM = require("mock")
  BM.mediaDir = DIR .. "/DeathNote/Media"
  AM.locale = code or "deDE"
  local db = opts.db
  if opts.theme then
    db = db or {}
    db.settings = db.settings or {}
    db.settings.ui = db.settings.ui or {}
    db.settings.ui.theme = opts.theme
  end
  local ns = AM.Load({ noLogin = true, db = db, before = function()
    if opts.guild ~= false then AM.units.player.guild = "Die Testgilde" end
    _G.C_FriendList = {
      GetNumFriends = function() return 0 end,
      GetFriendInfoByIndex = function() end,
      ShowFriends = function() end,
    }
  end })
  local logicTime = _G.time
  BM.G.time = function() return logicTime() end
  rawset(BM.G, "IsInInstance", function() return AM.instance[1], AM.instance[2] end)
  local files = { "Alert.lua", "UI.lua", "Extras.lua", "FeudUI.lua", "BountyUI.lua" }
  if not opts.noNotice then files[#files + 1] = "Notice.lua" end
  for _, f in ipairs(files) do BM.Load(DIR .. "/DeathNote/" .. f, ns) end
  local mt = getmetatable(BM.frames[1])
  local i = 1
  while true do
    local n, v = debug.getupvalue(mt.__index, i)
    if not n then break end
    if n == "methods" then v.GetStringWidth = function(self) return K.estimate(self) end end
    i = i + 1
  end
  AM.FireEvent("PLAYER_LOGIN")
  AM.FireEvent("PLAYER_ENTERING_WORLD")
  local W = { ns = ns, AM = AM, BM = BM, G = BM.G, L = ns.L, P = ns.Guild and ns.Guild.Proto, F = ns.F }
  function W.tick(s) AM.Advance(s or 0.1); BM.Advance(s or 0.1) end
  function W.settle() BM.Advance(13); BM.FinishAnims(); BM.Advance(1); BM.FinishAnims(); BM.Advance(1) end
  function W.gmsg(text, from) AM.FireEvent("CHAT_MSG_ADDON", "DeathNote", text, "GUILD", from or "Kollege-Forever") end
  -- a bounty of a guildmate (first name, surname "Wurst") on key
  function W.bounty(key, first, gold, t)
    W.gmsg(W.P.EncodeBounty(key, first .. " Wurst", gold, t or (_G.time() - 60)), first .. " Wurst-Forever")
    W.tick(0.2)
  end
  -- a call on the hit list of a guildmate
  function W.hunt(key, first, why, t)
    local n, s = key:match("^([^%-]+)%-(.+)$")
    W.gmsg(W.P.EncodeHunt({ key = key, display = n .. " " .. s, class = "ROGUE", level = 40, t = t or (_G.time() - 30),
      by = first .. " Wurst", why = why }), first .. " Wurst-Forever")
    W.tick(0.2)
  end
  function W.kill(name, surname, t)
    return ns.Store.ApplyKill({ name = name, surname = surname, class = "MAGE", level = 40, guid = "Player-93-" .. name .. surname },
      { t = t or (_G.time() - 600), zone = "Z", source = "recap" }, true)
  end
  function W.banner() return rawget(BM.G, "DeathNoteBanner") end
  function W.board()
    local b = W.banner()
    return b and b:IsShown() and b.board and b or nil
  end
  function W.popup() return rawget(BM.G, "DeathNoteAlert") end
  function W.chatHas(s)
    for _, l in ipairs(AM.chat) do if tostring(l):find(s, 1, true) then return true end end
    return false
  end
  function W.chatCount(s)
    local n = 0
    for _, l in ipairs(AM.chat) do if tostring(l):find(s, 1, true) then n = n + 1 end end
    return n
  end
  function W.errs()
    local n = #AM.errors + #BM.violations
    local first = AM.errors[1] or BM.violations[1]
    return n, first
  end
  function W.spaced(s)
    local o = {}
    for ch in tostring(s):gmatch("[%z\1-\127\194-\244][\128-\191]*") do o[#o + 1] = ch == " " and "  " or ch end
    return table.concat(o, " ")
  end
  function W.gold(n) return ns.UI.Kit.GF.Gold(n) end
  -- every notice of the board handed over (Extras.Board), in order: the specs
  W.boards = {}
  local X2 = ns.Extras
  if X2 and X2.Board then
    local orig = X2.Board
    X2.Board = function(spec) W.boards[#W.boards + 1] = spec; return orig(spec) end
  end
  -- past the quiet minute after logging in, then the answer minute of the own hello
  if not opts.early then W.tick(60); W.settle() end
  return W
end

return X
