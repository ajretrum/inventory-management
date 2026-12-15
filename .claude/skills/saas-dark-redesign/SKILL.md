---
name: saas-dark-redesign
description: Redesign a Vue 3 application's UI into a modern, polished SaaS-style interface - a fixed vertical navigation sidebar on the left instead of a top nav bar, consistent spacing, dark mode by default with a light-mode toggle, and a blue accent. Use when asked to modernize, restyle or "SaaS-ify" a Vue 3 app's look, move navigation into a sidebar, or add dark mode / a theme toggle to a Vue 3 app.
---

# SaaS dark redesign for Vue 3

Turn a Vue 3 app into a modern SaaS dashboard: left sidebar navigation, a
design-token theme that is dark by default with a light toggle, one spacing
scale, and consistent cards, tables, forms and charts.

The redesign changes **appearance only**. Never change data loading, API
calls, routes, computed logic, i18n keys or component props/events.

## Before you start

- If the project has rules about who edits `.vue` files (for example a
  CLAUDE.md that requires a `vue-expert` subagent), follow them: hand this
  skill's steps to that agent instead of editing yourself.
- Take "before" screenshots of every route (see Verify) so you can compare.

## Workflow

### 1. Audit

Find where the look lives before changing anything:

```bash
grep -n "<style" src/App.vue src/views/*.vue src/components/*.vue
grep -oE "#[0-9a-fA-F]{3,6}\b" -r src --include=*.vue | wc -l   # hard-coded colors
grep -rn "rgba\?(" src --include=*.vue | wc -l
grep -rn 'fill="#\|stroke="#\|:fill=\|:stroke=' src --include=*.vue   # chart colors in templates
```

Note: the nav markup (usually in `App.vue`), any filter bar or toolbar, global
styles, modals, and charts drawn with inline SVG. Colors in templates and in
JavaScript (chart palettes, status maps) need the same treatment as CSS.

### 2. Add design tokens and the theme switch

Put every color, radius, shadow and spacing value in CSS custom properties in
the **global** (non-scoped) stylesheet, usually `App.vue`'s `<style>` or
`src/style.css`. Dark is the default on `:root`; light overrides it.

```css
:root {
  color-scheme: dark;
  /* surfaces */
  --bg: #0b1120;            /* page background */
  --surface: #111827;       /* cards, sidebar, modals */
  --surface-2: #1f2937;     /* raised: inputs, table headers, hover */
  --surface-3: #273449;     /* pressed / selected rows */
  --border: #1f2a3d;
  --border-strong: #334155;
  /* text */
  --text: #e5e7eb;
  --text-muted: #94a3b8;
  --text-subtle: #64748b;
  /* accent: blue */
  --accent: #3b82f6;
  --accent-hover: #60a5fa;
  --accent-soft: rgba(59, 130, 246, 0.14);
  --accent-contrast: #ffffff;
  /* status */
  --success: #22c55e;  --success-soft: rgba(34, 197, 94, 0.14);
  --warning: #f59e0b;  --warning-soft: rgba(245, 158, 11, 0.14);
  --danger:  #ef4444;  --danger-soft:  rgba(239, 68, 68, 0.14);
  --info:    #38bdf8;  --info-soft:    rgba(56, 189, 248, 0.14);
  /* charts: 5 distinguishable series on dark */
  --chart-1: #3b82f6; --chart-2: #22c55e; --chart-3: #f59e0b;
  --chart-4: #a78bfa; --chart-5: #f472b6;
  --chart-grid: #1f2a3d; --chart-track: #1f2937;
  /* shape */
  --radius-sm: 6px; --radius: 10px; --radius-lg: 14px;
  --shadow: 0 1px 2px rgba(0,0,0,.4), 0 1px 3px rgba(0,0,0,.25);
  --shadow-lg: 0 10px 30px rgba(0,0,0,.45);
  /* spacing: 4px scale - use only these */
  --space-1: 4px; --space-2: 8px; --space-3: 12px; --space-4: 16px;
  --space-5: 20px; --space-6: 24px; --space-8: 32px; --space-10: 40px;
  /* layout */
  --sidebar-width: 248px;
  --topbar-height: 60px;
  --content-max: 1440px;
  --font: Inter, -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, sans-serif;
}

:root[data-theme="light"] {
  color-scheme: light;
  --bg: #f8fafc; --surface: #ffffff; --surface-2: #f1f5f9; --surface-3: #e2e8f0;
  --border: #e2e8f0; --border-strong: #cbd5e1;
  --text: #0f172a; --text-muted: #475569; --text-subtle: #64748b;
  --accent: #2563eb; --accent-hover: #1d4ed8; --accent-soft: #eff6ff;
  --success: #16a34a; --success-soft: #dcfce7;
  --warning: #d97706; --warning-soft: #fef3c7;
  --danger:  #dc2626; --danger-soft:  #fee2e2;
  --info:    #0284c7; --info-soft:    #e0f2fe;
  --chart-grid: #e2e8f0; --chart-track: #f1f5f9;
  --shadow: 0 1px 2px rgba(15,23,42,.06), 0 1px 3px rgba(15,23,42,.08);
  --shadow-lg: 0 10px 30px rgba(15,23,42,.12);
}

body { margin: 0; background: var(--bg); color: var(--text); font-family: var(--font); }
```

Add a small composable, `src/composables/useTheme.js`, holding one shared
`ref` (module-level, like other singleton composables):

- Reads `localStorage['app-theme']` on load; defaults to `'dark'`.
- Writes `document.documentElement.dataset.theme` whenever it changes, and
  saves it back to `localStorage` (wrap storage calls in `try/catch`).
- Exposes `theme`, `isDark` (computed) and `toggleTheme()`.

To avoid a flash of the wrong theme, also set the attribute in `index.html`
before the app script:

```html
<script>
  try { document.documentElement.dataset.theme = localStorage.getItem('app-theme') || 'dark' }
  catch (e) { document.documentElement.dataset.theme = 'dark' }
</script>
```

### 3. Replace the top nav with a sidebar shell

Restructure the root component (usually `App.vue`) into this layout. Keep
every existing `router-link`, label/i18n call, menu component, modal and
event handler; only move them.

```
.app-shell  (display: grid; grid-template-columns: var(--sidebar-width) 1fr; min-height: 100vh)
├── aside.sidebar      position: sticky; top: 0; height: 100vh; overflow-y: auto
│   ├── .brand          logo mark (initials in an accent square) + app name + subtitle
│   ├── nav.side-nav    one row per route: icon + label
│   └── .sidebar-footer theme toggle, then language switcher / profile menu
└── .main-column
    ├── header.topbar   sticky; page title (from the route) on the left;
    │                   page-wide controls (e.g. a filter bar) on the right or as a row below
    └── main.content    padding: var(--space-8); max-width: var(--content-max)
```

Sidebar details:

- Nav item: `display:flex; align-items:center; gap: var(--space-3);
  padding: var(--space-2) var(--space-3); border-radius: var(--radius-sm);
  color: var(--text-muted)`; hover uses `--surface-2` and `--text`.
- Active item (`router-link-active` / `router-link-exact-active`, or the
  app's own `active` class): `background: var(--accent-soft); color:
  var(--accent)`, plus a 3px accent bar on the left edge. Use exact matching
  for `/` so Overview isn't always active.
- Icons: small inline SVG line icons (18px, `stroke="currentColor"`,
  `fill="none"`, stroke-width 1.75) so they follow text color in both
  themes. No emojis and no icon fonts.
- Theme toggle: a button labelled "Dark mode" / "Light mode" with a sun or
  moon icon, `aria-pressed`, at least 40px tall, calling `toggleTheme()`.
- Responsive: under 900px, hide the sidebar off-canvas
  (`transform: translateX(-100%)`), show a menu button in the top bar that
  opens it over the content with a dim backdrop, and close it on route
  change and on backdrop click.

### 4. Restyle every component with tokens

Go file by file through global styles, views and components. In each
`<style>` block replace hard-coded values:

| Old value                                  | Token                                 |
|--------------------------------------------|---------------------------------------|
| white / `#fff` card or panel backgrounds   | `var(--surface)`                      |
| light gray page or header backgrounds      | `var(--bg)` or `var(--surface-2)`     |
| light gray borders and dividers            | `var(--border)`                       |
| near-black headings and body text          | `var(--text)`                         |
| slate/gray secondary text                  | `var(--text-muted)` / `--text-subtle` |
| blue links, active tabs, primary buttons   | `var(--accent)` (+ `--accent-hover`)  |
| green / yellow / red / blue status colors  | `--success` / `--warning` / `--danger` / `--info` |
| pale status badge backgrounds              | the matching `-soft` token            |
| px paddings, margins and gaps              | nearest `--space-*` step              |
| border radii                               | `--radius-sm` / `--radius` / `--radius-lg` |
| box shadows                                | `--shadow` / `--shadow-lg`            |

Component conventions:

- **Cards / panels**: `background: var(--surface); border: 1px solid
  var(--border); border-radius: var(--radius); padding: var(--space-6);
  box-shadow: var(--shadow)`. Grids of cards use `gap: var(--space-6)`.
- **Section headings**: 13px, 600 weight, `--text-muted`, sentence case or
  small caps - be consistent across all pages.
- **KPI cards**: label (13px muted) > value (28-32px, 700) > sub-line (13px
  muted); progress tracks use `--chart-track`, fills use accent or status.
- **Tables**: header row `--surface-2` with 12px uppercase muted labels;
  rows separated by `--border`; row hover `--surface-2`; numbers
  right-aligned with `font-variant-numeric: tabular-nums`.
- **Badges / status pills**: `-soft` background with the solid status color
  as text; 12px, 600 weight, fully rounded.
- **Inputs and selects**: `--surface-2` background, `--border-strong`
  border, `--text` text, 36-40px tall; focus ring `0 0 0 3px
  var(--accent-soft)` with `--accent` border.
- **Buttons**: primary = `--accent` background, `--accent-contrast` text;
  secondary = transparent with `--border-strong` border.
- **Modals**: `--surface` panel with `--shadow-lg`; backdrop
  `rgba(2, 6, 23, 0.7)`.
- **Charts (SVG)**: replace literal `fill`/`stroke` colors with
  `var(--chart-N)`, `var(--chart-grid)`, `var(--chart-track)`. In templates
  use `style="fill: var(--chart-1)"` or a class, because the `fill="..."`
  attribute does not resolve `var()` in every browser. Color arrays in
  JavaScript should hold `'var(--chart-1)'` strings. Text inside charts uses
  `--text-muted`.
- Keep the existing class names where possible so templates barely change.

### 5. Clean up

- Run the audit grep again. The only hex values left should be inside the
  token block in the global stylesheet (and the theme script in
  `index.html`). Anything else is a missed spot.
- Remove CSS for the old top nav that nothing uses any more.
- Don't leave both a scoped and a global rule fighting over the same element.

## Verify

Build must pass: `npm run build`. Then, with the app running, take
screenshots with Playwright of every route **in both themes** (set
`localStorage['app-theme']` before loading, or click the toggle):

- Text is readable everywhere: body text on `--surface` and `--bg` at least
  4.5:1 contrast, no dark-gray-on-black or white-on-white leftovers.
- Charts, badges and progress bars are visible in both themes.
- The active sidebar item matches the current page, including `/`.
- Modals, dropdowns and the profile/language menus open and are themed.
- At 390px wide: no sideways scrolling; the sidebar opens from the menu
  button and closes after choosing a page.
- The theme choice survives a page reload.
- The browser console shows no new errors.

Compare against the "before" screenshots: the same data must appear on every
page. Report anything you could not check.
