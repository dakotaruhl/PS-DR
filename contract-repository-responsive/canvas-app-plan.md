# Canvas App Plan

## Mode

EDIT

## Requirements

Build around the user-created `scrListBrowse` template, make it the start/browse screen with the existing live Contract Exhibits search, results, selection/open and upload-navigation flow, restyle Document access and Upload to match, route returns to `scrListBrowse`, and retain `Screen1` unchanged as fallback. Preserve the existing upload limitation; do not claim or add file creation. Support phone and desktop layouts; Studio display settings may require user verification.

## Change and Preservation Contract

- **Requested delta:** Replace the placeholder browse experience on `scrListBrowse` with the current live repository flow in the template's visual language; start at that screen; restyle `Screen2` and `Screen3`; make active screens usable at phone and desktop widths. Acceptance: app opens to the live browse, searches the existing SharePoint fields, opens a selected item's returned SharePoint link, can enter the existing upload-limitation screen, and returns to browse without changing the existing no-storage outcome.
- **Allowed changes:** `scrListBrowse.pa.yaml`, `Screen2.pa.yaml`, `Screen3.pa.yaml`, and the `App.StartScreen` property. Necessary local layout/reparenting and navigation changes are allowed to populate the existing browse template and make the active screens responsive. `Screen1.pa.yaml` is outside the write set and remains an unmodified fallback.
- **Preserve:** Live connected source `Contract Exhibits`; non-folder filter, searchable fields and starts-with semantics; search term/status/error state and no-results status; `varSelectedDocument` record selection; selected item detail fields, SharePoint `{Link}`, `Launch` success/error handling and unsupported-link path; upload input, one-file limit, status behavior, and explicit statement that no file is stored; existing screen/control identities, control creation keywords/variants, template/root organization, light/dark theme tokens, app initialization, and behavior not directly coupled to the delta.
- **Affected dependencies:** `scrListBrowse` is producer of `varSearchTerm` and `varSelectedDocument`, and of navigation to `Screen2`/`Screen3`. `Screen2` consumes the selected record, launches its `{Link}`, and returns to `scrListBrowse`; `Screen3` consumes upload selection, resets `varUploadStatus` on entry, preserves its limitation feedback, and returns to `scrListBrowse`. `App.pa.yaml` owns `nfColor`, `nfIsDark`, `nfTheme` and existing `OnStart`; only `StartScreen` changes. `_EditorState.pa.yaml` remains unchanged. `Screen1` is not modified.
- **Assumptions / limitations:** Tool discovery confirms one connected `Contract Exhibits` data source (writable/delegatable), its schema, and zero APIs. It does not expose a verified SharePoint file-create operation; no file creation, mock data, or substitute source is approved. The data source is live/unbounded for browse purposes; maximum record count is unknown and invalidated by source membership, permission, or connector changes. Runtime record contents were not inspected. Studio display settings are not in synchronized YAML; a user must verify/configure them in Studio. Static planning cannot establish rendered responsiveness or runtime behavior.
- **Evidence expected:** Coordinator/builders inspect final formulas and accessibility/checker diagnostics, verify the live filter/status/selection/link/upload-limit/return paths, calculate changed geometry at phone and desktop widths, then compile and runtime-test after applying the plan. Static evidence alone must not be reported as runtime validation.

## Original Request Capability Inventory

| Requirement key | Original request clause | Capability family | Required outcome / scope | Required action(s) | Observer(s) | Scenario(s) |
| --- | --- | --- | --- | --- | --- | --- |
| R1 | Responsive app that works on mobile and full screen | App shell and navigation | Browse, selected-document access and upload limitation remain readable and their required actions reachable at phone and desktop widths. | A1-responsive | Each active screen's rendered content, controls and scrolling | T1-phone, T2-desktop |
| R2 | Use `scrListBrowse` as the new repository screen | Data exploration; app shell and navigation | Start on the template, search live Contract Exhibits, show results/empty status, select a document and open its SharePoint link, and navigate to the existing upload screen. | A2-search, A3-open, A4-upload-nav, A6-upload-no-storage | `varSearchTerm`; `Contract Exhibits` gallery and status; `varSelectedDocument`; Screen2 `{Link}`/access status; Screen3 upload status | T3-search, T4-zero-results-clear, T5-select-open, T6-upload-nav, T8-empty-submit, T9-selected-file-limitation, T13-empty-repository, T14-no-selection |
| R3 | Design everything around the new template; make return links navigate to it and retain Screen1 as fallback | App shell and navigation | `scrListBrowse` is StartScreen; active screens share its theme and responsive pattern; Screen2/Screen3 return to browse; Screen1 remains intact. | A1-responsive, A5-return, A7-return-upload | App `StartScreen`; `nfTheme`; destination screen; unchanged Screen1 YAML | T1-phone, T2-desktop, T7-return, T10-cancel-return |

## Requirement Coverage

| Requirement | Planned affordance | Fidelity |
| --- | --- | --- |
| Phone and full-screen use | Existing responsive AutoLayout roots and template layout; reflow/scroll constraints and final numeric evidence at the stated viewports | Exact intent; Studio settings and runtime rendering remain unverified |
| New template as landing/browse | `App.StartScreen =scrListBrowse`; existing template surfaces host live search, status and results | Exact |
| Search live repository | Search input and Search action share `varSearchTerm`; results and status read the exact existing Contract Exhibits predicate | Exact |
| Select and open a repository item | Select/Open row action stores the live row record in `varSelectedDocument`, navigates to Screen2; existing Open/Link behavior uses its SharePoint `{Link}` | Exact |
| Upload path and limitation | Browse action navigates to Screen3; existing attachment input and submit feedback stay intact and explicitly do not store a file | Exact limitation preserved; no file-create behavior |
| Returns to new browse and old fallback remains | Screen2 Back and Screen3 Back/Cancel target `scrListBrowse`; Screen1 is untouched | Exact |
| Cohesive visual design | Active screens use existing `nfTheme` tokens and template spacing/surfaces without new imagery | Exact direction |

## Required Record Fields

| Field key | Screen | Record surface | Required field | Source field | Presentation requirement |
| --- | --- | --- | --- | --- | --- |
| RF-BR-FILENAME | scrListBrowse | Result row | Human-readable document filename | `{FilenameWithExtension}` String, fallback `{Name}` String, then `Title` String | Full visible text using the current `Coalesce` order; may wrap; no icon/tooltip substitute |
| RF-BR-METADATA | scrListBrowse | Result row | Path, modified date/time, version | `{Path}` String fallback `{FullPath}` String; `Modified` DateTime; `{VersionNumber}` String | Keep all three existing values visible and labeled; preserve current date format and unavailable fallbacks |
| RF-DA-FILENAME | Screen2 | Selected-document detail | Selected document filename | `varSelectedDocument.'{FilenameWithExtension}'`, fallback `'{Name}'`, then `Title` | Preserve exact existing binding and “No document selected” state |
| RF-DA-METADATA | Screen2 | Selected-document detail | Library, path, modified date/time, description, version | `Contract Exhibits`; `{Path}` String; `Modified` DateTime; `OData__ExtendedDescription` String; `{VersionNumber}` String | Preserve exact existing multi-line binding, ordering, date format, and unavailable fallbacks |
| RF-DA-LINK | Screen2 | Selected-document detail | SharePoint access link/action | `{Link}` String | Existing visible ModernLink only when selected record and `{Link}` exist; existing open-button status/error handling retained |

## State-Driven Surface Visibility

None. Preserve existing per-control visibility such as the conditional SharePoint link; no new whole-surface state gate is declared.

## Action Contracts

| Requested action | Preconditions | Entry point | Owner screen | Control and event | Source and stable ID | Transition and postcondition | Mutation write set | Receipt proof set | Observer and evidence |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| A1-responsive | App is displayed at supported phone or desktop viewport | App opens or user navigates among active screens | scrListBrowse, Screen2, Screen3 | Responsive screen roots and local AutoLayout content | N/A | Content remains readable/reachable; required actions remain available through responsive reflow and named scroll owners | N/A | N/A | Screen geometry, visible content/actions and working scroll paths at T1/T2; static budgets plus runtime verification |
| A2-search | Search input is reachable; input may be blank | Browse search field and Search action | scrListBrowse | New local search input and Search button; builder selects local event formulas that preserve existing semantics | Connected `Contract Exhibits`; row identity `ID` Number; query state `varSearchTerm` Text | Input changes update the term with existing delayed semantics; Search commits the current input. Exact existing non-folder/starts-with predicate filters file name, name, title and description. Blank term browses all non-folders; no matches or empty source yields truthful status. Clear by blanking the input restores browse results. | N/A | N/A | Result Gallery Items and status text derive from `Contract Exhibits` and `varSearchTerm`; T3/T4/T13 |
| A3-open | A live non-folder result row is visible; selected record may lack `{Link}`; Screen2 may also be entered without a selection | Result row Open action, followed by Screen2 Open document or SharePoint link | scrListBrowse → Screen2 | Row action stores `ThisItem` in `varSelectedDocument` and navigates to Screen2; existing Screen2 button/ModernLink open the returned `{Link}` | `Contract Exhibits` record; stable key `ID` Number; `varSelectedDocument` is the selected record | Selected detail shows required fields. With `{Link}`, Launch uses that exact value and preserves existing opening/error status; without it, visible “unsupported/missing link” status is shown and link is hidden. With no selection, existing detail/status is shown and Open is disabled. External Launch failure shows existing failure status. | N/A | N/A | Screen2 detail and `conAccessStatus`/visible SharePoint link, all bound to the selected record; T5/T11/T12/T14 |
| A4-upload-nav | Browse screen visible | Upload document action | scrListBrowse | Local ModernButton navigation action | N/A | Navigate to Screen3 without changing search term or selected-document state | N/A | N/A | Screen3 and its existing attachment/limitation surface; T6 |
| A5-return | Screen2 visible; current selection may be blank or populated | Existing Back to Repository button | Screen2 | `conAccessBack.OnSelect` | Shared context `varSearchTerm` Text and `varSelectedDocument` record; no record mutation | Navigate to `scrListBrowse`; retain search and selected-record context. Screen2's existing `OnVisible` continues to clear only its local access status on entry. | N/A | N/A | Browse restores its input/results from current shared state; T7 |
| A6-upload-no-storage | Screen3 visible; zero or one attachment selected | Existing Submit upload button | Screen3 | `conUploadSubmit.OnSelect` | Existing ModernAttachments selection only; no canonical file-write source or stable ID | Zero attachments produces existing validation/error text and no storage change. One selected attachment produces existing explicit limitation text: no verified file-create operation, no submission/storage claim, no Premium alternative. | None; do not write SharePoint or another source | Feedback: Preserve — preserve existing status text for both branches; proof is the exact retained handler and visible status observer, not a mutation receipt | `varUploadStatus` → existing upload status text; T8/T9 |
| A7-return-upload | Screen3 visible; attachment may be selected; submission may not have occurred | Existing Back to Repository or Cancel button | Screen3 | `conUploadBack.OnSelect` / `conUploadCancel.OnSelect` | N/A; no source mutation | Navigate to `scrListBrowse` without submitting a file or changing search/selected-record context. Do not claim attachment-input reset unless demonstrated by existing behavior. | N/A | N/A | Browse destination; status and attachment lifecycle remain as currently implemented; T10 |

## Functional Test Matrix

| Scenario | Given | When | Then | Evidence surface | Boundary or negative case |
| --- | --- | --- | --- | --- | --- |
| T1-phone | Active screens are running at a 320×568 logical viewport | Open browse, access and upload; scroll where needed | Each required field is readable and every required action remains reachable; no horizontal clipping or trapped content | Final rendered screens and local root/gallery scroll affordances | If the Studio host letterboxes or retains wide logical width, the wide/default composition remains safe; runtime host behavior is unverified until tested |
| T2-desktop | Active screens are running at a 1280×800 logical viewport | Open browse, access and upload | Template visual hierarchy remains cohesive; all required fields/actions remain visible/reachable without unnecessary blank bands | Final rendered screens and row/layout bounds | Wide branches are also checked at their exact breakpoint thresholds |
| T3-search | The live source contains at least two non-folder rows matching a chosen existing starts-with term and one nonmatching row | Enter the term; allow delayed input; also activate Search | Only matching rows remain; nonmatching row is absent; status names the active search term | `varSearchTerm`, browse Gallery Items and status expression | Use only real source rows; do not seed/mock rows. If suitable data is unavailable, report runtime test not run |
| T4-zero-results-clear | Browse has a non-folder row and an input term that matches none | Search the term, then clear the input | Status explicitly reports no matches; clearing restores all non-folder rows and ready/browse status | Gallery Items and status text | Empty query is valid and does not leave a stale filter |
| T5-select-open | A visible result has a valid `{Link}` and required metadata | Select/Open the row, then choose Open document or the SharePoint link | `varSelectedDocument.ID` is the clicked row ID; Screen2 displays that row's fields and opens only its returned `{Link}` | Selected detail, button/link binding and access status | No different row may be inferred by position or name |
| T6-upload-nav | Browse screen visible | Activate Upload document | Screen3 opens with existing one-file attachment input and explicit limitation; browse query/selection context is not reset | Screen3; shared variables | No upload or source mutation occurs merely by navigating |
| T7-return | Search term and selected record established; Screen2 visible | Activate Back to Repository | `scrListBrowse` opens with the same search term/selection context; Screen2 access status resets only on its next `OnVisible` | Browse input/gallery; Screen2 OnVisible binding | No return to fallback Screen1 |
| T8-empty-submit | Screen3 has zero selected attachments | Activate Submit upload | Existing “Select a document” error appears; no storage change is made | `varUploadStatus` and upload status text | Must not claim success |
| T9-selected-file-limitation | Screen3 has one local file selected | Activate Submit upload | Existing limitation status appears; no file-create call, storage write, success receipt or Premium alternative occurs | Preserved submit formula and visible upload status | The attached file is not represented as submitted or stored |
| T10-cancel-return | Screen3 visible with or without a selected file | Activate Cancel or Back | Navigate to `scrListBrowse`; do not submit or claim that the local file was cleared | Navigation event and destination | No source mutation; do not add an unverified reset |
| T11-missing-link | Selected result has blank `{Link}` | Open the row and activate Open document | Existing missing/unsupported-link status appears; SharePoint link control is hidden | `varSelectedDocument`, status and link visibility | No Launch call is claimed |
| T12-launch-error | Selected result has a nonblank `{Link}` but Launch fails at runtime | Activate Open document | Existing `IfError` failure status appears; no success claim | `conAccessStatus` | Runtime-only external access/connectivity failure |
| T13-empty-repository | Live source returns no non-folder items | Open browse with blank search | Existing status states that no non-folder items were returned; no mock result rows appear | Gallery Items and status text | Distinguish an empty source from a nonblank search with no matches |
| T14-no-selection | Screen2 is opened without a prior browse selection | Inspect detail and attempt Open | Existing no-selection detail/status is shown; Open is disabled and no Launch occurs | `varSelectedDocument`, filename/status and button DisplayMode | No implicit/default Gallery selection |

## Data Entry Label Contracts

| Required input | Persistent visible label | Shared field region |
| --- | --- | --- |
| Browse search term | “Search filenames and available library metadata” | Keep the visible label and search input in the same immediate local field region; AccessibleLabel/placeholder alone is insufficient |

## Layout Budget Contracts

| Screen / container | Applied policies | Instance-specific measurements | Protected controls |
| --- | --- | --- | --- |
| scrListBrowse root, search/action region, results Gallery and row | ResponsiveRoot, NestedVisibleChildren, TouchTarget44, HorizontalReflow, GalleryRows, ScrollableRoot, LongestLabelFit, ContrastPairs | Verify 320×568 and 1280×800 plus exact breakpoint thresholds. Gallery uses explicit numeric viewport Height, positive numeric TemplateSize and numeric TemplatePadding; live result maximum is unknown. Builder computes actual child/minimum/gap/padding budgets and row fit. Gallery is the named independently scrolling list; root remains the page scroll owner. | Search input, Search, Upload, row Open; filename and all required row metadata |
| Screen2 root, chrome and detail content | Preserve existing shell; ResponsiveRoot, NestedVisibleChildren, TouchTarget44, HorizontalReflow, ScrollableRoot, LongestLabelFit, ContrastPairs | Verify 320×568 and 1280×800 and any exact branch threshold. Builder budgets title, Back, wrapped metadata, Open and SharePoint link; no maximum metadata text length is known. | Back, Open document, SharePoint link when present, visible access status |
| Screen3 root, chrome, file selection and actions | Preserve existing shell; ResponsiveRoot, NestedVisibleChildren, TouchTarget44, HorizontalReflow, ScrollableRoot, LongestLabelFit, ContrastPairs | Verify 320×568 and 1280×800 and any exact branch threshold. Builder budgets attachment control, existing help text, Submit, Cancel/Back and status; only one attachment is permitted. | One-file attachment selection; Submit; Cancel/Back; upload limitation/status |

## Viewport Containment Contracts

| Screen | Root control | Layout variant | Width binding | Height binding | Overflow policy |
| --- | --- | --- | --- | --- | --- |
| scrListBrowse | `cntLyLbRoot` | AutoLayout | `=Parent.Width` | `=Parent.Height` | Root vertical scroll for page content; Gallery keeps its explicit list viewport/scroll affordance |
| Screen2 | `conAccessShell` | AutoLayout | `=Parent.Width` | `=Parent.Height` | Root vertical scroll |
| Screen3 | `conUploadShell` | AutoLayout | `=Parent.Width` | `=Parent.Height` | Root vertical scroll |

## Working Directory

`C:\Users\DakotaRuhl\Documents\PS-DR\contract-repository-responsive`

## Discovery Summary

- Existing screens: `Screen1`, `Screen2`, `Screen3`, `scrListBrowse`
- Layout: AutoLayout roots and nested AutoLayout on all affected screens; Screen1 is mixed AutoLayout/Gallery and out of scope
- Data sources: Connected live `Contract Exhibits`; writable/delegatable, 31 columns. Relevant schema: `ID` Number; `{IsFolder}` Boolean; `{FilenameWithExtension}`, `{Name}`, `Title`, `OData__ExtendedDescription`, `{Path}`, `{FullPath}`, `{VersionNumber}`, `{Link}` String; `Modified` DateTime. Maximum browse count unknown.
- APIs: none available in the authoring session. No verified file-create operation; do not add one.
- Imagery: none required; affected surfaces are text/data/action surfaces.

## Dispatch

| Action | Screen | Target File | YAML Key | Name Prefix | Screen Brief |
| --- | --- | --- | --- | --- | --- |
| Modify | scrListBrowse | `C:\Users\DakotaRuhl\Documents\PS-DR\contract-repository-responsive\scrListBrowse.pa.yaml` | `scrListBrowse` | `brw` | `C:\Users\DakotaRuhl\Documents\PS-DR\contract-repository-responsive\scrListBrowse.screen-plan.md` |
| Modify | Screen2 | `C:\Users\DakotaRuhl\Documents\PS-DR\contract-repository-responsive\Screen2.pa.yaml` | `Screen2` | `acc` | `C:\Users\DakotaRuhl\Documents\PS-DR\contract-repository-responsive\Screen2.screen-plan.md` |
| Modify | Screen3 | `C:\Users\DakotaRuhl\Documents\PS-DR\contract-repository-responsive\Screen3.pa.yaml` | `Screen3` | `upl` | `C:\Users\DakotaRuhl\Documents\PS-DR\contract-repository-responsive\Screen3.screen-plan.md` |

## App Changes

### Before builders

None.

### After builders

In `C:\Users\DakotaRuhl\Documents\PS-DR\contract-repository-responsive\App.pa.yaml`, change only:

```yaml
StartScreen: =scrListBrowse
```

Preserve `App.Properties.Formulas` (`nfColor`, `nfIsDark`, `nfTheme`), `OnStart` and all other App properties exactly.

## Editor State Changes

None. Preserve exact `ScreensOrder`: `Screen1`, `Screen2`, `Screen3`, `scrListBrowse`; preserve `ComponentDefinitionsOrder` as currently represented (none present).
