# Stitch UI/UX Design Skills (Curated)

Curated UI/UX and `DESIGN.md` skills from [google-labs-code/stitch-skills](https://github.com/google-labs-code/stitch-skills), tailored for Flutter UI/UX workflows in `base_project`.
Web/React-specific build skills (`react-components`, `react-native`, `react-vite-dashboard`, `remotion`, `shadcn-ui`, `code-to-design`, `extract-static-html`, `site-md`, `stitch-loop`) have been removed.

## Prerequisites

For live Google Stitch generation/management, configure the **Stitch MCP** server (`https://stitch.googleapis.com/mcp`) in your user config (`~/.gemini/config/mcp_config.json`) using your personal API key (never commit keys to git).

## Included Plugins & Skills

Both plugins are auto-registered in this workspace via `.agents/plugins.json`.

### `plugins/stitch-design`
| Skill | Purpose |
| :--- | :--- |
| `stitch::generate-design` | Generate new mobile/web screens from text or mockups, edit existing screens, and explore design variants |
| `stitch::manage-design-system` | Upload `DESIGN.md` and apply design systems across Stitch screens |
| `stitch::upload-to-stitch` | Upload reference mockups/images/assets to Stitch |
| `stitch::extract-design-md` | Extract a Stitch-compatible `DESIGN.md` from a live reference URL or source tree |

### `plugins/stitch-utilities`
| Skill | Purpose |
| :--- | :--- |
| `design-md` | Analyze Stitch screens and synthesize a semantic `DESIGN.md` |
| `enhance-prompt` | Transform vague UI ideas into structured UI/UX prompts using `DESIGN.md` |
| `taste-design` | Generate premium, anti-generic `DESIGN.md` specs (calibrated color, typography, spacing, motion, anti-slop rules) |

## Flutter Workflow Integration

1. Pick a starter `DESIGN.md` from `awesome-design-md/design-md/` or generate one with `taste-design` / `design-md` / `extract-design-md`.
2. Iterate on screens in Stitch with `enhance-prompt` + `generate-design` + `manage-design-system`.
3. Implement in Flutter using `ai_workflow/skills/flutter-design` (`ThemeData` + `ThemeExtension` tokens) and audit with `ui-audit`.
