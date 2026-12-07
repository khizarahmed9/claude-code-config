# claude-code-config

My global [Claude Code](https://claude.com/claude-code) setup. Claude plans work as GitHub issues, builds them in parallel with subagents, reviews every PR, and writes the smallest code that works.

> **I run Claude Code in an isolated Ubuntu VM**, not on my main machine. I don't trust an agent with my real files, so the VM is the safety net: if it breaks something, I reset the VM. That lets me give Claude a lot of freedom (auto mode, standing permission to spawn subagents, push to GitHub) without worrying about my main machine.

## What's in here

| File | Goes to | What it does |
|---|---|---|
| `CLAUDE.md` | `~/.claude/CLAUDE.md` | Global rules loaded in every session |
| `agents/issue-worker.md` | `~/.claude/agents/` | Subagent: builds one issue on its own branch, opens a PR |
| `agents/pr-reviewer.md` | `~/.claude/agents/` | Subagent: reviews one PR, read-only |
| `settings.json` | `~/.claude/settings.json` | Plugins, theme, Remote Control on at startup, and no "Co-Authored-By: Claude" lines |
| `phone/` | see [Phone sessions](#phone-sessions-in-herdr-optional) | Start and drive herdr Claude sessions from the phone app |

## How it works

1. **Every session** turns on ADHD mode: next action first, numbered steps, no fluff.
2. **New project:** Claude asks which GitHub repo to use, then splits the work into small issues. Each issue can be demoed on its own and lists its blockers as real GitHub "blocked by" links. You approve the list once.
3. **Build:** one `issue-worker` per unblocked issue, in parallel, each in its own git worktree. One issue = one branch = one PR that closes the issue.
4. **Review:** `pr-reviewer` checks each PR for bugs, missing tests, security problems, leaked personal info and attribution lines. Then it gets squash-merged.
5. **Wrap-up:** Claude lists the shortcuts it took and asks if you want issues for them.

Code style comes from **ponytail**: the smallest change that fully solves the task.

Privacy rules: commits use one name plus a GitHub noreply email. Claude never puts your real email, paths, tokens or secrets in commits, issues, PRs or outside requests.

## Install

Needs: Claude Code, git, and [`gh`](https://cli.github.com) **2.94 or newer** (for `--blocked-by` and `--parent`). Ubuntu's own `gh` package is too old, so use GitHub's apt repo.

1. Clone and back up your current config:
   ```sh
   git clone https://github.com/khizarahmed9/claude-code-config.git
   cd claude-code-config
   mkdir -p ~/claude-backup
   cp -r ~/.claude/CLAUDE.md ~/.claude/agents ~/.claude/settings.json ~/claude-backup/ 2>/dev/null
   ```
2. Copy the files in:
   ```sh
   mkdir -p ~/.claude/agents
   cp CLAUDE.md ~/.claude/
   cp agents/*.md ~/.claude/agents/
   cp settings.json ~/.claude/   # overwrites yours: merge by hand if you have your own settings
   ```
3. **Put in your own identity.** Replace the name and noreply email in `~/.claude/CLAUDE.md` and both agent files. Find your noreply email at GitHub → Settings → Emails (`<id>+<username>@users.noreply.github.com`). Then:
   ```sh
   git config --global user.name "Your Name"
   git config --global user.email "<id>+<username>@users.noreply.github.com"
   ```
4. Install the plugins:
   ```sh
   claude plugin marketplace add DietrichGebert/ponytail
   claude plugin install ponytail@ponytail
   claude plugin marketplace add pbakaus/impeccable
   claude plugin install impeccable@impeccable
   claude plugin marketplace add ayghri/i-have-adhd
   claude plugin install i-have-adhd@i-have-adhd
   ```
5. Log in to GitHub: `gh auth login`.
6. Start a new `claude` session. It should open in ADHD mode. Say "new project" and it should ask for a repo.

## Phone sessions in herdr (optional)

I start Claude sessions from my phone (voice dictation in the Claude app, e.g. while driving), and they all run in [herdr](https://herdr.dev) on the VM. When I SSH in from my PC or laptop, herdr opens and every session is there to pick up.

- I talk to one session called **dispatch** in the Claude app. "Start a session in my-app to fix the login page" makes it run `herd-spawn`. That opens a new herdr workspace with Claude working on the task, and Remote Control is on so it also shows up in the app.
- "What's running?" or "how's X doing?" makes dispatch read herdr's agent states and answer in one sentence.
- herdr runs as a systemd user service, so it starts at boot. It resumes Claude panes, and `remoteControlAtStartup` reconnects them to the phone.
- A 5-minute timer respawns dispatch if it is missing or its Remote Control dropped.

| File in `phone/` | Goes to |
|---|---|
| `herd-spawn`, `dispatch-watchdog` | `~/.local/bin/` |
| `dispatch/CLAUDE.md` | `~/dispatch/CLAUDE.md` |
| `systemd/*` | `~/.config/systemd/user/` |
| `bashrc-snippet.sh` | append to `~/.bashrc` (opens herdr on SSH login) |

Install (needs herdr and `jq` on your login-shell PATH, and `remoteControlAtStartup: true` from this repo's `settings.json`):
```sh
mkdir -p ~/.local/bin ~/dispatch ~/.config/systemd/user
cp phone/herd-spawn phone/dispatch-watchdog ~/.local/bin/
cp phone/dispatch/CLAUDE.md ~/dispatch/
cp phone/systemd/* ~/.config/systemd/user/
grep -q HERDR_ENV ~/.bashrc || cat phone/bashrc-snippet.sh >> ~/.bashrc
herdr integration install claude          # lets herdr resume Claude panes after a restart
systemctl --user daemon-reload
systemctl --user enable herdr.service dispatch-watchdog.timer
sudo loginctl enable-linger "$USER"       # start user services at boot, without a login
```
Reboot, then open **dispatch** in the Claude app (Code tab).

Spawned sessions run in auto permission mode, and `herd-spawn` accepts the "trust this folder" prompt for the folder you name. That's fine on a throwaway VM. Think twice before using this anywhere else.

## Extras I use (optional)

- **[`i-have-adhd`](https://github.com/ayghri/i-have-adhd):** really useful for getting Claude to stop spewing nonsense and just get to the point. Third-party skill (MIT, not from Anthropic), installed in step 4. Skip it by removing the "Session start" rule from `CLAUDE.md`.
- **[impeccable](https://github.com/pbakaus/impeccable):** I use it so Claude's web UIs have a more consistent design and look better. Not needed for the workflow.

## Credits

- [ponytail](https://github.com/DietrichGebert/ponytail): minimal-code rules, also added to subagents.
- [mattpocock/skills](https://github.com/mattpocock/skills): issue-splitting ideas (small demoable issues, blocker links). Copied into `CLAUDE.md` so Claude runs them itself.
