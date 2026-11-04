# Descriptive current-state codebase scorecard. Emits JSON to stdout. It is a snapshot, not a
# before/after measurement, and shows nothing about what caused a value to be what it is.
# Usage: pwsh -NoProfile -File scripts/metrics.ps1 [path ...]  (default: whole repo)
$ErrorActionPreference = 'SilentlyContinue'
# A relative scope is the caller's, so it resolves before the cd to the repository root; the whole repository is the default.
# Windows PowerShell 5.1 cannot start in a folder whose name has [ or ] and falls back to its own install folder; the process
# working directory still holds the real one.
$caller = (Get-Location).Path
if ($PSVersionTable.PSEdition -ne 'Core' -and $caller -eq $PSHOME -and [Environment]::CurrentDirectory -ne $PSHOME) { $caller = [Environment]::CurrentDirectory }
$root = (git -C $caller rev-parse --show-toplevel 2>$null); if (-not $root) { $root = $caller }
$scopeLabel = if ($args.Count -gt 0) { $args } else { @('.') }
$paths = @()
if ($args.Count -gt 0) {
    foreach ($arg in $args) {
        $full = if ([IO.Path]::IsPathRooted($arg)) { [string]$arg } else { Join-Path $caller $arg }
        if (-not (Test-Path -LiteralPath $full)) { [Console]::Error.WriteLine("metrics: path not found: $arg"); exit 2 }
        $paths += (Resolve-Path -LiteralPath $full).ProviderPath
    }
} else { $paths = @($root) }
Set-Location -LiteralPath $root

function Count([string]$rx, [switch]$CaseSensitive) {
    $files = Get-ChildItem -LiteralPath $paths -Recurse -File -ErrorAction SilentlyContinue |
        Where-Object { $_.Extension -eq '.java' } |
        Where-Object { $_.FullName -notmatch '[\\/](target|build|out|bin|\.gradle|node_modules|dist)[\\/]' }
    if (-not $files) { return 0 }
    ($files | Select-String -Pattern $rx -CaseSensitive:$CaseSensitive -ErrorAction SilentlyContinue | Measure-Object).Count
}

$m = [ordered]@{
    concatenated_logging               = (Count '\b(log|logger)\.(trace|debug|info|warn|error)\(\s*("[^"]*"\s*\+|String\.format\()')
    analyzer_suppressions              = (Count '//\s*(NOSONAR|NOPMD)|CHECKSTYLE[:.]OFF|@SuppressFBWarnings|@SuppressWarnings\(\s*\{?\s*"(all|PMD|checkstyle|java:S)')
    system_out_println                 = (Count 'System\.(out|err)\.print|\.printStackTrace\(\)')
    todo_hack_fixme                    = (Count '(TODO|HACK|FIXME)' -CaseSensitive)
    not_implemented_throws             = (Count 'throw\s+new\s+UnsupportedOperationException')
    concrete_service_instantiation_dip = (Count 'new\s+[A-Za-z0-9_]+(Service|Repository|Handler|Manager)\(')
    field_injection                    = (Count '@Autowired\s+(private|protected|public)\s')
    weak_crypto_md5_sha1               = (Count '"(MD5|SHA-?1)"')
    concatenated_sql                   = (Count '(createQuery|createNativeQuery|executeQuery|executeUpdate|prepareStatement|query|queryForObject|queryForList|update)\(\s*"[^"]*"\s*\+')
    eager_fetch                        = (Count 'FetchType\.EAGER')
    money_double_float                 = (Count '\b(double|float|Double|Float)\s+[A-Za-z_]*(Amount|Balance|Price|Rate|Fee|Notional)')
    broad_catch                        = (Count 'catch\s*\(\s*(final\s+)?(Exception|Throwable|RuntimeException)\s+\w+\s*\)')
    test_annotations                   = (Count '@(Test|ParameterizedTest|RepeatedTest|TestFactory)\b')
    tests_skipped                      = (Count '@(Disabled|Ignore)\b|@Test\s*\([^)]*enabled\s*=\s*false')
    tautological_assert                = (Count 'assert(True\(\s*true|False\(\s*false)\s*[),]|assertThat\(\s*(true|false)\s*\)\.is(True|False)\(\)')
}

# --- Readiness signals: capability disclosure, NOT a gate ---
$ciPresent = (Test-Path 'bitbucket-pipelines.yml') -or (Test-Path 'bitbucket-pipelines.yaml') -or (Test-Path '.github/workflows') -or (Test-Path 'azure-pipelines.yml') -or (Test-Path 'bamboo-specs') -or (Test-Path 'Jenkinsfile')
$covPct = $null
# JaCoCo XML: Maven target/site/jacoco/jacoco.xml, Gradle build/reports/jacoco/**/*.xml. The
# report-level LINE counter is the whole-report line coverage.
$covFile = Get-ChildItem -LiteralPath . -Recurse -File -ErrorAction SilentlyContinue |
    Where-Object { $_.Name -eq 'jacoco.xml' -or $_.Name -eq 'jacocoTestReport.xml' } |
    Where-Object { $_.FullName -notmatch '[\\/]node_modules[\\/]' } | Sort-Object LastWriteTime -Descending | Select-Object -First 1
if ($covFile) {
    try {
        $settings = New-Object System.Xml.XmlReaderSettings
        $settings.DtdProcessing = [System.Xml.DtdProcessing]::Ignore
        $settings.XmlResolver = $null
        $reader = [System.Xml.XmlReader]::Create($covFile.FullName, $settings)
        try { $xml = New-Object System.Xml.XmlDocument; $xml.Load($reader) } finally { $reader.Close() }
        $line = @($xml.report.counter | Where-Object { $_.type -eq 'LINE' }) | Select-Object -First 1
        if ($line) {
            $covered = [double]$line.covered; $missed = [double]$line.missed
            if (($covered + $missed) -gt 0) { $covPct = [math]::Round($covered * 100 / ($covered + $missed), 1) }
        }
    } catch {}
}
if ($null -eq $covPct) {
    $covFile = Get-ChildItem -LiteralPath . -Recurse -File -Filter '*cobertura*.xml' -ErrorAction SilentlyContinue |
        Where-Object { $_.FullName -notmatch '[\\/]node_modules[\\/]' } | Sort-Object LastWriteTime -Descending | Select-Object -First 1
    if ($covFile) { try { $xml = [xml](Get-Content -LiteralPath $covFile.FullName -Raw); $lr = $xml.coverage.'line-rate'; if ($lr) { $covPct = [math]::Round([double]$lr * 100, 1) } } catch {} }
}
$buildFiles = Get-ChildItem -LiteralPath . -Recurse -File -ErrorAction SilentlyContinue |
    Where-Object { $_.Name -eq 'pom.xml' -or $_.Name -like '*.gradle' -or $_.Name -like '*.gradle.kts' } |
    Where-Object { $_.FullName -notmatch '[\\/](target|build|\.gradle|node_modules)[\\/]' }
$nullness = [bool]($buildFiles | Select-String -Pattern 'nullaway|checkerframework|jspecify' -ErrorAction SilentlyContinue | Select-Object -First 1)
$warnErr  = [bool]($buildFiles | Select-String -Pattern '-Werror|<failOnWarning>\s*true|failOnWarning\s*=\s*true|allWarningsAsErrors' -ErrorAction SilentlyContinue | Select-Object -First 1)
$r = [ordered]@{
    ci_present         = $ciPresent
    coverage_pct       = $covPct
    nullness_checked   = $nullness
    warnings_as_errors = $warnErr
    has_tests          = ($m.test_annotations -gt 0)
}
[pscustomobject]@{ stack = 'java'; scope = ($scopeLabel -join ' '); metrics = $m; readiness = $r } | ConvertTo-Json -Depth 4