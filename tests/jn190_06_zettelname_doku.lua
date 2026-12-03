-- jn06: fix B1 renamed the slip for whoever took part from "Bounty shared" to "Bounty assist" (enUS BANNER_WITH: it
-- sounded like shared gold). README ("Claiming a bounty") and CHANGELOG 1.9.0 still quote the slip as "Bounty shared".
-- usage: luajit jn06_zettelname_doku.lua <project>   (exit 1 while the bug stands)
local root = (arg[1] or "."):gsub("/+$", "")
local function read(p) local f = assert(io.open(root .. "/" .. p)); local s = f:read("*a"); f:close(); return s end
local word = read("DeathNote/Locales/enUS.lua"):match('L%.BANNER_WITH%s*=%s*"([^"]+)"')
local rot = 0
for _, p in ipairs({ "README.md", "CHANGELOG.md" }) do
  local s = read(p):gsub("%s+", " ")
  if s:find('slip "Bounty shared"', 1, true) and word ~= "Bounty shared" then
    rot = rot + 1
    io.write("ROT ", p, ': nennt den Zettel "Bounty shared", im Spiel heisst er "', tostring(word), '"\n')
  end
end
io.write(("jn06_zettelname_doku: %d rot\n"):format(rot))
os.exit(rot == 0 and 0 or 1)
