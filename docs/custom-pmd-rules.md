# Custom PMD rules: two-rule POC

Verified with Salesforce Code Analyzer 5.12.0 (bundled PMD 7.23.0).

## How the POC is wired

| File | Role |
|---|---|
| `code-analyzer.yml` | Enables only the PMD engine, lists the rulesets, ignores `**/*Test.cls` |
| `config/pmd-ruleset.xml` | Standard PMD rules (referenced by `category/apex/...`) |
| `config/custom-rules.xml` | Our custom rules (XPath) |
| `force-app/.../BadAccountService.cls` | Violates the standard rules on purpose |
| `force-app/.../CustomRuleDemo.cls` | Violates the two custom rules on purpose |
| `.github/workflows/pmd.yml` | Runs the scan on PRs/pushes, gates on severity, uploads SARIF/HTML/JSON |

Run locally (same as CI):

```bash
sf code-analyzer run --workspace force-app --rule-selector pmd --severity-threshold 3 --view table
```

Exit code 3 means findings at or above the threshold (severity 1-3); this is expected here.

## The two custom rules

1. **NoHardcodedEndpoints**: flags string literals starting with `http://` or `https://` (use a Named Credential).
2. **MethodNameMustBeCamelCase**: flags methods whose name starts with an uppercase letter (`SendToPartner` should be `sendToPartner`).

Both are XPath expressions over the Apex syntax tree; no Java or build step.

```xml
<rule name="MethodNameMustBeCamelCase" language="apex"
      message="Method ''{0}'' must start with a lowercase letter"
      class="net.sourceforge.pmd.lang.rule.xpath.XPathRule">
  <description>...</description>
  <priority>3</priority>
  <properties>
    <property name="xpath"><value><![CDATA[
      //Method[not(@Constructor = true())][matches(@Image, "^[A-Z]")]
    ]]></value></property>
  </properties>
</rule>
```

## Create, configure, integrate, execute

1. **Create**: add a `<rule>` to `config/custom-rules.xml` (name, message, priority, XPath).
2. **Configure**: list the file under `engines.pmd.custom_rulesets` in `code-analyzer.yml`.
3. **Test**: add a sample that violates it, then run one rule: `sf code-analyzer run --workspace force-app --rule-selector pmd:NoHardcodedEndpoints --view table`.
4. **Integrate**: nothing else; the CI command already selects `pmd`, so custom rules run next to the standard ones.

## Notes

- Code Analyzer maps `<priority>` to severity (1 -> High, 2-3 -> Moderate, 4 -> Low). CI fails on severity <= 3.
- `{0}` in `message` is the reported node's name; string literal values have no surrounding quotes.
- `MethodNameMustBeCamelCase` overlaps the built-in `MethodNamingConventions`; the custom one only adds the team's own message and severity.
- Code Analyzer also runs its Recommended built-ins (e.g. `ApexDoc`) in addition to `config/pmd-ruleset.xml`.
