# AI Tech Lead (Java) — Changelog

> Release notes for the Java distribution, written for the teams who install it: what changed in
> **your** repo, and what (if anything) you need to do.
> Architecture decisions you record live in `docs/architecture-decisions.md`.

## 0.98.4 — 2026-11-04

This release brings the Java edition up to AI Tech Lead v0.98.4: everything the framework changed from 0.92.0 to
0.98.4, re-targeted at Java. Where a note below cites a measurement, it was made on the framework's .NET edition,
whose hooks, rules and installer this edition shares; nothing here was re-measured on a Java repository unless it
says so.

### When you update from 0.91.0

- **`/security-review` is now `/security-gate`.** Claude Code and Copilot CLI each have a built-in `/security-review`,
  and on Copilot CLI the shared name sent the security pass to the CLI's own review, which records nothing in
  `SECURITY_FINDINGS.md`. Type `/security-gate`. The update removes `.claude/commands/security-review.md` if you have
  not edited it, and keeps and reports an edited copy. `SECURITY_FINDINGS.md` and `docs/ARCHITECTURE.md` are yours: the
  update lists each one that still says `/security-review`; replace it with `/security-gate`. Search your own skills,
  wiki pages and notes for `security-review` too.
- **Copilot's slash commands now ship as skills in `.agents/skills/`.** VS Code's Copilot harness does not load prompt
  files, so each `.github/prompts/<name>.prompt.md` is now `.agents/skills/<name>/SKILL.md`, a wrapper that runs the same
  `.claude/commands/<name>.md` workflow. The update removes the prompt files you have not changed and reports an edited
  one. A skill of your own already at one of these names, or a link where one of these folders goes, is kept and nothing
  is written through it. If you used VS Code's **Convert to Skills** on the prompts, delete what it made:
  `docs-sync-check` fails while a `.github/skills/` folder exists.
- **`add-endpoint`, `add-entity` and `register-service` no longer ship.** They were generic recipes given to every
  install whether or not your code has that shape. Instead, `/bootstrap` and `/rebootstrap` draft a project skill for an
  operation your own code repeats at least three times and that has at least one step specific to your repository: at
  most three drafts per run, each built from your instances and described `DRAFT, pending PR review:`. Check each draft
  against the instances it lists before you approve it. The update removes each of the three `SKILL.md` files only when
  it is exactly the 0.91.0 Java copy (or a version the framework shipped), and keeps and reports an edited one; other
  files in those folders are yours. Delete the three lines from `AGENTS.md > Common Tasks`, or run `/rebootstrap full`.
- **The framework no longer installs a licence or notice file.** The update removes an unmodified
  `NOTICE-ai-tech-lead.md`. `LICENSES/ai-tech-lead-MIT.txt` is yours and stays; delete it, and the `LICENSES/` folder if
  nothing else is in it, if your team does not want it.
- **Commit `.claude/bootstrap-baseline.tsv`.** It records what the last `/bootstrap` or `/rebootstrap` saw, so a
  teammate's first `/rebootstrap` is incremental. It is now a fraction of its former size, and its hashes no longer
  depend on `core.autocrlf`. Your existing baseline still reads; the next `/bootstrap` or `/rebootstrap` rewrites it in
  the new shape. Update the framework on every clone before that rewrite reaches it: an older copy cannot read it and
  runs `/rebootstrap` in full.
- **If your team has used GPT models in Copilot since installing 0.91.0, scan what those sessions committed for
  secrets.** Until this release the write guard did not read `apply_patch`, the file tool GPT models use in Copilot CLI
  and VS Code, so those writes were never checked. Rotate any real key your secret scanner finds.
- **Install PowerShell 7 wherever Copilot runs.** `.github/hooks/hooks.json` runs every hook with `pwsh`; without it
  Copilot refuses every tool call. `scripts/framework-doctor.ps1` (run it with `powershell.exe` on such a machine)
  reports the gap in its `Copilot surface` row.
- **If you copied `.claude/settings.windows.json` to `.claude/settings.local.json`, copy it over `.claude/settings.json`
  instead.** Claude Code runs the hooks of both files, so a copy in `settings.local.json` ran every hook twice.
- **Keep `target/`, `build/` and `.gradle/` in your `.gitignore`.** The rebootstrap baseline counts every untracked
  file Git does not ignore, so build output outside `.gitignore` shows up as a change on every `/rebootstrap`.
- Your `AGENTS.md` is never rewritten by an update. To pick up the newer `/bootstrap` analysis below, run
  `/rebootstrap full`; a plain `/rebootstrap` stops when only framework files changed.

### Java

These are new for Java in this release. None has been measured on a Java repository yet, and the upgrade procedure has
not been run end to end; check what they produce the first time you use them.

- **`/bootstrap` records Maven and Gradle commands only from what your build shows.** A committed `pom.xml` gives
  `test-compile` for the **build** row, and `test` for the **test** row when the build has test sources and declares
  JUnit, TestNG or `spring-boot-starter-test`; both run through a committed `./mvnw`, else `mvn`. Gradle gives
  `./gradlew testClasses` and `./gradlew test` only when the wrapper is committed, because otherwise the Gradle version
  that would run is unknown. A build root below the repository root keeps the command root-relative (`-f <path>/pom.xml`,
  or the wrapper with `-p <path>`). A reactor-wide `test` runs every module's tests, including any that need Docker or a
  database: if your team runs a narrower command, edit the recorded row.
- **`/bootstrap` reads more of a Spring application:** Spring MVC versus WebFlux controllers and `RouterFunction`
  routes, scheduled work (`@Scheduled`, Quartz jobs, Spring Batch), message listeners (`@KafkaListener`,
  `@RabbitListener`, `@JmsListener`), and OpenTelemetry or Micrometer tracing, metrics and log export.
- **`dependency-audit` can move Java to a newer major release**, straight to the target (the newest LTS unless you choose
  otherwise), keeping however your build already sets the release, with Dockerfile and CI JDK pins moved in the same
  commit. Spring Boot follows in a commit of its own, through the newest release of its current major first. Versions,
  dates and breaking changes come from the sources it names, never from memory.
- **Write guard:** an 8.3 short name such as `FOOSER~1.JAV` is checked as the `.java` file it opens. An unclosed
  `@Test(` or `@SuppressWarnings(` in a large file no longer slows the check. In `application*` and `bootstrap*`
  `.properties` and `.yml` files, every credential line is checked, so an earlier `${...}` placeholder no longer hides a
  later literal; a release-pipeline token (`#{X}#`, `__X__`, `$(X)`, `{{X}}`) counts as a placeholder; and key names
  in Turkish casing are matched.
- **Post-write build check:** when a nested module's reactor build cannot select it and the check retries the module on
  its own, both runs share the one time budget.
- `scripts/metrics.ps1` resolves a relative scope against your current folder, counts `TODO`, `HACK` and `FIXME`
  case-sensitively, and works in a folder whose name has `[` or `]`. `scripts/test-weakening-scan.ps1` also counts
  `*.test.ts`, `spec/` and `__tests__/` files as tests, and no longer treats a OneDrive folder as a link.

### Planning, review and tests

- **Before code, the agent writes down what "done" means.** For a non-trivial request its plan opens with `Done when:`:
  two to six observable criteria, then what is out of scope. A change that touches a `Known Hazard Areas` row, a
  security-sensitive surface, a data shape (schema, migration, event or message contract) or a contract other systems
  consume lays out `Option A:` and `Option B:` with their costs and a `Recommend:` line, and waits for your go-ahead. On a
  request with a material gap the agent first asks up to five tech-lead questions, each with the assumption it would
  otherwise make. Every assumption in a plan or `/design` spec names the evidence that verified it, or says it is
  unverified.
- **`/review` checks the change against the `Done when:` lines you approved**, from `specs/<slug>.md`, else the plan,
  else your request, and reports `Contract lines pinned: N of M` with the test that pins each line. The pull request
  template asks for those lines in place of "Did you run /design first?", and most non-trivial changes need no spec.
- **Tests are written at the level where the risk lives.** A substitute that cannot reproduce the failure, such as an
  in-memory database for a SQL bug, is no oracle; the database is mocked only when a test-owned instance reset per run
  won't do. Editing a snapshot or approved/golden file to make a test pass needs the same explicit flag as editing an
  assertion. `add-tests` sends data access whose risk lives in the engine to your existing integration boundary, or
  reports it as untested. `test-critic` no longer flags a per-run-reset test database or checked-in fixture files.
- **A question the agent asks you says what it is about**: which requirement, file or behaviour, what it found, and what
  each answer would change.
- **Plans name how the next instance keeps an easy-to-miss step** when a change adds an extension point or the third
  instance of something your repository repeats: a test over your own instances, otherwise an `AGENTS.md > Conventions`
  line, otherwise a project skill draft.
- **The always-loaded rules are about 15% smaller.** Reasons moved to `docs/REVIEW-GUIDE.md`, `docs/defaults.md` and
  `docs/enforcement-surfaces.md`; rule numbers did not change.
- **On Copilot CLI, `/review`'s pattern reviewers run on Haiku and four reviewers receive your `AGENTS.md`**
  (`include-custom-instructions: true`, Copilot CLI 1.0.86 and later). `/bootstrap`'s analysis workers run on Sonnet when
  your session runs another Claude model, read only their own pass, and your session rechecks the code behind its top
  findings before it asks you anything.

### `/bootstrap` and `/rebootstrap`

- **A shorter `AGENTS.md`.** The sections `/bootstrap` writes stay under about 6 KB and the whole file under 16 KB;
  `docs-sync-check` notes a file over 16,000 bytes.
- **Hazards and clarifying questions are asked one per question again**, as many per call as your host's question tool
  takes, with "skip the rest".
- **The rebootstrap baseline** leaves out the framework's update backup and untracked tool output at the repository root,
  no longer rests a convention on an empty file (it lists it on an `EMPTY` line and `/bootstrap` adds a `TECH_DEBT.md`
  item), and works under any locale, calendar and console code page.
- `/bootstrap` ends with what to do next: describe a task in plain words, run `/review` before a pull request, and read
  `docs/getting-started.md`.

### Security gate

- **A security finding always says where it is and what it is.** The verdict names the file and line of each finding.
  The row it adds to `SECURITY_FINDINGS.md` names the file and, when that is ambiguous, the symbol, route or type; its ID
  is `SF-` plus the next number after the highest anywhere in the register or `docs/security-archive.md`. The verdict
  ends with `Recorded:` and the IDs it wrote, or `none` and the reason. Only a detail that would itself disclose a
  tenant, customer, host, user, secret path or the like is redacted.
- **The per-prompt security reminder fires on more authentication changes** (an API key, 401 or 403, forbidden, access
  control, JWT, OAuth, OpenID or OIDC, SSO, SAML, HMAC, MFA, 2FA or two-factor), works the same on a Windows machine set
  to Turkish, and sends the agent to the `security-gate` skill rather than to the `security-auditor` agent on a raw diff.

### Write guard

- **The guard checks `apply_patch`** (GPT models in Copilot CLI and VS Code): each file in a patch is checked like an
  edit; a patch it cannot read, or one with more than 200 file sections, is blocked. **It also checks notebook cells**
  written with Claude Code's notebook tool.
- **The credential check no longer switches off because of the folder your checkout sits in.** A test or sample file's
  exemption is decided from the path inside your repository only, with `..` resolved first; a file outside the
  repository, or at a path the guard cannot read that way, is never exempt. A repository opened through a network path
  (`\\server\share\...`, `\\wsl.localhost\...`) keeps its test-file exemption.
- **The guard can no longer be stalled past the host's time limit by one large or adversarial file**, and reads what the
  agent sends as UTF-8 whatever the console's code page.
- **Credential names in Turkish casing** (`APİ_KEY`, `apı_key` and the like) are refused like `API_KEY`.
- **The `sk-` key rule no longer refuses ordinary kebab-case names** such as `risk-assessment-history-details`; OpenAI
  and Anthropic keys are still refused.

### Hooks

- **Build feedback after a write is bounded by your repository.** The post-write check looks for the Maven or Gradle
  build no higher than the repository root, reads the event as UTF-8, keeps its throttle in `.claude/.state` wherever
  the host starts it, and runs for `apply_patch` writes too. `ATL_POSTWRITE_BUDGET_SEC` takes whole seconds and a value
  above 80 counts as 80, because the host stops the hook at 90 seconds on Claude Code.
- **The hooks find your repository from their own location**, so the session preload, audit log and Boy Scout state work
  wherever PowerShell starts, also when the framework is installed in a subfolder of a larger repository.
- **Every hook entry in `.claude/settings.json`, `settings.windows.json` and `.github/hooks/hooks.json` sets
  `"cwd": "."`**, so a Copilot host that starts hooks in a subfolder no longer refuses every write.
- **After `/bootstrap`, each session names your recorded test command** and asks, for a bug fix, for a failing run on
  its own before the fix. Before `/bootstrap`, the preload lists up to eight test entry points your repository already
  tracks, so the agent runs your tests before it can say there are none.
- **A finished background task no longer re-injects the workflow rails.** Overdue security findings are reported under
  a non-Gregorian calendar, the prompt router lowercases the same way on a Turkish machine, and `.claude/ai-audit.log`
  no longer loses a line when two writes finish together.

### Installer, update and doctor

- **An update saves a file of yours before a new framework file replaces it**, under
  `.claude/framework-update-backup/`, which Git ignores as a whole. If you committed that folder after an earlier update,
  the update says so and never writes a copy onto a tracked file there.
- **An update keeps out of Git the files your own lines in `.claude/.gitignore` ignored**, and so does a first install.
- **An update stopped partway no longer claims the new version**, prints a re-run line that works, and exits 3. It
  refuses a stack change unless you pass `-AllowStackChange`; `-WhatIf` shows the Git refusal the real run would hit.
- **A very old install can be replaced cleanly with `-Reinstall`** from a clean Git tree (`-WhatIf` lists what it would
  delete).
- **The installer tells you when Git will not show a framework file it wrote** (`skip-worktree` or `assume-unchanged`),
  when Git still tracks `.claude/ai-audit.log`, and when a path would pass 260 characters on Windows PowerShell 5.1
  without long-path support. It works under OneDrive, with a trailing backslash on the target, and with
  `GIT_LITERAL_PATHSPECS` set. Usage errors exit 2.
- **`framework-doctor.ps1` exits 1 when a check is `MISSING`, 2 when one could not be examined, 0 otherwise**, and a new
  `Copilot hook liveness` row says whether Copilot itself has run your hooks here.
- **`template-checks` checks only the scripts `framework-ownership.json` lists**, so your own scripts under `scripts/`
  no longer fail it.

### Documentation

- **Two new guides:** `docs/getting-started.md` walks a developer from the install to a first reviewed fix, and
  `docs/reference.md` lists every command, reviewer, skill, hook, script and installed file. `docs/ARCHITECTURE.md` is
  now yours: a new install gets a short note there, and your existing copy is not changed.
- **`docs/enforcement-surfaces.md` covers VS Code's Copilot harness**, which runs the hooks in both
  `.github/hooks/hooks.json` and `.claude/settings.json`, and in VS Code 1.144.1 runs none of them in a folder VS Code
  trusts (microsoft/vscode#345931); the organization policies that can switch the framework's Copilot controls off; and
  what the write guard matches.
- The README is a shorter getting-started page, and `docs/upgrade-checklist.md` covers updating and removing the
  framework.

## 0.91.0 — 2026-10-01

- **First Java edition.** The AI Tech Lead rails — `AGENTS.md` and its `CLAUDE.md` import stub, the
  framework rules, commands, subagents, skills and PowerShell hooks — for Spring Boot repositories
  built with Maven or Gradle. It carries the behaviour of AI Tech Lead v0.91.0, re-targeted at Java.
- **`/bootstrap` selects the Java profile from build evidence only**: a `pom.xml`, `build.gradle` or
  `build.gradle.kts` within two project-container levels of the Git root. `settings.gradle[.kts]` and
  an aggregator POM only locate modules. Verification Commands are recorded from your CI, wrapper and
  build files; nothing is invented from the distribution's name.
- **Post-write build check.** After an agent writes a `.java` file, a `pom.xml`, a Gradle build script
  or `gradle/libs.versions.toml`, the hook compiles main and test sources offline, at most once a
  minute, inside a 45-second budget: Maven through the reactor root (`mvnw.cmd` when committed,
  `-pl <module> -am` for a nested module), Gradle through the build root (`gradlew.bat` when
  committed). Dependencies missing from the local cache are reported as not verified, never as a
  broken build.
- **Write-time guard for Java.** Blocks `@Disabled`, `@Ignore` and `@Test(enabled = false)`,
  tautological assertions, and analyzer silencing (`// NOSONAR`, `// NOPMD`, `CHECKSTYLE:OFF`,
  `@SuppressFBWarnings`, `@SuppressWarnings("all")` or a named rule). A narrow
  `@SuppressWarnings("unchecked")` stays allowed. Hardcoded credentials are also caught in unquoted
  Spring `application*.properties`/`.yml` values; `${...}` placeholders pass.
- **Skills:** `add-endpoint`, `add-entity`, `register-service`, `add-tests`, `perf`,
  `dependency-audit`, `enforce-architecture` (ArchUnit) and `enforce-standards`
  (`-Xlint:all -Werror` plus Checkstyle/PMD/SpotBugs), with `scripts/ci/ArchitectureTest.java.sample`,
  `quality-gates.pom.xml.sample` and `quality-gates.gradle.kts.sample`.
- **Not in this edition:** the warehouse-SQL profile and its skills, and a mixed Java + Angular
  distribution. For a front end in the same repository, add path-scoped rules in
  `.github/instructions/<stack>.instructions.md`.
