-- conveniente terminal window plugins

-- Disable WezTerm shell integration (/etc/profile.d/wezterm.sh) in shells spawned
-- by nvim: under tmux it wraps its OSC sequences in tmux passthrough, which
-- nvim's terminal can't parse and prints as garbage after every command.
vim.env.WEZTERM_SHELL_SKIP_ALL = "1"

vim.pack.add { "https://github.com/akinsho/toggleterm.nvim" }
