# SonarQube vs PMD for Apex: evaluation notes

Purpose: understand the current SonarQube setup, compare it with PMD (via Salesforce Code Analyzer), and demonstrate PMD in this standalone POC.

Scope rule: the production repo `clh-base-sobjects-sfdx` was only **read**. Nothing was run or changed there.

Status legend: **[Verified]** read directly from files. **[Assumed]** general knowledge, to confirm. **[Unknown]** needs checking with the Sonar server or the platform team.

---

## 1. Current setup: SonarQube in `clh-base-sobjects-sfdx`

### 1.1 Where it is configured

| Location | Role |
|---|---|
| `.github/workflows/ci.yml` | GitHub Actions pipeline, runs on `pull_request` **[Verified]** |
| `sonar-project.properties` | What the scanner analyzes **[Verified]** |
| `.gitlab-ci.yml` | Older GitLab pipeline with the same three stages, only on protected branches or manual runs **[Verified]**. Whether it is still used is **[Unknown]**. |
| Sonar server (`SONAR_HOST`, `SONAR_TOKEN`) | Holds rules, the Quality Gate and history. **Not in the repo.** |

### 1.2 Pipeline flow (GitHub)

All jobs run on self-hosted runners (`[self-hosted, Linux, gcp, gcp-default]`) in internal images.

```
lwc-testing  ->  code-testing  ->  sonarqube
```

1. `lwc-testing`: `sfdx-cicd test_lwc` runs the LWC Jest tests.
2. `code-testing`: `sfdx-cicd test_code` deploys to an org and runs the Apex tests. It uploads `test-results/` as an artifact. The coverage JSON is produced here.
3. `sonarqube` (needs `code-testing`):
   - Checks out with `fetch-depth: 0` (full history).
   - Builds `SONAR_OPTS` with the token and host URL.
   - On pull requests it adds `-Dsonar.qualitygate.wait=true`, so the job blocks until the server returns a Quality Gate pass or fail.
   - Runs `sonar-scanner $SONAR_OPTS`.
   - If the job fails, it calls `GET $SONAR_HOST/api/issues/search` for the PR's unresolved issues and prints them to the log.

Secrets and variables used: `SONAR_TOKEN`, `SONAR_HOST`, `SF_CONSUMER_KEY`, `SF_USERNAME`, `SERVER_KEY_PASSWORD`.

### 1.3 `sonar-project.properties`

| Property | Value | Meaning |
|---|---|---|
| `sonar.projectKey` | `polaris_clh-base-sobjects-sfdx_...` | Identity of the project on the server |
| `sonar.apex.coverage.reportPath` | `test-results/apex/test-result-codecoverage.json` | Coverage file produced by `code-testing` |
| `sonar.inclusions` | `**/*.cls` | Only Apex classes are analyzed |
| `sonar.exclusions` | `**/*Test.cls`, `**/*TriggerHelper.cls`, `**/*TriggerHandler.cls` | Skipped from analysis |
| `sonar.tests` | `force-app/main/default/classes` | Marked as the test directory (the whole classes folder; **[Unknown]** whether this is intentional) |

### 1.4 How it works end to end

1. The scanner reads the source and the coverage file on the runner.
2. It sends the results to the Sonar server.
3. The server applies its **quality profile** (rules) and **Quality Gate** (pass/fail conditions).
4. The pipeline waits for the Quality Gate result, so the PR check passes or fails.
5. History, trends and issue triage live in the Sonar web UI.

### 1.5 Things to confirm on the Sonar server (cannot be seen from the repo)

- [ ] Sonar edition and licence (Apex analysis is, I believe, not in the free Community edition) **[Assumed]**
- [ ] Which quality profile (rule set) the project uses
- [ ] The Quality Gate conditions: coverage threshold, new-code rules, ratings
- [ ] Whether the gate applies to new code only
- [ ] Whether PR decoration is enabled
- [ ] How issues are triaged (false positives, accepted issues)
- [ ] Who relies on the dashboards, and for what
- [ ] What `sfdx-cicd test_lwc` and `sfdx-cicd test_code` do internally (internal tool, not read)

---

## 2. PMD setup in this POC

### 2.1 What PMD is

PMD is a static analyzer that reads source code and reports rule violations. It runs through Salesforce Code Analyzer (`sf code-analyzer`). No server is involved, and results are produced on the machine that ran it.

### 2.2 Files

| File | Role | Required? |
|---|---|---|
| `.github/workflows/pmd.yml` | Runs the scan on every PR and on pushes to `main` | Yes, for CI |
| `config/pmd-ruleset.xml` | Selects which PMD rules apply | Optional (defaults are used without it). **Removed in this POC.** |
| `code-analyzer.yml` | Engine settings and file ignores | Optional. **Removed in this POC.** |

### 2.3 The workflow

1. Triggers: `pull_request` and `push` to `main`.
2. Sets up Java 17 and Node 22.
3. Installs the Salesforce CLI and the Code Analyzer plugin.
4. Runs:
   ```
   sf code-analyzer run --workspace force-app --rule-selector pmd \
     --severity-threshold 3 \
     --output-file pmd-results.sarif --output-file pmd-results.html
   ```
   A violation at severity 3 or worse (1 is the most severe) fails the job.
5. Uploads the SARIF file to GitHub Code Scanning. This uses `continue-on-error`, because it may need GitHub Advanced Security on private repos.
6. Uploads the reports as a build artifact.

### 2.4 Observed behavior (local run on this POC, default rules)

- The scan found 17 violations in the 2 sample classes.
- The planted problems in `BadAccountService.cls` were caught: SOQL and DML in a loop, SOQL injection, missing CRUD checks, an empty catch block and a debug statement.
- The default rule set is noisy. It also reported "Missing ApexDoc" on the clean class, so a custom ruleset is advisable.
- With no `code-analyzer.yml`, the Flow engine tried to start and failed on a machine without Python. Keeping a small config that disables unused engines avoids this.

---

## 3. Comparison

| Area | SonarQube (current) | PMD via Code Analyzer (POC) |
|---|---|---|
| Nature | Platform: server, database, web UI | CLI analyzer, no server |
| Rule configuration | On the server (quality profiles) | In the repo (ruleset XML, `code-analyzer.yml`) |
| Pass/fail logic | Quality Gate, evaluated on the server | `--severity-threshold` in the command |
| Scope of the gate | Can target new code only **[Assumed]** | Everything scanned, including old code |
| Test coverage | Reads the Apex coverage JSON and reports it | Not provided |
| Duplication | Built in | Via the separate CPD engine (not set up here) |
| History and trends | Yes, in the Sonar UI | None, each run is a snapshot |
| Issue triage | Mark as false positive or accepted in the UI | Suppress in code (`// NOPMD`) or in the ruleset |
| Output | Sonar UI, PR decoration | SARIF, HTML, JSON, console |
| GitHub integration | Via the Sonar server | Native SARIF to Code Scanning (may need Advanced Security) |
| Speed and dependencies | After the org deploy and tests | Source only, can run in parallel, about a minute |
| Cost and hosting | Server, licence **[Unknown]** | Free, no hosting |
| Salesforce-specific rules | Yes | Yes (CRUD/FLS, SOQL injection, governor limits) |

## 4. Gains and losses of moving to PMD

**Potential gains**
- No Sonar server or token to maintain.
- Rules are reviewed in git like any other change.
- Fast feedback that does not wait for the org deploy and tests.
- Findings in GitHub, if Code Scanning is available.

**Potential losses**
- Coverage reporting and the coverage gate.
- History, trends and technical-debt tracking.
- Issue triage workflow.
- New-code-only gating, which is a risk on legacy code.
- Duplication checks, unless CPD is added.

**Risks**
- Rule coverage does not match Sonar's one-to-one.
- Findings on existing code may block merges until a baseline or threshold is agreed.

## 5. What a real adoption would change (for discussion only, nothing applied)

1. A new `pmd.yml`, adapted to the self-hosted runners and images.
2. A `code-analyzer.yml` to mirror Sonar's exclusions (`*Test.cls`, `*TriggerHelper.cls`, `*TriggerHandler.cls`) and disable unused engines.
3. A chosen severity threshold, set after a baseline run on a copy of the code.
4. Making the PMD job a required check.
5. If Sonar is retired: remove the `sonarqube` job, `sonar-project.properties` and the Sonar secrets, and decide how coverage and duplication are covered.

Recommended path: run PMD alongside Sonar first, compare findings, then decide.

---

## 6. Checklist: what to take care of if Sonar is replaced by PMD

### 6.1 Capabilities that would be lost (need a replacement or an explicit decision)

| Sonar provides today | With PMD | Action |
|---|---|---|
| Coverage reporting (reads the Apex coverage JSON) | Not provided | Apex tests already enforce coverage at deploy. Decide if coverage *visibility* is still needed. If so, publish the coverage JSON as an artifact or summary, or use another tool. |
| New-code-only Quality Gate | Fails on any violation, old or new | Run a baseline scan first and set a threshold that passes today, then tighten it. Or fix or suppress existing violations before enforcing. |
| History, trends, technical debt | Each run is a snapshot | Keep the SARIF/HTML artifacts, or accept losing trends. |
| Issue triage (false positive, accepted) | No UI | Agree a convention: `// NOPMD` with a reason, or ruleset exclusions, reviewed in PRs. |
| Duplication detection | Not in the PMD engine | Enable the CPD engine if wanted. |
| LWC/Aura JS analysis | Not covered by the PMD engine | Existing ESLint covers part of it. Decide whether that is enough. |

### 6.2 Rules must be rebuilt in the repo
- [ ] Read or export the Sonar quality profile (it lives on the server).
- [ ] Map the Sonar rules that matter to PMD rules (not one-to-one).
- [ ] Write `config/pmd-ruleset.xml` deliberately. The default set is noisy (it flagged ApexDoc on the clean class).
- [ ] Keep a `code-analyzer.yml` to mirror Sonar's exclusions (`*Test.cls`, `*TriggerHelper.cls`, `*TriggerHandler.cls`) and to disable unused engines (without it, the Flow engine fails to start on a machine without Python).

### 6.3 CI/CD changes
- [ ] Runners and images: confirm the self-hosted `sfdx-base` image has Java 11+ and the Salesforce CLI with the Code Analyzer plugin, or update the image or install steps.
- [ ] Network: confirm runners can download the plugin and PMD rules, or pre-bake them into the image.
- [ ] Pin the Code Analyzer version, because rule changes between releases can introduce new findings.
- [ ] Make the PMD job a required check, and remove the Sonar check from the required list when retiring it.
- [ ] Run PMD in parallel, ahead of the org deploy and tests, for faster feedback.
- [ ] Apply the same change to `.gitlab-ci.yml`, or remove it, if it is still used.

### 6.4 Reporting and developer experience
- [ ] Check whether GitHub Advanced Security is available. SARIF/Code Scanning on private repos may need it, and without it there are no inline PR annotations.
- [ ] Decide where results are read: PR annotations, the HTML artifact, or a job summary.
- [ ] Make failures print what to fix (the console table), as the Sonar job prints issues through its API today.

### 6.5 Governance and process
- [ ] Agree the severity threshold with the team and keep it in one place.
- [ ] Name an owner for the ruleset (who adds or removes rules, who handles upgrades).
- [ ] Confirm that audit or compliance needs met by Sonar dashboards can be met another way.
- [ ] After cutover, remove the `sonarqube` job, `sonar-project.properties`, and the `SONAR_TOKEN` and `SONAR_HOST` secrets.

### 6.6 Safe migration path
1. Answer the open questions in section 1.5 on the Sonar server.
2. Run PMD in parallel with Sonar on a copy of the code and compare findings.
3. Start with PMD as a non-blocking check (lenient threshold or `continue-on-error`).
4. Tighten once the baseline is clean.
5. Retire Sonar only when the team agrees nothing important is lost.

### 6.7 Assessment
PMD is a good replacement for Sonar's rule-based code checks, and a weak replacement for its platform features: coverage, trends, new-code gating and triage. If Sonar is mainly used as a pass/fail gate on bugs and security issues, PMD can replace it. If the team relies on dashboards and coverage tracking, run PMD alongside Sonar instead.

---

## 7. Hands-on exercises (all in this POC)

1. Run the scan:
   `sf code-analyzer run --workspace force-app --rule-selector pmd --view table`
2. Fix the empty catch block in `BadAccountService.cls`, re-run, and confirm that finding disappears.
3. Compare the findings for `BadAccountService` and `GoodAccountService`.
4. Open a PR on the POC repo and watch the `Apex PMD` workflow run.
5. Download the `pmd-results` artifact and open the HTML report.
6. Re-add a `code-analyzer.yml` with an `ignores` entry and see the scan scope change.
