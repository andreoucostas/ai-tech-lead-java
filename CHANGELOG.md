# AI Tech Lead (Java) — Changelog

> Release notes for the Java distribution, written for the teams who install it: what changed in
> **your** repo, and what (if anything) you need to do.
> Architecture decisions you record live in `docs/architecture-decisions.md`.

## 1.0.2 — Unreleased

This release closes gaps in the write guard's credential and suppression checks that were found by testing the Java
edition's guard; none of them is new in 1.0.1.

### What you must do

- **If your Spring configuration keeps local development credentials as placeholder defaults**
  (`spring.datasource.password=${DB_PASSWORD:postgres}`), an agent's write to that file is now blocked. Move those
  defaults into `application-development.yml` (or `.properties`), which the check does not read, or set them in your
  environment, and leave the placeholder without a default (`${DB_PASSWORD}`).
- Otherwise nothing. If the guard blocks a write that holds a credential, move the value to an environment variable or a
  vault and reference it through a `${...}` placeholder. What the guard still leaves to your CI secret scanning is listed
  in `docs/enforcement-surfaces.md` ("Left to CI secret scanning").

### Write guard

- **Hardcoded database credentials in Java code are blocked.** In a `.java` file the guard now blocks a password in a
  JDBC URL (`"jdbc:postgresql://db/app?user=app&password=..."`, `"jdbc:mysql://app:...@db/app"`, Oracle's
  `jdbc:oracle:thin:app/...@...`), a literal passed to a credential setter (`ds.setPassword("...")`,
  `setKeyStorePassword`, `setClientSecret`), and a literal password passed to `DriverManager.getConnection(url, "app",
  "...")`. A JDBC URL password in Spring configuration (`spring.datasource.url=jdbc:...?password=...`) is blocked too.
  A placeholder, a variable, a format specifier such as `%s` or `{%s}`, a SpEL expression, an empty password and one
  that repeats the user name still pass, and so do a setter given a prompt (`"Enter password"`), a mask word
  (`"PROTECTED"`), a property key or the JDK's default `changeit`, and other APIs' `getConnection` methods. In a survey
  of 1,005 real Java files from public repositories that use JDBC or a credential setter, every file it newly blocks
  holds a literal credential.
- **The Spring configuration check reads values as Spring does.** In `application*` and `bootstrap*` `.properties`,
  `.yml` and `.yaml` files it now also blocks a literal that holds `#` or a quote, a `${DB_PASSWORD:...}` placeholder
  whose default is a literal (`${DB_PASSWORD:postgres}`, `${JWT_SECRET:some-dev-secret}`), a Google app password written
  in four groups (`spring.mail.password=abcd efgh ijkl mnop`), a key ending in `secret-key`
  (`spring.cloud.aws.credentials.secret-key`), a `.properties` line whose key and value are separated by blanks, and a
  YAML list item (`- password: ...`). A placeholder word such as `example` now excuses only a value that holds it, not a
  key that does (`partner.example-api.password=...`). A SpEL value (`#{...}`), a lookup such as `${env:DB_PASSWORD}`
  or `${sm://db-password}` and a `.properties` line that continues the one before it still pass.
- **Encrypted, build-filtered and placeholder Spring values are no longer blocked.** A jasypt `ENC(...)` value, a Spring
  Cloud Config `{cipher}...` value and a Maven-filtered `@db.password@` value pass, quoted or not, and so do placeholder
  words such as `yoursecret`, `change_me` and `[REDACTED]`. In a survey of 1,057 real Spring configuration files from
  public repositories, every one the guard blocked before and now lets through holds only such values.
- **`NOSONAR` is blocked wherever Sonar honours it.** Sonar reads `NOSONAR` anywhere in a comment, so the guard now
  blocks a write that adds `// reviewed, NOSONAR` or `/* NOSONAR */`, not only `// NOSONAR`. One you keep unchanged
  still passes, and so does a `NOSONAR` in a URL string (`"https://docs.example.com/rules#NOSONAR"`).
- **Still not seen:** an edit that replaces only a Spring value, with its key outside the edit, and the other forms the
  "Left to CI secret scanning" list in `docs/enforcement-surfaces.md` names.

## 1.0.1 — 2026-12-05

This release brings the Java edition up to AI Tech Lead 1.0.1: everything the framework changed in 0.98.5, 0.98.6,
0.99.0, 0.99.1, 0.99.2, 1.0.0 and 1.0.1, re-targeted at Java, plus two fixes from the framework's next release that
matter more to Java installs (a table-format `TECH_DEBT.md`, and kept files that still name `CLAUDE.md`). Where a note
below cites a measurement, it was made on the framework's .NET edition, whose hooks, rules and installer this edition
shares; nothing here was re-measured on a Java repository unless it says so.

### What you must do

- **Install PowerShell 7 on every developer machine and CI agent that runs the framework.** Windows PowerShell 5.1 is no
  longer supported (`winget install --id Microsoft.PowerShell`, then open a new terminal so `pwsh` is on `PATH`). Without
  it, on Claude Code the write guard refuses every `Write`, `Edit` and `NotebookEdit`, and Copilot already refused every
  tool call; the installer run with `powershell.exe` stops with one line and changes nothing (exit 4), so run it with
  `pwsh`. A CI job that runs `docs-sync-check` with `shell: powershell` must run it with `pwsh`.
- **`CLAUDE.md` is no longer part of the framework: `AGENTS.md` is your one instruction file.** Claude Code now reads it,
  and the framework rules, through `.claude/rules/framework.md`, two import lines the framework owns (do not edit it).
  Check `claude --version`: Claude Code 2.1.332 or newer is required, or it may load neither. Read the update's `NOTICE:`
  lines about `CLAUDE.md`. If the update removed it, commit the removal. If it kept it, your team wrote something in it:
  the update changed none of your lines; move what you keep into `AGENTS.md` and delete `CLAUDE.md`
  (`docs/upgrade-checklist.md`, "A CLAUDE.md your team edited"). Any tool of yours that reads `CLAUDE.md` should read
  `AGENTS.md`. If an update prints a `MIGRATION:` line saying a file names `CLAUDE.md` (an edited
  `docs/ARCHITECTURE.md` from 0.91.0 names it about ten times), replace each mention with `AGENTS.md` or remove it.
- **If your team uses VS Code's Copilot harness, get everyone onto VS Code 1.146.0 or newer.** On 1.144.1 none of the
  framework's hooks ran in a folder VS Code trusts, so the write guard was off.
- **Copy nothing into the `AGENTS.md` header by hand**: the update keeps `version` and `applied` in step. Only when a
  `NOTICE:` says the header is not in the shipped shape, copy them from `.claude/framework-version.json`.
- Read every `MIGRATION:`, `NOTICE:` and `CANT-VERIFY:` line the update prints; each one that asks for an edit names the
  file and what to do. If a pipeline runs `/review` with `claude -p`, read its result the way `docs/ci-integration.md`
  now describes.

### Java

None of these has been measured on a Java repository; check what they produce the first time you use them.

- **No application start-up test yet.** The framework's .NET edition now offers, during `/bootstrap`, one test that
  starts the web host and requests an endpoint. The Java edition does not offer one in this release: a Spring Boot
  project generated by Spring Initializr already has a `@SpringBootTest` `contextLoads()` test, and a filtered Maven run
  can pass while running no test, which would record a start-up test that never ran. Your own `@SpringBootTest` tests
  count as tests of your application, as before.
- **The write guard no longer refuses an edit that only keeps a suppression or skipped test already in a `.java`
  file.** An edit, patch or whole-file write that carried an existing `// NOSONAR`, `// NOPMD`, `CHECKSTYLE:OFF`,
  `@SuppressFBWarnings`, `@SuppressWarnings("all")` (or a named PMD, Checkstyle or Sonar rule), `@Disabled`, `@Ignore`
  or `@Test(enabled = false)` through unchanged was refused as adding one. The guard now compares each with the text the
  write replaces, or the file on disk, and lets an unchanged one through. It still blocks one that is new or changed (a
  different rule list or reason) and a write that keeps a `CHECKSTYLE:OFF` but drops the `CHECKSTYLE:ON` closing it.
  Tautological assertions (`assertTrue(true)`, `assertThat(true).isTrue()`) are judged by the new text alone, as before.
  `docs/enforcement-surfaces.md` lists what still passes. One case is still blocked as before this release: an edit within
  8 lines below a string holding `/*` (a Spring path such as `"/actuator/**"`), which the guard reads as an open comment.
  Checked by the guard's test cases, ported to Java.
- **`dependency-audit` runs the read-only Maven or Gradle reports when your repository records no audit command.** With a
  `pom.xml` it runs `versions:display-dependency-updates` (outdated dependencies) and `dependency:tree` at the build root,
  through the committed `./mvnw`, else `mvn`; on Gradle, `./gradlew dependencies`. The first run downloads the Versions
  plugin into your local Maven repository; nothing in your repository changes. Neither build tool has a built-in
  vulnerability or deprecation scan, and Gradle has no outdated-dependency report without a plugin, so those are reported
  as **not available** unless your repository already runs one (OWASP Dependency-Check, the Gradle Versions plugin).
  Before, the skill ran only a command your repository evidenced.
- **An update from 0.91.0 or 0.98.4 recognises the Java edition's own old text.** An unedited `TECH_DEBT.md` (the table
  format both earlier Java releases created) or 0.91.0 `docs/ARCHITECTURE.md` gets this release's text; the 0.91.0
  `Common Tasks` lines for the retired `add-endpoint`, `add-entity` and `register-service` skills are removed once the
  skill is gone; the 0.91.0 `dependency-audit` line gets this release's wording; and an update no longer reports the
  framework's own hook entries in `.claude/settings.json` as edited when they are exactly as a Java release shipped them.
  Checked by simulated updates from both earlier Java releases; no team's repository was examined.
- **Not in this edition, unchanged:** warehouse skills (so this release's warehouse-map changes do not apply), and a
  mixed Java + Angular distribution.

### Planning and review

- **A request ending in "go ahead" no longer skips the plan.** The agent posts the plan, with its options where the
  change has them, and waits; it may skip the plan only for a change it can name as one line, and says which line. When
  it names an alternative it lays out `Option A:` and `Option B:`, each with its cost, then `Recommend:`. A plan's go-ahead
  is a question with `Go ahead` and `Go ahead, with review` (on Copilot, typed in the reply); the review runs only when you
  pick it. A design choice you made is recorded in the commit message and pull-request description as one
  `Design choice: ... over ..., because ...` line.
- **More requests get the plan-first reminder, fewer get the wrong one.** A request opening with change, update, make,
  remove, migrate, replace, upgrade and similar verbs now gets it; a polite question such as "Would you add a retry to the
  HTTP client?" gets it again; a bare approval or a plain question no longer loads the feature gate. "Implement the design
  the team agreed" is a build request, not a design request, and "Should we use an outbox or direct publish?" is a design
  request without the old trigger phrases.
- **`/review`:** duplicate findings on the same `file:line` merge into one row; severities read `blocker`, `should-fix`
  or `note`; the verdict names any reviewer that did not return; an open critical or high row in `SECURITY_FINDINGS.md` on
  code the change adds or edits is a blocker. Reviewers no longer load your full instruction chain (about 9,200 tokens
  less each), and on Claude Code they return in the same turn, so a one-shot `claude -p` review ends on the whole report.
  Copilot's six review agents now declare their tools (read, search, run commands) and no longer get an edit tool.
- **The security reviewer rates a new or changed state-changing endpoint with no login or permission check as high at
  least**, every time, and says what evidence of an outside control (such as a gateway) would lower it.
- **New `/address-comments` command** (and Copilot skill): reads every open review comment on a pull request, checks each
  claim against the code, proposes Fix, Decline with evidence, Defer or Ask, makes only the fixes, and reports one line
  per comment with a reply you can post. It does not post, resolve threads or push unless you ask.

### `/bootstrap`, `/adopt` and `/rebootstrap`

- **A project skill they write for an operation your code repeats is a working skill**, not a draft, with its line added
  to `AGENTS.md > Common Tasks` in the same run; to drop one, ask the agent to remove it (it records the removal in
  `LEARNINGS.md` so no later run writes it again). Draft skills you already have are left alone; the next `/rebootstrap`
  offers once to finish them.
- **Their questions are in plain words**, each answer spelled out with what it does; a risky-area question names the
  file and lines, what could go wrong and what the agent saw. The list they print for your pull request gives every open
  decision one entry, never cut short.
- **A committed credential** gets a hazard row naming only its folder and the kind of credential (the file, line and
  value are told to you in chat), and the pull-request checklist opens by asking whether it has been revoked or rotated.
- `/adopt --headless` has been run unattended on Copilot CLI; on Claude Code it needs an interactive run or a disposable,
  isolated clone with permissions bypassed (`adopt.md` says how). `/bootstrap` can be started from VS Code's Copilot
  Agent chat.

### Tests and debt

- **A change that fully resolves a `TECH_DEBT.md` item deletes it in the same change**, and names it. If your register is
  the table both earlier Java releases created (IDs such as `TD-01`), the agent now works in that table: it deletes a
  resolved item's row and adds a new item as a row with the next unused ID. A new install's `TECH_DEBT.md` uses
  `## DEBT-NNN` blocks; an update leaves your register's format as it is.
- `/feature` reads `TECH_DEBT.md` itself for entries on the files you are changing; the `perf` skill adds a finding as a
  `## DEBT-NNN` block. On Copilot, the `/test` skill asks for the few tests that matter, as the command always did.
- `/design` can list the current behaviour a replacement must keep (a new optional section of the spec template), and a
  wiki entry can name who can confirm a run-time fact (`owner:`); `docs-sync-check` validates that line.

### Write guard

- **An agent can no longer switch the guard off with its file tools.** It refuses a write, edit, move or deletion of the
  hook scripts in `.claude/hooks/` and of `.github/hooks/hooks.json`, a settings change that drops or changes the guard's
  own entry or sets `"disableAllHooks": true`, and a settings edit that would leave `permissions`, `env`, `model` or
  `disableAllHooks` with a value of the wrong type (which makes Claude Code ignore the whole file). Change those by hand
  and review them in a pull request.
- **On Claude Code a guard that cannot start refuses the write** (missing `pwsh`, a missing or timed-out script), and the
  hooks keep running after the agent changes directory.
- **It reads more of what a write carries:** VS Code agent mode's insert-edit, notebook-edit and multi-replace tools and
  Claude Code's `MultiEdit`, item by item; and it refuses a call it cannot fully read (a repeated key, a patch header
  behind a byte-order mark, a second `*** Move to:`) instead of letting it through.
- **More hardcoded-password shapes are refused:** a connection string with two or more `;`-separated pairs or a
  `Password=` piece of a longer string, a URL with a password (`"amqp://svc:…@host"`), a password in a field initializer or
  assigned as a Java text block (`password = """…"""`), and a password joined after a variable. Most JDBC URL forms
  (`?password=…`, `jdbc:mysql://svc:…@db`) and a password passed to `setPassword(…)` or `getConnection(…)` are not
  matched; `docs/enforcement-surfaces.md` lists them, so keep CI secret scanning on. A mask (`****`, `xxxx`, `redacted`), a
  placeholder and a published default such as `guest:guest@` stay allowed. `docs/enforcement-surfaces.md` lists the
  forms the guard leaves to your CI secret scanning.
- **Your team can list files whose text only looks like a secret** in `.claude/guard-allowlist.txt` (a translation file,
  a label map, a vault reference); the guard skips the credential checks there but still blocks suppressions and skipped
  tests. The agent cannot edit that file. A folder or file whose name ends in `e2e` is treated like `tests`, and an 8.3
  short name no longer exempts a file as if it were a test file.

### Installer, update and doctor

- **An update keeps your own settings and hook entries.** Top-level keys of yours (`permissions`, `model`, `statusLine`),
  `env` variables the release does not set, and hook entries whose command no framework release registered are carried
  into the refreshed `.claude/settings.json`, each named in a `NOTICE`. A change to the framework's own entries is
  replaced and named. An unmodified `.claude/settings.windows.json` is deleted.
- **An update refreshes the starter text it can prove is unedited.** A seeded file (`TECH_DEBT.md`,
  `SECURITY_FINDINGS.md`, `LEARNINGS.md`, `FRAMEWORK-CONTEXT.md`, `docs/ARCHITECTURE.md`,
  `docs/architecture-decisions.md`, `docs/wiki/INDEX.md`, `.claude/guard-allowlist.txt`) that is exactly a text an earlier
  release shipped gets this release's text; in a file you edited only old template lines are reworded; an old rule an
  earlier `/bootstrap` copied word for word from `docs/defaults.md` into `AGENTS.md > Conventions` gets this release's
  line; the `Common Tasks` line of a retired skill goes once its skill file is gone; empty folders that retired files
  left behind are removed. A `NOTICE:` names each change and the commit that holds the original.
- **An update copies nothing your last commit already holds**; the `NOTICE` names the commit and the `git show` command
  that prints your version. Its plan lists a file that already holds the release's text as `PLAN unchanged`. The
  `source:` line says when your clone of this repository is not at a release tag. A brownfield install stops (exit 4)
  when Git tracks a file of yours at a path the framework owns outside its agent folders; rename it, or re-run with
  `-AllowMoveAside`. A deleted `.github/workflows/docs-sync-check.yml` stays deleted.
- **The doctor:** fails while `disableAllHooks` is set; no longer reads a status line or a Bash hook of your own as a
  retired hook; reports leftover Claude instruction files as pending; ends with a `Report line:` to paste into any report
  about the framework; with `-HostVersions`, adds a pending row when Claude Code is older than 2.1.332.

### Hooks and documentation

- On Claude Code, the end-of-turn Boy Scout note is a warning to you and costs no extra model turn. On Copilot, the
  workflow rules now reach a session's first prompt.
- `docs/enforcement-surfaces.md` has a "Supported hosts" table (Claude Code 2.1.332, Copilot CLI 1.0.72, VS Code 1.146.0
  in its Copilot harness), says VS Code's Local harness is deprecated, and how often agents write files through the shell,
  where the hooks do not look (measured on the .NET edition). `docs/ci-integration.md` lists the files that describe your
  repository for a team's own AI reviewer. `docs/reference.md` says what every 1.x release keeps, including the update
  path from 0.91.0, the first Java edition release. `docs/upgrade-checklist.md` lists the steps to remove the framework
  by hand and what installer exits 2, 3 and 4 mean.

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
