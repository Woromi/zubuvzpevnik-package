-- Strumming patterns (\strum and the str key); see docs/internals.md#strumming.
zubstrum = zubstrum or {}

-- Output names \zub@ macros, so it is read with @ a letter wherever the song is.
local ATLETTER = luatexbase.registernumber("catcodetable@atletter")
local function emit(s) tex.sprint(ATLETTER, s) end

local GLYPH = { D = "\\zub@strumD{}", U = "\\zub@strumU{}", x = "\\zub@strumx{}", ["-"] = "\\zub@strumskip{}" }

-- Song-specific messages; TeX specials are dropped from the text.
local function say(kind, msg)
  msg = msg:gsub("[\\{}%%#~^$&_]", "")
  if kind == "error" then
    emit("\\PackageError{zubuvzpevnik}{Song '\\songtitle': " .. msg .. "}{}")
  else
    emit("\\PackageWarning{zubuvzpevnik}{Song '\\songtitle': " .. msg .. "}")
  end
end

-- Slots per bar in 1/unit notes, or nil if the meter is unknown.
local function measure(unit, num, den)
  num, den = tonumber(num), tonumber(den)
  if not num or not den or num < 1 or den < 1 or den > unit then return nil end
  return num * (unit // den)
end

-- unit (8 or 16) and pattern as written; num/den are the met key's (empty if none).
function zubstrum.draw(unit, pattern, num, den)
  unit = unit:match("^%s*(.-)%s*$")
  if unit ~= "8" and unit ~= "16" then
    return say("error", "strum [" .. unit .. "]{" .. pattern .. "}: the note value is 8 or 16")
  end
  unit = tonumber(unit)
  -- Whole UTF-8 characters, so a pasted arrow or dash is named, not split into bytes.
  local strokes = {}
  for _, c in utf8.codes(pattern) do
    local ch = utf8.char(c)
    if not ch:match("^%s$") then
      if not GLYPH[ch] then
        return say("error", "strum " .. pattern .. " has '" .. ch .. "', only D U x - are strokes")
      end
      strokes[#strokes + 1] = GLYPH[ch]
    end
  end
  if #strokes == 0 then return say("error", "strum has no strokes") end
  local bar = measure(unit, num, den)
  if bar and #strokes % bar ~= 0 then
    say("warning", "strum " .. pattern .. " has " .. #strokes .. " strokes, not a whole number of "
      .. num .. "/" .. den .. " measures of " .. bar)
  end
  bar = bar or unit
  local out = {}
  for i, g in ipairs(strokes) do
    out[#out + 1] = "\\makebox[\\zub@strumslot][c]{" .. g .. "}"
    if i % bar == 0 and i < #strokes then out[#out + 1] = "\\hspace{\\zub@strumgap}" end
  end
  emit(table.concat(out))
end
