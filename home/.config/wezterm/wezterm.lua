local wezterm = require 'wezterm'

local IM_FOKUS   = 1.0    -- aktiv: Hintergrund deckend
local OHNE_FOKUS = 0.15   -- inaktiv: Hintergrund fast unsichtbar
local DATEI = wezterm.home_dir .. '/.config/wezterm/letzte_groesse'

-- Letzte Fenstergröße laden
local spalten, zeilen = 160, 45
local f = io.open(DATEI, 'r')
if f then
  local s, z = f:read('n', 'n')
  f:close()
  if s and z and s > 20 and z > 5 then spalten, zeilen = s, z end
end

-- Größe bei jeder Änderung speichern
wezterm.on('window-resized', function(window, pane)
  local d = pane:get_dimensions()
  local f = io.open(DATEI, 'w')
  if f then f:write(d.cols .. ' ' .. d.viewport_rows) f:close() end
end)

-- Hintergrund nur ohne Fokus durchsichtig
wezterm.on('window-focus-changed', function(window, pane)
  local o = window:get_config_overrides() or {}
  o.window_background_opacity = window:is_focused() and IM_FOKUS or OHNE_FOKUS
  window:set_config_overrides(o)
end)

-- Farbschema-Vorschau: F9 zurück, F10 weiter
local schemen = {}
for name, sch in pairs(wezterm.color.get_builtin_schemes()) do
  local ok, farbe = pcall(wezterm.color.parse, sch.background or '#ffffff')
  if ok then
    local _, _, hell = farbe:hsla()
    if hell < 0.2 then table.insert(schemen, name) end
  end
end
table.sort(schemen)
local idx = 0
local function wechsle_schema(window, schritt)
  if idx == 0 then
    idx = schritt > 0 and 1 or #schemen
  else
    idx = (idx - 1 + schritt) % #schemen + 1
  end
  local o = window:get_config_overrides() or {}
  o.color_scheme = schemen[idx]
  o.colors = {}
  window:set_config_overrides(o)
  window:toast_notification('Farbschema', idx .. '/' .. #schemen .. ':  ' .. schemen[idx], nil, 4000)
end

-- Deine Favoriten (Nummern aus der Vorschau eintragen)
local FAVORITEN = { 12, 37, 104 }
local fav_idx = 0

local function springe_zu(window, n)
  if n < 1 or n > #schemen then
    window:toast_notification('Farbschema', 'Nummer ' .. n .. ' gibt es nicht (1-' .. #schemen .. ')', nil, 3000)
    return
  end
  idx = n
  local o = window:get_config_overrides() or {}
  o.color_scheme = schemen[idx]
  o.colors = {}
  window:set_config_overrides(o)
  window:toast_notification('Farbschema', idx .. '/' .. #schemen .. ':  ' .. schemen[idx], nil, 4000)
end

return {
  keys = {
    { key = 'F8', action = wezterm.action.PromptInputLine {
        description = 'Nummer des Farbschemas:',
        action = wezterm.action_callback(function(window, pane, zeile)
          local n = tonumber(zeile or '')
          if n then springe_zu(window, n) end
        end),
    } },
    { key = 'F7', action = wezterm.action_callback(function(w)
        fav_idx = fav_idx % #FAVORITEN + 1
        springe_zu(w, FAVORITEN[fav_idx])
    end) },
    { key = 'F9',  action = wezterm.action_callback(function(w) wechsle_schema(w, -1) end) },
    { key = 'F10', action = wezterm.action_callback(function(w) wechsle_schema(w,  1) end) },
  },
  initial_cols = spalten,
  initial_rows = zeilen,
  window_close_confirmation = 'NeverPrompt',
  window_background_opacity = IM_FOKUS,
  color_scheme = 'Isotope (dark) (terminal.sexy)',
  colors = {
    background    = '#0b0f14',
    cursor_bg     = '#1e7ca8',
    cursor_border = '#1e7ca8',
    selection_bg  = '#1e7ca8',
    selection_fg  = '#ffffff',
  },
  font_size = 11,
  front_end = 'Software',  -- CPU-Rendering: AnyDesk/TeamViewer erkennen OpenGL-Updates schlecht
  hide_tab_bar_if_only_one_tab = true,
  window_padding = { left = 8, right = 8, top = 6, bottom = 6 },
}
