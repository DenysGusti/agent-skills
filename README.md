# agent-skills

Skills for coding agents in the open [SKILL.md format](https://agentskills.io/specification), for Claude Code, Codex and
Google Antigravity. They set up every project so that programs check it, research with checkable results, and
save tokens in long tasks.

| Skill | What it does |
| - | - |
| [project-setup](skills/project-setup/SKILL.md) | git, rules for agents, hooks, format, warnings, types, tests, sanitizers, CI, for a new or an existing project in C++, Python, TypeScript or Rust |
| [research](skills/research/SKILL.md) | research from whole primary sources, with a skeptic and a list of what is not verified |
| [save-tokens](skills/save-tokens/SKILL.md) | long tasks with fewer steps, shorter outputs and fewer CI minutes, without checking less |

## Install

```sh
git clone https://github.com/DenysGusti/agent-skills.git ~/agent-skills
```

A skill is a folder; each agent looks for it in its own place (checked on 2026-12-25):

| Agent | For all your projects | For one project | Documentation |
| - | - | - | - |
| Claude Code | only `~/.claude/skills/` | `.agents/skills/`, named in `AGENTS.md` | [skills](https://code.claude.com/docs/en/skills) |
| Codex | `~/.agents/skills/` | `.agents/skills/` | [skills](https://learn.chatgpt.com/docs/build-skills) |
| Antigravity (app, CLI) | `~/.agents/skills/` | `.agents/skills/` | [skills](https://antigravity.google/docs/skills) |
| Antigravity (IDE) | `~/.gemini/config/skills/` | `.agents/skills/` | the same page |

In a project there is nothing for one agent only: Claude Code does not look into `.agents/skills`, but opens a skill there
that `AGENTS.md` names (tried with 2.1.358). For all your projects there is one copy, in `~/.agents/skills`, and a link to
it for Claude Code, made once. Linux, macOS:

```sh
mkdir -p ~/.agents/skills ~/.claude/skills
for skill in project-setup research save-tokens; do
    cp -R ~/agent-skills/skills/$skill ~/.agents/skills/
    ln -s ~/.agents/skills/$skill ~/.claude/skills/$skill
done
```

Windows, in PowerShell (a junction needs no administrator; `ln -s` of Git Bash would make a copy):

```powershell
New-Item -ItemType Directory -Force "$HOME\.agents\skills", "$HOME\.claude\skills" | Out-Null
foreach ($skill in 'project-setup', 'research', 'save-tokens') {
    $copy = "$HOME\.agents\skills\$skill"
    Copy-Item -Recurse "$HOME\agent-skills\skills\$skill" $copy
    New-Item -ItemType Junction -Path "$HOME\.claude\skills\$skill" -Target $copy | Out-Null
}
```

To update: `git pull`, delete the folders of these skills in `~/.agents/skills` and copy them again; the links stay.
Antigravity (IDE) needs the same link in its own folder. Only the newest version of each agent is supported.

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
