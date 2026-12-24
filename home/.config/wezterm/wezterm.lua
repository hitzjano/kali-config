local wezterm = require 'wezterm'

local FOCUSED   = 1.0    -- active: opaque background
local UNFOCUSED = 0.15   -- inactive: background almost invisible
local SIZE_FILE = wezterm.home_dir .. '/.config/wezterm/last_size'

-- load the last window size
local cols, rows = 160, 45
local f = io.open(SIZE_FILE, 'r')
if f then
  local c, r = f:read('n', 'n')
  f:close()
  if c and r and c > 20 and r > 5 then cols, rows = c, r end
end

-- save the size whenever it changes
wezterm.on('window-resized', function(window, pane)
  local d = pane:get_dimensions()
  local f = io.open(SIZE_FILE, 'w')
  if f then f:write(d.cols .. ' ' .. d.viewport_rows) f:close() end
end)

-- background is transparent only without focus
wezterm.on('window-focus-changed', function(window, pane)
  local o = window:get_config_overrides() or {}
  o.window_background_opacity = window:is_focused() and FOCUSED or UNFOCUSED
  window:set_config_overrides(o)
end)

-- colour scheme preview: F9 back, F10 forward
local schemes = {}
for name, sch in pairs(wezterm.color.get_builtin_schemes()) do
  local ok, colour = pcall(wezterm.color.parse, sch.background or '#ffffff')
  if ok then
    local _, _, light = colour:hsla()
    if light < 0.2 then table.insert(schemes, name) end
  end
end
table.sort(schemes)
local idx = 0
local function switch_scheme(window, step)
  if idx == 0 then
    idx = step > 0 and 1 or #schemes
  else
    idx = (idx - 1 + step) % #schemes + 1
  end
  local o = window:get_config_overrides() or {}
  o.color_scheme = schemes[idx]
  o.colors = {}
  window:set_config_overrides(o)
  window:toast_notification('Colour scheme', idx .. '/' .. #schemes .. ':  ' .. schemes[idx], nil, 4000)
end

-- your favourites (enter numbers from the preview)
local FAVOURITES = { 12, 37, 104 }
local fav_idx = 0

local function jump_to(window, n)
  if n < 1 or n > #schemes then
    window:toast_notification('Colour scheme', 'Number ' .. n .. ' does not exist (1-' .. #schemes .. ')', nil, 3000)
    return
  end
  idx = n
  local o = window:get_config_overrides() or {}
  o.color_scheme = schemes[idx]
  o.colors = {}
  window:set_config_overrides(o)
  window:toast_notification('Colour scheme', idx .. '/' .. #schemes .. ':  ' .. schemes[idx], nil, 4000)
end

return {
  keys = {
    { key = 'F8', action = wezterm.action.PromptInputLine {
        description = 'Colour scheme number:',
        action = wezterm.action_callback(function(window, pane, line)
          local n = tonumber(line or '')
          if n then jump_to(window, n) end
        end),
    } },
    { key = 'F7', action = wezterm.action_callback(function(w)
        fav_idx = fav_idx % #FAVOURITES + 1
        jump_to(w, FAVOURITES[fav_idx])
    end) },
    { key = 'F9',  action = wezterm.action_callback(function(w) switch_scheme(w, -1) end) },
    { key = 'F10', action = wezterm.action_callback(function(w) switch_scheme(w,  1) end) },
  },
  initial_cols = cols,
  initial_rows = rows,
  window_close_confirmation = 'NeverPrompt',
  window_background_opacity = FOCUSED,
  color_scheme = 'Isotope (dark) (terminal.sexy)',
  colors = {
    background    = '#0b0f14',
    cursor_bg     = '#1e7ca8',
    cursor_border = '#1e7ca8',
    selection_bg  = '#1e7ca8',
    selection_fg  = '#ffffff',
  },
  font_size = 11,
  front_end = 'Software',  -- CPU rendering: AnyDesk/TeamViewer pick up OpenGL updates poorly
  hide_tab_bar_if_only_one_tab = true,
  window_padding = { left = 8, right = 8, top = 6, bottom = 6 },
}
