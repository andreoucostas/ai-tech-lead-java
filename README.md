# AI Tech Lead (Java)

This distribution sets up Claude Code and GitHub Copilot to work in a Spring Boot application built
with Maven or Gradle, the way your team does. This edition was derived from AI Tech Lead v1.0.1. This
page describes the distribution; it stays in the framework checkout, and the installer copies the
framework into your repository, not this README.

## Install it into your repository

These steps are written so that you, or an AI agent you hand this page to, can follow them exactly.
To hand it to an agent, start the agent in your repository and ask for the commit too:
*"Install https://github.com/andreoucostas/ai-tech-lead-java into this repository and commit it."*
Most agents commit only when you ask. [For AI agents](#for-ai-agents) below says the same in agent
terms.

**You need:** Windows; Git; PowerShell 7 (`pwsh`; `winget install --id Microsoft.PowerShell`) on every
developer machine and CI agent that runs the framework's hooks or checks; and Claude Code 2.1.332 or
newer, or GitHub Copilot (VS Code or Copilot CLI) at a version listed under
[Supported hosts](docs/enforcement-surfaces.md#supported-hosts). Your repository's working
tree must be clean: commit or stash first, or the installer stops.

1. **Get the framework at its newest release**, outside your repository and at a short path:

   ```powershell
   git clone https://github.com/andreoucostas/ai-tech-lead-java.git C:\src\ai-tech-lead-java
   cd C:\src\ai-tech-lead-java
   git checkout "$(git describe --tags --abbrev=0)"
   ```

   If `C:\src\ai-tech-lead-java` already holds a clone, run `git fetch --tags` there instead of
   cloning again. A deep folder (an agent's scratch or temp directory, say) can push the clone's paths
   past Windows' 260-character limit, and `git clone` then fails with "Filename too long". Install
   from a release tag, not from `main`: `main` can carry unreleased work stamped with the previous
   version, which confuses later updates. The installer checks the clone against its remote and stops
   if a newer release exists.

2. **Run the installer against your repository's Git root** (for a Java application, normally the
   build root: the folder that holds the root `pom.xml`, `settings.gradle[.kts]` or `build.gradle[.kts]`):

   ```powershell
   pwsh -NoProfile -File scripts/install.ps1 -Target 'C:\path\to\your-repo'
   ```

   Windows PowerShell 5.1 is not supported: under `powershell.exe` the installer stops with one line.
   Add `-WhatIf` first to preview without changing anything. If the repository already has the
   framework (`.claude/framework-version.json`), this is an update: follow
   [docs/upgrade-checklist.md](docs/upgrade-checklist.md). An install too old for an update to clean
   up is refused with a message naming `-Reinstall`, which replaces the old framework files from a
   clean Git tree and moves an old or edited `CLAUDE.md` and `AGENTS.md` to `docs/pre-adoption/` for
   `/adopt` to merge into this release's; the checklist says when to use it.

3. **Review and commit the installed files** in your repository. They are shared team configuration,
   not build output: every developer who clones needs them. The commit is part of installing: an
   uncommitted install reaches no teammate and is easily lost.

4. **Populate it from your codebase.** A developer starts a Claude Code session, an interactive
   Copilot CLI session, or Copilot's Agent chat in VS Code, in the repository and types one command
   (in VS Code the framework's commands are in the chat's `/` list, below the built-in ones):
   - `/bootstrap` if the repository had no AI tooling before;
   - `/adopt` if it already had some (a `CLAUDE.md`, `.cursorrules`, Copilot instructions and so on).
     The installer says which: it moves any file it would have overwritten to `docs/pre-adoption/`
     and writes `.claude/adoption-pending.json`. `/adopt` merges that earlier material in; nothing is
     deleted. If Git tracks a file of yours at a path the framework owns outside its agent folders
     (a `docs/reference.md`, a metrics script, a `.github/PULL_REQUEST_TEMPLATE.md` and so on), it
     stops before changing anything and names each one: every update replaces those paths. Rename
     them and re-run, or pass `-AllowMoveAside` to have them moved to `docs/pre-adoption/`.

   The command analyses the code and writes `AGENTS.md` (your conventions and architecture) and
   `TECH_DEBT.md`.

5. **Review `AGENTS.md`** and correct anything that is wrong. Every AI tool in the repository follows it.

`AGENTS.md` is one of the protected consumer paths and is never overwritten (no `CLAUDE.md` ships;
an update removes one that holds only the framework's import lines);
`.github/instructions/framework-rules.instructions.md` is framework-owned and is replaced on each
update.

## What it adds to your repository

- **Conventions written from your code.** `/bootstrap` reads the repository and writes `AGENTS.md`:
  your architecture, patterns and rules. Every AI tool in the repository follows it, so the agent
  writes code that looks like yours. It selects the Java profile only from a `pom.xml`, `build.gradle`
  or `build.gradle.kts` in the repository, never from this distribution's name.
- **Workflows instead of improvisation.** A request in plain words follows the matching workflow
  (fix, feature, refactor, test, design, debt, review): the agent asks what is unclear, plans, waits
  for your go-ahead, verifies each step with your repository's own build and test commands, and
  reviews its own work.
- **No invented code.** The agent must confirm that a class, method, dependency, route or SQL object
  exists before it uses one.
- **Guard rails on file writes.** Where hooks run, writing a `.java` file, a `pom.xml`, a Gradle build
  script or `gradle/libs.versions.toml` triggers an offline compile of main and test sources (Maven
  `test-compile` or Gradle `testClasses`), and a write that adds a skipped test (`@Disabled`,
  `@Ignore`, `@Test(enabled = false)`), an analyzer suppression (`// NOSONAR`, `CHECKSTYLE:OFF`,
  `@SuppressWarnings("all")`) or a credential in a format `docs/enforcement-surfaces.md` lists,
  including one in a Spring `application*` properties or YAML file, is blocked.
- **Your own recipes.** For an operation your code repeats (adding an endpoint, an entity, a Spring
  bean), `/bootstrap` writes a project skill from your existing instances and tells you how to keep
  or remove it.
- **Review and security passes.** `/review` runs specialist reviewers in parallel (conventions, SOLID
  judged against your project evidence rather than a framework-imposed shape, bloat, test quality,
  tech debt) and gives a verdict; `/security-gate` is an OWASP-style pass, which the agent is also
  prompted to run when a change touches authentication, money or secrets.
- **Debt paid down as you go**, recorded in `TECH_DEBT.md`, with a counterweight against needless
  abstraction.

Hooks need native Windows with PowerShell, and Claude Code 2.1.332 or newer or GitHub Copilot at a
version listed under [Supported hosts](docs/enforcement-surfaces.md#supported-hosts). What
each client enforces is listed in [docs/enforcement-surfaces.md](docs/enforcement-surfaces.md); the
Copilot cloud coding agent runs none of the hooks.

**Not in this edition:** the warehouse-SQL profile and its skills (`map-warehouse`,
`add-warehouse-load`), and a mixed Java + Angular distribution. For a front end in the same
repository, see [Mixed-stack repositories](#mixed-stack-repositories).

## Its documentation

These are installed into your repository under `docs/`:

| Document | For | What it is |
|---|---|---|
| [getting-started.md](docs/getting-started.md) | developers | From the install to a first reviewed fix |
| [REVIEW-GUIDE.md](docs/REVIEW-GUIDE.md) | developers, reviewers | Reviewing a change or a pull request |
| [upgrade-checklist.md](docs/upgrade-checklist.md) | whoever maintains it | Updating to a newer release, and removing the framework |
| [ci-integration.md](docs/ci-integration.md) | tech lead, build owner | The required build on Bitbucket Data Center (Bamboo, Jenkins) |
| [reference.md](docs/reference.md) | everyone | Every command, reviewer, skill, hook, script and file, and who owns it |
| [enforcement-surfaces.md](docs/enforcement-surfaces.md) | tech lead | What each client and host enforces, with dated evidence |
| [playbook.md](docs/playbook.md) | tech lead | Why it works this way, what is guaranteed, what it costs, its limits |

Release notes: [CHANGELOG.md](CHANGELOG.md).

## Mixed-stack repositories

If your repository has significant code in another stack beside Java (a colocated Angular SPA, a
Thymeleaf or JSP front end, a sizeable JavaScript build), keep this edition's rails for the Java code
and write the other stack's conventions as terse rules in a path-scoped instruction file, for example
`.github/instructions/typescript.instructions.md` with `applyTo: "**/*.{ts,html}"` in its
frontmatter.

> **Check that it reaches your agent before relying on it.** Path-scoped instruction files are the
> mechanism Microsoft documents for VS Code agent mode, but delivery has not been confirmed on any
> surface we can test, and a scoped file that does not reach the model fails silently. On Copilot CLI
> 1.0.80 in `-p` mode a narrow `applyTo` delivered nothing, even with a matching file present and
> named in the prompt; only `applyTo: "**"` was observed to arrive. The cheap check: put a distinctive
> marker in the scoped file ("begin every reply about this file with WIDGET"), open a matching file,
> and ask your agent about it. The marker coming back is evidence of delivery for that run; its absence
> is inconclusive.

## For AI agents

**Asked to install this into a repository:** clone this repository at its newest release tag outside
that repository, run `scripts/install.ps1 -Target <the repository's Git root>`, and commit the
installed files there. Then stop: `/bootstrap` (new to AI tooling) or `/adopt` (the installer found
existing AI tooling) can only be started by a developer, and must not be run or imitated. Tell the
developer to start a Claude Code or interactive Copilot CLI session in their repository and type
`/bootstrap` (or `/adopt`, whichever the installer named). Until they do, new sessions show a reminder
and `scripts/docs-sync-check.ps1` fails CI; that is expected.

**Working in a repository that has this installed:** your source of truth is `AGENTS.md`, with the
framework rules in `.github/instructions/framework-rules.instructions.md`; Claude Code loads both
through `.claude/rules/framework.md`. Follow the Agentic Workflow there: classify the intent, post a plan and wait for
the go-ahead, execute in verified subtasks, and self-review with a verification line.
