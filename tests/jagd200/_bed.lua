-- hunt 200 "bedienung": shared helpers of the proofs bedienung_*.lua (world of tests/ui/_reachb200.lua plus a dump).
local here = (debug.getinfo(1, "S").source:sub(2)):match("^(.*)/") or "."
arg[0] = here .. "/../ui/x.lua"
local B = dofile(here .. "/../ui/_reachb200.lua")
local A = dofile(here .. "/../ui/_reacha200.lua")
local D = { B = B, A = A, Q = B.Q, check = B.check, done = B.done }
local function under(f, anc) while f do if f == anc then return true end f = f._parent end return false end
D.under = under
-- every visible text and button under root, top to bottom
function D.dump(W, root, title)
  local l = {}
  for _, f in ipairs(W.BM.frames) do
    if f.IsVisible and f:IsVisible() and under(f, root) and (f._alpha or 1) > 0.05 then
      local a, b, r, t = W.rect(f)
      if f._kind == "FontString" and type(f._text) == "string" and f._text ~= "" then
        local own = f._parent and f._parent._kind == "Button" and f._parent.text == f
        if not own then l[#l + 1] = { t or 0, a or 0, ("  T %4d,%4d  %s%s"):format(a or -1, t or -1, f._text:gsub("\n", " / "), f:IsTruncated() and "  [CUT]" or "") } end
      elseif (f._kind == "Button" or f._kind == "CheckButton") and f._scripts and f._scripts.OnClick then
        local w = f.text and f.text._text or f.label and f.label._text or ""
        l[#l + 1] = { t or 0, a or 0, ("  B %4d,%4d  [%s] %s%s"):format(a or -1, t or -1, tostring(w), f._enabled == false and "(aus)" or "", f.view and (" view=" .. f.view) or "") }
      elseif f._kind == "EditBox" then
        l[#l + 1] = { t or 0, a or 0, ("  E %4d,%4d  <%s>"):format(a or -1, t or -1, tostring(f:GetText())) }
      end
    end
  end
  table.sort(l, function(x, y) if x[1] ~= y[1] then return x[1] > y[1] end return x[2] < y[2] end)
  print("== " .. (title or ""))
  for _, x in ipairs(l) do print(x[3]) end
end
function D.btn(W, root, word, plain)
  for _, f in ipairs(W.BM.frames) do
    if f.IsVisible and f:IsVisible() and under(f, root) and f._kind == "Button" and f.text and type(f.text._text) == "string"
      and (plain and f.text._text == word or not plain and f.text._text:find(word, 1, true)) then return f end
  end
end
function D.texts(W, root)
  local t = {}
  for _, f in ipairs(W.BM.frames) do
    if f.IsVisible and f:IsVisible() and under(f, root) and f._kind == "FontString" and type(f._text) == "string" then t[#t + 1] = f._text end
  end
  return table.concat(t, "\n")
end
return D
