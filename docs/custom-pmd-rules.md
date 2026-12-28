# Coding guidelines as automated checks

The `Coding guidelines.pdf` is turned into checks that run on every pull request, using Salesforce Code Analyzer (PMD engine).

## The files that matter

| File | What it does |
|---|---|
| `config/pmd-ruleset.xml` | Switches on **standard** PMD rules and sets them to match the PDF (class naming, method comments, loops, security, braces, test rules) |
| `config/custom-rules.xml` | **Custom** rules for guidelines that no standard rule covers |
| `code-analyzer.yml` | The on/off switch: tells Code Analyzer to use the two files above, plus one small regex rule |
| `.github/workflows/pmd.yml` | Runs the scan on every pull request and fails on severity 1-3 |

## Custom rules

| Rule | Guideline it checks |
|---|---|
| `BatchOrScheduleClassSuffix` | Batch classes end with `Batch`, schedulable ones with `Schedule` |
| `TriggerNamingConvention` | Trigger is named `<Package>_<sObject>Trigger`, max 40 characters |
| `TestClassMustBePrivate` | Test classes are private |
| `TestMethodShouldUseStartStopTest` | Test methods use `Test.startTest()` |
| `TestClassShouldUseTestSetup` | Test classes create shared data in `@TestSetup` |
| `TestClassShouldUseTestDataFactory` | Test data comes from a `TestDataFactory` |
| `NoOneLetterVariablesOutsideLoops` | No one-letter variables except in loops |
| `OverloadedMethodsMustBeTogether` | Overloaded methods sit together |
| `DmlMustBeInTryCatch` | DML is wrapped in try-catch |
| `NoHardcodedEndpoints` | No hardcoded URLs (use Named Credentials) |
| `TypeNameMustBeCapitalised` (regex, in `code-analyzer.yml`) | `String`, not `string` |

Everything else in the PDF falls into one of two groups:

- **Standard PMD rules:** switched on in `pmd-ruleset.xml` (naming, SOQL/DML in loops, CRUD/FLS, SOQL injection, hardcoded Ids, empty catch, braces, `seeAllData`, `runAs`, assert messages, `ApexDoc`).
- **Not automated, so it is code review:** verb-first method names, positive and negative tests, 200-record batch tests, mocking, trigger framework use.

Formatting (Prettier), JavaScript naming (ESLint), one trigger per object, file naming, test suites and the 85% coverage check are on the `poc-full-guidelines` branch.

## Try it

`engine-poc/classes/EngineDemoAllViolations.cls` has every Apex mistake on purpose, and each block has a comment naming the rule that should fire (the test mistakes are in `EngineDemoBadTests.cls`).

```bash
sf code-analyzer run --workspace engine-poc --view table
```

The rules work when the findings match the comments.

For the real code:

```bash
sf code-analyzer run --workspace force-app --rule-selector pmd --rule-selector regex:TypeNameMustBeCapitalised --view table
```

## Adding a rule

1. Add a `<rule>` in `config/custom-rules.xml` (name, message, priority, XPath).
2. Add a mistake for it in `EngineDemoAllViolations.cls`.
3. Run the first command above and check that the rule fires on that line.
