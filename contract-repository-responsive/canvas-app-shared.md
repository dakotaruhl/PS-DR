# Canvas App Shared Plan

## Aesthetic Direction

- Palette: Existing app light/dark token system; do not introduce a second palette.
- Primary background: `nfTheme.Canvas` (existing Light `RGBA(248,250,252,1)` / Dark `RGBA(15,23,42,1)`).
- Accent: `nfTheme.Primary` (existing Light `RGBA(37,99,235,1)` / Dark `RGBA(59,130,246,1)`).
- Text primary: `nfTheme.TextStrong` (existing Light `RGBA(30,41,59,1)` / Dark `RGBA(248,250,252,1)`).
- Text secondary: `nfTheme.TextBody` (existing Light `RGBA(71,85,105,1)` / Dark `RGBA(203,213,225,1)`); muted/caption text uses `nfTheme.TextMuted`.
- Typography: Template-led hierarchy; page title 15px semibold (preserve template scale), section heading 15px semibold, body 14px, caption 12px. Builders retain accessible readable sizing and wrap long record values.

## Visual Contract

- Type roles: page title 15px semibold; section heading 15px semibold; body 14px regular; caption/limitation 12px regular. A long filename, path or description may wrap; do not truncate required record fields.
- Spacing scale: Reuse template's 8, 12, 16 and 24px spacing; page padding is 16px at narrow layouts and 24px at wide layouts where existing template behavior applies.
- Surfaces: `nfTheme.Canvas` page background; `nfTheme.Surface` header/detail surface; `nfTheme.SurfaceAlt` secondary panel/list surface; `nfTheme.Border`/`BorderStrong` separators. Preserve the template's restrained rounded surfaces and no-shadow treatment where already present.
- Actions: Use the theme's primary treatment for the focal action and outline/subtle treatment for secondary navigation; disabled states remain visibly distinct. Do not introduce destructive actions.
- Density: Keep browse search/actions and selected-record fields reachable on phone; wrap/stack horizontal groups as needed. Desktop may use available horizontal space without changing required field order. Results remain a vertical list.

## Layout Strategy

Use `ResponsiveRoot`, `NestedVisibleChildren`, `TouchTarget44`, `HorizontalReflow`, `GalleryRows`, `ScrollableRoot`, `LongestLabelFit` and `ContrastPairs` from `LayoutPolicies.md` as applicable. Preserve each affected screen's existing sole-root AutoLayout organization and named existing containers; make only local changes needed to populate/reflow the template and restyle Screen2/Screen3. Roots retain exact full-parent Width/Height, `LayoutAlignItems: =LayoutAlignItems.Stretch`, `LayoutMinWidth: =0`, `LayoutMinHeight: =0`, and `LayoutOverflowY: =LayoutOverflow.Scroll`; direct children of a scroll root use `FillPortions: =0`. `scrListBrowse` retains template root/header/body grouping; reparent only as needed for reachable search/action/list composition. Its results Gallery is the named independent scrolling region because the connected live result count has no known maximum; page chrome/content remain under root scroll. Do not size the gallery from `CountRows` or assume a maximum.

Existing template uses `App.Width >= 640` for some padding/width logic. That is not proof of the physical host viewport. Builders must keep a safe narrow/default composition even if a breakpoint does not activate in an embedded/letterboxed host, and report exact branch math. Check logical 320×568 phone and 1280×800 desktop viewports and all actual breakpoint thresholds. The actual Studio display settings are outside `.pa.yaml` and require user verification; do not state runtime responsiveness until rendered and tested.

## Imagery

### Asset Pool

None.

### Screen Assignments

None.

## Named State

- Canonical source: the existing connected SharePoint source `'Contract Exhibits'`; classification is live external data (not a fixed mock or app-owned mutable collection). It is connected/writable at the source level, but affected screens here do not mutate it. Browse maximum is unknown (not a seed count or cap). Membership, permissions, source contents and connector availability can change the observed set. Do not truncate results or replace with mock data.
- Stable identity: source `ID` (Number). The selected record is captured as the whole live record in existing app variable `varSelectedDocument`; no renamed ID variable or display-name identity is introduced.
- `varSearchTerm` (Text): initialized by existing `App.OnStart` to `""`; written by browse input change and Search action; consumed by the browse Gallery filter and status. Retain across Screen2/Screen3 navigation and returns; clearing the input restores the blank-query set.
- `varRepositoryStatus` (Text): initialized by existing `App.OnStart` to `"Loading repository"`; browse input/Search events set `"Ready to browse"` for blank input or `"Searching repository"` otherwise. The existing status observer derives ready/empty/no-match text from the live source. Preserve existing semantics and initialization; do not seed a status or dataset.
- Existing limitation: no current event transitions `"Loading repository"` to a completed state until the user changes the search input or activates Search. Preserve this existing behavior rather than asserting an unverified source-load event; coordinator may separately resolve it if an initial loading message is considered unacceptable.
- `varRepositoryError` (Text): initialized to `""` by existing `App.OnStart`; browse search events clear it. Existing status observer displays its error prefix if nonblank. No new error handling or source mutation is authorized.
- `varSelectedDocument` (record): written from the selected browse row when opening; consumed by Screen2 filename/metadata/link/open formulas. Preserve while navigating back; do not reset or reconstruct from a display name.
- `varUploadStatus` (Text): initialized to `""` by existing `App.OnStart`; existing Screen3 `OnVisible` resets it to `""`; existing submit branches write validation or limitation feedback. Screen3 status text consumes it. No storage operation exists.
- `conAccessStatus` (Screen2 context Text): existing `Screen2.OnVisible` resets to `""`; existing Open action sets opening, missing-link, or failure feedback. Preserve.
- `gblThemeName` (Text): existing `scrListBrowse.OnVisible` sets `"Light"` only when blank; `nfIsDark` and `nfTheme` read this value. Preserve initialization owner and theme selection.
- Preserve the exact existing `App.OnStart` binding:

  ```powerfx
  Set(varSearchTerm, "");
  Set(varRepositoryStatus, "Loading repository");
  Set(varRepositoryError, "");
  Set(varUploadStatus, "")
  ```

- Preserve the exact existing `scrListBrowse.OnVisible` binding (including its comment):

  ```powerfx
  // Defines gblThemeName, the theme the color tokens read, while nothing else has set it: Light.
  If(IsBlank(gblThemeName), Set(gblThemeName, "Light"))
  ```
- Existing exact source bindings to preserve:

```powerfx
Gallery.Items =
Filter('Contract Exhibits', '{IsFolder}' = false && (IsBlank(varSearchTerm) || StartsWith('{FilenameWithExtension}', varSearchTerm) || StartsWith('{Name}', varSearchTerm) || StartsWith(Title, varSearchTerm) || StartsWith(OData__ExtendedDescription, varSearchTerm)))
```

The existing status observer remains:

```powerfx
If(!IsBlank(varRepositoryError), "Error: " & varRepositoryError, If(varRepositoryStatus = "Loading repository", "Loading repository...", If(IsBlank(varSearchTerm), If(IsEmpty(Filter('Contract Exhibits', '{IsFolder}' = false)), "Empty repository: no non-folder items were returned.", "Ready: browsing non-folder items in Contract Exhibits."), If(IsEmpty(Filter('Contract Exhibits', '{IsFolder}' = false && (StartsWith('{FilenameWithExtension}', varSearchTerm) || StartsWith('{Name}', varSearchTerm) || StartsWith(Title, varSearchTerm) || StartsWith(OData__ExtendedDescription, varSearchTerm)))), "No matches for """ & varSearchTerm & """.", "Search results for """ & varSearchTerm & """.") )))
```

## Control Naming

Keep all existing control names. New browse controls use the unique `brw` prefix after their control-type abbreviation (for example `txtBrwSearch`, `btnBrwSearch`, `galBrwResults`, `btnBrwOpen`). Screen2's prefix is `acc`; Screen3's is `upl`. Repeated controls/row structures instantiated in another screen use that screen's own prefix. No cross-screen control is shared by name.

## Cross-Screen Contracts

- App starts on existing YAML screen key `scrListBrowse`; coordinator changes only `App.StartScreen: =scrListBrowse` after builders.
- Browse search and Search events produce `varSearchTerm` Text. The browse results/status are the consumers. Navigating away/back preserves it.
- Browse Open stores the selected `Contract Exhibits` record in `varSelectedDocument`, keyed by source `ID` Number, then navigates to `Screen2`. Screen2 reads the same record; its existing button and link use `{Link}` String. No intermediary list, mock, cache, or reshaped ID.
- Browse Upload action navigates to `Screen3`. Screen2 Back and Screen3 Back/Cancel navigate to `scrListBrowse`. Neither return action resets search/selection or implies upload.
- Screen2 `conAccessStatus` resets on its existing `OnVisible`. Screen3 `varUploadStatus` resets on its existing `OnVisible`. Do not add resets to `varSelectedDocument`, `varSearchTerm`, or attachment selection.
- Theme in active screens binds to existing `nfTheme` fields; keep existing light/dark tokens and `scrListBrowse` theme initialization. Screen1 remains an unmodified fallback. If entered directly with no theme set, existing `nfTheme` resolves its current Light branch; do not change initialization.
- The upload route is intentionally non-persistent. The connected source's writable capability does not establish a file-create operation for `ModernAttachments`; no new API, flow, connector or storage claim is allowed.

## YAML Conventions

- Formula prefix: Every property value is a Power Fx expression beginning with `=`.
- Multi-line formula syntax: Use `|-` with `=` on the first formula line.
- String and record-literal quoting: Quote formula values containing `: ` or a record literal; preserve existing formulas and YAML style where unchanged.
- Enum escaping: Use the exact enum name/member returned for the selected control; do not migrate existing controls.
- App-specific conventions: Preserve existing control names, types, variants, handlers and bindings unless specified in the screen brief. No `.pa.yaml` changes are made by this planner.
