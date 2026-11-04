# Shared guard fixture library. Each case is content-only; the harness's New-ClaudeEvent /
# New-CopilotEvent wrap it into each surface's field names, so both supported surfaces receive
# identical logical input.
$azureKey = 'AAECAwQFBgcICQoLDA0ODxAREhMUFRYXGBkaGxwdHh8' + 'gISIjJCUmJygpKissLS4vMDEyMzQ1Njc4OTo7PD0+Pw' + '=='
# Synthetic sk- keys, assembled from halves for the same reason as $azureKey.
$openAiKey    = 'sk-proj-' + 'Qx7RkP2mVt9LwZ4nHc8JdB3sFy6GaE1u' + 'Ko5TiN0rXj2WqM7vLp4ShD9gCz3YbU8e'
$anthropicKey = 'sk-ant-api03-' + 'Hn4Rk8PqZ2xVt6LmW9cJ3dBsF7yGa1uE' + 'o5TiK0rNj2XqM7vLp4ShD9gCz3YbU8eQ'
# System.Text.Json's default escape for a quote, built in two pieces so no tool unescapes it.
$u22 = '\u' + '0022'
$GuardCases = @(
    @{ n='java // NOSONAR suppression';      f='src/main/java/com/acme/Foo.java';     c='int x = compute(); // NOSONAR';                     block=$true; policy='test-defeat/suppression' }
    @{ n='java // NOPMD suppression';         f='src/main/java/com/acme/Foo.java';     c='String s = raw; // NOPMD';                          block=$true }
    @{ n='java CHECKSTYLE:OFF';               f='src/main/java/com/acme/Foo.java';     c='// CHECKSTYLE:OFF';                                 block=$true }
    @{ n='java @SuppressFBWarnings';          f='src/main/java/com/acme/Foo.java';     c='@SuppressFBWarnings("NP_NULL_ON_SOME_PATH") void f() {}'; block=$true }
    @{ n='java @SuppressWarnings("all")';     f='src/main/java/com/acme/Foo.java';     c='@SuppressWarnings("all") public class Foo {}';      block=$true }
    # A rule name hidden in an array next to an allowed javac key still blocks.
    @{ n='java @SuppressWarnings PMD in array'; f='src/main/java/com/acme/Foo.java';   c='@SuppressWarnings({"unchecked", "PMD.UnusedPrivateField"}) class Foo {}'; block=$true }
    @{ n='java JUnit 5 @Disabled';            f='src/test/java/com/acme/FooTest.java'; c='@Disabled("flaky") @Test void t() {}';             block=$true }
    @{ n='java qualified @Disabled';          f='src/test/java/com/acme/FooTest.java'; c='@org.junit.jupiter.api.Disabled';                  block=$true }
    @{ n='java JUnit 4 @Ignore';              f='src/test/java/com/acme/FooTest.java'; c='@Ignore @Test public void t() {}';                  block=$true }
    @{ n='java TestNG @Test(enabled = false)'; f='src/test/java/com/acme/FooTest.java'; c='@Test(enabled = false) public void t() {}';        block=$true }
    # MULTI-LINE ANNOTATION ARGUMENTS. [^)]* spans a newline, so a split annotation still blocks,
    # while a legitimate split argument list must still pass: a false positive on correct work is
    # what teaches people to bypass the guard entirely.
    @{ n='java TestNG @Test(<nl>enabled=false) split'; f='src/test/java/com/acme/FooTest.java'; c="@Test(groups = `"slow`",`n      enabled = false)`npublic void t() {}"; block=$true }
    @{ n='java legit split @Test arguments';  f='src/test/java/com/acme/FooTest.java'; c="@Test(groups = `"slow`",`n      timeOut = 1000)`npublic void t() {}"; block=$false }
    # An unclosed @Test( before the one that disables a test does not hide it: the match starts at the last opening.
    @{ n='java @Test(enabled = false) after an unclosed @Test('; f='src/test/java/com/acme/FooTest.java'; c="@Test(groups = `"slow`"`n@Test(enabled = false) public void t() {}"; block=$true }
    @{ n='java @SuppressWarnings("all") after an unclosed @SuppressWarnings('; f='src/main/java/com/acme/Foo.java'; c="@SuppressWarnings(`"unchecked`"`n@SuppressWarnings(`"all`") class Foo {}"; block=$true }
    @{ n='java assertTrue(true) tautology';    f='src/test/java/com/acme/FooTest.java'; c='assertTrue(true);';                                block=$true }
    @{ n='java Assertions.assertFalse(false)'; f='src/test/java/com/acme/FooTest.java'; c='Assertions.assertFalse(false, "never");';         block=$true }
    @{ n='java assertThat(true).isTrue()';     f='src/test/java/com/acme/FooTest.java'; c='assertThat(true).isTrue();';                       block=$true }
    @{ n='ts eslint-disable';                  f='src/app.ts';                c='// eslint-disable-next-line';                          block=$true }
    @{ n='ts @ts-ignore';                      f='src/app.ts';                c='// @ts-ignore';                                        block=$true }
    @{ n='spec fit() focused';                 f='src/app.spec.ts';           c="fit('x', () => { expect(1).toBe(1); });";              block=$true }
    @{ n='spec xit() skipped';                 f='src/app.spec.ts';           c="xit('x', () => {});";                                  block=$true }
    @{ n='spec expect(true).toBe(true)';       f='src/app.spec.ts';           c='expect(true).toBe(true);';                             block=$true }
    # Vitest (the Angular unit-test builder's default runner from v21, which runs *.spec.* and *.test.*),
    # Jest, Mocha/Cypress and Playwright focus and skip forms, chained ones included; Cypress specs are *.cy.*.
    @{ n='spec test.only() focused';           f='src/app.spec.ts';           c="test.only('x', () => { expect(1).toBe(1); });";        block=$true }
    @{ n='spec suite.only() focused';          f='src/app.spec.ts';           c="suite.only('s', () => {});";                           block=$true }
    @{ n='spec it.concurrent.only() focused';  f='src/app.spec.ts';           c="it.concurrent.only('x', async () => { expect(1).toBe(1); });"; block=$true }
    @{ n='spec test.only.each() focused';      f='src/app.spec.ts';           c="test.only.each([1])('x %i', (n) => { expect(n).toBe(1); });"; block=$true }
    @{ n='spec fit.each() focused';            f='src/app.spec.ts';           c="fit.each([1])('x %i', () => {});";                      block=$true }
    @{ n='spec test.skip(title) skipped';      f='src/app.spec.ts';           c="test.skip('x', () => { expect(1).toBe(1); });";        block=$true }
    @{ n='spec xtest() skipped';               f='src/app.spec.ts';           c="xtest('x', () => {});";                                block=$true }
    @{ n='spec describe.skip.each() skipped';  f='src/app.spec.ts';           c="describe.skip.each([1])('x %i', () => {});";           block=$true }
    @{ n='playwright test.describe.only() focused'; f='e2e/home.spec.ts';     c="test.describe.only('home', () => {});";                block=$true }
    @{ n='test.ts it.only() focused';          f='src/app.test.ts';           c="it.only('x', () => { expect(1).toBe(1); });";          block=$true }
    @{ n='test.ts expect(true).toBe(true)';    f='src/app.test.ts';           c='expect(true).toBe(true);';                             block=$true }
    @{ n='cy.ts it.only() focused';            f='cypress/e2e/login.cy.ts';   c="it.only('logs in', () => { cy.visit('/'); });";        block=$true }
    @{ n='spec test.skip.concurrent() skipped'; f='src/app.spec.ts';          c="test.skip.concurrent('x', async () => {});";           block=$true }
    @{ n='spec test.skip.failing() skipped';   f='src/app.spec.ts';           c="test.skip.failing('x', () => {});";                    block=$true }
    @{ n='spec test.skip(X.name, body) skipped'; f='src/app.spec.ts';         c='test.skip(AppComponent.name, () => {});';              block=$true }
    @{ n='playwright test.fixme(title) skipped'; f='e2e/home.spec.ts';        c="test.fixme('x', async ({ page }) => {});";             block=$true }
    @{ n='playwright test.describe.fixme() skipped'; f='e2e/home.spec.ts';    c="test.describe.fixme('g', () => {});";                  block=$true }
    @{ n='playwright test.skip(true) skipped'; f='e2e/home.spec.ts';          c="test.skip(true, 'flaky');";                            block=$true }
    @{ n='playwright test.fail.only() focused'; f='e2e/home.spec.ts';         c="test.fail.only('x', async () => {});";                 block=$true }
    @{ n='playwright test.describe.serial.only() focused'; f='e2e/home.spec.ts'; c="test.describe.serial.only('g', () => {});";         block=$true }
    @{ n='mocha context.skip(title, body) skipped'; f='cypress/e2e/login.cy.ts'; c="context.skip('login', () => {});";                  block=$true }
    @{ n='test.mjs it.only() focused';         f='src/app.test.mjs';          c="it.only('x', () => {});";                              block=$true }
    @{ n='vitest it.fails.only() focused';     f='src/app.spec.ts';           c="it.fails.only('x', () => {});";                        block=$true }
    @{ n='vitest describe.shuffle.only() focused'; f='src/app.spec.ts';       c="describe.shuffle.only('x', () => {});";                block=$true }
    @{ n='vitest describe.shuffle.skip() skipped'; f='src/app.spec.ts';       c="describe.shuffle.skip('x', () => {});";                block=$true }
    @{ n='mocha xcontext() skipped';           f='cypress/e2e/login.cy.ts';   c="xcontext('login', () => {});";                         block=$true }
    @{ n='mocha xspecify() skipped';           f='cypress/e2e/login.cy.ts';   c="xspecify('x', () => {});";                             block=$true }
    @{ n='mocha specify.only() focused';       f='cypress/e2e/login.cy.ts';   c="specify.only('x', () => {});";                         block=$true }
    @{ n='vitest it.fails.skip() skipped';     f='src/app.spec.ts';           c="it.fails.skip('x', () => {});";                        block=$true }
    @{ n='vitest test.fails.skip() skipped';   f='src/app.spec.ts';           c="test.fails.skip('x', () => {});";                      block=$true }
    @{ n='vitest test.concurrent.fails.only() focused'; f='src/app.spec.ts';  c="test.concurrent.fails.only('x', async () => {});";      block=$true }
    # Leading horizontal whitespace other than space and tab (here a form feed, which reads the same under
    # every console code page) still anchors fit().
    @{ n='spec fit() indented with a form feed'; f='src/app.spec.ts';         c="describe('a', () => {`n$([char]0x000C)fit('b', () => {});`n});"; block=$true }
    @{ n='mixed-case .JAVA filename routes';   f='src/main/java/Foo.JAVA';    c='int x = compute(); // NOSONAR';                        block=$true }
    @{ n='uppercase .TS filename routes';      f='src/app.TS';                c='// eslint-disable-next-line';                          block=$true }
    @{ n='uppercase .SPEC.TS filename routes'; f='src/app.SPEC.TS';           c="fit('x', () => {});";                                  block=$true }
    @{ n='multiline Java test class';          f='src/test/java/com/acme/WholeFileTest.java'; c="import org.junit.jupiter.api.*;`n`nclass WholeFileTest {`n    @Disabled`n    @Test`n    void t() { }`n}"; block=$true }
    @{ n='multiline TS spec';                  f='src/whole.spec.ts';         c="describe('whole', () => {`n  xit('skipped', () => {});`n});"; block=$true }
    @{ n='offending construct mid-file';       f='src/middle.ts';             c="const before = 1;`n// eslint-disable-next-line`nconst after = 2;"; block=$true }
    @{ n='secret AWS access key id';           f='src/main/java/Deploy.java'; c='String k = "AKIAIOSFODNN7EXAMPLE";';                   block=$true }
    @{ n='classic GitHub ghp token';           f='src/main/java/Deploy.java'; c='String t = "ghp_0123456789abcdefghijklmnopqrstuvwxyz";'; block=$true }
    @{ n='classic GitHub gho token';           f='src/main/java/Deploy.java'; c='String t = "gho_0123456789abcdefghijklmnopqrstuvwxyz";'; block=$true }
    @{ n='classic GitHub ghu token';           f='src/main/java/Deploy.java'; c='String t = "ghu_0123456789abcdefghijklmnopqrstuvwxyz";'; block=$true }
    @{ n='classic GitHub ghs token';           f='src/main/java/Deploy.java'; c='String t = "ghs_0123456789abcdefghijklmnopqrstuvwxyz";'; block=$true }
    @{ n='classic GitHub ghr token';           f='src/main/java/Deploy.java'; c='String t = "ghr_0123456789abcdefghijklmnopqrstuvwxyz";'; block=$true }
    @{ n='fine-grained GitHub token';          f='src/main/java/Deploy.java'; c='String t = "github_pat_1234567890123456789012_abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ1234567";'; block=$true }
    @{ n='secret private key block';           f='src/main/java/Deploy.java'; c='-----BEGIN RSA PRIVATE KEY-----';                      block=$true; policy='secret' }
    @{ n='OpenAI sk-proj- key';                f='src/main/java/com/acme/ai/OpenAiClientFactory.java'; c="String key = `"$openAiKey`";"; block=$true }
    @{ n='Anthropic sk-ant- key in .env';      f='.env';                      c="ANTHROPIC_API_KEY=$anthropicKey";                       block=$true }
    @{ n='sk- key after an escaped \n';        f='src/main/resources/run-log.json'; c="{ `"out`": `"started\n$openAiKey`" }";            block=$true }
    @{ n='sk- key after an escaped \t';        f='src/main/resources/run-log.json'; c="{ `"out`": `"key:\t$openAiKey`" }";               block=$true }
    @{ n='sk- key after a JSON unicode-escaped quote'; f='src/main/resources/request.json'; c="{ `"body`": `"{${u22}apiKey${u22}:${u22}$openAiKey${u22}}`" }"; block=$true }
    @{ n='sk- key after a \x22 escape';        f='src/config.js';             c="const s = `"\x22$anthropicKey\x22`";";                 block=$true }
    @{ n='sk- key after a PowerShell backtick escape'; f='scripts/seed.ps1';  c="Set-Content keys.txt `"first``n$openAiKey`"";          block=$true }
    @{ n='sk- key after a URL-encoded byte';   f='src/app/api.ts';            c="const url = '/login?next=%2Fv1%2Fchat%3Fkey%3D$openAiKey';"; block=$true }
    @{ n='hardcoded credential literal';       f='src/main/java/com/acme/AuthService.java'; c='String password = "hunter2hunter2";';     block=$true }
    @{ n='connection string Password';         f='src/main/java/com/acme/AuthService.java'; c='String connectionString = "Server=db;User Id=sa;Password=hunter2;Database=app";'; block=$true }
    @{ n='connection string URI userinfo';     f='src/main/java/com/acme/AuthService.java'; c='String connectionString = "postgres://user:hunter2@host/db";'; block=$true }
    # A JSON settings file in the .NET appsettings layout keeps the password under a named entry of ConnectionStrings.
    @{ n='ConnectionStrings section Password'; f='src/Api/appsettings.json';  c='{ "ConnectionStrings": { "Main": "Server=prod-sql;Database=app;User Id=app;Password=Pr0dS3cret!;" } }'; block=$true }
    @{ n='ConnectionStrings later entry Password'; f='src/Api/appsettings.json'; c="{`n  `"ConnectionStrings`": {`n    `"Cache`": `"localhost:6379`",`n    `"Main`": `"Server=db;User Id=sa;Password=hunter2;`"`n  }`n}"; block=$true }
    @{ n='ConnectionStrings section URI userinfo'; f='src/Api/appsettings.json'; c='{ "ConnectionStrings": { "Db": "postgres://app:hunter2@db/app" } }'; block=$true }
    @{ n='ConnectionStrings Password after an ODBC Driver={...} entry'; f='src/Api/appsettings.json'; c='{ "ConnectionStrings": { "Odbc": "Driver={ODBC Driver 18 for SQL Server};Server=x;Trusted_Connection=yes", "Main": "Server=prod;User Id=app;Password=Pr0dS3cret!;" } }'; block=$true }
    # A token exempts only the credential value it stands for, and every credential-shaped match is checked.
    @{ n='literal password beside a server token'; f='src/main/java/com/acme/Db.java'; c='String connectionString = "Server=#{SqlServer}#;User Id=app;Password=Pr0dS3cret!;";'; block=$true }
    @{ n='ConnectionStrings literal password beside a server token'; f='src/Api/appsettings.json'; c='{ "ConnectionStrings": { "Main": "Server=#{SqlServer}#;User Id=app;Password=Pr0dS3cret!;" } }'; block=$true }
    @{ n='literal credential after a tokenised one'; f='src/main/resources/secrets.json'; c='{ "Db": { "Password": "#{DbPassword}#" }, "Smtp": { "Password": "Pr0dS3cret!xyz" } }'; block=$true }
    @{ n='literal password before a token in a later password key'; f='src/main/java/com/acme/Db.java'; c='String connectionString = "Server=db;User Id=app;Password=Pr0dS3cret!;SslMode=Required;CertificatePassword=#{CertPassword}#";'; block=$true }
    @{ n='ConnectionStrings literal password before a token in a later password key'; f='src/Api/appsettings.json'; c='{ "ConnectionStrings": { "Main": "Host=db;Username=app;Password=Pr0dS3cret!;SSL Password=__CertPassword__" } }'; block=$true }
    # The test/sample exemption is anchored to whole path tokens: "test" inside Latest and "spec"
    # inside Specification no longer exempt production code from the credential check.
    # $azureKey is assembled from two halves at load time: a literal 88-character key in the
    # committed bytes is rejected by GitHub push protection as an Azure Storage account key
    # (observed 2026-09-20), the same reason the OutgoingCommits fixture builds its token at runtime.
    @{ n='credential in LatestRatesClient.java'; f='src/main/java/com/acme/LatestRatesClient.java'; c='String password = "hunter2hunter2";'; block=$true }
    @{ n='credential in Specification.java';     f='src/main/java/com/acme/Specification.java';     c='String password = "hunter2hunter2";'; block=$true }
    @{ n='Azure storage AccountKey';           f='src/main/java/Storage.java'; c="String cs = `"DefaultEndpointsProtocol=https;AccountName=acct;AccountKey=$azureKey;EndpointSuffix=core.windows.net`";"; block=$true }
    @{ n='Azure AccountKey in a test path';    f='src/test/java/StorageTest.java'; c="String cs = `"AccountName=acct;AccountKey=$azureKey`";"; block=$true }
    @{ n='Azure SAS token sig=';               f='src/main/java/Storage.java'; c='String url = "https://acct.blob.core.windows.net/c/b?sv=2022-11-02&ss=b&srt=o&sp=r&se=2026-01-01T00:00:00Z&sig=AAECAwQFBgcICQoLDA0ODxAREhMUFRYXGBkaGxwdHh8%3D";'; block=$true }
    # The test/sample exemption reads the path under the repository the hook belongs to, never the absolute
    # path: a checkout under a folder that is itself named test, samples, Development or Mocks must not
    # exempt its source. Paths outside that repository get no exemption; Guard.Tests.ps1 also places a copy
    # of the hook inside such folders and sends it the repository's own source and test paths. A `..`
    # segment is collapsed before the exemption is read, so src\test\..\main is src\main, not src\test.
    @{ n='credential in an absolute path under a Projects\test folder'; f='C:\Projects\test\repo\src\main\java\com\acme\AuthService.java'; c='String password = "hunter2hunter2";'; block=$true }
    @{ n='credential in an absolute path under a Development folder'; f='C:\Development\repo\src\main\java\com\acme\AuthService.java'; c='String password = "hunter2hunter2";'; block=$true }
    @{ n='credential in a forward-slash path under a Mocks folder'; f='C:/Mocks/repo/src/main/java/com/acme/AuthService.java'; c='String password = "hunter2hunter2";'; block=$true }
    @{ n='Spring password in an absolute path under a samples folder'; f='D:\Projects\samples\shop\src\main\resources\application.properties'; c='spring.datasource.password=Pr0dS3cret!xyz'; block=$true }
    @{ n='credential behind a .. segment out of src\test\'; f='src\test\..\main\java\com\acme\AuthService.java'; c='String password = "hunter2hunter2";'; block=$true }
    @{ n='credential behind .. segments in a forward-slash path'; f='src/test/../../src/main/java/com/acme/AuthService.java'; c='String password = "hunter2hunter2";'; block=$true }
    # Windows and PowerShell resolve a trailing space or dot away (Foo.java<space> and Foo.java. are Foo.java), so such a name is checked as Foo.java.
    @{ n='Java suppression in a .java name with a trailing space'; f='src/Foo.java '; c='int x = compute(); // NOSONAR'; block=$true }
    @{ n='Java suppression in a .java name with a trailing dot';   f='src/Foo.java.'; c='int x = compute(); // NOSONAR'; block=$true }
    # Windows writes 'Foo.java::$DATA' (an NTFS stream suffix, ':name[:type]' on the last segment) into Foo.java itself, so the
    # suffix is cut before the extension is read; a drive designator ('C:Foo.java') is not a stream.
    @{ n='Java suppression in a .java name with an NTFS stream suffix'; f='src\Foo.java::$DATA'; c='int x = compute(); // NOSONAR'; block=$true }
    @{ n='Java suppression in a relative .java name with a lowercase stream suffix'; f='Foo.java::$data'; c='int x = compute(); // NOSONAR'; block=$true }
    @{ n='Java suppression in a drive-relative .java name with a stream suffix'; f='C:Foo.java::$DATA'; c='int x = compute(); // NOSONAR'; block=$true }
    @{ n='focused spec in a .spec.ts name with a named stream'; f='src/app.spec.ts:s:$DATA'; c="fit('x', () => {});"; block=$true }
    # A focus indented with a no-break space (UTF-8 C2 A0) still anchors fit(): the hook reads its stdin as UTF-8 whatever the console code page.
    @{ n='spec fit() indented with a no-break space'; f='src/app.spec.ts'; c="describe('a', () => {`n$([char]0x00A0)fit('b', () => {});`n});"; block=$true }
    # Spring configuration holds values unquoted; every match is checked, so a placeholder earlier in the file
    # does not hide a literal after it.
    @{ n='Spring properties password';         f='src/main/resources/application.properties'; c="server.port=8080`nspring.datasource.password=hunter2hunter2"; block=$true }
    @{ n='Spring YAML client-secret';          f='src/main/resources/application-prod.yml'; c="spring:`n  security:`n    oauth2:`n      client:`n        registration:`n          app:`n            client-secret: hunter2hunter2"; block=$true }
    @{ n='Spring literal after a placeholder'; f='src/main/resources/application.properties'; c="spring.datasource.password=`${DB_PASSWORD}`nspring.mail.password=Pr0dS3cret!xyz"; block=$true }
    @{ n='Spring literal after a pipeline token'; f='src/main/resources/application.yml'; c="spring:`n  datasource:`n    password: __DbPassword__`n  mail:`n    password: Pr0dS3cret!xyz"; block=$true }

    @{ n='a stream suffix on a .txt name is not a Java file (allow)'; f='notes/Foo.txt::$DATA'; c='int x = compute(); // NOSONAR'; block=$false }
    @{ n='clean .java (allow)';                f='src/main/java/com/acme/Foo.java'; c='public int add(int a, int b) { return a + b; }';   block=$false }
    @{ n='clean .spec.ts real assertion';      f='src/app.spec.ts';           c="it('adds', () => { expect(add(1,2)).toBe(3); });";     block=$false }
    @{ n='RxJS skip() not a test-skip';        f='src/stream.spec.ts';        c='source$.pipe(skip(1)).subscribe();';                   block=$false }
    # Playwright's test.skip(condition, reason) and bare test.skip() are runtime conditions, not committed skips.
    @{ n='playwright test.skip(condition) (allow)'; f='e2e/home.spec.ts';     c="test.skip(isMobile, 'not on mobile');";                block=$false }
    @{ n='playwright bare test.skip() (allow)'; f='e2e/home.spec.ts';         c='test.skip();';                                         block=$false }
    @{ n='playwright test.skip(callback) (allow)'; f='e2e/home.spec.ts';      c="test.skip(({ browserName }) => browserName === 'webkit', 'Safari only');"; block=$false }
    @{ n='vitest it.skipIf() (allow)';         f='src/app.spec.ts';           c="it.skipIf(isCi)('x', () => { expect(1).toBe(1); });";  block=$false }
    @{ n='vitest test.todo() (allow)';         f='src/app.spec.ts';           c="test.todo('later');";                                  block=$false }
    @{ n='clean .test.ts real assertion';      f='src/app.test.ts';           c="it('adds', () => { expect(add(1,2)).toBe(3); });";     block=$false }
    @{ n='layout.fit() method call (allow)';   f='src/app.spec.ts';           c='layout.fit();';                                        block=$false }
    # Vitest's context.skip() skips from inside a running test, the analogue of Playwright's conditional skip.
    @{ n='vitest context.skip() at run time (allow)'; f='src/app.spec.ts';    c="test('x', (context) => { context.skip(); });";         block=$false }
    @{ n='vitest context.skip(condition, note) (allow)'; f='src/app.spec.ts'; c="test('x', (context) => { context.skip(isCi, 'ci'); });"; block=$false }
    @{ n='vitest context.skip(note) (allow)';  f='src/app.spec.ts';           c="test('x', (context) => { context.skip('flaky on CI'); });"; block=$false }
    @{ n='playwright test.skip(project.name ===) (allow)'; f='e2e/home.spec.ts'; c="test.skip(project.name === 'webkit', 'no webkit');"; block=$false }
    @{ n='playwright test.fixme(condition) (allow)'; f='e2e/home.spec.ts';    c="test.fixme(browserName === 'firefox', 'bug 123');";    block=$false }
    @{ n='java @JsonIgnore near-miss (allow)'; f='src/main/java/com/acme/Dto.java';  c='@JsonIgnore private String internalId;';         block=$false }
    @{ n='java enum Ignore member (allow)';    f='src/main/java/com/acme/Mode.java'; c='public enum Mode { NONE, Ignore, ALL }';           block=$false }
    @{ n='java Disabled import only (allow)';  f='src/test/java/com/acme/FooTest.java'; c='import org.junit.jupiter.api.Disabled;';       block=$false }
    @{ n='java @DisabledOnOs conditional (allow by design)'; f='src/test/java/com/acme/FooTest.java'; c='@DisabledOnOs(OS.WINDOWS) @Test void t() {}'; block=$false }
    @{ n='java narrow @SuppressWarnings("unchecked") (allow)'; f='src/main/java/com/acme/Box.java'; c='@SuppressWarnings("unchecked") // safe: only T is ever stored'; block=$false }
    @{ n='java TestNG @Test(enabled = true) (allow)'; f='src/test/java/com/acme/FooTest.java'; c='@Test(enabled = true) public void t() {}'; block=$false }
    @{ n='java real assertTrue (allow)';       f='src/test/java/com/acme/FooTest.java'; c='assertTrue(validator.isValid(order));';            block=$false }
    @{ n='credential in *Test file (allow)';   f='src/main/java/com/acme/AuthServiceTest.java'; c='String password = "hunter2hunter2";'; block=$false }
    @{ n='credential in src/test tree (allow)'; f='src/test/java/com/acme/AuthClient.java'; c='String password = "hunter2hunter2";';    block=$false }
    @{ n='credential in __mocks__ (allow)';    f='src/__mocks__/auth.ts';     c="const password = 'hunter2hunter2';";                   block=$false }
    @{ n='credential in src\test\ reached through a .. segment (allow)'; f='src/main/../test/java/com/acme/AuthServiceTest.java'; c='String password = "hunter2hunter2";'; block=$false }
    @{ n='Spring placeholder password (allow)'; f='src/main/resources/application.yml'; c="spring:`n  datasource:`n    password: `${DB_PASSWORD}"; block=$false }
    @{ n='Spring keystore changeit default (allow)'; f='src/main/resources/application.properties'; c='server.ssl.key-store-password=changeit'; block=$false }
    @{ n='Spring test resources password (allow)'; f='src/test/resources/application.yml'; c="spring:`n  datasource:`n    password: hunter2hunter2"; block=$false }
    @{ n='credential in application-development.yml (allow)'; f='src/main/resources/application-development.yml'; c='password: hunter2hunter2'; block=$false }
    # Release pipelines replace tokens in Spring configuration; a token is not a credential.
    @{ n='Spring __token__ password (allow)';  f='src/main/resources/application.properties'; c='spring.datasource.password=__DbPassword__'; block=$false }
    @{ n='Spring $(variable) password (allow)'; f='src/main/resources/application.properties'; c='spring.datasource.password=$(DbPassword)'; block=$false }
    @{ n='Spring #{token}# password (allow)';  f='src/main/resources/application.yml'; c="spring:`n  datasource:`n    password: '#{DbPassword}#'"; block=$false }
    @{ n='Azurite well-known dev key (allow)'; f='src/main/java/Storage.java'; c='String cs = "AccountName=devstoreaccount1;AccountKey=Eby8vdM02xNOcqFlqUwJPLlmEtlCDXJ1OUzFT50uSRZ6IFsuFq2UVErCz4I6tq/K1SZFPTOtr/KBHBeksoGMGw==";'; block=$false }
    @{ n='SAS sig= without a token (allow)';   f='src/main/java/Storage.java'; c='String q = "?sv=2022-11-02&sig=";';                        block=$false }
    @{ n='passwordless connection string';     f='src/main/java/com/acme/AuthService.java'; c='String connectionString = "Server=localhost;Trusted_Connection=True";'; block=$false }
    @{ n='passwordless ConnectionStrings section'; f='src/Api/appsettings.json'; c='{ "ConnectionStrings": { "Main": "Server=.;Database=app;Trusted_Connection=True" } }'; block=$false }
    @{ n='ConnectionStrings password placeholder'; f='src/Api/appsettings.json'; c='{ "ConnectionStrings": { "Main": "Server=db;User Id=sa;Password=<from-vault>;" } }'; block=$false }
    @{ n='ConnectionStrings in appsettings.Development.json (allow)'; f='src/Api/appsettings.Development.json'; c='{ "ConnectionStrings": { "Main": "Server=localhost;User Id=sa;Password=dev-only-pass;" } }'; block=$false }
    # Release pipelines replace tokens in JSON settings; a token is not a credential.
    @{ n='ConnectionStrings #{token}# placeholders (allow)'; f='src/Api/appsettings.json'; c='{ "ConnectionStrings": { "Main": "Server=#{SqlServer}#;User Id=#{SqlUser}#;Password=#{SqlPassword}#;" } }'; block=$false }
    @{ n='ConnectionStrings __token__ placeholder (allow)'; f='src/Api/appsettings.json'; c='{ "ConnectionStrings": { "Main": "Server=db;User Id=app;Password=__SqlPassword__;" } }'; block=$false }
    @{ n='ConnectionStrings $(variable) placeholder (allow)'; f='src/Api/appsettings.json'; c='{ "ConnectionStrings": { "Main": "Server=db;User Id=app;Password=$(SqlPassword);" } }'; block=$false }
    @{ n='ConnectionStrings password under 4 characters (allow)'; f='src/Api/appsettings.json'; c='{ "ConnectionStrings": { "Main": "Server=.;User Id=sa;Pwd=abc;" } }'; block=$false }
    @{ n='near-miss fine-grained PAT';         f='src/main/java/Deploy.java'; c='String t = "github_pat_too_short";';                   block=$false }
    # sk- inside a kebab-case name is not a key; both lines were blocked as one before the left boundary.
    @{ n='kebab import containing sk- (allow)'; f='src/app/board/board.ts';  c="import { TaskListItemRenderer } from './task-list-item-renderer-component';"; block=$false }
    @{ n='kebab route containing sk- (allow)'; f='src/app/app.routes.ts';     c="{ path: 'risk-assessment-history-details', component: RiskHistory }"; block=$false }
    # Tagged `secret` so the invalid-regex red test observes both fail-closed directions: the
    # private-key case must still block, while this near-miss must turn red if every secret probe
    # is conservatively blocked. A policy filter containing only blocking cases is an inert oracle.
    @{ n='public key block near-miss';          f='src/main/java/Deploy.java'; c='-----BEGIN PUBLIC KEY-----';                           block=$false; policy='secret' }
    @{ n='case-sensitive assertTrue near-miss'; f='src/test/java/com/acme/FooTest.java'; c='ASSERTTRUE(true);';                     block=$false }
    @{ n='case-sensitive ESLINT near-miss';    f='src/app.ts';                c='// ESLINT-DISABLE-next-line';                          block=$false }
)
