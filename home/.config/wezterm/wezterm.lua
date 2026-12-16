local wezterm = require("wezterm")

local function send(key, text)
  return { key = key, mods = "SUPER", action = wezterm.action.SendString(text) }
end

-- Theme picker: fzf sets user vars on each highlight, which apply the scheme to the window
wezterm.on("user-var-changed", function(window, _, name, value)
  if name ~= "theme_preview" and name ~= "theme_pick" then
    return
  end
  local overrides = window:get_config_overrides() or {}
  overrides.color_scheme = value ~= "" and value or nil
  window:set_config_overrides(overrides)
  if name == "theme_pick" then
    window:copy_to_clipboard(value)
  end
end)

local function set_var(name, value)
  return "execute-silent(printf '\\033]1337;SetUserVar="
    .. name
    .. "=%s\\007' \"$(printf %s "
    .. value
    .. ' | base64 -w0)" > /dev/tty)'
end

local pick_theme = wezterm.action_callback(function(window, pane)
  local names = { "Dimidium", "GruvboxDarkHardCVD" }
  for name in pairs(wezterm.color.get_builtin_schemes()) do
    table.insert(names, name)
  end
  table.sort(names)
  local path = (os.getenv("XDG_RUNTIME_DIR") or "/tmp") .. "/wezterm-schemes"
  local file = assert(io.open(path, "w"))
  file:write(table.concat(names, "\n"))
  file:close()

  window:perform_action(
    wezterm.action.SplitPane({
      direction = "Down",
      size = { Percent = 40 },
      command = {
        args = {
          "fzf",
          "--with-shell=sh -c",
          "--bind=focus:" .. set_var("theme_preview", "{}"),
          "--bind=enter:" .. set_var("theme_pick", "{}") .. "+accept",
          "--bind=esc:" .. set_var("theme_preview", "''") .. "+abort",
          "--bind=ctrl-c:" .. set_var("theme_preview", "''") .. "+abort",
        },
        set_environment_variables = { FZF_DEFAULT_COMMAND = "cat " .. path },
      },
    }),
    pane
  )
end)

return {
  adjust_window_size_when_changing_font_size = false,
  bold_brightens_ansi_colors = "No",
  font = wezterm.font("JetBrains Mono NL"),
  font_size = 12,
  freetype_load_target = "Light",
  hide_tab_bar_if_only_one_tab = true,
  window_close_confirmation = "NeverPrompt",
  window_padding = { left = "2pt", right = "2pt", top = "2pt", bottom = 0 },

  color_scheme = "GruvboxDarkHardCVD",
  color_schemes = {
    -- With a white cursor
    Dimidium = {
      foreground = "#bab7b6",
      background = "#141414",
      cursor_bg = "#ffffff",
      cursor_border = "#ffffff",
      cursor_fg = "#141414",
      selection_bg = "#8db8e5",
      selection_fg = "#141414",
      ansi = { "#000000", "#cf494c", "#60b442", "#db9c11", "#0575d8", "#af5ed2", "#1db6bb", "#bab7b6" },
      brights = { "#817e7e", "#ff643b", "#37e57b", "#fccd1a", "#688dfd", "#ed6fe9", "#32e0fb", "#dee3e4" },
    },
    -- GruvboxDarkHard with brighter reds and green, yellow, and cyan separated for red-green colorblindness
    GruvboxDarkHardCVD = {
      foreground = "#ebdbb2",
      background = "#161616",
      cursor_bg = "#ebdbb2",
      cursor_border = "#ebdbb2",
      cursor_fg = "#161616",
      selection_bg = "#665c54",
      selection_fg = "#ebdbb2",
      ansi = { "#161616", "#cf4a40", "#75a255", "#f1b63e", "#458588", "#b16286", "#44b6b9", "#a89984" },
      brights = { "#928374", "#ff643b", "#a1be6c", "#ffd25b", "#83a598", "#d3869b", "#60d3d6", "#ebdbb2" },
    },
  },

  keys = {
    send("LeftArrow", "\x08"),
    send("DownArrow", "\x0a"),
    send("UpArrow", "\x0b"),
    send("RightArrow", "\x0c"),
    send("\\", "\x1c"),
    send("s", "\x1bS"),
    { key = "t", mods = "SUPER|SHIFT", action = pick_theme },
  },
}
