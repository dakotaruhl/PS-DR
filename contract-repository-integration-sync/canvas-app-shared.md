# Canvas App Shared Plan

## Aesthetic Direction

- Palette: Preserve the existing Light/Dark `nfTheme` token system; no palette migration.
- Primary background: Existing `nfTheme.Canvas` (Light `RGBA(248, 250, 252, 1)`; Dark `RGBA(15, 23, 42, 1)`).
- Accent: Existing `nfTheme.Primary`.
- Text primary: Existing `nfTheme.TextStrong`.
- Text secondary: Existing `nfTheme.TextBody` / `nfTheme.TextMuted`.
- Typography: Existing `nfType` scale and current weights.

## Visual Contract

- Type roles: Preserve the existing `nfType.PageTitle`, `CardTitle`, `Subhead`, `Body`, `Small`, `Caption` and `Micro` roles.
- Spacing scale: Preserve `nfSpace` tokens.
- Surfaces: Preserve `nfTheme.Surface`, `SurfaceAlt`, `Canvas`, `Border` and current radius/shadow treatment.
- Actions: New controls use the existing ModernButton visual language; retain the existing row-open control family.
- Density: Preserve the compact responsive/table rows; filenames may ellipsize in rows. An explicitly selected item is shown in a readable, wrapping/auto-growing details surface with its full real filename and correct source identity, plus separate Close/Open actions.

## Layout Strategy

Preserve the existing responsive AutoLayout root `conTroRoot`, page-width strategy, unaffected `nfIsMobile`/`nfIsDesktop` bindings, and `conTroGutter` as the sole vertical scroll owner. Keep compact rows in the existing gallery; place expandable selected-item details within existing scroll content. Full names and identity text wrap/auto-grow and actions remain reachable at phone and desktop widths; do not add nested scrolling. For changed descendants, wrap or use a proven nested local `Parent.Width` branch; do not introduce a new `App.Width`-only layout breakpoint or state-captured width. Apply the existing ResponsiveRoot, NestedVisibleChildren, ScrollableRoot, HorizontalReflow, GalleryRows, TouchTarget44, LongestLabelFit and ContrastPairs policies only to affected regions. Do not add a screen, grid, new outer scroll region or unrelated responsive redesign. Builders supply local numeric budgets and actual viewport evidence.

## Imagery

### Asset Pool

None.

### Screen Assignments

None.

## Named State

- No new App-global variable, collection, named formula, initialization or cross-screen state is required.
- Canonical browse source is the connected `Contract Exhibits` data source. Browse remains a direct live source query; do not seed, collect, cap, filter through helpers or substitute sample rows.
- Search source is the existing `ContractExhibitsDocumentSearch.Run(text:String, number:Number)` operation. Per-page results are service output, not a second canonical library. Its service page size/offset contract is 25 rows and StartRow maximum 50,000; overall result count is unknown. A response must not be silently truncated if it exceeds the documented page size.
- Query/page state is screen-local to `scrTableReadOnly`; exact owners, types, transitions and clearing behavior are in its screen brief.
- Caller identity is a security invariant for both browsing and flow search. The user's explicit per-user-validation assumption is accepted only to author the static screen integration; neither source identity nor runtime identity tests are observed. Preserve caller-connection requirements and make no connection edits. The discoverable flow API can be bound while its flow is Stopped; stopped/admin-reference state blocks runtime readiness/security claims, not static screen authoring. Do not start, publish or change the flow; deployment verification is separate and unauthorized here.

## Control Naming

Preserve all existing control names and creation keywords except controls removed as unsupported filter/sort affordances. New control names use the app-wide unique prefix `Cex`, with control-type abbreviations. Repeated row content remains under the existing `Tro` names; do not rename existing instances or upgrade their versions.

## Cross-Screen Contracts

No cross-screen navigation or return context is added. Only `scrTableReadOnly` exists and remains the editor's sole screen. The shared source, API, types, caller-connection requirement and state ownership are defined above; screen-local event formulas and control configuration remain builder-owned.

## YAML Conventions

- Formula prefix: Preserve current Power Fx `=` prefix conventions.
- Multi-line formula syntax: Use the existing `|-` block scalar for multi-statement event handlers.
- String and record-literal quoting: Preserve current YAML quoting; use exact source names and field identifiers from the schema.
- Enum escaping: Preserve existing exact enum syntax; no control migration is authorized.
- App-specific conventions: Keep existing screen key, token formulas, visual names, root, scroll strategy and supported table layout. No App/editor mutation is required by this plan.
