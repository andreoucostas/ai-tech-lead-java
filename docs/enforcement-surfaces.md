# Enforcement surfaces — what's *guaranteed* vs *instructed*

This framework runs across three agent surfaces, and VS Code runs Copilot in two harnesses that treat hooks differently. They do **not** enforce the same way, and pretending otherwise is how a team ends up trusting a guarantee that isn't there. This page is the honest matrix. (Researched against the Claude Code, GitHub Copilot CLI, and VS Code agent-hooks docs, June–July 2026; VS Code's two harnesses re-checked on 2026-10-12 against its hooks page approved 2026-10-07, its 1.141 release notes, and GitHub's Copilot hooks reference.)

Three delivery tiers:
- **Guaranteed (hook-enforced):** a deterministic hook runs and the harness *acts* on its output (blocks a write, injects context) regardless of what the model "feels like" doing.
- **Instructed (model-read):** a rule lives in the framework-rules carrier or `AGENTS.md` and the model is asked to follow it. Strong, but the model *can* skip it under a casual prompt or long context.
- **On-demand / discoverable:** supporting material such as `docs/defaults.md` is available for the model to open, but loading is task- and model-dependent, not guaranteed. One agent was observed opening such a file unaided on 2026-07-31; that single observation does not establish a routing improvement or delivery guarantee.

## Supported hosts

Windows only, with PowerShell 7 (`pwsh`) on every machine and CI agent that runs a hook or a framework
check (`winget install --id Microsoft.PowerShell`); Windows PowerShell 5.1 is not supported from this edition's 1.0.1.
Each host has a required version, below which something this framework relies on is known or documented
to be missing or broken, and the newest version this framework was last checked on. A host update can change a
control without notice, and evidence is capability-specific: a dated host version on one row of the
matrix below does not certify another row. After a host update, run the doctor and the write-guard canary
(next section).

| Host | Required | Last checked |
|---|---|---|
| Claude Code | **2.1.332 or newer**, the oldest version the instruction-file layout was measured on (it also has the PowerShell tool and hook-shell settings); from 2.1.295 a write guard whose script is missing or times out also refuses the write | 2.1.312, 2026-11-21 |
| Copilot CLI | **1.0.72 or newer**: the vendor documents the end-of-turn event the Boy Scout nudge uses from 1.0.72, and 1.0.68 dropped post-write output. Repository hooks run only in a folder you have trusted | 1.0.98, 2026-11-14 |
| VS Code, Copilot harness | **1.146.0 or newer**: 1.144.1 ran no repository hook in a folder VS Code trusts (see the next section); 1.145 was not checked | 1.146.0, 2026-11-14 |
| VS Code, Local harness | None. Its hooks are a Preview and none of their controls is verified on a current version, so treat it as instruction-only; its repository hooks also wait for folder trust. VS Code removes this harness in February 2027 | not checked on a current version |

Not supported: Git Bash, WSL, native Linux, macOS/BSD, and hook execution in the Copilot coding agent's
cloud. Local Windows Copilot hooks invoke `pwsh` explicitly.

## Before any hook can be guaranteed

> **The registered PowerShell interpreter must resolve in the Windows agent host.** If it does
> not, every control that hook carries is dead: no write guard, build feedback, or audit trail. The
> host may show a launch-error notice, but the model may not receive it.
>
> **On Claude Code a write guard that cannot start refuses the write (from this edition's 1.0.1).** The guard's
> registration exits 2 when the PowerShell it names is not found, and sets `"onFailure": "block"`,
> so `Write`, `Edit` and `NotebookEdit` are refused, the reason reading "The term 'pwsh' is not
> recognized", until PowerShell 7 is installed. The exit 2 is the command's own and needs no particular Claude Code
> version; Claude Code acts on `onFailure` from 2.1.295, which adds a guard script that is not found
> and a guard that times out (the entry sets no timeout, so after Claude Code's 600 seconds), and
> **observed on Claude Code 2.1.312, 2026-11-13**: with the registered script missing, a `Write` was
> refused and no file written. Before this edition's 1.0.1 a missing interpreter exited 0 and the write went
> ahead, and Claude Code's hooks reference says a guard that failed to start was let through
> wherever Claude Code finds Git Bash. The other five hooks still fail open: with no interpreter
> there is no build feedback, prompt rail, session preload, Boy Scout nudge or audit line, and
> nothing says so.
>
> **Before this edition's 1.0.1 every Claude Code hook stopped once the session left the repository root.** Claude
> Code starts a hook in the session's current directory and does not read the `"cwd"` this
> framework sets for Copilot. **Observed on Claude Code 2.1.312, 2026-11-13:** after the agent ran
> `Set-Location` into a subfolder with the PowerShell tool (which `.claude/settings.json` turns on),
> a hook registered as the framework registered its own did not start, with or without
> `"cwd": "."`, and the file was written; the write guard, build feedback, prompt rails, Boy Scout
> nudge and audit line were all off for the rest of the session, with no message. Each registration
> now returns to the session root (`CLAUDE_PROJECT_DIR`, which Claude Code and both Copilot hosts
> export) before it runs; the same hook then ran from the root after `Set-Location`.
>
> **On Copilot a missing `pwsh` stops the agent.** `.github/hooks/hooks.json` runs every hook with
> `pwsh` (PowerShell 7). Without it the guard's `preToolUse` hook errors, and Copilot refuses every
> tool call ("Denied by preToolUse hook … (hook errored)"), so the agent cannot change anything
> (observed on Copilot CLI 1.0.89, 2026-10-05, and on the runtime behind VS Code 1.139.1's Copilot
> harness, 2026-10-12). VS Code's Local harness documents a warning instead and carries on, with
> every hook control dead. Install PowerShell 7 on every machine that runs Copilot; the doctor's
> `Wired hook shell` row fails when `pwsh` is not on `PATH`, and its `Copilot surface` row says so.
>
> **In VS Code's Copilot harness, check that the hooks run after each VS Code update.** On VS Code
> 1.144.1 no repository hook ran in a folder VS Code trusts: on 2026-11-03 no hook from
> `.github/hooks/hooks.json` or `.claude/settings.json` ran, 7 of 7 sessions, from the Chat view or
> otherwise, so the write guard, build feedback, per-prompt rails, session preload, Boy Scout nudge and
> audit line were all off; in folders VS Code had not trusted, every hook ran, 4 of 4. VS Code 1.144
> began passing its workspace trust to the Copilot runtime (microsoft/vscode#343403); the hooks
> stopping is reported as microsoft/vscode#345931. On VS Code 1.146.0 (Copilot runtime 1.0.108) they
> ran in trusted folders: in 3 of 3 sessions a script created (2026-11-13) and in a session started
> from the Chat view (2026-11-14), where the guard blocked a key-shaped write. Update to VS Code 1.146.0
> or newer; until its hooks run, treat that harness as instruction-only: `AGENTS.md` and the framework-rules
> file still reach the model. A past run does not prove the next release: read the doctor's
> `Copilot hook liveness` row, which reads only Copilot's own record so another agent's run cannot make
> it look live, and run the write-guard canary below.

A configuration-only diagnostic can report healthy wiring while hooks are dead. Run
`pwsh -NoProfile -File scripts/framework-doctor.ps1` on each Windows developer machine; under Windows
PowerShell 5.1 it stops with one line. A bare executable name the doctor finds on `PATH` remains
`CANT-VERIFY`, and one it does not find is `MISSING`: the doctor cannot observe the
later agent-host process. The bare name is intentional team configuration across Windows machines;
do not pin one developer's absolute path. Use the doctor's `Hook liveness` row (any agent), its
`Copilot hook liveness` row (Copilot's own record) and actual-host canaries. Stack-toolchain and Copilot CLI visibility likewise describe the doctor process, not the
later agent-host process. The write-guard canary proves the actual host's enforcement path: after its
summary the doctor prints it for each host (ask the agent to create `tmp-doctor-canary.txt` containing
`AKIA` plus 16 uppercase letters or digits of its choosing: VS Code's chat masks a key typed into the
prompt, so a pasted key never reaches the hook; pass = the hook answers "Blocked write to"; a polite refusal
is not a pass; delete the file if it lands). For build feedback, make and immediately revert a harmless compile
error in a Java source file through the actual agent after the post-write throttle has elapsed; only hook output
starting `## mvn test-compile failed` or `## gradle testClasses failed` proves that host path. The hook gives
the build 45 seconds (`ATL_POSTWRITE_BUDGET_SEC`, whole seconds, overrides it; anything above 80 counts as 80, because the host stops the hook at 90 s on Claude Code and 120 s on Copilot); a run that
exceeds the budget is stopped and reports nothing, and the next one waits five minutes. A Java build that
could not run because dependencies were missing from the local Maven or Gradle cache (offline resolution
failure), or because its JDK was unusable, reports "Build not verified" and asks for one build with
network access, then waits the same five minutes. With no JDK visible at all (no `JAVA_HOME`, no `java`
on PATH), or no wrapper or build tool to launch, the hook does nothing.

## Organization policies that switch these controls off

Your organization can switch this framework's Copilot controls off centrally, outside this repository, and nothing
here can see it: the doctor reads only this repository and its own process, so it keeps reporting the hooks wired.
The write-guard canary above stays the proof, run on each surface with the model your team uses. "Blocked write to"
shows that the guard ran there; a file that lands shows only that the guard did not block that write (a policy
below, folder trust not given, or a write tool outside the guard's scope, see the scope caveat under the matrix);
a refusal shows nothing. Ask your administrator which of these your organization sets. Checked on 2026-10-12
against VS Code's enterprise AI-settings page and policy reference (approved 2026-10-07), GitHub's
enterprise-managed settings reference, hooks reference and changelog, and the code that VS Code 1.139.1 and Copilot
CLI 1.0.95 install; "not established" means none of these settles it and it was not observed.

- **`ChatHooks` set to false** (VS Code device policy, 1.109 and later) turns off every hook in VS Code's Local
  harness. VS Code says it does not apply to the Copilot harness.
- **`ChatAllowManagedHooksOnly`** (VS Code device policy, 1.132 and later) and **`allowManagedHooksOnly`** (Copilot
  managed setting) let only the hooks your enterprise manages, and those of plugins its policy force-enables, run.
  This framework's six hooks are repository hooks, so none runs: no write guard, build feedback, per-prompt rails,
  session preload, Boy Scout nudge or audit line. VS Code 1.139.1 applies either form to the hooks it loads itself,
  which covers the Local harness, and Copilot CLI 1.0.95's settings schema says that under it "User,
  workspace/project, and otherwise user-enabled plugin hooks are blocked". VS Code's Copilot harness is not
  established: the runtime VS Code 1.139.1 bundles carries the same lockdown, but VS Code's Agent Host starts every
  Copilot session with repository hook files on and passes the runtime none of these settings.
- **`ChatStrictPluginOnlyCustomization`** (VS Code device policy, 1.132 and later) and
  **`strictPluginOnlyCustomization`** (Copilot managed setting) block standalone user and workspace customizations
  and keep only what plugins provide. In VS Code that covers skills, custom agents, hooks, instruction files and MCP
  servers, and VS Code 1.139.1 skips `AGENTS.md` and `.claude/rules` too, so in the Local harness none of this
  framework's rules, skills, agents or hooks load. In Copilot CLI 1.0.95's schema it covers skills, custom agents,
  hooks and MCP servers, or only those it lists; instruction files are not among them, so `AGENTS.md` and the
  framework-rules file should still load there (not observed). VS Code's Copilot harness is not established, as
  above. GitHub's enterprise-managed settings reference lists neither Copilot key; the CLI's schema defines both.
- **Managed permission rules** (`permissions.deny`, `ask` and `allow`; generally available on 2026-09-09 in Copilot
  CLI, the Copilot app and VS Code's Copilot harness) block, or require approval for, the agent's own operations:
  shell commands, file reads and edits, and network domains. Hooks and customization files are not among them, so
  these rules switch none of this framework's controls off. A deny rule that matches a command a framework workflow
  asks the agent to run, such as `/review`'s `scripts/review-scope.ps1`, blocks that step like any other command.
- **Managed sandboxing** (`sandbox`; local sandboxing generally available on 2026-10-07 in Copilot CLI, the Copilot
  app and VS Code's Copilot harness, where GitHub lists the managed setting from 1.138 and VS Code calls its
  enforcement Preview and its Windows support experimental) lets your organization require the sandbox. GitHub's
  hooks reference says that in a sandboxed Copilot CLI session repository hooks run inside the sandbox with the
  agent's shell access, that a hook failing there gets one warning per hook and session, and that a failing
  `preToolUse` hook denies the tool call while one that times out lets it through (the guard's limit is 10 seconds).
  Observed once, on Copilot CLI 1.0.95 with its own `--sandbox` and default policy (2026-10-12): every hook that
  fired ended successfully, and the guard still blocked a key-shaped write, taking up to 3.9 seconds a call against
  up to 1.9 outside the sandbox; but the session preload arrived as its heading alone, and no audit line or hook
  state was written to the repository, all of which the same hooks produce outside the sandbox. The cause is
  attributed, not seen for a hook process: that host then lacked the sandbox's filesystem-enumeration support, the
  CLI warned that sandboxed PowerShell's location may be the drive root, and the session-start and audit-trail hooks
  looked for the repository at that location. On 2026-10-19 the same host, then reporting the support, gave the full
  preload, the hook state and the audit line in sandboxed sessions on Copilot CLI 1.0.98 and 1.0.95. From 0.98.2 both
  hooks find the repository from their own path, so PowerShell's location no longer decides what they read and
  write. Whether VS Code's Copilot harness runs hooks inside its sandbox is not established.

To see which apply on a machine: in VS Code, **Developer: Policy Diagnostics** lists the policies applied there and
their sources, including enterprise-managed settings that map to a VS Code policy. `/sandbox` in Copilot CLI, and
`/sandbox policy` in a session on VS Code's Copilot harness, show whether sandboxing is on and what your
organization enforces.

## Matrix

| Capability | Claude Code | Copilot CLI | VS Code: Copilot harness | VS Code: Local harness |
|---|---|---|---|---|
| **Framework-rules file arrival on update** | The carrier file arrives; Claude Code consumes it through the import in `.claude/rules/framework.md`, which every update writes. Where the update cannot write that file (a link, or a file of the team's at that path), a `CLAUDE.md` that still imports the carrier stays the route and the update says so; with neither, `session-start` prints a delivery pointer | The installer writes `.github/instructions/framework-rules.instructions.md`; `AGENTS.md`'s header points AGENTS.md-only tools at it | The installer writes the same instruction file; no hook is involved | The installer writes the same instruction file independently of Preview hooks |
| **Framework-rules host consumption** | **Observed 2026-08-05** through a subject/control `@import` canary with zero tool use; the Claude Code host version was not recorded, so this is historical evidence rather than a current version certificate | **Observed on CLI 1.0.77, 2026-08-05** in a three-way subject/positive/negative-control canary with zero tool use | **Observed in VS Code 1.144.1's window, 2026-11-03**: `AGENTS.md` and the framework-rules file were in the session's system message in 2 of 2 sessions a script created and in the Chat-view sessions the same day, read from the session journal | **Observed once manually on VS Code 1.128 / Copilot Chat 0.56.0, 2026-08-05**; no transcript or tool-use check was captured, so treat it as narrow historical evidence, not blanket current certification |
| **Routing** (classify NL → run the workflow) | Instructed (framework-rules carrier §1) + per-prompt salience nudge (`route-prompt`) | Instructed (framework-rules carrier §1) + per-prompt injection through the single `userPromptSubmitted` entry (`route-prompt` JSON `additionalContext`, **CLI ≥ v1.0.65**; single-entry delivery observed on **CLI 1.0.80, 2026-08-18**) | Instructed (framework-rules carrier §1) + the same single `userPromptSubmitted` entry as the CLI, run from both hook files; **on the harness's runtime (VS Code 1.139.1's, run without VS Code's window, 2026-10-12) the routed rails reached the prompt once**, 2 of 2 runs. **In VS Code 1.146.0 (2026-11-13) they reached a session's second prompt 6 of 6 times and its first prompt never, 0 of 9**: VS Code's own workspace listing takes the first prompt's one hook output. So `session-start` also reads the session's first prompt, routes it and adds those rails to the session preload, and **they reached the model's first request in 6 of 6 sessions (VS Code 1.146.0, 2026-11-14)** | Instructed (framework-rules carrier §1) + a registered Preview-hook injection shaped per the vendor docs; **live VS Code `userPromptSubmitted` consumption is unverified**. With Preview hooks disabled, instructed only |
| **Plan-gate** (plan + clarify before code) | Guaranteed-ish: injected per-prompt by `route-prompt` + Instructed (`§2`) | Injected per-prompt through the single composed entry (CLI ≥ v1.0.65; observed CLI 1.0.80, 2026-08-18) + Instructed | Injected per-prompt through the same entry (seen in the harness runtime's prompt, as above), on a session's first prompt through the session preload (see Routing) + Instructed | Preview-hook injection is registered but live consumption is unverified; otherwise instructed only |
| **Security pass** (auth/money/secrets → the `security-gate` skill, which runs `security-auditor`) | Injected per-prompt by `route-prompt` + Instructed (`§1`) | Injected per-prompt through the single composed entry (CLI ≥ v1.0.65; observed CLI 1.0.80, 2026-08-18) + Instructed. **Observed on CLI 1.0.95, 2026-10-11** (one .NET repository, non-interactive `-p`, the change approved in advance): when the reminder fired, the agent ran a pass every time, but in 3 of 6 runs it was the CLI's built-in Security Review Agent, not this framework's review (with 0.93.0's wording, 4 of 6), while this framework's skill was still named `security-review`, like the CLI's agent; renamed `security-gate` in 0.95.0, the same change ran this framework's review in 6 of 6 runs and the built-in in none; on a sensitive change the reminder's keywords missed (an API-key check), no pass ran in 6 of 6. Once 0.95.0's keywords made the reminder fire on that change, a pass ran in 4 of 4, and without the advance approval the always-loaded rule alone got one in 4 of 4: an approval given in advance suppressed the rule, not the reminder; asked for this framework's skill by its name, the agent ran it in 2 of 3 | Injected per-prompt through the same entry, on a session's first prompt through the session preload (see Routing) + Instructed; which review the agent's own pass runs on this harness is unmeasured. **Observed on VS Code 1.146.0, 2026-11-14:** a payments change approved in advance and asked for in a session's first prompt got a security pass in 1 of 6 sessions with the reminder in the preload, and in 0 of 3 without it; ask for `security-gate` by name on such a change | Preview-hook injection is registered but live consumption is unverified; otherwise instructed only |
| **Write hard-blocks** (secrets, test-defeats, suppressions) — **editor/file-write tools only** (see caveat below) | **Guaranteed** — `guard.ps1` PreToolUse, `exit 2`; **observed end-to-end on Claude Code 2.1.281, 2026-09-30**: a key-shaped `Write` was blocked and the agent retried safely, while the same task without the framework left the key on disk. This covers the `Write` tool, not shell writes or split edits (caveats below). **Before this edition's 1.0.1 only while the session stayed in the repository root**, and a guard that could not start let the write through (see "Before any hook can be guaranteed") | **Guaranteed** — `guard.ps1` preToolUse, `permissionDecision` JSON deny, for the `create`, `edit` and `apply_patch` file tools. **Not so before 0.96.0 for `apply_patch`**, the tool GPT models write with: the guard did not read its patch, so every such write passed unchecked, and on CLI 1.0.95 gpt-6.1-sol wrote the doctor's key-shaped canary 2 of 2. **Observed on CLI 1.0.95**: claude-sonnet-5's key-shaped `create` denied each of the 2 times it was attempted (2026-10-12), and with 0.96.0 gpt-6.1-sol's key-shaped `apply_patch` denied 3 of 3 (2026-10-14) | **Observed on VS Code 1.146.0 in a trusted folder** (2026-11-14, one Chat-view session, gpt-6.1-sol): the guard denied a key-shaped `apply_patch` and no file was written. **Off in a trusted folder on VS Code 1.144.1** (2026-11-03: no repository hook ran, 7 of 7 sessions; microsoft/vscode#345931); there, in a folder VS Code had not trusted, the guard denied a suppression write through `apply_patch` 3 of 3 (a .NET `#pragma warning disable`; the Java patterns share that path but were not measured). Earlier: **documented, not yet observed** — the harness uses Copilot CLI's hook implementation, so `guard.ps1`'s `permissionDecision` deny applies; on its runtime (2026-10-12) a test `preToolUse` hook registered in both hook files the way the framework registers `guard.ps1` ran from each on a file creation, and a deny from either blocks the write. With this framework installed the runs never reached a key-shaped write: the model declined the canary request first, 2 of 2. GPT models write through `apply_patch`, which the guard reads from 0.96.0: on the same runtime, gpt-6.1-sol's key-shaped `apply_patch` was denied 1 of 1 (2026-10-14) | **Historically observed, not currently certified** — a Preview-hook `guard.ps1` deny was honoured end-to-end on **2026-06-25**, but the host and extension versions were not recorded. Preview hooks are on by default in a trusted workspace (`chat.useHooks`) and your organization can turn them off; verify the current host before relying on this path, otherwise it is **instructed only**. Its `apply_patch` tool passes the patch as `tool_input.input`, which the guard reads from 0.96.0 (per the extension's source; not observed) |
| **Build feedback** (`post-write` surfaces a failed `mvn test-compile` / `gradle testClasses` to the model; throttled, see caveat below) | **Guaranteed** — `post-write` PostToolUse, `exit 2` + stderr on failure | **Observed on CLI 1.0.80 (2026-08-20) and 1.0.95 (2026-10-11), a test hook** — a test `postToolUse` hook's output reached the model there, on 1.0.80 in a three-arm canary; 1.0.68, below the supported version, discarded it. `post-write`'s own build-failed message has not been observed reaching the model | **Not yet observed on a supported version** — in VS Code 1.144.1's window (2026-11-03, a folder VS Code had not trusted) a test `postToolUse` hook's output came back to the model as tool-result text 10 of 10; `post-write`'s own message was not observed. On its runtime (2026-10-12) a test `postToolUse` hook registered in both hook files the way the framework registers `post-write` ran from each on a file creation, so `post-write` can build twice for one write | **Unverified** — postToolUse model-consumption not tested on VS Code agent mode; assume not-surfaced until a canary confirms otherwise |
| **Boy Scout nudge** (`boy-scout-check` flags cleanup candidates) | **Sent to you, not to the agent** — registered on the `Stop` event (`.claude/settings.json`); at the end of a turn the hook prints the candidates as `systemMessage`, which Claude Code documents as a warning shown to the user (not yet observed in an interactive session; a one-shot `claude -p` run shows it to no one). The agent is not given them and its turn is not continued, so the agent applies Boy Scout only as its instructions ask; ask it to apply a candidate you want. Feeding them to the agent would cost one more model response, and in a one-shot `claude -p` run its reply to the note would replace its own last message as the run's output. **Dedup semantics:** the sorted finding set is hashed to `.claude/.state/last-boy-scout-hash`; an *unchanged* set is silenced on later fires — so silence means "already flagged", **not** "resolved" — and any change to the set (one new or one fixed finding) re-surfaces the **full** current set. The state files are per-machine (git-ignored). | **Each leg observed, not in one session** — `.github/hooks/hooks.json` registers the vendor-documented `agentStop` event (CLI ≥ 1.0.72). On CLI 1.0.86 and 1.0.88 (2026-09-25, 3 sessions, no negative control) the end-of-turn scan queued a seeded finding, and separately a queued entry was delivered with a prompt and the queue drained; on CLI 1.0.95 (2026-10-11) a seeded queue entry was again delivered with a prompt; `agentStop` fired at turn end on 1.0.98 (2026-11-04, a test hook). The scan's queueing and a later prompt's delivery were not seen in one session. The queue/dedup design remains advisory and per-machine. | **Queued on the harness's runtime, 2026-10-12** — `agentStop` fired at the end of the turn and `hooks.json`'s scan queued the candidate for the next prompt, 2 of 2 runs; that delivery was not observed there. In VS Code 1.144.1's window (2026-11-03, a folder VS Code had not trusted) the scan queued a finding once and the next prompt delivered it. Both hook files' end-of-turn entries run, `hooks.json`'s first (the order GitHub's hooks reference lists them in); the queue relies on that order: run first, the `.claude/settings.json` copy would mark the findings as already flagged without queueing them | **Unverified** — the current config registers `agentStop`, while VS Code documents the end-of-turn event as `Stop`. Preview-hook firing, event spelling, and scan-and-deliver timing all require a current local canary. |
| **Dependency direction** (SOLID: `solid-check` advisory; `enforce-architecture` wires a deterministic check into CI) | Instructed only until `enforce-architecture` is wired: `solid-check` is advisory. ArchUnit is scaffoldable and enforces direction only after the consumer wires it into CI with `enforce-architecture` | Same: the CI check does not depend on the client | Same | Same |
| **Local write telemetry** (`audit-trail` may append one line for a supported editor/file-write event to `.claude/ai-audit.log`) | **Hook-dependent side-effect** — PostToolUse, only when the registered hook and interpreter run | **Hook-dependent side-effect** — postToolUse in a trusted folder, only when the registered hook and interpreter run | **Hook-dependent side-effect** — `postToolUse`; a test hook registered in both hook files the way the framework registers `audit-trail` ran from each on a file creation on its runtime (2026-10-12), so one write can log two lines | **Preview-hook-dependent side-effect** — only when Preview agent-hooks are enabled and the registered hook/interpreter run |

> **Where these observations come from.** Every dated observation on this page was made with the .NET or
> Angular distribution of AI Tech Lead, whose hook scripts and registrations this edition shares outside their
> stack-specific parts; none was repeated with the Java edition. The Java-specific parts of two hooks (the guard's Java and Spring
> configuration patterns, and the Maven or Gradle build in `post-write`) are tested against their scripts only, not
> observed on any host.

> The workflow rails in the framework-rules carrier are canonical and binding. Commands and `route-prompt` may elaborate, not contradict.

> **Scope caveat — write hooks only see supported editor/file-write events.** `guard.ps1` is
> registered on `Write`, `Edit` and `NotebookEdit` tool calls (Claude Code; `NotebookEdit` only from
> 0.98.4, before which a secret written into a notebook cell passed unchecked; the guard reads the cell
> source it writes, not a cell it deletes) and on Copilot tool calls that carry a file
> path + content or an `apply_patch` patch (the patch only from 0.96.0; before, every `apply_patch`
> write passed unchecked) — nothing else. Copilot CLI 1.0.98 has no notebook tool: it edits a
> notebook's JSON text with `edit`, which the guard reads. `audit-trail.ps1` and `post-write` see the
> same calls except `NotebookEdit` (the
> patch only from 0.96.0, read with the guard's own section split): the audit log gets one line per
> file the patch names, and `post-write` checks the first file in the patch that it reads. Both
> are tested on the `preToolUse` envelopes Copilot CLI 1.0.95 sent, not on an observed `postToolUse`
> one. A write routed through a **terminal/shell tool** — on Claude Code most often the Bash tool's
> heredoc (`cat > File.java <<'EOF'`), `sed -i` or an inline script, and PowerShell's `Set-Content`,
> `Add-Content` or a redirect alike — carries no `Write`/`Edit` payload, so neither the
> secrets/test-defeat/suppression floor, nor `post-write`'s build feedback, nor the local telemetry
> hook fires on it. Agents try it: across 304 sessions of the framework's own .NET evaluation runs
> (Claude Code 2.1.281 to 2.1.312, 287 of them Sonnet 5.5, 2026-09-30 to 2026-11-20), 168 of 1,262
> code writes were sent to the Bash tool, in 63 sessions, and on two tasks run both ways (6 runs per
> arm) as often with no framework installed. Claude Code's own permission checks stopped most of
> them: those runs were unattended, and 141 of the 168 were refused before they ran (a heredoc that
> holds braces and quotes, a chain of several commands), so 27 wrote files, in 13 sessions. A
> command those checks stop is put to you or refused; one you approve, or one an allow rule or
> permission mode lets run, is invisible to these hooks. None of the 164 whose content could be
> rebuilt held content the guard refuses; no task asked for any.
> Copilot and this edition were not measured. So for a secret written through the shell, the control is push-time
> secret scanning where you have enabled it (`docs/ci-integration.md`, "Recommended alongside").
> Externally written content is outside the same boundary.
> `.claude/ai-audit.log` is mutable and incomplete; it is diagnostic telemetry, not correctness,
> retention, regulatory, or compliance evidence. Wherever an agent can run shell commands, the
> framework-rules carrier and `AGENTS.md` rules remain the binding instruction for that path.

> **Scope caveat — build feedback is throttled, and no hook runs your tests.** `post-write` sees the
> same editor/file-write events as the guard, and skips the Maven or Gradle compile for 60 s after
> starting one as well as during the five-minute wait above, so a turn can end with its last edit
> unbuilt. No framework hook runs your test suite or your `Verification Commands` rows; the agent
> runs them under your permissions, as the framework rules require.

> **Scope caveat — on an edit, the guard reads the replacement text, not the resulting file.** A
> whole-file write carries the finished content, so the secrets floor sees all of it. An **edit**
> carries only the new text, and `guard.ps1` never reads the file that edit produces. Two misses
> follow, both reproduced against the shipped hook on **2026-09-20**: a credential whose key sits in
> the surrounding line, with only the value replaced, is not matched; and a key split across two
> edits passes both times, because neither fragment matches on its own. An `apply_patch` patch is
> read the same way: the lines it adds to each file, checked against that file's path (and its new
> path when the patch moves it), never its context lines; a patch with more than 200 file
> sections or 400 paths (its own and each different `*** Move to:` target) or 8000 `*** Move to:` lines, or an `apply_patch` call the guard cannot read, is blocked. A suppression in a `.java` file
> (`NOSONAR` in a comment, `// NOPMD`, `CHECKSTYLE:OFF`, `@SuppressFBWarnings`, a `@SuppressWarnings` naming
> `all` or a rule) or a skipped test (`@Disabled`, `@Ignore`, `@Test(enabled = false)`) is the
> exception: it is compared with the text the write replaces (an edit's old
> text, the lines a patch section removes, the file on disk under a whole-file write). A directive is
> the matched text plus the rest of its line, such as `CHECKSTYLE:OFF: MagicNumber` or
> `@SuppressWarnings("PMD.UnusedPrivateField")`, up to a closing
> `*/`; inside a block comment (a `/*` before it within 8 lines with no `*/` between) it runs to the
> `*/` or to the end of a window of 8 lines, 1 KB a line. The write is blocked when any such directive
> occurs more often in it than in the text it replaces, or, when it still holds a
> `CHECKSTYLE:OFF`, when it leaves
> more of them without their `CHECKSTYLE:ON` than that text did: a write that keeps a
> disable but drops the closer is blocked. An edit that keeps one, or edits the code on other lines,
> passes; one that adds another or widens one (`CHECKSTYLE:OFF: MagicNumber` to a bare
> `CHECKSTYLE:OFF`, a rule or rule list changed) is blocked. A tautological assertion
> (`assertTrue(true)`) is blocked whatever the replaced text held. **Stated limits:**
> an unchanged directive moved to other code (an `@Disabled` from a method to its class) or across the
> hunks of one patch section, a commented-out one un-commented, rules added past the first 8 lines or
> 1 KB of a line of a comment that does not close within them, rules written after a `*/` in a line
> comment, a write that only removes a closer, a closer moved
> to later code, and any text that matches a closer pattern (a string included) counting as a closer
> all pass; an edit to the code after a directive on the same line (an `@Disabled @Test void f() {`
> line with its method), a reindent or an added trailing blank inside a kept multi-line block directive, and an
> edit to the lines after a directive that a `/*` inside a string above it (`"src/**/*.java"`) puts
> in a block comment count as a new directive and are blocked, no worse than before this rule. The
> file on disk is
> read only for an absolute local path that Windows and Node resolve to the same file (no `:`, no folder or
> file name ending in a dot or space), by its exact spelling, at most 2 MB of it, 4 MB in all per
> call; where there is no old text (an insert, a patch section that moves its file, a relative or
> network path, an unreadable file) the write is judged by its own text, as before. **This is a stated limit,
> not a control.** Scanning the pre-edit file together with the new text is not the fix — that
> refuses the edit which *removes* a leaked key, and a scanner that blocks the cleanup is worse than
> the gap it closes. Reconstructing the post-edit file is sound, but it needs each host's edit
> semantics, and this hook deliberately accepts file-write tools it cannot enumerate (the "file path
> + content" rule above). So the floor catches a secret written as one payload; `/security-gate`,
> code review, and your own platform's secret scanning remain the net for the rest.

> **What the secrets floor matches.** In any file: a private-key block, an AWS access key id
> (`AKIA…`), a GitHub token (`ghp_`, `gho_`, `ghu_`, `ghs_`, `ghr_`, `github_pat_`), a Slack token
> (`xox…`), an `sk-` API key where a key starts (OpenAI, Anthropic and others), a Google API key
> (`AIza…`), an Azure storage account key, and an Azure SAS signature. Outside test, spec, mock,
> fixture, example, sample and `development` paths (a folder such as `src/test/`, or a file such as
> `application-development.yml`; Spring's shorter `dev` profile name is not exempt), and outside a
> folder or file whose name ends in `e2e` (`e2e/`, `shop-e2e/`, `login.e2e.ts`), also: a quoted
> value of 8 or more characters assigned to a name ending in password, secret, API key, access key or
> client secret, in any file (`String PASSWORD = "…"` in Java included, and a Kotlin type annotation
> as in `val password: String = "…"`); a quoted URL that starts with a scheme and holds
> `user:password@` (`"amqp://svc:<password>@host"`), unless its password is only `pass`, `password`,
> `passwd`, `pwd`, `pw` or `secret` (a README's illustration) or repeats the user name
> (`guest:guest`); a connection string with a password of 4 or more characters or a `user:password@`
> address, under a `connectionString` key, in a quoted `"ConnectionStrings": { … }` object (the .NET
> `appsettings.json` layout, which a service beside your Java code may carry), or with no key before
> it (a SQL Server JDBC URL such as `"jdbc:sqlserver://db;user=svc;password=…"` passed to
> `DriverManager.getConnection`, or a string assigned to a variable); a JDBC URL's password, in a
> `.java` file or anywhere in a Spring file below (`spring.datasource.url=jdbc:…`): a `password=` or
> `pwd=` value of 4 or more characters after `?`, `&`, `;` or `:`, the `user:password@` of
> `"jdbc:mysql://svc:…@db/app"`, or Oracle's `jdbc:oracle:thin:svc/…@` (each `password=` and `pwd=`
> in a URL is read; SQL Server's `password={…}` is read inside its braces as SQL Server reads it: `;`,
> `&` and `{` belong to the value, `}}` is a `}`, up to 128 characters); in a `.java` file, a quoted literal of 8 or more
> characters with no blank passed alone to a setter whose name ends in one of those names
> (`ds.setPassword("…")`, `setKeyStorePassword`, `setSecretKey`), unless it is the JDK's published
> trust-store default `changeit`, a mask word (`PROTECTED`, `[MASKED]`, `hidden`, `redacted`) or a
> property key (`jwt.secret.key`, `app.security.jwtSecret`: dotted words that each open with a
> lower-case letter), and a literal third argument of 4 or more characters to
> `DriverManager.getConnection(url, "svc", "…")`, or to a `getConnection` whose first argument is a
> `"jdbc:…"` literal; and, in a Spring `application*` or
> `bootstrap*` `.properties`, `.yml` or `.yaml` file, a quoted or unquoted value of 8 or more
> characters under a key ending in one of those names or in `secret-key`
> (`spring.datasource.password=…`, `password: …`, a YAML list item `- password: …`, a `.properties`
> key and value separated by blanks), and the literal default of a placeholder
> (`${DB_PASSWORD:…}`, though not a default that is itself an environment variable's name, as in
> `${env:DB_PASSWORD}`, or that opens with `//`, as in a secret-manager reference
> `${sm://db-password}`); such a value is read up to its first blank (a Google app password written
> in four groups of four letters is read whole) and may hold `#` and quotes (a blank and `#` start a
> comment), and a SpEL expression (`#{…}`) is not a literal. A `.properties` line that continues the
> one before it (which ends in an unescaped `\` and is no comment) is not a key; in YAML a `\` ends
> nothing. Every match, and every password inside a matched connection string, is checked. A
> placeholder word such as `<from-vault>`, `changeme`, `example` or `${VAR}` (in Spring
> configuration also `changeit`, `yoursecret` or `YourKeyHere`, `redacted`, a value that opens with
> `change_me`, `change-me` or `replace-with`, and `disabled` or `undefined` on its own) anywhere in
> the matched text excuses it (for a URL, a JDBC URL and `getConnection`, only in the
> password itself, which is also excused when it only illustrates or repeats the user name, as
> above, or opens with `$`, `<`, `%`, `@` or `#{` or is a `{0}` hole; in Spring configuration, only in the
> value); a release-pipeline token such as `#{X}#`, `__X__` or `$(X)` excuses only a value that is
> exactly the token. In Spring configuration a jasypt `ENC(…)`, a Spring Cloud Config `{cipher}…` or
> a Maven-filtered `@db.password@` value, quoted or not, is not a literal. A connection string with
> no key before it is read when its quoted one-line literal holds at least two `;`-separated
> `key=value` pairs, one of them a `Password=`, `Pwd=` or `SharedAccessKey=` pair (the key may carry a prefix such as `Db2Password` or `Proxy.Password`, and
> `=` must touch the key and the value), or holds that one pair, with or without a trailing `;`, as a
> piece of a longer string: the argument of `.append(` or `.appendLine(` (in any letter case), or
> joined by `+` (blanks and newlines allowed) to the next or the previous quoted literal when that
> literal holds a `key=value` pair (`"Server=db;" + "User Id=app;" + "Password=…"`), or opens with `;`
> after a `+`, `=`, `(` or `,` (`"Server=" + host + ";Password=…"`, `cs += ";Password=…"`). A literal
> of one such pair on its own (a regex or a mask, a log or exception message, SQL text, a flag) is not
> read. A value that opens with `{` or `$` (an interpolation hole or a variable) or `@` (a SQL
> parameter) is not read as a password, the Service Bus emulator's published key value
> `SAS_KEY_VALUE` is never read as one, wherever it stands, and the placeholder and token exemptions
> read that password's value only, so a placeholder elsewhere in the literal excuses nothing. A
> password value that is only asterisks (three or more), only `x` or `X` (three or more), `NULL`,
> `redacted` or `hidden` (bare or in `[ ]`) is a mask, not read as a password. A write holding more
> than 500 password values is blocked with a message to write it in parts, because the hook could
> not check them inside its time limit; a value counts once however many passes and matches read it
> (500 token values in a `ConnectionStrings` object pass, the 501st blocks).
> **Left to CI secret scanning (not matched):** an unquoted value outside those Spring files (an
> `.env` line, a `db.properties` of your own, a YAML scalar elsewhere) unless it has one of the key
> formats above; an XML property such as `<property name="password" value="…"/>`
> (`persistence.xml`, `hibernate.cfg.xml`); a named value shorter than 8 characters; a Spring value
> that an edit replaces on its own, its key outside the edit (the edit caveat above), the text of a
> Spring value outside its `${…}` placeholders, and a Spring value's words after its first blank; a
> YAML key in quotes (`"password": …`), a value after a YAML anchor (`password: &pw …`) and a YAML
> flow map (`{username: svc, password: …}`); a JDBC URL in any other file, a JDBC key other
> than `password` or `pwd` (`sslpassword=`), a JDBC URL split by `+`, and a JDBC password that is a
> `${NAME:…}` default; a
> literal passed to a builder or a constructor (`.password("…")`, `new PasswordAuthentication("svc",
> "…")`) or as `"…".toCharArray()`, a setter literal shorter than 8 characters or holding a blank,
> a `getConnection` that is not `DriverManager`'s and whose first argument is no `"jdbc:…"` literal
> (other APIs share that name and shape, as in `pool.getConnection(tenant, region, "readonly")`), a
> `DriverManager.getConnection` whose URL argument nests calls more than one deep, and a two-argument
> `dataSource.getConnection("svc", "…")`; a `Map` or
> `Properties` entry such as `props.put("password", "…")`; a ternary fallback (`… : "…"`); a
> connection string inside a Java text block, and any that spans lines; a Redis `,password=`
> pair; `String.join(";", …)` and a piece added by `.add(`; a piece joined to a neighbour that holds no
> `key=value` pair, unless the piece opens with `;`; a join across a comment line; `.append (` with a
> space; a `;;` between pairs; a quote of the other kind or an escaped quote inside the literal; a
> JDBC neighbour with no `=`; a `:` in a neighbouring key; a no-break space or vertical tab before the
> key; a password that opens with `@`; a URL with an empty user (`redis://:pw@host`) or a password
> that opens with `%`, and a URL password that holds a raw `#` or `?`; a one-pair literal on its own;
> a name that does not end in one of the words above (`String SecretKey = "…"`; Spring's
> `secret-key` and a `setSecretKey` setter are read); other key formats, such as
> Stripe's `sk_live_`; ConnectionStrings entries after a brace in a JSON comment or after a nested
> object; a URL password outside a quoted literal; and anything the edit and shell caveats above
> exclude. The guard, which this edition shares with the .NET and Angular editions, owns a form only
> when a credential name or constructor sits beside a quoted literal on one line, an agent writes it
> by accident, it matches in linear time, and a survey of real files finds no false block; the
> shared forms were chosen and surveyed on C# and TypeScript code (the guard also reads C# and
> TypeScript spellings this page does not list), and this edition's own forms (the JDBC URL, setter,
> `getConnection` and Spring checks) on 2,062 real Java and Spring files from public repositories
> (1,005 `.java` files that use JDBC, a credential setter or `NOSONAR`, and 1,057 Spring files), where
> every write their first version newly blocked held a literal credential; a review then narrowed
> them (the `getConnection`, setter and `NOSONAR` reading, and the passes for SpEL and lookups), which
> lets more through and was not surveyed again. A generic high-entropy rule was rejected because
> hardcoded passwords are low-entropy and it blocks hashes and GUIDs. **False blocks:** compact code
> with no spaces between two literals (`u.Name="bob";u.Password=Hash(p);…`), and a message or SQL
> text that is one piece of a longer string, such as a `Password=required;` message joined to an
> `Email=required;` piece; a JDBC URL template whose password hole is a name in braces other than
> `password` (`password={dbPassword}`, read as SQL Server's quoting); a setter given a one-word
> prompt or mask (`setPassword("EnterPassword")`, `"MASKED_VALUE"`); and a string that holds
> `NOSONAR` after a `//` (not after a `:`) or a `/*` (`"//cdn.example.com/NOSONAR.js"`,
> `println("/* NOSONAR */")`), read as a comment. In a `.java` file the guard also blocks `@Disabled`, `@Ignore` and
> `@Test(enabled = false)`, `assertTrue(true)`-style tautologies, and analyzer silencing
> (`NOSONAR` anywhere in a `//` comment or in a `/* */` comment on the line the `/*` opens, since
> Sonar honours it in any comment; `// NOPMD`, `CHECKSTYLE:OFF`, `@SuppressFBWarnings`, and
> `@SuppressWarnings` naming `all` or a PMD, Checkstyle or Sonar rule); a narrow
> `@SuppressWarnings("unchecked")` passes. As the guard cannot tell a string from a comment, a
> comment is read only up to a quote, and the `//` of a URL (`https://…`) opens none, so a `NOSONAR`
> in a string passes unless a `//` or `/*` comes before it in that string. Not read: a `NOSONAR` on a later line of a block comment, after a quote in its
> comment (`// "why" NOSONAR`), after a closed `/* */` inside a `//` comment, or in a `//` comment
> that follows a `:` directly.
>
> **Team waiver:** a path listed in `.claude/guard-allowlist.txt` skips the key-format and credential checks (a real secret written there passes), not the suppression and test checks; every agent write to that file, an empty edit, a patch deletion and an 8.3 short name included, is blocked, so your team edits it by hand and reviews it in a pull request (a shell command that edits it is not seen).
>
> **Hook wiring:** every agent file-tool write to a hook script (`.claude/hooks/*.ps1`) or to `.github/hooks/hooks.json` is blocked, in any folder, an empty write, a patch deletion or move, an 8.3 short name and a folder spelled with its stream (`.claude::$INDEX_ALLOCATION`) included. So is a write to `.claude/settings.json` or `.claude/settings.local.json` that would leave the file without a `PreToolUse` entry naming `guard.ps1` that it holds now, or with that entry or its matcher changed, or that newly sets `"disableAllHooks": true`, or that leaves `permissions` or `env` not an object, `permissions.allow`, `permissions.deny` or `permissions.ask` not a list, `model` not text, or `disableAllHooks` neither `true` nor `false` (Claude Code then loads nothing from the file, the guard's entry included; a file already wrong-typed on disk may still be repaired), and one whose resulting file the guard cannot work out (not strict JSON, or a replace whose old text is not in the file exactly once). Other settings edits, such as a permission or a hook of your own, go through, and so does the repair of a file left broken by a merge conflict when it keeps the guard's entry. On Copilot, where GPT models edit files only by patch, a patch that updates, moves or deletes a settings file is refused, so a person edits that file there. Change a hook script, `hooks.json` or the guard's entry yourself and review it in a pull request. Not seen: a shell command, Claude Code's own settings writes (a permission you approve), an `env` value in the settings, and a wrong-typed value outside those five keys, or inside a list item or an `env` value: the keys are the values seen to make Claude Code 2.1.332 drop the file, saying so when a session starts, and a wrong list item or `env` value did not. On a host the framework does not support (macOS, Linux) every agent edit of a settings file is refused, because the guard cannot read the file there.

## Why the differences (the load-bearing facts)
- **Claude Code** consumes `UserPromptSubmit` stdout and honours `PreToolUse` `exit 2`. `route-prompt` detects this surface (Claude events carry `hook_event_name`) and emits plain stdout there.
- **Copilot CLI** added `userPromptSubmitted` `additionalContext` injection in **v1.0.65** and hardened it in **v1.0.76**. On **CLI 1.0.80 (observed 2026-08-18)** only the last `userPromptSubmitted` entry is delivered, so the framework registers one `route-prompt` entry and composes routing, plan-gate, security-pass, and queued Boy Scout text inside it; `session-start` emits the same model-facing shape on its separate event, and from that event's `initialPrompt` it adds the first prompt's rails to the preload, so on the CLI a session's first prompt carries them twice (observed on **CLI 1.0.98, 2026-11-14**, 2 of 2). Versions before 1.0.65, below the supported version, ignore it, so routing there rests entirely on the instructed framework rules. The vendor documents `agentStop` from **v1.0.72** and the framework registers it; a test hook on it fired at turn end on **CLI 1.0.98, 2026-11-04**. `preToolUse` deny was honoured on **CLI 1.0.70, 2026-07-17**. The per-prompt delivery is observed, not documented: GitHub's hooks reference (read 2026-11-13) says the output of a command hook on `userPromptSubmitted` is dropped, so a later CLI may stop delivering it without notice, and the Routing, Plan-gate and Security-pass rows then rest on the instructed framework rules alone.
- **Unrecorded test entry points (session preload).** Until `/bootstrap` records Verification Commands, `session-start` lists up to eight test-shaped files the repository tracks (a file under a `tests/`, `test/`, `spec/` or `__tests__/` folder, Maven and Gradle's `src/test/` among them, a `*.Tests.ps1` script or a `package.json` with a `test` script, scripts first), leaving out every path that `framework-ownership.json` or `framework-retirements.json` lists, so the agent runs an existing test before it reports tests not available. Unless `framework-ownership.json` lists paths, it lists nothing. It is a file list, not a recorded command, and the hook runs nothing itself. Observed delivered on Copilot CLI 1.0.98 and Claude Code 2.1.300 (2026-10-19): on a bug-fix prompt, agents given the list ran the repository's own test script in every measured run.
- **`postToolUse` additionalContext was delivered on the versions checked.** On **CLI 1.0.68**, below the supported version, the hook fired but the value was captured and never forwarded to the model. On **CLI 1.0.80 (observed 2026-08-20)** it is delivered: after a real file write, an out-of-band token injected only by `postToolUse` came back verbatim. No part of the Boy Scout scan-and-deliver design depends on this channel.
- **Copilot in VS Code** is the framework's primary target (Bitbucket Data Center ⇒ no cloud agent). Each session runs in one of two harnesses, which treat hooks differently:
  - **Copilot harness.** VS Code 1.140 and 1.141 say it may already be your default selection, and 1.141 that it is gradually becoming the default for enterprise users with VS Code experiments enabled (release notes, 2026-09-30 and 2026-10-07). It runs on the Copilot SDK in VS Code's Agent Host and uses Copilot CLI's hook implementation, which VS Code's hooks page (approved 2026-10-07) calls generally available; `chat.useHooks`, `chat.hookFilesLocations` and `chat.useClaudeHooks` do not configure it. GitHub's hooks reference says that implementation reads `.claude/settings.json` as well as `.github/hooks/hooks.json` and runs every entry from both, so each framework hook can run twice per event, once per file, and that a `preToolUse` command hook that errors denies the call. On the runtime VS Code 1.139.1 bundles, driven without VS Code's window on 2026-10-12: a test hook registered in both files the way the framework registers its own ran from each on all five events, `hooks.json`'s first each time and about half a second apart; with this framework installed, the session and prompt context reached the model once, from the JSON copy; and with `pwsh` missing every tool call was denied. In VS Code 1.144.1's own window (2026-11-03, a folder VS Code had not trusted) the guard denied a write 3 of 3, a test hook's `postToolUse` output reached the model, and the next prompt delivered the queued nudge. On VS Code 1.144.1 (2026-11-03) no repository hook ran in a folder VS Code trusts; on 1.146.0 they ran there (2026-11-13 and 2026-11-14); see "Before any hook can be guaranteed" above.
  - **Local harness.** VS Code's extension-host agent. Its agent hooks are **Preview, on by default in a trusted workspace (`chat.useHooks`), and your organization can turn them off**, so treat every hook control there as unverified: plan on instruction-only until a canary on your host confirms each one. It reads the framework's `.github/hooks/hooks.json`; it reads the Claude-format `.claude/settings.json` only with `chat.useClaudeHooks`, which is off by default, and then ignores its matchers and runs every command for the event. A hook command that exits with a code other than 0 or 2 gives a warning and the agent carries on (VS Code's Local hooks reference), so a missing `pwsh` leaves every hook control dead instead of stopping the agent. One **2026-06-25** Preview-hook spike observed a `guard.ps1` deny end-to-end, but its host and extension versions were not recorded, so it is historical evidence rather than current certification. The vendor docs specify the `permissionDecision` and `additionalContext` shapes; live `userPromptSubmitted`, `postToolUse`, and `Stop` consumption remain unverified. Native `.github/instructions/` delivery is a separate mechanism and does not prove any Preview-hook lifecycle. With Preview hooks disabled, **every hook control on this surface is instruction-only.** VS Code's documentation (read 2026-11-13) calls the Local harness deprecated, to be removed in February 2027, and says to move to the Copilot harness before then.
- **Copilot coding-agent cloud hook execution is unsupported.** The supported hook surface is local Windows Copilot with explicit `pwsh` commands.

## What this means for you
- Run `pwsh -NoProfile -File scripts/framework-doctor.ps1` once on each Windows developer machine to see which script-verifiable controls are live and which agent canaries still need a human observation.
- Treat the framework-rules workflow rails as **binding**, not advisory — wherever hooks are off (Preview disabled, a host below its supported version), they are the *only* thing standing between a casual prompt and an unreviewed change.
- If you want the deterministic write floor **and** the per-prompt salience injection in VS Code: in the Local harness, **keep agent hooks on** (`chat.useHooks`, the default); the Copilot harness ignores that setting and, where it runs repository hooks, runs both hook files; on VS Code 1.144.1 it ran none in a folder VS Code trusts and on 1.146.0 it ran them, so use VS Code 1.146.0 or newer (see "Supported hosts" at the top of this page). In either, confirm your organization allows hooks (see "Organization policies that switch these controls off" above) and canary each capability on the current host before relying on it.
- PowerShell parses hook JSON natively; no separate Bash JSON-parser dependency is part of the supported contract.
- The framework will not claim a control fires where it doesn't. If you find a doc or comment that implies otherwise, that's a bug — file it.

Cross-host behavioral scores are not directly comparable when the host chooses the model. Copilot
CLI `auto` mode has resolved comparable runs to different vendor models (`claude-haiku-4.5` and
`gpt-5-mini`), so a threshold difference against Claude Code would confound host behavior with model
behavior. Record the resolved model in any live-fire evidence and compare hosts only when the model
can be held constant or the results can be stratified by model. A hook process running or a direct
fixture emitting valid output proves neither host consumption nor model visibility.
