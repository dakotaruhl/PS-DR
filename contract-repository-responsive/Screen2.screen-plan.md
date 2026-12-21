# Screen Plan: Screen2

## Assignment

- Action: Modify
- Target file: `C:\Users\DakotaRuhl\Documents\PS-DR\contract-repository-responsive\Screen2.pa.yaml`
- YAML key: `Screen2`
- Control name prefix: `acc`

## Current State

Document access screen with root `conAccessShell` (AutoLayout, vertical scroll), horizontal chrome, selected filename/metadata, Open document button, conditional ModernLink, access status and a standard SharePoint limitation. `Screen2.OnVisible` clears local `conAccessStatus`.

## Change and Preservation Contract

- **Requested delta:** Restyle Document access to the shared template visual system, maintain phone/desktop reachability, and return to `scrListBrowse`.
- **Allowed changes:** Screen2 visual properties and necessary local responsive layout/reflow; change only the existing Back navigation target as specified below. No new data source or access method.
- **Preserve:** Screen key and existing control names/types/creation keywords/AutoLayout variants; `varSelectedDocument` bindings and all detail fields; `conAccessStatus` lifecycle; Open button `If`/`IfError`/`Launch` behavior; ModernLink URL/visibility/display mode; SharePoint limitation copy; existing screen organization and root scroll strategy except directly required responsive property updates.
- **Dependencies:** Shared contracts in `canvas-app-shared.md`; Browse stores `varSelectedDocument`; return preserves browse search/selection context.
- **Evidence:** T1/T2/T5/T7/T11/T12. Verify final formula evidence and static phone/desktop budgets; SharePoint Launch and display settings require runtime verification.

## Changes

1. Match the template using existing `nfTheme` tokens and shared typography/spacing/surface/action roles. Preserve all screen data/status text and exact existing bindings.
2. Retain `conAccessShell` as the sole root. Preserve `Width: =Parent.Width`, `Height: =Parent.Height`, existing Stretch alignment and Scroll overflow; set `LayoutMinWidth: =0` and `LayoutMinHeight: =0`. Direct root children remain `FillPortions: =0`. Reflow the existing chrome and content so Back, filename, metadata, Open, conditional SharePoint link and status remain reachable on narrow and wide layouts. Builder computes final numeric budgets.
3. Change only `conAccessBack.OnSelect` to the exact return target:

   ```yaml
   OnSelect: =Navigate(scrListBrowse, ScreenTransition.None)
   ```

   Preserve its accessible meaning and existing control identity.
4. Preserve `Screen2.OnVisible: =UpdateContext({conAccessStatus: ""})`.
5. Keep existing details and open behavior unchanged, including missing selection/link and Launch failure outcomes. Do not add file preview, Premium access, new SharePoint API, or search.

## Layout and Visual Impact

- Applied policies: `ResponsiveRoot`, `NestedVisibleChildren`, `TouchTarget44`, `HorizontalReflow`, `ScrollableRoot`, `LongestLabelFit`, `ContrastPairs`.
- Breakpoint source: Use existing nested available width where a branch is needed; do not rely on `App.Width` or root width as proof of physical host width. Ensure default/wide branch remains safe if narrow branch does not activate.
- Instance-specific measurements: Test 320×568 and 1280×800 plus exact branch thresholds. Root has one existing scroll owner. Builder calculates horizontal chrome width, content height, metadata wrapping, button/link target bounds and status visibility.
- Text fit: Selected filename/path/description may be unbounded; wrap and allow vertical scroll. Keep status and limitation full and readable. No required field may be removed/truncated to fit.
- Accessibility: Preserve existing AccessibleLabels; keep keyboard/focus order coherent after reflow; ensure Open and Back targets are at least 44px and status/link contrast follows the shared tokens.
- Visual contract: Use `nfTheme` tokens and shared roles from `canvas-app-shared.md`; no imagery. Keep selected-document fields focal; Back is secondary.
- Record presentation: Selected record identity remains filename; detail preserves all existing fields and their exact source bindings.

## Required Record Fields

| Field key | Record surface | Required field | Source field | Bound control | Exact formula | Placement and visibility |
| --- | --- | --- | --- | --- | --- | --- |
| RF-DA-FILENAME | Selected-document detail | Filename or no-selection state | `varSelectedDocument.'{FilenameWithExtension}'`, fallback `'{Name}'`, `Title` | `conAccessFilename` | Preserve exact: `=If(IsBlank(varSelectedDocument), "No document selected", Coalesce(varSelectedDocument.'{FilenameWithExtension}', varSelectedDocument.'{Name}', varSelectedDocument.Title, "Unnamed document"))` | Visible, full value may wrap |
| RF-DA-METADATA | Selected-document detail | Library, Path, Modified, Description, Version | `Contract Exhibits`; `{Path}`; `Modified`; `OData__ExtendedDescription`; `{VersionNumber}` | `conAccessMetadata` | `=If(IsBlank(varSelectedDocument), "Return to Repository and select a document to view its available metadata.", "Library: Contract Exhibits" & Char(10) & "Path: " & Coalesce(varSelectedDocument.'{Path}', "Not available") & Char(10) & "Modified: " & If(IsBlank(varSelectedDocument.Modified), "Not available", Text(varSelectedDocument.Modified, "[$-en-US]m/d/yyyy h:mm AM/PM")) & Char(10) & "Description: " & Coalesce(varSelectedDocument.OData__ExtendedDescription, "Not available") & Char(10) & "Version: " & Coalesce(varSelectedDocument.'{VersionNumber}', "Not available"))` | Keep all five details visible; wrap without clipping |
| RF-DA-LINK | Selected-document detail | Open selected SharePoint link | `{Link}` String | `conAccessLink` | Preserve exact: `URL: =If(IsBlank(varSelectedDocument), "", varSelectedDocument.'{Link}')`; `Visible: =!IsBlank(varSelectedDocument) && !IsBlank(varSelectedDocument.'{Link}')` | Visible only with selected record/link; keep reachable and readable |

## Controls to Add

None.

## Controls to Remove

None.

## Properties to Update

- `Screen2.Fill: =nfTheme.Canvas` (use shared background token).
- `conAccessBack.OnSelect: =Navigate(scrListBrowse, ScreenTransition.None)`.
- Restyle existing surfaces/text/actions using `nfTheme` and the shared Visual Contract; set explicit `Color` tokens for text on colored surfaces; preserve existing names, control families, creation keywords and variants.
- Make only necessary local responsive sizing/reflow adjustments. Preserve `conAccessOpen.OnSelect`, `conAccessLink.URL/Visible/DisplayMode`, `conAccessStatusText.Text`, `conAccessMetadata.Text`, `conAccessFilename.Text`, and `Screen2.OnVisible` exactly.
- Preserve `conAccessShell` as sole top-level child; maintain its full-parent sizing and root scroll ownership.

Exact existing bindings to preserve (except the explicitly changed Back target):

```yaml
conAccessFilename.Text: =If(IsBlank(varSelectedDocument), "No document selected", Coalesce(varSelectedDocument.'{FilenameWithExtension}', varSelectedDocument.'{Name}', varSelectedDocument.Title, "Unnamed document"))
conAccessMetadata.Text: |-
  =If(IsBlank(varSelectedDocument), "Return to Repository and select a document to view its available metadata.", "Library: Contract Exhibits" & Char(10) & "Path: " & Coalesce(varSelectedDocument.'{Path}', "Not available") & Char(10) & "Modified: " & If(IsBlank(varSelectedDocument.Modified), "Not available", Text(varSelectedDocument.Modified, "[$-en-US]m/d/yyyy h:mm AM/PM")) & Char(10) & "Description: " & Coalesce(varSelectedDocument.OData__ExtendedDescription, "Not available") & Char(10) & "Version: " & Coalesce(varSelectedDocument.'{VersionNumber}', "Not available"))
conAccessOpen.DisplayMode: =If(IsBlank(varSelectedDocument) || conAccessStatus = "Opening document...", DisplayMode.Disabled, DisplayMode.Edit)
conAccessOpen.OnSelect: |-
  =If(IsBlank(varSelectedDocument), UpdateContext({conAccessStatus: "Unable to open: no document is selected."}), If(IsBlank(varSelectedDocument.'{Link}'), UpdateContext({conAccessStatus: "Unable to open: the selected item has no SharePoint link. The access path is missing or unsupported."}), IfError(Launch(varSelectedDocument.'{Link}'); UpdateContext({conAccessStatus: "Opening document..."}), UpdateContext({conAccessStatus: "Unable to open the document: SharePoint returned an access or connectivity failure."}))))
conAccessLink.URL: =If(IsBlank(varSelectedDocument), "", varSelectedDocument.'{Link}')
conAccessLink.Visible: =!IsBlank(varSelectedDocument) && !IsBlank(varSelectedDocument.'{Link}')
conAccessLink.DisplayMode: =If(conAccessStatus = "Opening document...", DisplayMode.Disabled, DisplayMode.Edit)
conAccessStatusText.Text: |-
  =If(!IsBlank(conAccessStatus), conAccessStatus, If(IsBlank(varSelectedDocument), "Status: No document is selected. Return to Repository to choose an item.", If(IsBlank(varSelectedDocument.'{Link}'), "Status: Unable to open. No {Link} was returned for this item; access is missing or unsupported.", "Status: Ready. The SharePoint link is available. Opening may still fail if the item is missing or inaccessible.")))
conAccessLimitation.Text: |-
  ="Supported path: standard SharePoint access using the returned {Link}. This screen does not invoke a Premium alternative, and full-text PDF or body search is not available."
Screen2.OnVisible: =UpdateContext({conAccessStatus: ""})
```

## State-Driven Surface Visibility

None newly declared; preserve exact existing `conAccessLink.Visible` state condition.

## Required Actions

| Action | Preconditions | Entry point and event | Source and stable ID | Transition and postcondition | Mutation write set | Receipt proof set | Observer and evidence |
| --- | --- | --- | --- | --- | --- | --- | --- |
| A1-responsive | Screen2 rendered at phone or desktop width | Existing detail surface/actions | N/A | All selected fields and required actions remain reachable and readable | N/A | N/A | Rendered screen at T1/T2 |
| A3-open (detail/open consumer) | `varSelectedDocument` may be blank, selected record may lack link, or link may exist | Existing `conAccessOpen.OnSelect` and `conAccessLink` | `varSelectedDocument` record; key `ID` Number; `{Link}` String | Keep current no-selection/missing-link/opening/Launch-failure behavior; link opens only exact selected record link | N/A | N/A | Existing details, `conAccessStatus`, and conditional link; T5/T11/T12/T14 |
| A5-return | Screen2 visible | Existing `conAccessBack.OnSelect` | Shared `varSearchTerm` and `varSelectedDocument`; no mutation | Navigate to `scrListBrowse`, preserving shared browse context | N/A | N/A | Browse destination and restored state; T7 |

## Data Entry Label Contracts

None.

## Mutation Lifecycle Evidence

None. No data mutation occurs on this screen.

## Mutation Field Ledger

None. No data mutation occurs on this screen.

## Functional Test Scenarios

| Scenario | Given | When | Then | Evidence surface | Boundary or negative case |
| --- | --- | --- | --- | --- | --- |
| T1-phone | Screen2 at 320×568 with selected record | Read detail and use Back/Open/link | Filename and all metadata remain readable; Back/Open/link targets are reachable | Final rendered detail screen | Unknown-length fields wrap and root scrolls |
| T2-desktop | Screen2 at 1280×800 | Read detail and use actions | Shared theme and field hierarchy remain consistent | Final rendered screen | Check each actual breakpoint threshold |
| T5-select-open | Browse selected a record with `{Link}` | Screen2 opens; user activates Open document or ModernLink | Details and Launch refer to same `varSelectedDocument.ID` and exact `{Link}` | Existing selected detail and access status | No record-name or index-based lookup |
| T7-return | `varSearchTerm` and selected record are set | Activate Back to Repository | Navigates to `scrListBrowse`; context persists; access status clears on next Screen2 entry only | Back handler, browse input/results, `OnVisible` | Not Screen1 |
| T11-missing-link | Selected record has blank `{Link}` | Activate Open document | Existing missing/unsupported-link status; link hidden; no Launch claim | Existing OnSelect/status/Visible formulas | No mocked link |
| T12-launch-error | Selected record has nonblank link but SharePoint Launch fails | Activate Open document | Existing `IfError` reports access/connectivity failure | Existing `conAccessStatus` | Runtime-only failure path |
| T14-no-selection | Screen2 opens with blank `varSelectedDocument` | Inspect fields and try Open | No-selection filename/status appears; Open remains disabled and no link is exposed | Existing filename/status/DisplayMode bindings | Do not rely on Gallery `Selected` or a default record |

## Imagery Assignments

None.

## Relevant Data Source Schemas

No direct data-source control binding; screen consumes `varSelectedDocument` from connected `Contract Exhibits`. Relevant fields: `ID` Number; `{FilenameWithExtension}`, `{Name}`, `Title`, `{Path}`, `OData__ExtendedDescription`, `{VersionNumber}`, `{Link}` String; `Modified` DateTime.

## Relevant API Details

No APIs are called. `Launch` uses the selected record's existing SharePoint `{Link}`; the authoring session exposed zero APIs.

## Required Variants

Preserve existing `GroupContainer -> AutoLayout`. No new variant.

## Control Decisions

- Exact queries made: `describe_control("GroupContainer")` for existing `conAccessShell`, `conAccessChrome`, `conAccessContent`; preserve existing AutoLayout and hierarchy.
- `describe_control("ModernText")` for `conAccessChromeTitle`, `conAccessTaskTitle`, `conAccessSelectedHeading`, `conAccessFilename`, `conAccessMetadata`, `conAccessStatusHeading`, `conAccessStatusText`, and `conAccessLimitation`; preserve `Control: ModernText`.
- `describe_control("ModernButton")` for `conAccessBack` and `conAccessOpen`; preserve `Control: ModernButton`, names and event identities except approved Back target.
- `describe_control("ModernLink")` for existing SharePoint link; preserve `Control: ModernLink`, URL semantics and conditional visibility.
- Do not upgrade or rename existing instances; the current YAML has no explicit version suffix. No added controls or variant migration.
- Metadata's default child minimum widths for ModernText/ModernButton/ModernLink can exceed phone content width; reflow the existing chrome and use explicit fitting minimums/widths, proving all branch budgets rather than relying on defaults.
- Material constraint: `varSelectedDocument` is a record from the live source. `{Link}` may be blank or inaccessible; retain truthful unsupported/error paths. No Premium or alternative file operation is approved.
