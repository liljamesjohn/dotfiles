-- Rex config (managed by chezmoi), read by the Rex server on this machine: the Mac app's
-- own server on macOS, the personal server on Linux. Only deviations from the defaults.
-- https://www.superlogical.com/rex/docs/customize/config
-- Rex doesn't watch this file; chezmoi's Rex script (.chezmoiscripts) runs
-- `rex config check` and `rex config reload` after each change.

-- Resume pi in its pane after the Rex server restarts (reboot, upgrade).
-- ~/.bashrc moves pi's agent and session folders (PI_CODING_AGENT_DIR,
-- PI_CODING_AGENT_SESSION_DIR), so pi reports
--   pi --agent-dir <dir> --session-dir <dir> --session <id>
-- which Rex's built-in rule (`pi --session <id>`) doesn't trust. Rules with a flags table
-- don't work for pi yet, so this lists the command word by word, as pi's docs show:
-- https://github.com/earendil-works/pi/blob/main/packages/coding-agent/docs/terminal-setup.md#program-resume
-- Check a running pi from its pane: rex block call -b "$REX_BLOCK" program_resume_records
local home = os.getenv("HOME")

rex.set("resume.trust.pi_dotfiles", {
	command = {
		"pi",
		"--agent-dir", home .. "/.config/pi/agent",
		"--session-dir", home .. "/.local/state/pi/sessions",
		"--session", rex.match.uuid,
	},
})

-- Rex for Mac keeps its look and behaviour in the app's preferences, not in this file.
-- This palette action (Cmd+Shift+P, "Apply Dotfiles Settings") sets them to match Ghostty's
-- config (~/.config/ghostty/config.ghostty), through Rex's own setting actions; run it
-- once per Mac, and again after changing it. What Rex can't set this way is listed in the
-- README. Reference: https://www.superlogical.com/rex/docs/reference/mac-actions
rex.action{
	name = "dotfiles_apply_settings",
	title = "Apply Dotfiles Settings",
	run = function()
		local function set(name, value)
			rex.client.queue("client.setting." .. name, { value = value })
		end
		-- Catppuccin Mocha with Ghostty's darker background (themes/), imported and selected
		rex.client.queue("client.theme.import", {
			path = home .. "/.config/rex/themes/catppuccin-mocha-dotfiles",
		})
		set("terminal.colors.contrast", true)
		-- Read colours as Display P3: more saturated than the sRGB that Ghostty and VS Code use
		set("terminal.colors.display_p3", true)
		-- JetBrains Mono, from the font-jetbrains-mono cask (Ghostty has it built in)
		set("terminal.typography.font", "JetBrains Mono")
		set("terminal.typography.line_height", 10) -- like adjust-cell-height = 10%
		set("interface.toolbar.layout", "left") -- sessions and tabs in a sidebar on the left
		set("interface.pane_padding.horizontal", 10)
		set("interface.pane_padding.vertical", 10)
		set("interface.inactive_panes.content_opacity", 75) -- unfocused splits, in percent
		-- A bar cursor that doesn't blink, whose shape programs (pi, vim) may change
		set("terminal.cursor.style", "bar")
		set("terminal.cursor.force", false)
		set("terminal.cursor.blink", "off")
		set("terminal.selection.copy_on_select", true)
		-- Right Option is Alt (pi's Alt+Enter); left Option types special characters
		set("terminal.keyboard.option", "right_sends_alt")
	end,
}
