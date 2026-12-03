-- ja41: README, section "House Rules", describes the sheet Guild of 1.8.0: "everything rarely used sits behind "More""
-- with "receiving the guild book" in that list, the button on the payback notice in the group POST of page 1, and no
-- word about "Share my rank". At 1.9.0 the word tab says "Page 2 »" (SET_MORE), "Receive the guild book" stands on
-- page 1 (CHANGELOG 1.9.0 says both), the payback button went to page 2 (GF.SHARE_PAGE2) and "Share my rank" stands
-- on page 1 under SHARING (fixer D4).
-- usage: luajit ja41_hausordnung_doku.lua <project>   (exit 1 while the bug stands)
local root = (arg[1] or "."):gsub("/+$", "")
local function read(p) local f = assert(io.open(root .. "/" .. p)); local s = f:read("*a"); f:close(); return s end
local readme = read("README.md")
local a = assert(readme:find("\n## House Rules\n", 1, true), "section House Rules not found")
local b = readme:find("\n## ", a + 5, true)
local sec = readme:sub(a, b):gsub("%s+", " ")
local en = read("DeathNote/Locales/enUS.lua")
local more = en:match('L%.SET_MORE%s*=%s*"([^"]+)"')
local ui = read("DeathNote/UI.lua")
local rot = 0
local function check(name, ok, detail)
  if not ok then rot = rot + 1; io.write("ROT ", name, ": ", detail, "\n") end
end
check("word of the second page", not (sec:find('behind "More"', 1, true) and more ~= "More"),
  'README says: behind "More"; the book says "' .. tostring(more) .. '"')
local behind = sec:match('behind "More".-%((.-)%)') or ""
check("receive the guild book", not (behind:find("receiving the guild book", 1, true)
  and read("CHANGELOG.md"):gsub("%s+", " "):find('"Receive the guild book" stands on page 1', 1, true)),
  "README lists it behind \"More\", CHANGELOG 1.9.0 says it stands on page 1")
check("payback button", not (sec:find("POST (the button on the payback notice", 1, true)
  and ui:find("GF.SHARE_PAGE2 = { GF.SHARE_OPTIONS[1] }", 1, true)),
  "README has the payback button in POST on page 1, UI.lua puts it on page 2 (GF.SHARE_PAGE2)")
check("share my rank", not (ui:find("GF.RANK_SHARE", 1, true) and not sec:lower():find("rank", 1, true)),
  "README's sheet Guild does not name the switch \"Share my rank\" (it names it only in the protocol and the ranking section)")
io.write(("ja41_hausordnung_doku: %d rot\n"):format(rot))
os.exit(rot == 0 and 0 or 1)
