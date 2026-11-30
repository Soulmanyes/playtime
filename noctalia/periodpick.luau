--!nonstrict
-- The picked period on the Day, Week, Month and Year tabs and its
-- ‹ Previous / This … / Next › row. One pick per level, held as a view
-- ({ level, y, m, d }, see history.luau) rather than an offset, so a picked
-- period stays put when the date rolls over; nil = the current period.

local history = require("./history.luau")

local M = {}

M.LEVELS = { "day", "week", "month", "year" }

local picked = {}

function M.supports(level)
  return table.find(M.LEVELS, level) ~= nil
end

-- The picked view for a level (the current period when none is picked).
function M.view(level)
  return picked[level] or history.today(level)
end

function M.isCurrent(level)
  return picked[level] == nil
end

-- Pick a period; nil, the current period and later ones all mean current.
function M.set(level, view)
  if view ~= nil and not history.isCurrent(view) and (history.bounds(view)) < os.time() then
    picked[level] = { level = level, y = view.y, m = view.m, d = view.d }
  else
    picked[level] = nil
  end
end

function M.reset()
  picked = {}
end

-- "Today" / "This week", "Yesterday" / "Last week", else the weekday, week
-- number, month name or year.
function M.name(view)
  if history.isCurrent(view) then
    return noctalia.tr("ui.pick-this-" .. view.level)
  elseif history.isCurrent(history.shift(view, 1)) then
    return noctalia.tr("ui.pick-last-" .. view.level)
  end
  local start = history.bounds(view) + 43200 -- noon keeps DST days in place
  if view.level == "day" then
    return os.date("%A", start)
  elseif view.level == "week" then
    -- ISO week number: the week's Thursday decides; Luau's os.date has no %V.
    local thursday = os.date("*t", start + 3 * 86400)
    return noctalia.tr("ui.pick-week-n", { n = (thursday.yday - 1) // 7 + 1 })
  elseif view.level == "month" then
    return os.date("%B", start)
  end
  return tostring(view.y)
end

-- The second line under the name: the dates the period covers.
local function sub(view)
  local title = history.title(view)
  if view.level == "day" then
    return (os.date("%d %b %Y", history.bounds(view) + 43200):gsub("^0", ""))
  end
  return title == M.name(view) and " " or title
end

-- The nav row. first = earliest tracked epoch it may step back to (nil: no
-- stepping back); onChange() runs after a step.
function M.row(level, first, onChange)
  local view = M.view(level)
  local canPrev = history.canShift(view, -1, first)
  local canNext = not M.isCurrent(level)
  local function button(name, enabled, target)
    return ui.button({
      -- The state is in the key so the button is rebuilt with its new look.
      key = "pick-" .. level .. "-" .. name .. (enabled and "" or "-off"),
      text = noctalia.tr("ui.pick-" .. name .. "-" .. level),
      variant = "outline",
      enabled = enabled,
      onClick = function()
        if enabled then
          M.set(level, target)
          onChange()
        end
      end,
    })
  end
  return ui.row({ align = "center", gap = 8 }, {
    button("prev", canPrev, history.shift(view, -1)),
    ui.column({ flexGrow = 1, align = "center", gap = 0 }, {
      ui.label({ text = M.name(view), fontSize = 14, fontWeight = "bold", maxLines = 1 }),
      ui.label({ text = sub(view), fontSize = 11, color = "on_surface_variant", maxLines = 1 }),
    }),
    button("now", canNext, nil),
    button("next", canNext, history.shift(view, 1)),
  })
end

return M
