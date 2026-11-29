-- Strumming patterns (\strum and the str key); see docs/internals.md#strumming.
zubstrum = zubstrum or {}

-- Output names \zub@ macros, so it is read with @ a letter wherever the song is.
local ATLETTER = luatexbase.registernumber("catcodetable@atletter")
local function emit(s) tex.sprint(ATLETTER, s) end

local GLYPH = { D = "\\zub@strumD{}", U = "\\zub@strumU{}", x = "\\zub@strumx{}", ["-"] = "\\zub@strumskip{}" }

local function warn(msg)
  emit("\\PackageWarning{zubuvzpevnik}{Song '\\songtitle': "
    .. msg:gsub("[\\{}%%#]", "") .. "}")
end

-- Slots per beat group and per measure (nil if unknown) in 1/unit notes.
local function measure(unit, num, den)
  num, den = tonumber(num), tonumber(den)
  if not num or not den or den > unit then return unit // 4, nil end
  local per = unit // den
  if den == 8 and num % 3 == 0 and num > 3 then
    return 3 * per, num * per
  end
  return math.max(1, unit // 4), num * per
end

-- pattern as written; num/den are the met key's (empty if none).
function zubstrum.draw(pattern, num, den)
  local written, unit = pattern, 8
  local body, suffix = pattern:match("^(.-)%s*/%s*(%d+)%s*$")
  if body then pattern, unit = body, tonumber(suffix) end
  pattern = pattern:gsub("%s", "")
  if unit ~= 8 and unit ~= 16 then
    warn("strum " .. written .. " has /" .. unit .. ", only /16 is known")
    unit = 8
  end
  local bad = pattern:match("[^DUx%-]")
  if bad then
    warn("strum " .. written .. " has '" .. bad .. "', only D U x - are known")
  end
  if #pattern == 0 then warn("strum " .. written .. " has no strokes") end
  local group, slots = measure(unit, num, den)
  if slots and #pattern % slots ~= 0 then
    warn("strum " .. written .. " has " .. #pattern .. " strokes, not a whole number of "
      .. num .. "/" .. den .. " measures of " .. slots)
  end
  local out = {}
  for i = 1, #pattern do
    local g = GLYPH[pattern:sub(i, i)] or "?"
    out[#out + 1] = "\\makebox[\\zub@strumslot][c]{" .. g .. "}"
    if i % group == 0 and i < #pattern then out[#out + 1] = "\\hspace{\\zub@strumgap}" end
  end
  emit(table.concat(out))
end
