-- DeathNote theme words "parchment" (The Old Parchment): one word of its own, the head of the board of the avengers
-- (2.0.0 reach); everything else speaks the words of the black book.
-- Not "Bounty Hunters": that is the name of a rank in this cover (Ranks.lua, path Hunt), it stands on the rows below.
local _, ns = ...
local Locale = ns and ns.Locale
if not (Locale and Locale.RegisterWords) then return end

Locale.RegisterWords("parchment", "enUS", function(T) T.AV_BOARD = "The Posse" end)
Locale.RegisterWords("parchment", "deDE", function(T) T.AV_BOARD = "Das Aufgebot" end)
Locale.RegisterWords("parchment", "frFR", function(T) T.AV_BOARD = "La milice" end)
Locale.RegisterWords("parchment", "esES", function(T) T.AV_BOARD = "La partida" end)
Locale.RegisterWords("parchment", "itIT", function(T) T.AV_BOARD = "La squadra" end)
Locale.RegisterWords("parchment", "ptBR", function(T) T.AV_BOARD = "A patrulha" end)
Locale.RegisterWords("parchment", "ruRU", function(T) T.AV_BOARD = "Погоня" end)
Locale.RegisterWords("parchment", "koKR", function(T) T.AV_BOARD = "추격대" end)
Locale.RegisterWords("parchment", "zhCN", function(T) T.AV_BOARD = "追缉队" end)
Locale.RegisterWords("parchment", "zhTW", function(T) T.AV_BOARD = "追緝隊" end)
Locale.RegisterWords("parchment", "svSE", function(T) T.AV_BOARD = "Uppbådet" end)
Locale.RegisterWords("parchment", "nbNO", function(T) T.AV_BOARD = "Oppbudet" end)
Locale.RegisterWords("parchment", "daDK", function(T) T.AV_BOARD = "Opbuddet" end)
Locale.RegisterWords("parchment", "fiFI", function(T) T.AV_BOARD = "Takaa-ajajat" end)
Locale.RegisterWords("parchment", "nlNL", function(T) T.AV_BOARD = "De klopjacht" end)
Locale.RegisterWords("parchment", "plPL", function(T) T.AV_BOARD = "Obława" end)
Locale.RegisterWords("parchment", "csCZ", function(T) T.AV_BOARD = "Hon" end)
Locale.RegisterWords("parchment", "huHU", function(T) T.AV_BOARD = "A hajsza" end)
Locale.RegisterWords("parchment", "hrHR", function(T) T.AV_BOARD = "Potjera" end)
Locale.RegisterWords("parchment", "ukUA", function(T) T.AV_BOARD = "Погоня" end)
Locale.RegisterWords("parchment", "trTR", function(T) T.AV_BOARD = "Takip ekibi" end)
