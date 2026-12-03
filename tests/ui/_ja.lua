-- shared head of the UI proofs ja01.. (final hunt before installing, 1.9.0). Project path = arg[1]. All names are made up.
-- The world of tests/ui/zk190_ansicht.lua: every file, or without the new files of 1.9.0 (without = true), or without
-- single files (drop = { ["Ranking.lua"] = true }).
local DIR = ((arg and arg[1]) or "."):gsub("/+$", "")
package.path = DIR .. "/tests/ui/?.lua;" .. DIR .. "/tests/?.lua;" .. package.path
local ADDON = DIR .. "/DeathNote"
local J = { DIR = DIR, ok = 0, bad = 0 }
local NEW190 = { ["BountyUI.lua"] = true, ["Payday.lua"] = true, ["Ranking.lua"] = true }
function J.check(name, cond, info)
  if cond then J.ok = J.ok + 1
  else J.bad = J.bad + 1; io.write("ROT   ", name, info ~= nil and ("  -> " .. tostring(info)) or "", "\n") end
end
function J.done()
  io.write(("%d ok, %d rot\n"):format(J.ok, J.bad))
  os.exit(J.bad == 0 and 0 or 1)
end
function J.world(code, without, db, drop)
  package.loaded.mock_wow, package.loaded.mock = nil, nil
  local AM = require("mock_wow")
  local BM = require("mock")
  BM.mediaDir = ADDON .. "/Media"
  BM.measure = true
  AM.locale = code or "deDE"
  local files = {}
  for _, f in ipairs(AM.Files()) do
    if not (without and NEW190[f]) and not (drop and drop[f]) then files[#files + 1] = f end
  end
  files[#files + 1] = "Share.lua"
  _G.DeathNoteDB = db
  local ns = AM.Load({ noLogin = true, files = files, db = db, before = function()
    AM.units.player.guild = "Die Testgilde"
  end })
  for _, f in ipairs({ "Alert.lua", "UI.lua", "Extras.lua", "ShareUI.lua", "SceneMap.lua", "GuildLogUI.lua", "FatesUI.lua",
                       "FeudUI.lua", "BountyUI.lua" }) do
    if not (without and NEW190[f]) and not (drop and drop[f]) then BM.Load(ADDON .. "/" .. f, ns) end
  end
  AM.FireEvent("PLAYER_LOGIN")
  AM.FireEvent("PLAYER_ENTERING_WORLD")
  local W = { AM = AM, BM = BM, ns = ns, L = ns.L }
  function W.tick(s) AM.Advance(s or 0.1); BM.Advance(s or 0.1) end
  function W.settle() BM.Advance(13); BM.FinishAnims(); BM.Advance(1); BM.FinishAnims(); BM.Advance(1) end
  function W.open() ns:Fire("TOGGLE_UI"); W.tick(); W.settle() end
  function W.click(b, mouse)
    if b and b._scripts.OnClick then b._scripts.OnClick(b, mouse or "LeftButton") end
    W.tick(); W.settle()
  end
  -- a visible frame with this text (a button or its text string)
  function W.find(text)
    for _, f in ipairs(BM.frames) do
      if f.IsVisible and f:IsVisible() then
        if f._text == text then return f end
        if f.text and f.text._text == text and f.text:IsVisible() then return f end
      end
    end
  end
  function W.rows()
    local out = {}
    for _, f in ipairs(BM.frames) do
      if f._kind == "Button" and f.item and f.under and f:IsVisible() then out[#out + 1] = f end
    end
    table.sort(out, function(a, b) return (a.index or 0) < (b.index or 0) end)
    return out
  end
  function W.errs() return #AM.errors + #BM.violations, AM.errors[1] or BM.violations[1] end
  W.tick(30); W.settle()
  return W
end
return J
