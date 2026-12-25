-- Most Wanted: a stand-in for RealmNet.lua (the channel) for the tests of the modules on top of it. Several clients of
-- one Lua state share one channel; the form is the one of RealmNet: Register(kind, spec), Send(kind, tbl, opt), State(),
-- Mute(sender, why). Every message goes through encode, a text and decode, so the fields arrive as texts.
--   local Net = require("_net200")
--   local net = Net.new()
--   local n = net.join(ns, "Anna Apfel", 60)   sets ns.RealmNet; before the login of the client
--   net.deliver()                              hands over everything sent so far, and what is sent meanwhile
--   net.inject("Anna Apfel", "D", { ... }, 60) a message with raw fields by anybody (a forged client)
-- n.online = false: hears nothing; n.refuse = true: whispers are refused (Send returns false); n.echo = true: hears his
-- own messages; net.sent = every message { kind, from, to, fields, level }
local Net = {}

function Net.new()
  local net = { clients = {}, wire = {}, sent = {} }
  function net.join(ns, name, level)
    local n = { ns = ns, name = name, level = level or 60, online = true, kinds = {}, muted = {}, state = "live" }
    n.RealmNet = {
      PREFIX = "RevengeBookNet",
      State = function() return n.state end,
      Register = function(kind, spec)
        assert(type(kind) == "string" and #kind == 1 and not n.kinds[kind], "kind")
        n.kinds[kind] = spec
      end,
      Send = function(kind, tbl, opt)
        opt = opt or {}
        if not n.online then return false, "off" end
        if opt.to and n.refuse then return false, "refused" end
        local f = n.kinds[kind].encode(tbl)
        if not f then return false, "encode" end
        for i = 1, #f do assert(type(f[i]) == "string" and not f[i]:find("[\t\n]"), "field") end
        assert(#table.concat(f, "\t") <= 240, "too long")
        net.put({ kind = kind, from = name, to = opt.to, fields = f, level = n.level, prio = opt.prio })
        return true
      end,
      Mute = function(sender, why) n.muted[sender] = why or true end,
      Counters = function() return {} end,
    }
    ns.RealmNet = n.RealmNet
    net.clients[#net.clients + 1] = n
    return n
  end
  function net.put(m) net.wire[#net.wire + 1] = m; net.sent[#net.sent + 1] = m end
  function net.inject(from, kind, fields, level, to)
    net.put({ kind = kind, from = from, to = to, fields = fields, level = level })
  end
  function net.deliver()
    while #net.wire > 0 do
      local m = table.remove(net.wire, 1)
      for _, n in ipairs(net.clients) do
        local spec = n.kinds[m.kind]
        if n.online and spec and not n.muted[m.from] and (m.to == nil or m.to == n.name) and (n.echo or m.from ~= n.name) then
          local copy = {}
          for i = 1, #m.fields do copy[i] = m.fields[i] end
          local tbl = spec.decode(copy)
          if tbl then spec.handle(m.from .. "-Forever", tbl, { level = m.level, whisper = m.to ~= nil }) end
        end
      end
    end
  end
  -- the messages of one kind sent so far (optionally by one sender)
  function net.of(kind, from)
    local out = {}
    for _, m in ipairs(net.sent) do if m.kind == kind and (not from or m.from == from) then out[#out + 1] = m end end
    return out
  end
  return net
end

return Net
