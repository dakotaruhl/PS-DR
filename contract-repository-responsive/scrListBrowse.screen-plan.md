# Screen Plan: scrListBrowse

## Assignment

- Action: Modify
- Target file: `C:\Users\DakotaRuhl\Documents\PS-DR\contract-repository-responsive\scrListBrowse.pa.yaml`
- YAML key: `scrListBrowse`
- Control name prefix: `brw`

## Current State

User-created responsive AutoLayout template with root `cntLyLbRoot`, header `cntLyLbHeader`, search placeholder `cntLyLbSearch`, body `cntLyLbBody`, filter placeholder `cntLyLbFilters`, list placeholder `cntLyLbList`, and four Label placeholders (`lblLyLbTitle`, `lblLyLbSearch`, `lblLyLbFilters`, `lblLyLbList`). It has `Fill: =nfTheme.Canvas` and an `OnVisible` that initializes `gblThemeName` to Light only if blank. No functional data is bound.

## Change and Preservation Contract

- **Requested delta:** Populate this existing template with the current live repository search/results/selection/open and upload-navigation flow; make it the app landing/browse screen. Use shared visual/theme/navigation contracts. Acceptance: browse starts from live Contract Exhibits, blank and searched states show accurate existing status, a row selects the same record shown on Screen2, and Upload enters the unchanged no-storage flow.
- **Allowed changes:** This screen's placeholder contents/properties, local controls and any directly necessary reparenting/reflow; App StartScreen is coordinator-owned per the shared plan. Do not restructure unrelated screens.
- **Preserve:** YAML key `scrListBrowse`; existing root/header/body/panel containers and `Label` placeholder identities where usable; existing root Fill and `OnVisible`; app theme tokens and light/dark behavior. Do not alter Screen1; do not add resources, mock results, or file creation.
- **Dependencies:** Read/write `varSearchTerm` and status variables as defined in the shared plan; set `varSelectedDocument` from the exact selected source row; navigate to Screen2 and Screen3. Cross-screen state and returns are in `canvas-app-shared.md`.
- **Data bound:** Live connected `'Contract Exhibits'`, unbounded, maximum unknown. Relevant exact schema: `ID` Number; `{IsFolder}` Boolean; `{FilenameWithExtension}`, `{Name}`, `Title`, `OData__ExtendedDescription`, `{Path}`, `{FullPath}`, `{VersionNumber}`, `{Link}` String; `Modified` DateTime. No seed data or list cap.
- **Evidence:** Preserve exact filter/status semantics; verify search, zero-result, empty source, selection/open and upload navigation. Builder reports actual YAML evidence and numeric phone/desktop layout budgets. Runtime data and Studio display settings remain unverified until coordinator/user testing.

## Changes

1. Retain the current template hierarchy and visual language; use or repurpose its existing placeholder controls where practicable. Add only the local controls needed for a visible search field, Search, Upload document, status/limitation, result Gallery and row Open action. New controls use `brw` namespace; no duplicate or renamed control identities.
2. Bind the results Gallery to the exact existing live filter:

   ```powerfx
   Filter('Contract Exhibits', '{IsFolder}' = false && (IsBlank(varSearchTerm) || StartsWith('{FilenameWithExtension}', varSearchTerm) || StartsWith('{Name}', varSearchTerm) || StartsWith(Title, varSearchTerm) || StartsWith(OData__ExtendedDescription, varSearchTerm)))
   ```

   Preserve starts-with semantics and all named fields. Do not introduce `Search`, another source, additional criteria, sorting, mock data or an arbitrary maximum.
3. Keep search input defaulted from `varSearchTerm`, with existing delayed-input semantics; changing text updates `varSearchTerm`, sets ready/searching state and clears `varRepositoryError`. Search commits the current input with the same semantics. A blank term browses non-folders; status retains loading/error/empty/no-match/success behavior from the shared exact observer formula.
4. Show every required result-row field from the same `ThisItem`: filename `Coalesce(ThisItem.'{FilenameWithExtension}', ThisItem.'{Name}', ThisItem.Title)`; path `Coalesce(ThisItem.'{Path}', ThisItem.'{FullPath}', "Unavailable")`; `Modified` formatted as the existing `mmm d, yyyy h:mm AM/PM`; `{VersionNumber}` with existing unavailable fallback. Preserve full readable text (wrap rather than losing required data).
5. Row Open stores the exact current `ThisItem` record into `varSelectedDocument` and navigates to `Screen2` with no transition, preserving the existing selected-record contract. Upload document navigates to `Screen3` with no transition and makes no data write.
6. Preserve root theme initialization and use shared `nfTheme` tokens for new/changed surfaces and text. Keep screen order and hierarchy responsive; if a narrow branch does not activate due to host display settings, its wide/default branch must still be safe or explicitly wrap/stack/scroll.

## Layout and Visual Impact

- Applied policies: `ResponsiveRoot`, `NestedVisibleChildren`, `TouchTarget44`, `HorizontalReflow`, `GalleryRows`, `ScrollableRoot`, `LongestLabelFit`, `ContrastPairs`.
- Breakpoint source: Existing template uses `App.Width >= 640` for padding/search sizing. Do not treat this as physical host width. Builder chooses local branch behavior from actual nested available width and proves the wide/default branch safe when narrow branch is not activated.
- Instance-specific measurements: Verify 320×568 and 1280×800 logical viewports and actual breakpoint thresholds. Root retains `Width =Parent.Width`, `Height =Parent.Height`, `LayoutAlignItems =LayoutAlignItems.Stretch`, `LayoutMinWidth =0`, `LayoutMinHeight =0`, and `LayoutOverflowY =LayoutOverflow.Scroll`; direct root children use `FillPortions =0`. Results count is unknown. Gallery requires explicit numeric viewport Height, positive numeric TemplateSize, and numeric TemplatePadding; its bounded viewport is the named independent result-list scroll area. Builder computes all actual child/default/gap/padding and gallery-row budgets.
- Text fit: Search label and actions remain visible; filenames, paths, modified values, versions, status and limitation text may wrap and must fit available height. Data text lengths are unknown; no required field may be replaced by an icon, tooltip or accessible name.
- Accessibility: Give the Gallery an accessible name and keyboard tab stop; provide row-specific accessible names for Open; preserve visible filename/metadata; provide AccessibleLabel on new input/actions and retain a persistent visible search label. Builder checks contrast and focus/interaction order.
- Visual contract: Shared template palette/roles/spacing from `canvas-app-shared.md`; use `nfTheme` tokens and no imagery. Keep title distinct, status readable, results as focal content and Upload secondary.
- Record presentation: Canonical identity is the full visible filename with the exact existing fallback order. Show path, modified date/time and version on each result. Keep an interactive Open action on every row; phone row must keep identity and action visible or immediately reachable without clipping.

## Required Record Fields

| Field key | Record surface | Required field | Source field | Bound control | Exact formula | Placement and visibility |
| --- | --- | --- | --- | --- | --- | --- |
| RF-BR-FILENAME | Result row | Document filename | `{FilenameWithExtension}` String, fallback `{Name}` String, `Title` String | Local `brw` row text role | `=Coalesce(ThisItem.'{FilenameWithExtension}', ThisItem.'{Name}', ThisItem.Title)` | Full visible filename in each row; wrap if needed |
| RF-BR-METADATA | Result row | Path, modified date/time, version | `{Path}` / `{FullPath}` String; `Modified` DateTime; `{VersionNumber}` String | Local `brw` metadata text role | Preserve semantics: `="Path: " & Coalesce(ThisItem.'{Path}', ThisItem.'{FullPath}', "Unavailable") & " | Modified: " & Text(ThisItem.Modified, "[$-en-US]mmm d, yyyy h:mm AM/PM") & " | Version: " & Coalesce(ThisItem.'{VersionNumber}', "Unavailable")` | All three values remain visible, readable, and within the row; wrap rather than removing values |

## Controls to Add

- New local browse search input with a persistent visible sibling label; preserve delayed input and `varSearchTerm` binding.
- New local Search and Upload document actions; Search commits current text, Upload navigates to Screen3.
- A live `Gallery` with `Variant: Vertical` and one direct AutoLayout row shell; row text contains required record fields and row Open action.
- Local status/limitation text roles as needed to retain existing truthful status/limitation information.
- All new control names use the `brw` prefix after their type abbreviation. Builder selects exact properties and local formulas from direct control metadata.

## Controls to Remove

None required. Reuse/repurpose placeholder labels and containers where appropriate; do not remove template structure merely for convenience.

## Properties to Update

- `scrListBrowse` root `cntLyLbRoot`: preserve `Width: =Parent.Width`, `Height: =Parent.Height`, `Fill: =nfTheme.Canvas`, and existing `OnVisible`. Set `LayoutDirection: =LayoutDirection.Vertical`, `LayoutAlignItems: =LayoutAlignItems.Stretch`, `LayoutMinWidth: =0`, `LayoutMinHeight: =0`, and `LayoutOverflowY: =LayoutOverflow.Scroll`. Direct root children use `FillPortions: =0`.
- Existing placeholder text/visual properties may change to identify the repository and replace placeholder copy; retain control names and creation keyword `Control: Label`.
- Reuse existing AutoLayout containers and `nfTheme` tokens; builder may reparent the local search/action/list sections only as necessary to keep them reachable at phone widths.
- Gallery Items and row identity/metadata/action bindings must satisfy Changes 2–5 and Required Record Fields. Keep the existing app-wide variable names and status meaning exactly.

## State-Driven Surface Visibility

None.

## Required Actions

| Action | Preconditions | Entry point and event | Source and stable ID | Transition and postcondition | Mutation write set | Receipt proof set | Observer and evidence |
| --- | --- | --- | --- | --- | --- | --- | --- |
| A1-responsive | Screen rendered at phone or desktop width | Active root and content regions | N/A | Required content/actions remain readable and reachable with named scrolling/reflow | N/A | N/A | Rendered browse at T1/T2 plus final geometry evidence |
| A2-search | Search field visible; blank and nonblank input allowed | Search input change and Search button | `'Contract Exhibits'`; key `ID` Number; `varSearchTerm` Text | Live non-folder rows filtered by exact shared predicate; blank restores all; empty/no-match status is truthful | N/A | N/A | Gallery Items and status text; T3/T4/T13 |
| A3-open (selection producer) | Result row exists | Row Open action | `ThisItem` in `'Contract Exhibits'`; key `ID` Number | Store same selected record in `varSelectedDocument`, navigate to Screen2 | N/A | N/A | Screen2 consumes same selected record; T5/T11/T12/T14 |
| A4-upload-nav | Browse visible | Upload document action | N/A | Navigate to Screen3 with no source mutation | N/A | N/A | Screen3 attachment/limitation UI; T6 |

## Data Entry Label Contracts

| Required input | Persistent visible label | Shared field region |
| --- | --- | --- |
| Search term | “Search filenames and available library metadata” | Same immediate field region as new search input |

## Functional Test Scenarios

| Scenario | Given | When | Then | Evidence surface | Boundary or negative case |
| --- | --- | --- | --- | --- | --- |
| T1-phone | Browse at 320×568 | Search, inspect result rows and use Upload | Search/actions and row identity/Open remain reachable; content scrolls without horizontal clipping | Final rendered screen | If host breakpoint is not physical-width-sensitive, default branch still fits/reflows |
| T2-desktop | Browse at 1280×800 | Search and inspect list | Same live fields/actions remain readable in template style | Final rendered screen | Check actual breakpoint thresholds |
| T3-search | Real source has at least two matching and one nonmatching non-folder row for a chosen term | Type term and activate Search | Exact StartsWith fields filter same live source; matching rows remain, nonmatch excluded, status reports search | `varSearchTerm`, Gallery Items, status | Do not seed/mock. If no matching source examples exist, runtime path remains unverified |
| T4-zero-results-clear | At least one real non-folder row exists | Enter a term with no matches, then clear input | Explicit no-matches status; blank restores full non-folder list and ready state | Gallery Items/status | Blank is not treated as an invalid search |
| T5-select-open | Row has a valid SharePoint `{Link}` | Activate row Open; then Open document on Screen2 | Selected record ID and details match clicked row; open uses that record's `{Link}` | `varSelectedDocument` and Screen2 | No selection by row position or display text |
| T6-upload-nav | Browse is visible | Activate Upload document | Screen3 opens; no source write or upload claim | Navigation and Screen3 | Empty attachment remains an empty selection |
| T13-empty-repository | No non-folder items returned by live source | Open browse with blank query | Explicit empty repository status; no mock results | Status and Gallery Items | Distinct from T4 searched zero results |

## Imagery Assignments

None.

## Relevant Data Source Schemas

`Contract Exhibits` (Connected, live): `ID` Number; `{IsFolder}` Boolean; `{FilenameWithExtension}`, `{Name}`, `Title`, `OData__ExtendedDescription`, `{Path}`, `{FullPath}`, `{VersionNumber}`, `{Link}` String; `Modified` DateTime. Read-only behavior in this screen; source itself is reported writable, but this screen adds no mutation. Maximum result count unknown; no truncation.

## Relevant API Details

No APIs are called. Authoring session returned zero APIs.

## Required Variants

- New result gallery: `Gallery -> Vertical`.
- New row shell and preserved template structural groups: `GroupContainer -> AutoLayout`.

## Control Decisions

- Exact queries made: `describe_control("GroupContainer")` for `cntLyLbRoot`, `cntLyLbHeader`, `cntLyLbSearch`, `cntLyLbBody`, `cntLyLbFilters`, `cntLyLbList`, and the new gallery row shell; preserve AutoLayout variants and current root/hierarchy where possible. AutoLayout supports nested YAML children; no GridLayout is selected.
- `describe_control("Label")` for existing template Label placeholders (`lblLyLbTitle`, `lblLyLbSearch`, `lblLyLbFilters`, `lblLyLbList`); preserve `Control: Label`, existing names and family; only placeholder content/approved styling may change.
- `describe_control("ModernTextInput")` for new browse search input; query confirmed `Text`, `Default`, `TriggerOutput`, and `OnChange` contracts; builder describes selected type and keeps a visible sibling label. No existing instance is migrated.
- `describe_control("ModernButton")` for new Search/Upload/row Open actions; use `Control: ModernButton`; builder describes selected type and preserves existing button contracts elsewhere.
- `describe_control("Gallery")` for the new Contract Exhibits results list; preserve/select `Variant: Vertical`. Metadata confirms Gallery items and row selection outputs; Gallery row is custom, so use one direct AutoLayout shell rather than absolute row controls.
- `describe_control("ModernText")` for any new status/result-row text; use existing app family and direct metadata.
- Metadata's default minimum widths for new `ModernTextInput`, `ModernButton`, Gallery and text controls can exceed the phone content region. Set fitting explicit minimums on nested controls and prove the horizontal budget; do not rely on defaults or hide required actions.
- Material constraint: `Contract Exhibits` schema supports the existing query fields, but the live record set and max count are unknown. APIs list is empty; no file-create interaction is verified. Do not substitute or simulate.
