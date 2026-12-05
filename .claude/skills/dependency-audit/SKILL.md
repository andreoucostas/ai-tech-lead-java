---
name: dependency-audit
description: >
  Use when the user wants to find vulnerable, deprecated, or outdated Maven or Gradle dependencies,
  set up automated dependency scanning, or move Java (and Spring Boot) to a newer major version.
  Covers the evidenced scan, register triage, and Dependabot (GitHub) or Renovate (host-agnostic,
  works with Bitbucket Data Center).
  USE FOR: pre-release dependency audits, a CVE advisory, ongoing automated updates, upgrading the
  JDK/Java release (with Spring Boot, where evidenced) to a newer major.
  DO NOT USE FOR: adding a new dependency for a feature (just add it).
---

# Dependency audit, automated scanning, and major upgrades

**Applicability gate:** first confirm a committed `pom.xml`, `build.gradle`, or `build.gradle.kts`
that declares dependencies. A `settings.gradle[.kts]` or an aggregator POM alone is only a module
locator and is not Maven/Gradle dependency evidence. If none exists, report this skill as not
applicable; the Java delivery profile alone is not package evidence, and Maven or Gradle dependency
tooling must not be added merely because this distribution was selected.

## 1. Scan now

Derive each vulnerability, deprecated-dependency, and outdated-dependency command from `AGENTS.md >
Conventions > Verification Commands`, committed CI, scripts, manifests, and configuration. Record
the exact command and its evidence path before running it. A repository-evidenced form wins. When
none is evidenced and the gate above passed, these read-only scans need no recorded row, with the
`pom.xml` as evidence, run at its build root through the wrapper committed there (`./mvnw`) else
`mvn`, adding `-f <path>/pom.xml` when that root is not the repository root:
`versions:display-dependency-updates` for outdated dependencies, and `dependency:tree` to trace
which dependency pulls in a vulnerable transitive; on Gradle, only `dependencies` through the
committed wrapper (`./gradlew dependencies`). Neither build tool has a built-in vulnerability or
deprecation scan, and Gradle has none for outdated dependencies without a plugin the build applies.
Report any scan that cannot run as **not available**; do not infer a build, test or install goal or
task, any other plugin, or any command that writes. Only as examples of what such evidence might
name (never defaults): OWASP Dependency-Check (`dependency-check:check` / `dependencyCheckAnalyze`)
for vulnerabilities and the Gradle Versions plugin's `dependencyUpdates` for outdated dependencies.

Read the output. For each **vulnerable** or **deprecated** dependency, note the `groupId:artifactId`, current version, the advisory severity, and the first fixed version.

## 2. Triage

- **Vulnerable (transitive or direct)**: this is a security finding. Append a row to `SECURITY_FINDINGS.md` (Critical → today + 7 days, High → today + 30 days, per the register's SLA). Prefer bumping the direct dependency or managing BOM that pulls in the vulnerable transitive; only add an explicit version pin (a `<dependencyManagement>` entry or Gradle constraint) as a last resort.
- **Deprecated**: add to `TECH_DEBT.md` (Category: Dependencies) with the recommended replacement.
- **Outdated (no advisory)**: only flag majors or security-relevant minors. Do not churn the lockfile for cosmetic bumps (Leanness — no busywork).

Before recommending the bump, run the exact dependency, build, and test commands evidenced by
`AGENTS.md > Conventions > Verification Commands`, committed CI, scripts, manifests, and
configuration. Report unavailable categories; do not infer a command yourself. A recorded Verification Commands row, even one recorded from a build file, is evidence and may be run.

## 3. Automate (pick one, once per repo)

- **GitHub-hosted**: add `.github/dependabot.yml` with a `maven` or `gradle` ecosystem entry (whichever the evidenced build uses; weekly, grouped minor/patch) for the evidenced build root.
- **Bitbucket Data Center / non-GitHub**: Dependabot is **GitHub-only**. Use **Renovate** (self-hostable, runs in Bitbucket Pipelines / Bamboo / Jenkins) with a `renovate.json`, **or** add a CI step that runs an exact repository-evidenced audit command and fails on the documented threshold. If none is evidenced, report audit automation as **not available**; do not invent one.

Recommend exactly one mechanism; do not configure both.

## 4. Upgrade Java to a newer major

Move the Java release straight to the target major, the newest LTS unless the developer chooses
otherwise; an intermediate non-LTS release only adds a second upgrade. The upgrade ends on a green
tree committed on its own, with no refactoring or feature work mixed in. When a source named below
cannot be opened, say so and ask the developer; never list versions, dates, or breaking changes
from memory. Spring Boot, where evidenced, is a separate step on its own line (step 5).

1. **Inventory from files.** Read every place the Java release is set: `maven.compiler.release` (or
   `maven.compiler.source`/`target`), a `<release>` in `maven-compiler-plugin` configuration, the
   Spring Boot parent's `<java.version>`, a Gradle `java { toolchain { languageVersion } }`,
   `sourceCompatibility`/`targetCompatibility`, and a Kotlin `jvmToolchain`; also
   `.mvn/wrapper/maven-wrapper.properties` and `gradle/wrapper/gradle-wrapper.properties` (the
   Maven and Gradle versions), a committed `toolchains.xml`, `.java-version`, `.sdkmanrc` or
   `.tool-versions`, Dockerfile base images, and JDK pins in committed CI (for example
   `actions/setup-java`'s `java-version`). Report the current and target majors with evidence paths
   and the support dates of the JDK distribution the repository uses (its Dockerfile or CI names it),
   for example <https://adoptium.net/support/> or
   <https://www.oracle.com/java/technologies/java-se-support-roadmap.html>.
2. **Blockers before edits.** Run the evidenced build and test commands for a green baseline. If no
   build or test command is evidenced, say so and ask the developer for one before editing.
   Confirm from each project's release notes that the build tool and the plugins and libraries that
   read or rewrite bytecode support the target (the Gradle version on Gradle's Java compatibility
   page; the compiler, Surefire/Failsafe and JaCoCo plugins; Lombok, Mockito/Byte Buddy, Error
   Prone, SpotBugs). Ask the developer to confirm the target JDK is installed wherever the recorded
   commands run (on `JAVA_HOME`, `PATH`, or a toolchain the build resolves); edit nothing until they
   do. Name the other installs as developer actions: the JDK on other machines and build agents,
   and the runtime or base image on servers. Stop and report a red baseline or an unsupported
   plugin or library; install nothing yourself.
3. **Read the breaking changes** of every Java release after the current one up to the target, in
   order, from that release's migration guide
   (`https://docs.oracle.com/en/java/javase/<major>/migrate/`) and release notes. List only the
   entries that match code or configuration in this repository (removed APIs and tools, encapsulated
   JDK internals, changed defaults).
4. **Move to the target.** Change the Java release where the repository already sets it, keeping
   its mechanism: one property, toolchain, or plugin setting, not a second one beside it. A library
   other teams consume keeps a lower `release` when its consumers still run an older Java; raise
   only the JDK that builds it. Move the Maven or Gradle wrapper and a plugin only as far as the
   target requires. Move committed runtime pins in the same change: Dockerfile base-image tags and
   JDK versions in CI YAML. Fix the matched breaking changes.
5. **Spring Boot, where evidenced and the developer asks for it.** Upgrade it in its own commit,
   after the Java release when the target Spring Boot requires the newer Java (its system
   requirements page says so). First move to the newest release of the current major, green and
   committed, then to the target major, reading the migration guide of each major crossed (the
   Spring Boot wiki on GitHub) and listing only the entries that match this repository. The
   Spring Boot BOM moves with it; a dependency it manages takes the BOM's version, and an explicit
   override is kept only where the repository records why.
6. **Treat new warnings as findings.** A newer javac can add `-Xlint` categories and deprecations
   for removal, and newer analysers new rules. Fix them, triaging vulnerabilities as in the Triage
   section. The only permitted deferrals follow `enforce-standards` step 5's brownfield ratchet:
   scope `-Werror`/`failOnWarning` to the modules that are clean, or exclude one `-Xlint` category
   or one analyser rule by name, each recorded in `TECH_DEBT.md` (Category: Standards) and raised
   again later, never a permanent suppression. Never drop `-Werror` or `failOnWarning` wholesale,
   add a blanket `@SuppressWarnings`, or set a static-analysis plugin to ignore failures to go green.
7. **Verify and commit.** Run the evidenced build and test commands. Where Flyway or Liquibase
   migrations are evidenced, use only an evidenced non-mutating check and review any schema change
   before it is applied. Commit the upgrade on its own.
8. **Close out.** Update statements of the old version in `AGENTS.md`,
   `FRAMEWORK-CONTEXT.md > Detected Framework Packages` and docs, except the
   `framework-owned/overwritten` paths in `framework-ownership.json`, and list what the developer
   still has to do (the JDK on build agents and other machines, the runtime or base image on
   servers, deployment). Use `create-adr` only for a lasting choice the upgrade forced, such as
   holding a library on an older release or keeping a lower `release` for consumers.
