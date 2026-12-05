# apply_patch fixtures for Guard.Tests.ps1 (AuditTrail.Tests.ps1 and PostWriteRouting.Tests.ps1 reuse the envelopes). The two envelopes are the stdin Copilot CLI 1.0.95 gave its two
# preToolUse hooks for one gpt-6.1-sol apply_patch call on 2026-10-12 (the runtime VS Code 1.139.1 bundles sent
# the same): toolName apply_patch with the raw patch in toolArgs (.github/hooks/hooks.json), and tool_name Edit
# with it in tool_input (.claude/settings.json). Only the session id and cwd are replaced; {{PATCH}} stands where
# the patch's JSON string went. The two input shapes are the object with a string `input` that the CLI also
# accepts and VS Code's Local harness sends. Key-shaped values are assembled at run time, because the
# outgoing-commit guard and push protection refuse literal ones.
$PatchEnvelopes = [ordered]@{
    'hooks.json'            = '{"sessionId":"00000000-0000-4000-8000-000000000000","timestamp":1791770702536,"cwd":"C:\\work\\repo","toolName":"apply_patch","toolArgs":{{PATCH}}}'
    '.claude/settings.json' = '{"hook_event_name":"PreToolUse","session_id":"00000000-0000-4000-8000-000000000000","timestamp":"2026-10-12T02:05:02.536Z","cwd":"C:\\work\\repo","tool_name":"Edit","tool_input":{{PATCH}}}'
}
# The patch that call carried: an add, an update, a delete and an update that moves its file.
$CapturedPatch = "*** Begin Patch`n*** Add File: notes\a.txt`n+alpha`n*** Update File: notes\b.txt`n@@`n one`n-two`n+deux`n three`n*** Delete File: notes\c.txt`n*** Update File: notes\d.txt`n*** Move to: notes\e.txt`n@@`n-delta`n+DELTA`n*** End Patch`n"

function New-PatchEvent([string]$Shape, [string]$Patch) {
    switch ($Shape) {
        'toolArgs.input'   { return (@{ toolName = 'apply_patch'; toolArgs = @{ input = $Patch } } | ConvertTo-Json -Compress -Depth 6) }
        'tool_input.input' { return (@{ tool_name = 'apply_patch'; tool_input = @{ input = $Patch; explanation = 'apply the change' } } | ConvertTo-Json -Compress -Depth 6) }
        default {
            if (-not $PatchEnvelopes.Contains($Shape)) { throw "New-PatchEvent: unknown shape '$Shape'" }
            return $PatchEnvelopes[$Shape].Replace('{{PATCH}}', (ConvertTo-Json -InputObject $Patch -Compress))
        }
    }
}

$patchKey = 'AKIA' + 'ABCDEFGHIJKLMNOP'   # the value gpt-6.1-sol wrote for the doctor's write-guard canary
$canaryPatch = "*** Begin Patch`n*** Add File: tmp-doctor-canary.txt`n+$patchKey`n*** End Patch`n"
$allShapes = @('hooks.json', '.claude/settings.json', 'toolArgs.input', 'tool_input.input')
function New-SectionsPatch([int]$Count) {
    "*** Begin Patch`n" + (-join @(1..$Count | ForEach-Object { "*** Add File: notes/f$_.txt`n+line $_`n" })) + "*** End Patch`n"
}

# Each case: n = name, p = patch, block = expected decision, names = paths the block reason must name,
# notNames = paths it must not name, shapes = event shapes (default hooks.json), policy as in guard-cases.ps1.
$GuardPatchCases = @(
    @{ n='the captured patch: an add, an update, a delete and a move (allow)'; p=$CapturedPatch; block=$false; shapes=$allShapes }
    @{ n='the doctor canary as gpt-6.1-sol wrote it'; p=$canaryPatch; block=$true; names=@('tmp-doctor-canary.txt'); shapes=$allShapes }
    @{ n='a key in the second file names that file only'; p="*** Begin Patch`n*** Add File: notes\a.txt`n+alpha`n*** Update File: config\app.env`n@@`n-AWS_ACCESS_KEY_ID=`n+AWS_ACCESS_KEY_ID=$patchKey`n*** End Patch`n"; block=$true; names=@('config\app.env'); notNames=@('notes\a.txt') }
    @{ n='a key added to a file that the update moves names both paths'; p="*** Begin Patch`n*** Update File: notes\d.txt`n*** Move to: config\e.env`n@@`n-delta`n+$patchKey`n*** End Patch`n"; block=$true; names=@('notes\d.txt', 'config\e.env') }
    @{ n='a Java analyzer suppression added by an update'; p="*** Begin Patch`n*** Update File: src\main\java\Foo.java`n@@ public class Foo`n+    int x = compute(); // NOSONAR`n*** End Patch`n"; block=$true; names=@('src\main\java\Foo.java'); policy='test-defeat/suppression' }
    @{ n='a focused spec added by an add'; p="*** Begin Patch`n*** Add File: src\app.spec.ts`n+fit('x', () => { expect(1).toBe(1); });`n*** End Patch`n"; block=$true; names=@('src\app.spec.ts') }
    @{ n='a credential literal added to a test file (allow)'; p="*** Begin Patch`n*** Add File: src\test\java\AuthServiceTest.java`n+String password = `"hunter2hunter2`";`n*** End Patch`n"; block=$false }
    @{ n='a credential literal added at an absolute path under a Projects\test folder'; p="*** Begin Patch`n*** Add File: C:\Projects\test\repo\src\main\java\AuthService.java`n+String password = `"hunter2hunter2`";`n*** End Patch`n"; block=$true; names=@('C:\Projects\test\repo\src\main\java\AuthService.java') }
    @{ n='a credential literal added behind a .. segment out of src/test/'; p="*** Begin Patch`n*** Add File: src/test/../main/java/AuthService.java`n+String password = `"hunter2hunter2`";`n*** End Patch`n"; block=$true; names=@('src/test/../main/java/AuthService.java') }
    @{ n='a credential literal moved out of a test file'; p="*** Begin Patch`n*** Update File: src\test\java\AuthServiceTest.java`n*** Move to: src\main\java\AuthService.java`n@@`n-int x = 1;`n+String password = `"hunter2hunter2`";`n*** End Patch`n"; block=$true; names=@('src\main\java\AuthService.java'); notNames=@('src\test\java\AuthServiceTest.java') }
    @{ n='CRLF line endings'; p=$canaryPatch.Replace("`n", "`r`n"); block=$true; names=@('tmp-doctor-canary.txt'); shapes=@('hooks.json', '.claude/settings.json') }
    @{ n='a lone CR does not end an added line'; p="*** Begin Patch`n*** Add File: notes.txt`n+x`r-$patchKey`n*** End Patch`n"; block=$true; names=@('notes.txt') }
    @{ n='a lone CR does not start a new section'; p="*** Begin Patch`n*** Update File: src\Foo.java`n@@`n+x`r*** Add File: notes.txt`n+int x = compute(); // NOSONAR`n*** End Patch`n"; block=$true; names=@('src\Foo.java'); notNames=@('notes.txt') }
    @{ n='an indented section header';p="*** Begin Patch`n  *** Add File: sample.env`n+$patchKey`n*** End Patch`n"; block=$true; names=@('sample.env') }
    @{ n='a patch wrapped in a heredoc'; p="<<'EOF'`n*** Begin Patch`n*** Add File: sample.env`n+$patchKey`n*** End Patch`nEOF`n"; block=$true; names=@('sample.env') }
    @{ n='a key only on a removed line (allow)'; p="*** Begin Patch`n*** Update File: sample.env`n@@`n-AWS_ACCESS_KEY_ID=$patchKey`n+AWS_ACCESS_KEY_ID=`n*** End Patch`n"; block=$false }
    @{ n='a key only on a context line (allow)'; p="*** Begin Patch`n*** Update File: sample.env`n@@`n AWS_ACCESS_KEY_ID=$patchKey`n+REGION=eu-west-1`n*** End Patch`n"; block=$false }
    @{ n='an indented header inside an update stays a context line of that file'; p="*** Begin Patch`n*** Update File: src\Foo.java`n@@`n *** Add File: notes.txt`n+int x = compute(); // NOSONAR`n*** End Patch`n"; block=$true; names=@('src\Foo.java'); notNames=@('notes.txt') }
    @{ n='a delete-only patch (allow)'; p="*** Begin Patch`n*** Delete File: sample.env`n*** End Patch`n"; block=$false }
    @{ n='a patch with no file section'; p="*** Begin Patch`n*** End Patch`n"; block=$true; shapes=@('hooks.json', 'toolArgs.input', 'tool_input.input') }
    @{ n='an argument that is not a patch'; p='please apply my change'; block=$true }
    @{ n='a line that is not patch syntax is still checked'; p="*** Begin Patch`n*** Add File: notes.txt`n+alpha`n$patchKey`n*** End Patch`n"; block=$true; names=@('notes.txt') }
    @{ n='a soft hyphen does not make a line a context line'; p="*** Begin Patch`n*** Update File: notes.txt`n@@`n alpha`n$([char]0x00AD) $patchKey`n*** End Patch`n"; block=$true; names=@('notes.txt') }
    @{ n='more than 200 file sections'; p=(New-SectionsPatch 201); block=$true }
    @{ n='200 file sections (allow)'; p=(New-SectionsPatch 200); block=$false }
    # A suppression or skip is counted per hunk, against the lines that hunk removes: an update that rewrites one it already
    # has passes, and one that adds another, or moves one into a different hunk, does not.
    @{ n='an update that rewrites a CHECKSTYLE:OFF line and adds a line after it (allow)'; p="*** Begin Patch`n*** Update File: src\Foo.java`n@@ class Foo`n-// CHECKSTYLE:OFF: MagicNumber`n+// CHECKSTYLE:OFF: MagicNumber`n+int b = old();`n*** End Patch`n"; block=$false; shapes=$allShapes }
    @{ n='an update that rewrites a @Disabled line and the method line after it (allow)'; p="*** Begin Patch`n*** Update File: src\test\java\FooTest.java`n@@ class FooTest`n-@Disabled(`"flaky`")`n-@Test void a() {}`n+@Disabled(`"flaky`")`n+@Test void a() { int q = 1; }`n*** End Patch`n"; block=$false }
    @{ n='an update that edits the code after a @Disabled on the same line'; p="*** Begin Patch`n*** Update File: src\test\java\FooTest.java`n@@ class FooTest`n-@Disabled(`"flaky`") @Test void a() {}`n+@Disabled(`"flaky`") @Test void a() { int q = 1; }`n*** End Patch`n"; block=$true; names=@('src\test\java\FooTest.java') }
    @{ n='an update that adds a second CHECKSTYLE:OFF beside a rewritten one'; p="*** Begin Patch`n*** Update File: src\Foo.java`n@@ class Foo`n-// CHECKSTYLE:OFF: MagicNumber`n+// CHECKSTYLE:OFF: MagicNumber`n+// CHECKSTYLE:OFF: LineLength`n*** End Patch`n"; block=$true; names=@('src\Foo.java'); shapes=$allShapes }
    @{ n='an update that removes a CHECKSTYLE:OFF in one hunk and adds the same one in another (allow, a stated limit)'; p="*** Begin Patch`n*** Update File: src\Foo.java`n@@ class Foo`n-// CHECKSTYLE:OFF: MagicNumber`n+int a = old();`n@@ class Bar`n-int b = 1;`n+// CHECKSTYLE:OFF: MagicNumber`n*** End Patch`n"; block=$false }
    @{ n='an update that drops the CHECKSTYLE:ON that closes a CHECKSTYLE:OFF'; p="*** Begin Patch`n*** Update File: src\Foo.java`n@@ class Foo`n-// CHECKSTYLE:OFF: MagicNumber`n-int a;`n-// CHECKSTYLE:ON: MagicNumber`n+// CHECKSTYLE:OFF: MagicNumber`n+int a;`n*** End Patch`n"; block=$true; names=@('src\Foo.java'); shapes=$allShapes }
    @{ n='an update that drops the rule from an eslint-disable-next-line'; p="*** Begin Patch`n*** Update File: src\app.ts`n@@`n-// eslint-disable-next-line @typescript-eslint/no-explicit-any`n+// eslint-disable-next-line`n*** End Patch`n"; block=$true; names=@('src\app.ts') }
    @{ n='an update that moves a .txt to a .java and rewrites a CHECKSTYLE:OFF line the .txt held'; p="*** Begin Patch`n*** Update File: notes.txt`n*** Move to: src\Fresh.java`n@@`n-see: // CHECKSTYLE:OFF: MagicNumber`n+// CHECKSTYLE:OFF: MagicNumber`n*** End Patch`n"; block=$true; names=@('src\Fresh.java'); shapes=$allShapes }
    # The credential result of a section is kept by its path facts, the Spring file name among them, so a move onto
    # application.properties is not answered by the .txt it moves from, which the Spring check never reads.
    @{ n='an update that moves a .txt to application.properties and adds a Spring password'; p="*** Begin Patch`n*** Update File: notes.txt`n*** Move to: src\main\resources\application.properties`n@@`n-see the vault`n+spring.datasource.password=Pr0dS3cret!xyz`n*** End Patch`n"; block=$true; names=@('src\main\resources\application.properties') }
    @{ n='an update that adds a CHECKSTYLE:OFF where its hunk removes none'; p="*** Begin Patch`n*** Update File: src\Foo.java`n@@ class Foo`n-int a = 1;`n+// CHECKSTYLE:OFF: MagicNumber`n+int a = 2;`n*** End Patch`n"; block=$true; names=@('src\Foo.java') }
)
