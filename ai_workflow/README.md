# Flutter AI Workflow Kit (Curated)

Curated core extracted from `ai_workflow` specifically for **`base_project`** — focused on **Flutter**, **Testing**, and **UI/UX**.
All non-Flutter components (Jira workflow, Java Spring/JHipster, GitLab MR/email/Slack runners, legacy scripts, and macOS-only bash CLI wrappers) have been removed.

## Structure

```text
ai_workflow/
├── skills/        # 35 curated skills (auto-discovered via .agents/skills.json)
├── agents/        # 6 specialist agent prompts (code-reviewer, security-auditor, testers)
├── knowledge/     # 50 Flutter, Testing, UI/UX, and Firebase gotcha/recipe cards
├── templates/     # Flutter test helpers, BLoC test examples, Maestro & Patrol E2E starters
└── tools/         # Standalone Python 3 stdlib linters (Windows/macOS/Linux compatible)
```

## Curated Skills (`skills/`)

### Flutter Core & Architecture (17)
- `flutter-architecture`, `flutter-state-management`, `flutter-navigation`, `flutter-networking`, `flutter-di`
- `flutter-offline-storage`, `flutter-error-handling`, `flutter-forms`, `flutter-codegen`
- `flutter-firebase`, `flutter-crash-analytics`, `flutter-push-deeplink`, `flutter-permissions`
- `flutter-i18n`, `flutter-flavors`, `flutter-security`, `flutter-performance`

### UI/UX & Design System (7)
- `flutter-design` — Build `DESIGN.md` + `ThemeData` / `ThemeExtension` tokens with anti-slop quality floor
- `figma-to-flutter` — Map Figma tokens & components to Flutter widgets and review fidelity
- `ui-audit` — 5-axis technical UI audit (Accessibility, Performance, Theme/Dark, Platform, Adaptive)
- `flutter-accessibility`, `flutter-adaptive`, `flutter-animation`, `flutter-widget-packages`

### Testing & E2E (6)
- `flutter-testing` — 6-layer testing pyramid (Unit, Widget, Golden/Alchemist, Integration, Patrol, Maestro)
- `flutter-test-case-design` — Test design techniques, boundary cases, hostile data, anti-false-pass
- `flutter-test-from-cases` — Convert manual test case sheets to automated Flutter tests
- `flutter-test-review` — Command + grep + mutation review scorecard
- `e2e-test-plan`, `e2e-test` — Maestro E2E planning and execution

### Engineering Foundations (5)
- `tdd`, `debug-root-cause`, `code-smells`, `improve-architecture`, `prototype`

## Standalone Python Linters (`tools/`)

Zero external dependencies (Python 3.9+ stdlib only):

```bash
# Flutter UI, Lifecycle, Performance & Clean Architecture lint
python ai_workflow/tools/ui_lint.py --all --root .

# Flutter Test quality lint (TS001-TS009)
python ai_workflow/tools/test_lint.py --all --root .

# Real-stack test compliance audit
python ai_workflow/tools/test_audit.py --root .
```
