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
