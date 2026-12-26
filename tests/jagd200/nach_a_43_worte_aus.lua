-- after-hunt 200 a 43: the switch is off, yet texts of 1.10.0 outside the realm part read differently after the fixes:
-- every key that v1.10.0 had and whose text changed between r200-frost and now is listed (the alarm of a guild bounty,
-- the news of 1.10.0), and BountyUI.PostersShort says "von dir" (BU_FROM_YOU) where 1.10.0 said "von Du" via BU_FROM.
-- Decided by the fixer: zhCN and zhTW ACT_POST_BOUNTY were a slip and read as in 1.10.0 again; the four German sentences
-- ("ausgelobt", the word of the rest of the German book since 1.10.0) stay and stand in the CHANGELOG (KEPT).
-- Run from the project root: luajit tests/jagd200/nach_a_43_worte_aus.lua   (needs the tag v1.10.0)
local here = debug.getinfo(1, "S").source:sub(2):match("^(.*)/") or "."
local root = here .. "/../.."
local GitBase = dofile(root .. "/tests/git_base.lua")
local LANGS = { "deDE", "enUS", "frFR", "esES", "itIT", "ptBR", "ruRU", "koKR", "zhCN", "zhTW", "svSE", "nbNO", "daDK",
  "fiFI", "nlNL", "plPL", "csCZ", "huHU", "hrHR", "ukUA", "trTR" }
local function keys(src)
  local t = {}
  for k, v in src:gmatch("\nL%.([A-Z0-9_]+) = (%b\"\")") do t[k] = v end
  return t
end
local KEPT = { ["deDE AN_ALERT_ONE"] = true, ["deDE AN_ALERT_MANY"] = true, ["deDE AN_ALERT_YOU"] = true, ["deDE NEWS1100_ANNOUNCE"] = true }
local bad, n = {}, 0
for _, lang in ipairs(LANGS) do
  local old, why = GitBase.Show(root, "v1.10.0", "DeathNote/Locales/" .. lang .. ".lua")
  if not old then print("skipped: " .. tostring(why)); os.exit(0) end
  local h = assert(io.open(root .. "/DeathNote/Locales/" .. lang .. ".lua")); local new = h:read("*a"); h:close()
  local a, b = keys("\n" .. old), keys("\n" .. new)
  for k, v in pairs(a) do
    if b[k] and b[k] ~= v and not k:find("^MANUAL_") and not k:find("^PROBE_NET") and not KEPT[lang .. " " .. k] then n = n + 1; bad[#bad + 1] = lang .. " " .. k end
  end
end
table.sort(bad)
print((n == 0 and "ok    " or "ROT   ") .. "switch off: every text of 1.10.0 outside the manual reads as in 1.10.0" .. (n > 0 and ("  -> " .. n .. ": " .. table.concat(bad, ", "):sub(1, 900)) or ""))
os.exit(n == 0 and 0 or 1)
