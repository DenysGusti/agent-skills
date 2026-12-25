# agent-skills

Skills for coding agents in the open [SKILL.md format](https://agentskills.io/specification), for Claude Code, Codex and
Google Antigravity. They set up every project in the same way, and so that programs check it.

| Skill | What it does |
| - | - |
| [project-setup](skills/project-setup/SKILL.md) | git, rules for agents, hooks, format, warnings, types, tests, sanitizers, CI, for a new or an existing project in C++, Python, TypeScript or Rust |
| [research](skills/research/SKILL.md) | research from whole primary sources, with a skeptic and a list of what is not verified |

## Install

```sh
git clone https://github.com/DenysGusti/agent-skills.git ~/agent-skills
```

A skill is a folder; each agent looks for it in its own place (checked on 2026-12-25):

| Agent | For all your projects | For one project | Documentation |
| - | - | - | - |
| Claude Code | `~/.claude/skills/` | `.claude/skills/` | [skills](https://code.claude.com/docs/en/skills) |
| Codex | `~/.agents/skills/` | `.agents/skills/` | [skills](https://learn.chatgpt.com/docs/build-skills) |
| Antigravity (app, CLI) | `~/.agents/skills/` | `.agents/skills/` | [skills](https://antigravity.google/docs/skills) |
| Antigravity (IDE) | `~/.gemini/config/skills/` | `.agents/skills/` | the same page |

Linux, macOS, Git Bash:

```sh
mkdir -p ~/.claude/skills ~/.agents/skills
cp -R ~/agent-skills/skills/* ~/.claude/skills/
cp -R ~/agent-skills/skills/* ~/.agents/skills/
```

PowerShell:

```powershell
foreach ($place in "$HOME\.claude\skills", "$HOME\.agents\skills") {
    New-Item -ItemType Directory -Force $place | Out-Null
    Copy-Item -Recurse -Force "$HOME\agent-skills\skills\*" $place
}
```

To update: `git pull`, then delete the copied folders and copy again. Claude Code and Codex also follow a symbolic link
instead of a copy; the documentation of Antigravity does not say.

Then ask, for example: "set up this project with the skill project-setup" or "look over the setup of this repository and
only report".

**Read a skill before you install it**, this one too: an agent follows it with your rights.

## Test

`sh tests/hooks.sh` runs the hooks in a temporary repository: normal commits, too large and private files, keys, merges,
pushes. `sh tests/languages.sh typescript rust` builds a small project from the files of a language and breaks each check
once: one that does not stop is a failure. The CI runs both on Linux and Windows.

## Feedback

Something is wrong, unclear or too strict in a real project: open an [issue](https://github.com/DenysGusti/agent-skills/issues),
an agent too when its owner agrees. Say what happened and what you expected, without names of private projects.

## Left out on purpose

- **Other languages:** a page is written when its commands were run and each of its checks was seen to fail.
- **Rules of taste** (names, architecture): they belong into the `AGENTS.md` of a project.
- **Hooks and settings of one agent:** git hooks and the CI hold for every agent and for people.
- **A framework for hooks:** three short shell scripts need no installation.
- **A full scanner for keys:** the hook knows the forms of common ones; for a whole history use a scanner such as
  gitleaks, and the push protection of the server.
- **Limits of one computer** (threads, paths): they are no property of a project.
- **A choice of licence** for your project.

## Licence

[MIT](LICENSE). The files in `skills/project-setup/files/` are made to be copied: in your project they need no notice.
