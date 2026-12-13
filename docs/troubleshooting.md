# Troubleshooting and uninstall

[← README](../README.md) · [Guide](guide.md) · [How it works](how-it-works.md) · [Privacy and safety](privacy.md) · [Troubleshooting](troubleshooting.md)

## Troubleshooting

| Problem | Fix |
| --- | --- |
| An agent doesn't show up | Check that Settings shows it as installed, then send a prompt in that agent. Sessions appear on their first event. |
| Codex doesn't show up | Trust Agent Deck's hooks: click **Trust hooks** in Agent Deck's Settings (or Codex app → **Settings → Hooks**, or `/hooks` in the CLI), then start a **new** chat. **Trust all** in Codex approves every hook in the list, so check it only holds hooks you know. |
| Codex's Settings → Hooks says "No hooks found" | Codex lists hooks there only for projects open in the app, so on a new Mac it's empty. Click **Trust hooks** in Agent Deck instead, or open a project in Codex first. |
| "Codex login expired" in Attention | Click it to copy the sign-in command, then paste it into Terminal. |
| Claude usage stops updating, "sign-in has expired" | Claude Code's sign-in ran out and nothing has renewed it (using only the Claude app doesn't). Run `claude` once in Terminal, then click ↻. Agent Deck never renews it itself, so it never touches your login. |
| Claude limits are empty | Agent Deck shows limits for Pro and Max plans; Free plans have none to show, and Team and Enterprise seats haven't been tested. Check that **Live Claude usage** is on, or install the status line and send a prompt in Claude Code. |
| Open doesn't go to the right Terminal tab | Allow Agent Deck in **System Settings → Privacy & Security → Automation**. |
| You moved the app | The hooks point to the old place. Open the app from its new place, then in Settings click **Remove** and **Install** for each agent. |
| "Agent Deck is running from a temporary place" | macOS runs a downloaded app from a temporary copy until you move it in Finder, and hooks pointing there would break when Agent Deck quits. Quit it, drag **AgentDeck** into **Applications**, and open it from there. If it's already there, drag it to the Desktop and back. |
| You want to start over | Quit Agent Deck and delete `~/Library/Application Support/AgentDeck/data.json`. |

## Uninstall

1. In Settings, click **Remove** next to each agent and next to the Claude status line. Or run:
   ```bash
   /Applications/AgentDeck.app/Contents/MacOS/AgentDeck uninstall claude codex opencode agy statusline
   ```
2. Quit Agent Deck and delete `/Applications/AgentDeck.app`.
3. Optional: delete `~/Library/Application Support/AgentDeck`.
