-- ja42: csCZ, tooltip of "File away old suspicions" (OPT_BOOK_EXPIRE_TIP) says the entries move "do záložky „Archiv“"
-- (into the TAB "Archive"). Filed away is a view of the Death Log (package 3), never a tab; every other language names
-- the view or no kind of place. The sentence is the one of 1.8.0 (package 3 changed deDE and enUS only).
-- usage: luajit ja42_cscz_zalozka.lua <project>   (exit 1 while the bug stands)
local root = (arg[1] or "."):gsub("/+$", "")
local f = assert(io.open(root .. "/DeathNote/Locales/csCZ.lua")); local s = f:read("*a"); f:close()
local tip = s:match('L%.OPT_BOOK_EXPIRE_TIP%s*=%s*"(.-)"%s*\n') or s:match('L%.OPT_BOOK_EXPIRE_TIP%s*=%s*"(.-)"%s*%-%-') or ""
local bad = tip:find("záložk", 1, true) ~= nil
if bad then io.write("ROT csCZ OPT_BOOK_EXPIRE_TIP calls Filed away a tab: ", tip, "\n") end
io.write(("ja42_cscz_zalozka: %d rot\n"):format(bad and 1 or 0))
os.exit(bad and 1 or 0)
