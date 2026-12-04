local wezterm = require("wezterm")
local act = wezterm.action
local config = wezterm.config_builder()

local is_high_density = function(screen)
	return screen.effective_dpi >= 144
end

-- disable window padding
config.window_padding = {
	left = 0,
	right = 0,
	top = 0,
	bottom = 0,
}

local fontsize_setters = {
	ref_dpi = function(target)
		if target == nil then
			target = 16
		end
		return function(window)
			-- fontsize referenced on 72 DPI display
			local ref_fs = target

			local active = wezterm.gui.screens().active
			local dpi = active.effective_dpi

			if is_high_density(active) then
				dpi = dpi / 2
			end

			-- compute font size based on the screen dpi
			window:set_config_overrides({
				font_size = math.ceil(ref_fs * 72 / dpi),
			})
		end
	end,
	line_nr = function(target)
		if target == nil then
			target = 70
		end
		return function(window)
			-- compute fontsize so that fixed number of lines are visible
			local target_linenr = target

			local active = wezterm.gui.screens().active
			local line_height = active.height / target_linenr

			window:set_config_overrides({
				font_size = math.ceil(line_height * 72 / active.effective_dpi),
			})
		end
	end,
}

-- update font-size based on dpi settings
wezterm.on("window-config-reloaded", fontsize_setters.ref_dpi(17))

-- font configuration
config.adjust_window_size_when_changing_font_size = false
config.font_size = 14
config.line_height = 1.1
config.font = wezterm.font("UbuntuMono Nerd Font", { weight = "Regular", stretch = "Normal", style = "Normal" })

-- colorscheme configuration
-- name of a file in ./colors (without .toml); the tab bar reads it too
local color_scheme = "mayu-lc"
config.color_scheme = color_scheme

-- specify wsl on windows
if wezterm.target_triple == "x86_64-pc-windows-msvc" then
	config.default_domain = "WSL:Debian"
end

--------------------------------------------------------------------------------
-- XUM: workspace sessionizer (port of ~/.local/bin/xum to wezterm workspaces)
--------------------------------------------------------------------------------

local home = wezterm.home_dir

-- directories whose direct children are offered as sessions
local search_paths = { home .. "/projects", home .. "/notes", home }
-- extra directories always offered as sessions
local include_paths = {}

-- same naming rule as xum: basename, lowercase, '.' and ' ' become '-'
local function session_name(path)
	local base = path:gsub("/+$", ""):match("([^/]+)$") or "default"
	return (base:lower():gsub("[. ]", "-"))
end

local function pretty_path(path)
	if path:sub(1, #home) == home then
		return "~" .. path:sub(#home + 1)
	end
	return path
end

local function notify(window, msg)
	window:toast_notification("xum", msg, nil, 3000)
end

local function open_workspace(window, pane, path)
	window:perform_action(
		act.SwitchToWorkspace({
			name = session_name(path),
			spawn = { cwd = path },
		}),
		pane
	)
end

-- list candidate directories, like xum's fd_producer + custom_paths
local function session_candidates()
	local args = { "fd", "--max-depth", "1", "--type", "d", "--type", "l" }
	for _, p in ipairs(search_paths) do
		table.insert(args, "--search-path")
		table.insert(args, p)
	end

	local seen, dirs = {}, {}
	local function add(dir)
		dir = dir:gsub("/+$", "")
		if dir ~= "" and not seen[dir] then
			seen[dir] = true
			table.insert(dirs, dir)
		end
	end

	local ok, stdout = wezterm.run_child_process(args)
	if ok then
		for line in stdout:gmatch("[^\n]+") do
			add(line)
		end
	end
	for _, p in ipairs(include_paths) do
		add(p)
	end

	table.sort(dirs)
	return dirs
end

-- xum create: pick a directory, then create or switch to its workspace
local xum_create = wezterm.action_callback(function(window, pane)
	local choices = {}
	for _, dir in ipairs(session_candidates()) do
		table.insert(choices, { id = dir, label = pretty_path(dir) })
	end

	window:perform_action(
		act.InputSelector({
			title = "xum: create session",
			fuzzy = true,
			choices = choices,
			action = wezterm.action_callback(function(win, p, id)
				if id then
					open_workspace(win, p, id)
				end
			end),
			fuzzy_description = wezterm.format({
				{ Foreground = { AnsiColor = "Grey" } },
				{ Text = " Match working directory" },
				{ Foreground = { AnsiColor = "Teal" } },
				{ Attribute = { Intensity = "Bold" } },
				{ Text = " >> " },
			}),
		}),
		pane
	)
end)

-- xum switch: pick an existing workspace
local xum_switch = wezterm.action_callback(function(window, pane)
	local active = window:active_workspace()
	local choices = {}
	for _, name in ipairs(wezterm.mux.get_workspace_names()) do
		local label
		if name == active then
			label = wezterm.format({
				{ Text = name },
				"ResetAttributes",
				{ Foreground = { AnsiColor = "Red" } },
				{ Attribute = { Italic = true } },
				{ Text = name == active and " (attached)" or "" },
			})
		else
			label = wezterm.format({
				{ Text = name },
			})
		end
		table.insert(choices, { id = name, label = label })
	end

	window:perform_action(
		act.InputSelector({
			title = "xum: switch session",
			choices = choices,
			action = wezterm.action_callback(function(win, p, id)
				if id then
					win:perform_action(act.SwitchToWorkspace({ name = id }), p)
				end
			end),
			fuzzy = true,
			fuzzy_description = wezterm.format({
				{ Foreground = { AnsiColor = "Grey" } },
				{ Text = " Match workspace" },
				{ Foreground = { AnsiColor = "Teal" } },
				{ Attribute = { Intensity = "Bold" } },
				{ Text = " >> " },
			}),
		}),
		pane
	)
end)

-- xum here: create or switch to a workspace for the current pane's directory
local xum_here = wezterm.action_callback(function(window, pane)
	local cwd = pane:get_current_working_dir()
	if not cwd then
		notify(window, "cannot detect the current directory")
		return
	end

	local path = type(cwd) == "userdata" and cwd.file_path or tostring(cwd):gsub("^file://[^/]*", "")
	open_workspace(window, pane, path)
end)

-- kill every pane of a workspace through the wezterm cli
local function kill_workspace(name)
	local wezterm_bin = wezterm.executable_dir .. "/wezterm"
	for _, mux_window in ipairs(wezterm.mux.all_windows()) do
		if mux_window:get_workspace() == name then
			for _, tab in ipairs(mux_window:tabs()) do
				for _, p in ipairs(tab:panes()) do
					wezterm.run_child_process({
						wezterm_bin,
						"cli",
						"kill-pane",
						"--pane-id",
						tostring(p:pane_id()),
					})
				end
			end
		end
	end
end

-- xum close: pick a workspace and close all of its panes
local xum_close = wezterm.action_callback(function(window, pane)
	local choices = {}
	for _, name in ipairs(wezterm.mux.get_workspace_names()) do
		table.insert(choices, { id = name, label = name })
	end

	window:perform_action(
		act.InputSelector({
			title = "xum: close session",
			fuzzy = true,
			choices = choices,
			action = wezterm.action_callback(function(win, p, id)
				if not id then
					return
				end

				-- move away from the session before closing it
				if id == win:active_workspace() then
					local target = "default"
					for _, name in ipairs(wezterm.mux.get_workspace_names()) do
						if name ~= id then
							target = name
							break
						end
					end
					win:perform_action(act.SwitchToWorkspace({ name = target }), p)
				end

				kill_workspace(id)
				notify(win, "closed session " .. id)
			end),
		}),
		pane
	)
end)

--------------------------------------------------------------------------------
-- KEYBINDINGS (mirrors tmux.conf, with C-b as leader so it doesn't clash with
-- the tmux prefix C-Space)
--------------------------------------------------------------------------------

config.leader = { key = "Space", mods = "CTRL", timeout_milliseconds = 1000 }

config.keys = {
	-- send C-b to the program when pressed twice (tmux send-prefix)
	{ key = "b", mods = "LEADER|CTRL", action = act.SendKey({ key = "b", mods = "CTRL" }) },

	-- sessionizer (tmux: prefix f / prefix b)
	{ key = "b", mods = "LEADER", action = xum_create },
	{ key = "f", mods = "LEADER", action = xum_switch },
	{ key = ".", mods = "LEADER", action = xum_here },
	{ key = "X", mods = "LEADER|SHIFT", action = xum_close },
	-- detach the gui from the mux server, panes keep running (tmux: prefix d)
	{ key = "d", mods = "LEADER", action = act.DetachDomain("CurrentPaneDomain") },

	-- tabs (tmux windows)
	{ key = "c", mods = "LEADER", action = act.SpawnTab("CurrentPaneDomain") },
	{ key = "n", mods = "LEADER", action = act.ActivateTabRelative(1) },
	{ key = "p", mods = "LEADER", action = act.ActivateTabRelative(-1) },
	{ key = "H", mods = "ALT|SHIFT", action = act.ActivateTabRelative(-1) },
	{ key = "L", mods = "ALT|SHIFT", action = act.ActivateTabRelative(1) },
	{ key = "&", mods = "LEADER|SHIFT", action = act.CloseCurrentTab({ confirm = true }) },
	{
		key = ",",
		mods = "LEADER",
		action = act.PromptInputLine({
			description = "Rename tab",
			action = wezterm.action_callback(function(window, _, line)
				if line then
					window:active_tab():set_title(line)
				end
			end),
		}),
	},
	{
		key = "$",
		mods = "LEADER|SHIFT",
		action = act.PromptInputLine({
			description = "Rename session",
			action = wezterm.action_callback(function(window, _, line)
				if line and line ~= "" then
					wezterm.mux.rename_workspace(window:active_workspace(), line)
				end
			end),
		}),
	},

	-- panes: splits open in the current directory (tmux: prefix v / prefix h)
	{ key = "v", mods = "LEADER", action = act.SplitVertical({ domain = "CurrentPaneDomain" }) },
	{ key = "h", mods = "LEADER", action = act.SplitHorizontal({ domain = "CurrentPaneDomain" }) },
	{ key = "x", mods = "LEADER", action = act.CloseCurrentPane({ confirm = false }) },
	{ key = "z", mods = "LEADER", action = act.TogglePaneZoomState },
	{ key = "o", mods = "LEADER", action = act.ActivatePaneDirection("Next") },
	{ key = "LeftArrow", mods = "LEADER", action = act.ActivatePaneDirection("Left") },
	{ key = "RightArrow", mods = "LEADER", action = act.ActivatePaneDirection("Right") },
	{ key = "UpArrow", mods = "LEADER", action = act.ActivatePaneDirection("Up") },
	{ key = "DownArrow", mods = "LEADER", action = act.ActivatePaneDirection("Down") },
	{ key = "LeftArrow", mods = "LEADER|CTRL", action = act.AdjustPaneSize({ "Left", 5 }) },
	{ key = "RightArrow", mods = "LEADER|CTRL", action = act.AdjustPaneSize({ "Right", 5 }) },
	{ key = "UpArrow", mods = "LEADER|CTRL", action = act.AdjustPaneSize({ "Up", 5 }) },
	{ key = "DownArrow", mods = "LEADER|CTRL", action = act.AdjustPaneSize({ "Down", 5 }) },

	-- copy mode (vi keys: v, C-v, y are the wezterm defaults)
	{ key = "[", mods = "LEADER", action = act.ActivateCopyMode },
}

-- prefix 1..9 jumps to tab N
for i = 1, 9 do
	table.insert(config.keys, { key = tostring(i), mods = "LEADER", action = act.ActivateTab(i - 1) })
end

--------------------------------------------------------------------------------
-- TAB BAR / STATUS LINE (mirrors the tmux status bar)
--------------------------------------------------------------------------------

config.enable_tab_bar = true
config.use_fancy_tab_bar = false
config.tab_bar_at_bottom = true
config.show_new_tab_button_in_tab_bar = false
config.tab_and_split_indices_are_zero_based = false
config.tab_max_width = 32

-- use the colorscheme background for the bar
local ok, scheme = pcall(wezterm.color.load_scheme, wezterm.config_dir .. "/colors/" .. color_scheme .. ".toml")
if ok and scheme and scheme.background then
	local bg = scheme.background
	config.colors = {
		tab_bar = {
			background = bg,
			active_tab = { bg_color = bg, fg_color = scheme.foreground },
			inactive_tab = { bg_color = bg, fg_color = scheme.foreground },
			inactive_tab_hover = { bg_color = bg, fg_color = scheme.foreground },
		},
	}
end

local function basename(s)
	return (s:gsub("(.*[/\\])(.*)", "%2"))
end

-- " 1:nvim " like tmux's window-status-format
wezterm.on("format-tab-title", function(tab)
	local title = basename(tab.active_pane.title)

	local flags = tab.active_pane.is_zoomed and " Z" or ""
	local index = tostring(tab.tab_index + 1)

	if tab.is_active then
		return {
			{ Attribute = { Intensity = "Bold" } },
			{ Foreground = { AnsiColor = "Maroon" } },
			{ Text = " " .. index },
			{ Foreground = { AnsiColor = "Grey" } },
			{ Text = ":" },
			{ Foreground = { AnsiColor = "White" } },
			{ Text = title .. flags .. " " },
		}
	end

	return {
		{ Foreground = { AnsiColor = "Maroon" } },
		{ Text = " " .. index },
		{ Foreground = { AnsiColor = "Grey" } },
		{ Text = ":" .. title },
		{ Foreground = { AnsiColor = "Olive" } },
		{ Text = flags .. " " },
	}
end)

-- left: session name (highlighted while the leader is active)
-- right: hostname | time
wezterm.on("update-status", function(window)
	local session_color = window:leader_is_active() and "Olive" or "Purple"
	window:set_left_status(wezterm.format({
		{ Attribute = { Intensity = "Bold" } },
		{ Foreground = { AnsiColor = session_color } },
		{ Text = " " .. window:active_workspace() .. " " },
	}))

	window:set_right_status(wezterm.format({
		{ Foreground = { AnsiColor = "Grey" } },
		{ Text = " " .. wezterm.hostname() .. " | " },
		{ Attribute = { Intensity = "Bold" } },
		{ Foreground = { AnsiColor = "White" } },
		{ Text = wezterm.strftime("%R") .. " " },
	}))
end)

--------------------------------------------------------------------------------

config.unix_domains = { { name = "unix" } }
config.default_gui_startup_args = { "connect", "unix" }
-- the desktop launcher runs `wezterm start`, which ignores default_gui_startup_args:
-- make the mux domain the default so panes are detachable however the gui is launched
if wezterm.target_triple ~= "x86_64-pc-windows-msvc" then
	config.default_domain = "unix"
end

-- closing a window (WM close button) kills its panes on the mux server, and
-- the gui then jumps to another workspace: always ask, and use LEADER d instead
config.window_close_confirmation = "AlwaysPrompt"

return config
