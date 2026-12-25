# RevengeBookAPI (version 1)

Since 1.11.0 Revenge Book tells other addons who avenged the player. The interface reads and listens only: it changes
nothing in the book, sends nothing and shows nothing. It is the global table `RevengeBookAPI`; add
`## OptionalDeps: DeathNote` to your TOC (the folder is called `DeathNote`), so it is there when your files load.

```lua
local API = RevengeBookAPI
if API and API.API_VERSION >= 1 then
  API.RegisterCallback("MyAddon", "AVENGED", function(event, info)
    print(info.avenger .. " avenged you: " .. (info.target or "?") .. " is down.")
  end)
end
```

A complete small addon, with catching up after a login: `tests/api_example/RevengeBookExample`.

## Functions

| Function | What it does |
|---|---|
| `RegisterCallback(owner, event, func)` | calls `func(event, info)` from now on. `owner` is a string or table of yours; one function per owner and event, a second one replaces the first. Returns `true`, or `false` and the wrong argument (`"owner"`, `"event"`, `"func"`) |
| `UnregisterCallback(owner, event)` | ends it. Returns `true` when something was registered |
| `GetAvengers(sinceTime)` | the remembered `AVENGED` events with `time >= sinceTime` (without `sinceTime` all), oldest first, as a list of `info` tables. At most the last 100; empty right after the update to 1.11.0 |

Call them with a dot, not with a colon. An unknown event returns `false`, so you can ask for events of later versions.

## Events

- `AVENGED`: a guildmate or friend with Revenge Book took down somebody who killed one of the player's characters, or
  helped to kill one. With Most Wanted (2.0.0, switched off as shipped) also another player in reach.
- `REVENGE_TAKEN`: the player took revenge on somebody in his book.
- `BOUNTY_PAID`: a bounty was paid out, by the player or to him.

Each event comes at most once, also after `/reload`: nothing is repeated to addons that register later. Ask
`GetAvengers` for what you missed.

## The table `info`

Every call gets a table of its own; do with it what you like. **What the book does not know is `nil`**, so check before
you use a field. Only `id`, `avenger`, `time` and `confidence` are always there.

| Field | Meaning |
|---|---|
| `id` | string, unique per event and the same after `/reload`; compare it, do not take it apart |
| `avenger` | who took the target down, `"First Last"` (for `BOUNTY_PAID`: who earned the bounty) |
| `target` | who was taken down |
| `victim` | the player's character the target killed last. Always `nil` for `BOUNTY_PAID` |
| `time` | server time in seconds, as from `time()`: of the kill, of the note for a revenge noted by hand, of the booking for `BOUNTY_PAID` |
| `zone` | zone name in the client's language. Known only for a recognised `REVENGE_TAKEN` |
| `source` | who says so: `"self"` (the player's own book), `"guild"`, `"friend"`, or `"realm"`: another player in reach who takes part in Most Wanted (`AVENGED`: his kill was confirmed by a second player; `BOUNTY_PAID`: a Most Wanted bounty). `"realm"` comes only while the player takes part himself. `nil` when the player received any other bounty |
| `confidence` | `"certain"`: the player's own game confirmed it (his killing blow, an honorable kill, gold he **sent** by mail or trade). `"reported"`: somebody's word (every `AVENGED`, a revenge or payment noted by hand, gold he received) or inferred from the fight |
| `gold`, `payer`, `way`, `killTime` | `BOUNTY_PAID` only: whole gold, who paid, `"mail"`, `"trade"` or `"hand"`, time of the kill |

Suspicions and the player's notes are never handed out.

## Good to know

- The player can take back a revenge noted by hand and open a paid bounty again. Version 1 has no event for that. A
  revenge noted again within 60 seconds, or the same bounty paid again, does not come a second time.
- `AVENGED` is another player's word: the book checks who sent the message, not that the kill happened. Do not hand out
  anything of value for it alone.
- An error in your function does not disturb the book or other addons. It goes to the game's error handler once per
  owner, event and session; your function is still called for the next event.
- Callbacks can come during combat. Keep them short.
- Later versions add fields and events. Existing ones are never renamed.
