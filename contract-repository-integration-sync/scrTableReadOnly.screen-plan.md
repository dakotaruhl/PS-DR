# Screen Plan: Contract Exhibits

## Assignment

- Action: Modify
- Target file: `C:\Users\DakotaRuhl\Documents\PS-DR\contract-repository-integration-sync\scrTableReadOnly.pa.yaml`
- YAML key: `scrTableReadOnly`
- Control name prefix: `Cex`

## Current State

The existing responsive read-only table uses seeded `colTblItems`, local title/item-key prefix search, status/category filters, legacy synthetic metadata and sort controls. `btnTroRowOpen` currently emits placeholder notification text instead of opening a record. The current YAML already has `lblTroTitle.Text: ="Contract Exhibits"` from a prior builder pass; preserve it. The screen has an AutoLayout root `conTroRoot`, scrollable `conTroGutter`, and a `Gallery` named `galTroRows` with `Variant: Vertical`. Its current row hierarchy, Light/Dark tokens, screen identity and existing control names are preservation-sensitive.

## Change and Preservation Contract

| Field | Screen contract |
|---|---|
| Requested delta | Replace sample rows/prefix search with live browsing and indexed content search with paging. Keep compact rows but allow filename ellipsis; selecting a row expands accessible details showing the full real name, correct source identity, actual open action and Close action. |
| Allowed changes | This screen only: seed call, gallery Items/row bindings, unsupported filters/sorts, search/clear/paging/error/empty behavior, selected-item details/close/open and affected local layout. Add minimal controls under `Cex`. No source, flow, App formula, library or connection edits. |
| Preserve | Screen key/name, retained control names/keywords/versions, theme tokens, responsive root, `conTroGutter` scroll owner, gallery/table structure and compact rows. Row filename may ellipsize; selected details must show full name and identity. Keep static Title/Modified headings but hide their unverified sort actions; browse reads the direct source without a local sort. No upload, mutations, mocks or unrelated cleanup. |
| Affected dependencies | `Contract Exhibits`, `ContractExhibitsDocumentSearch`, seed call, `galTroRows`, selected identity/details state, row fields/open handler, legacy filters/sorts and `conTroEmpty`. |
| Assumptions and limitations | Source and API schemas below are tool-backed. The user expressly supplies per-user validation as an assumption for static authoring only; do not describe identity testing as observed. Preserve caller-owned SharePoint connections; no connection changes are in scope. The connected browse-source identity is not observed; original requirements say svc-pp-spo was added. The flow API is discoverable, so its screen binding/error handling can be authored while the flow is Stopped. Published reference points to admin, saved unpublished draft points to svc-pp-spo, and run-only was reported provided by each user. Do not start, publish or change the flow. Owner-run POST results do not prove app invocation or caller permissions. These facts block runtime readiness/security claims, not static screen authoring. |
| Evidence | Implement and statically trace every owned action/scenario in the index. Builder reports actual YAML evidence and numeric narrow-phone/desktop budgets. Runtime evaluation: NOT RUN. Asynchronous Gallery query failures are not independently detected/classified; the no-row message stays neutral, while only a caught explicit Refresh failure is labeled an error. |

## Implementation vs Deployment Boundary

- Static implementation is authorized: bind the screen to the already-discovered `ContractExhibitsDocumentSearch.Run` API, implement search/paging state, and render explicit errors for invocation failure, non-`ok` status and invalid payload. The current Stopped flow makes runtime search unavailable; do not hardcode its current status into the screen or claim success. Its state is not a reason to withhold the screen YAML.
- Use two separate mutually exclusive galleries: `galTroRows.Items` is the direct live source `='Contract Exhibits'`; `galCexSearchRows.Items` is the local search page `=locCexRows`. Do not mix source types or sort expressions in either `Items`.
- When the active gallery has no rendered rows, show the approved neutral message (“The library may be empty, loading or unavailable”) and a Refresh action. Do not claim that a Gallery read completed, that the library is empty, or that an asynchronous fetch error was detected. A caught error from an explicit `Refresh('Contract Exhibits')` must instead produce a visible browse error, even if prior rows remain.
- Preserve the caller-connection requirement for both the existing browse source and flow; do not edit connections or substitute the published admin reference as a security design. The user-supplied per-user-validation assumption is sufficient for this static implementation contract only, not a verified security claim.
- Runtime search is not promised to work while the flow is Stopped. The published admin reference and unknown browse connection identity remain deployment/security validation issues. No one is authorized by this brief to start, publish, or modify the flow or connections. Any later activation/release requires separate authorization and runtime verification.
- Compact row names may use ellipsis. Selecting a row must display its full real file name and the matching source identity in a readable details surface, plus separate Open and Close actions. Browse identity is raw `ID:Number`; search identity is the exact returned `Path` locator because the flow response does not return item ID. Never present `ListId` as an item ID.

## Changes

1. Remove the screen's call to `nfSeedTblItems()`; do not use `colTblItems` or any sample/helper collection for this screen. The App formula itself is preserved and left unused.
2. With no submitted query, bind existing `galTroRows.Items` directly to `'Contract Exhibits'` with no `If`, sort, filter, helper predicate, local collection or cap. Do not `ClearCollect`, `FirstN`, hide folders or impose a local maximum.
3. Keep a separate `galCexSearchRows` with `Items = locCexRows`; it is visible only for submitted search results and never mixes the live source with the in-memory page. Both galleries share the existing `conTroBody` bounds and are mutually exclusive. Duplicate the compact row presentation as needed, but each row template binds only its own source shape and has its own explicit Details event; both write the same screen-local selected-item state using browse raw `ID` or search exact `Path`.
4. Hide the existing Title/Modified sort buttons and retain their static headings. The direct browse gallery uses source default order; do not claim a sorted order or use an unverified conditional sort. Search remains in flow order. Remove status/category filters and unsupported synthetic Owner/Status/Category/Amount/DueDate sort affordances.
5. On explicit nonblank Search, pass the complete query and current numeric offset to `ContractExhibitsDocumentSearch.Run`. Search semantics are all entered words in any order; do not use the former local StartsWith filter. Start a new query at offset 0. Normalize actual returned rows into the shared page shape below, using the `Cells.results` Key/Value fields; do not invent values or silently truncate a malformed/oversized page.
6. Add distinct Previous and Next actions. Each page is 25 rows; Previous subtracts 25 and never goes below zero. Next requires `hasMore=true`, `limitReached=false`, and a target offset no greater than 50,000. At offset 50,000 it is unavailable. Advance state only after an `ok` response and valid payload.
7. With no browse rows currently rendered, show neutral text stating the library may be empty, still loading or unavailable, and provide an explicit Refresh path. Do not infer completion or a definite empty/error result from `IsEmpty('Contract Exhibits')` or from a delayed Gallery read. If an explicit `Refresh('Contract Exhibits')` raises an error caught by `IfError`, show a separate visible error status even when previously loaded rows remain; clear it only on a successful explicit refresh or when leaving browse mode. Search no-match and search errors remain distinct.
8. Clear search resets the input, submitted query, offset, page rows, flags and search error, and returns to direct browsing. The same retained clear button is labeled `Clear search` in search mode and `Refresh library` in blank-query browse mode; its browse-mode event explicitly refreshes and surfaces a caught Refresh failure. A failed next/previous request must not claim a new page or advance its cursor; leave a truthful visible retry path.
9. The compact row's `Details` action captures the exact current row and opens the selected-details surface. Browse selection retains raw `ID:Number`; search selection retains exact returned `Path:String` as its locator. Do not use implicit gallery default selection or `ListId` as an item ID.
10. Put a visible, keyboard/screen-reader reachable `Details` action in each compact row. `btnTroRowOpen` remains the browse action; the search gallery has a separate `Cex`-prefixed action.
11. The selected-details surface displays the full actual filename with wrapping and the correct source identity: browse shows source `Contract Exhibits` plus the current row's raw numeric ID; search shows source plus exact returned Path, explicitly a locator because no item ID is returned. Include separate Open and Close actions. Close and any new search/page/clear reset the selection to prevent stale details.
12. Open from details using the selected row's actual browse `{Link}` or search `Path`. If target is blank, do not launch a synthetic URL. Do not treat folders as documents; display actual browse `{IsFolder}` and leave folder-open behavior for runtime verification.
13. Keep business Owner, Status, Category, Amount and Due date visibly `Unavailable` on both browse and search rows at phone and desktop widths. Do not substitute Created By/Author for business Owner. Retain live Title/filename/modified fields where supplied.

## Screen-local State Contract

All state is owned by `scrTableReadOnly`; no App-global variable or collection is needed.

| State | Type | Owner / initialization | Producer and transition | Consumers / reset |
|---|---|---|---|---|
| `locCexQuery` | Text | Initialize blank in this screen's `OnVisible` | Search captures the submitted nonblank query; Clear resets to blank | Selects which independent gallery is visible and identifies the query used by both paging actions; cleared by A-CLEAR |
| `locCexOffset` | Number | Initialize to 0 in `OnVisible`; valid values are multiples of 25 from 0 through 50,000 | New search sets 0; successful Next/Previous commits +25/-25; failure does not falsely advance | Flow StartRow, page status and action eligibility; Clear resets to 0 |
| `locCexRows` | Table of records `{Title:String, Filename:String, Path:String, LastModifiedTime:String, ListId:String}` | Initialize empty in `OnVisible` | Replace only after a successful, valid response containing at most the 25-row service page; a new query clears old-query rows | Search-only `galCexSearchRows`; Clear resets empty. `ListId` is not an item key |
| `locCexStatus` | Text; `Browse`, `Loading`, `Success`, `Empty`, or `Error` | Initialize `Browse` in `OnVisible` | Search/page events update through loading and then the actual result status; invalid payload/non-ok/invocation error becomes `Error` | Empty/error/paging visibility and message; Clear sets `Browse` |
| `locCexHasMore` | Boolean | Initialize false in `OnVisible` | Set from last successful flow response only | Next eligibility; Clear resets false |
| `locCexLimitReached` | Boolean | Initialize false in `OnVisible` | Set from last successful flow response only | Limit message and Next eligibility; Clear resets false |
| `locCexMessage` | Text | Initialize blank in `OnVisible` | Set to a useful returned `message` or safe generic error on failure; clear on successful response/Clear | Visible status/error presentation; never use as proof of success |
| `locCexBrowseError` | Boolean | Initialize false in `OnVisible` | Set true only when an explicit `Refresh('Contract Exhibits')` raises a caught error; clear before retry, after successful explicit Refresh, or when entering search mode. Do not infer it from Gallery page loading/failure. | Gates `lblCexBrowseError`; independent of whether prior browse rows remain visible |
| `locCexDetailsVisible` | Boolean | Initialize false in `OnVisible` | Explicit row Details action sets true; Close and query/page/clear transitions set false | Gates `conCexDetails` |
| `locCexSelectedMode` | Text; blank, `Browse` or `Search` | Initialize blank in `OnVisible` | Row Details action sets mode from the current gallery source; reset when selection closes or source/page changes | Selects correct identity/field bindings |
| `locCexSelectedId` | Number, blank when not a browse selection | Initialize blank | Capture raw `ThisItem.ID` only for browse row selection; clear on search selection/close/reset | Browse detail identity; never derive from title or row position |
| `locCexSelectedPath` | Text, blank when not a search selection | Initialize blank | Capture exact `ThisItem.Path` only for search-row selection; clear on browse selection/close/reset | Search detail identity/locator; do not substitute `ListId` |
| `locCexSelectedName` | Text | Initialize blank | Capture actual `{FilenameWithExtension}` or parsed `Filename` from the exact selected row | Full name in detail surface; no ellipsis there |
| `locCexSelectedTarget` | Text | Initialize blank | Capture actual `{Link}` or `Path` from the exact selected row | Details Open action; clear with selection |

On a failed page fetch, preserve the last committed offset/rows/flags and expose the failure plus a way to retry that same transition; do not imply the attempted page loaded. On a new-query failure, do not show prior-query rows as current results. Query edits before pressing Search do not mutate the active query/page. Close details and clear selected identity whenever a new search, Next, Previous or Clear changes the result context. `galTroRows` is the browse-only source viewer; `galCexSearchRows` is the search-page-only viewer. Never use one `Items` expression to switch between the external source and local page table.

## Layout and Visual Impact

- Applied policies: Preserve ResponsiveRoot/NestedVisibleChildren and the existing ScrollableRoot owner; apply HorizontalReflow, TouchTarget44, GalleryRows, LongestLabelFit and ContrastPairs to changed toolbar, paging and row regions.
- Breakpoint source: Preserve `conTroRoot.Width = Parent.Width`, `Height = Parent.Height` and the existing scroll owner. For changed descendants, use wrapping or a proven nested local `Parent.Width` branch; do not add a new `App.Width`-only layout breakpoint or state-captured width. Leave unrelated existing breakpoint formulas untouched.
- Instance-specific measurements: Both mutually exclusive galleries occupy the existing `conTroBody` bounds; current viewport is 480 px (`nfTbl.RowH * nfTbl.Rows`, with 48 px rows). Preserve compact rows; builder supplies numeric budgets for both row templates, search/paging, neutral no-row text, explicit-refresh error status and row actions. Include `lblCexBrowseError` in the existing `conTroCard` vertical height budget only while visible, so it remains visible without overlaying rows or escaping the outer scroll region. Expanded details wrap and remain reachable through existing `conTroGutter` scrolling; no nested scroll owner. Builder supplies narrow-phone and full-screen desktop evidence.
- Text fit: Compact filename may ellipsize. Selected details must wrap/auto-grow to show the entire real filename and source identity without clipping. The exact neutral browse copy and explicit-refresh error must fit; preserve all five visible `Unavailable` fields and fit Details, Close/Open, Refresh/Clear, search and paging labels.
- Visual contract: Use the shared plan's current `nfTheme`, typography, spacing, surface and action tokens. Do not introduce imagery or a new palette.
- Record presentation: Browse gallery binds only live `Contract Exhibits` fields; search gallery binds only normalized page fields. Compact row may ellipsize the real filename. Expanded details show the complete `{FilenameWithExtension}`/`Filename`, plus `Contract Exhibits` and raw browse `ID:Number` or exact search `Path:String` locator. Keep both row Details actions, Close and Open reachable in both layouts.

## Required Record Fields

| Field key | Record surface | Required field | Source field | Bound control | Exact formula | Placement and visibility |
|---|---|---|---|---|---|---|
| BROWSE-ID | Browse row | Stable source identity | `ID:Number` | Existing row scope | Preserve raw identity semantics | Keep bound to current source row; not a substitute for visible name |
| BROWSE-TITLE | Browse row | Actual title | `Title:String` | Existing `lblTroName` or equivalent retained row display | Builder binds actual value; blank title falls back only to actual filename | Full visible identity |
| BROWSE-FILENAME | Compact browse row | Actual filename | `{FilenameWithExtension}:String` | Existing row display | Bind actual value; compact display may ellipsize | Details action immediately exposes full name |
| BROWSE-DETAIL-NAME | Selected browse details | Full actual document name | `{FilenameWithExtension}:String` | New `lblCexDetailsName` | Bind exact selected row's full value | Wrap/auto-grow; no ellipsis or clipping |
| BROWSE-DETAIL-ID | Selected browse details | Correct source identity | `Contract Exhibits.ID:Number` | New `lblCexDetailsIdentity` | Bind raw ID of the row explicitly selected | Show with source label; same identity as selected name/open target |
| BROWSE-MODIFIED | Browse row | Last modified | `Modified:DateTime` | Existing date column role | Builder binds actual typed value | Visible on phone and desktop |
| BROWSE-KIND | Browse row | Folder/document indication | `{IsFolder}:Boolean` | Existing/new row role | Builder binds actual boolean | Visible; no folder exclusion |
| BROWSE-LINK | Selected details action | Actual open target | `{Link}:String` | New `btnCexOpen` | Launch selected-row link only | Separate Open item action |
| SEARCH-TITLE | Search row | Actual result title | Parsed `Title:String` | New `Cex`-prefixed search-row label | Bind normalized search page row only | Full visible identity |
| SEARCH-FILENAME | Compact search row | Actual result filename | Parsed `Filename:String` | New `Cex`-prefixed search-row label | Bind normalized search page row only; compact display may ellipsize | Search Details action immediately exposes full name |
| SEARCH-DETAIL-NAME | Selected search details | Full actual document name | Parsed `Filename:String` | New `lblCexDetailsName` | Bind exact selected result's full filename | Wrap/auto-grow; no ellipsis or clipping |
| SEARCH-MODIFIED | Search row | Returned modified time | Parsed `LastModifiedTime:String` | New `Cex`-prefixed search-row label | Bind returned text or explicitly normalized value | Visible on phone and desktop |
| SEARCH-PATH | Selected details identity/open target | Actual result path/locator | Parsed `Path:String` | New `lblCexDetailsIdentity` / `btnCexOpen` | Display and launch exact selected path | Source-labeled locator; API does not provide item ID; `ListId` is not item ID |
| META-OWNER | Browse and search row | Business owner | Not present as a business field | Existing browse display and new Cex search label | Exact visible value: `="Unavailable"` | Visible at every supported width; do not use Author |
| META-STATUS | Browse and search row | Business status | Not in source/flow contract | Existing browse display and new Cex search label | Exact visible value: `="Unavailable"` | Visible at every supported width; no status filter |
| META-CATEGORY | Browse and search row | Business category | Not in source/flow contract | Existing browse display and new Cex search label | Exact visible value: `="Unavailable"` | Visible at every supported width; no category filter |
| META-AMOUNT | Browse and search row | Contract amount | Not in source/flow contract | Existing browse display and new Cex search label | Exact visible value: `="Unavailable"` | Visible at every supported width; no amount sort |
| META-DUE | Browse and search row | Due date | Not in source/flow contract | Existing browse display and new Cex search label | Exact visible value: `="Unavailable"` | Visible at every supported width; no due-date sort |

## Controls to Add

- `conCexSearchField`: `GroupContainer`, `Variant: AutoLayout`, to group visible query label and existing `txtTroSearch`.
- `conCexPaging`: `GroupContainer`, `Variant: AutoLayout`, for page status and previous/next actions; it is not a new scroll owner.
- `lblCexSearchLabel`: `ModernText`, visible label `Search document text`.
- `btnCexSearch`: `ModernButton`, submits the nonblank current query.
- `galCexSearchRows`: `Gallery`, `Variant: Vertical`, bound only to the committed `locCexRows` page and occupying the same `conTroBody` bounds as `galTroRows`.
- `conCexSearchRow`: `GroupContainer`, `Variant: AutoLayout`, the search gallery's sole row-template child; its children use only search-page fields.
- Search gallery row controls, all under the `Cex` prefix: combined identity label `lblCexSearchName`, modified label `lblCexSearchModified`, five `Unavailable` labels, and `btnCexSearchDetails`. Bind only normalized search-page fields; the Details action captures the row's exact `Path` locator.
- `btnCexPrevious` / `btnCexNext`: `ModernButton`, distinct page transitions with required eligibility gates.
- `lblCexPage`: `ModernText`, reports current search page/offset and truthful limit/error status without claiming a total result count.
- `lblCexBrowseError`: `ModernText` visible status for a caught explicit browse `Refresh` failure; place outside the overlapping gallery/empty-state region so it remains visible when previously loaded rows are present. It may use the safe generic message when no useful error text is available.
- `conCexDetails`: `GroupContainer`, `Variant: AutoLayout`, a selected-item details surface inside existing scroll content; no nested scroll owner.
- `lblCexDetailsName` and `lblCexDetailsIdentity`: `ModernText`, labeled full filename and exact source identity/locator.
- `btnCexOpen` and `btnCexCloseDetails`: `ModernButton`, separate actual-item open and close actions with accessible names.

Keep controls inside the existing responsive root. Do not put children inside ModernButton. Builder selects local properties and geometry from direct metadata.

## Controls to Remove

- Remove unsupported status/category filter affordances: `btnTroF1`, `btnTroF2`, `btnTroF3`, `btnTroF4`, `drpTroCategory`, and the obsolete filter label.
- Remove unsupported legacy Owner/Status/Amount sort buttons (`btnTroHOwner`, `btnTroHStatus`, `btnTroHAmount`). Hide existing Title/Modified sort buttons `btnTroHName` and `btnTroHDue`; retain their sibling headings as static, noninteractive labels. Do not promise sorted browse order.
- Keep existing control names for retained controls. `btnTroClearFilters` is retained: Clear search in search mode and Refresh library in blank-query browse mode.

## Properties to Update

- Preserve existing exact `lblTroTitle.Text: ="Contract Exhibits"`; this literal is already present in the current YAML and needs no further change.
- `lblTroSub.Text` -> exact literal `="Browse all library items or search indexed document text. Indexing may lag; scanned files may require OCR."`.
- `txtTroSearch.Placeholder` -> exact literal `="Search document text (all words, any order)"`; `AccessibleLabel` -> exact literal `="Search document text; all words in any order"`. Keep existing `Control: ModernTextInput`, existing name, and its current delayed output behavior unless direct implementation evidence requires otherwise.
- `scrTableReadOnly.OnVisible` -> preserve theme/sort initialization; remove the `nfSeedTblItems()` call and obsolete filter initialization/reset. Initialize the screen-local search state in the owner screen; do not initialize it app-wide.
- `galTroRows.Items` -> exact direct-source binding `='Contract Exhibits'`; no conditional expression, `SortByColumns`, filter, helper predicate, local collection or cap.
- New `galCexSearchRows.Items` -> exact local page binding `=locCexRows`. Its row fields and Details action bind only the normalized search record; both galleries have separate Items and selection events.
- `galTroRows` / `galCexSearchRows` visibility -> mutually exclusive by submitted-query mode and current committed search rows; both occupy the existing `conTroBody` bounds. No conditional source switching inside either Items formula.
- Existing row labels -> browse gallery labels bind only live schema fields; search gallery labels bind only normalized page fields; unavailable fields remain exact `Unavailable` literals. Remove synthetic item key, category/status/owner/amount/due-date data.
- Existing `btnTroHName.Visible` and `btnTroHDue.Visible` -> exact `=false`; sibling `lblTroHName.Visible` and `lblTroHDue.Visible` -> exact `=true`; headings are static `ITEM` and `MODIFIED`, without sort markers.
- `lblTroHName.Text` -> exact `="ITEM"`; `lblTroHDue.Text` -> exact `="MODIFIED"`.
- Existing `btnTroClearFilters` -> label `Clear search` when a submitted query exists and `Refresh library` in blank-query browse mode. In browse mode explicitly Refresh and surface a caught failure; in search mode clear query/page/error state and return to direct browsing.
- Existing `btnTroRowOpen` -> retain `Classic/Button` and name as the visible, keyboard-reachable browse-row Details action. New search-row Details action captures the search row's own exact Path locator.
- New `btnCexOpen` -> open only the selected details item's actual `{Link}`/`Path`; new `btnCexCloseDetails` hides the panel and clears selected identity/state.
- Selected details surface -> show the complete filename and correct source identity, bound to the same explicitly selected row. Compact row filename may ellipsize; details filename and identity must wrap/auto-grow without truncation.
- Existing empty state -> when no browse rows are currently rendered and no explicit Refresh error is recorded, display the exact neutral text `No rows are currently visible. The library may be empty, still loading, or unavailable. Use Refresh library to try again.` Do not infer completion or classify delayed Gallery fetch errors. When an explicit Refresh call fails, show `lblCexBrowseError` as an error regardless of remaining rows. Search no-match and search error remain distinct.
- `lblTroEmptyTitle.Text` -> in browse mode exact literal `="No rows currently visible"`; `lblTroEmptyBody.Text` -> exact neutral copy above. Never show `No items yet` or `Library unavailable` based on a Gallery query.
- `btnTroEmptyClear.Text` -> `Refresh library` in browse mode, invoking the same explicit Refresh path; in search empty/error states retain the appropriate Clear search action.
- New `lblCexBrowseError` -> visible whenever `locCexBrowseError=true`, displays a clear `Library refresh failed` message and any safe available error text, and remains visible even when browse rows are still shown. The retained browse-mode Refresh action is the retry.
- `conTroRow` / row visibility -> retain compact row size; allow filename ellipsis and keep Modified, kind and five unavailable values visible at phone and desktop. Keep the Details action reachable. Preserve `galTroRows` as `Gallery` / `Variant: Vertical`.

## State-Driven Surface Visibility

| Surface key | Surface control | State predicate | Visible and hidden states |
|---|---|---|---|
| SF-NO-ROWS | Existing `conTroEmpty` | No browse rows are currently rendered and no explicit Refresh failure is recorded, or search mode has no committed rows in Loading/Empty/Error status | Browse shows only the approved neutral message plus Refresh; search distinguishes Loading, successful no-match and flow error. Never infer that a Gallery read completed. |
| SF-BROWSE-REFRESH-ERROR | New `lblCexBrowseError` | `locCexBrowseError=true`, set only by a caught explicit `Refresh('Contract Exhibits')` failure | Visible outside the gallery regardless of whether previous browse rows remain; hidden after successful explicit Refresh or when search mode starts |
| SF-SEARCH-PAGING | New `conCexPaging` | `locCexQuery` is nonblank and a submitted search page context exists | Visible only for active search; hidden during blank-query browse |
| SF-SELECTED-DETAILS | New `conCexDetails` | `locCexDetailsVisible=true` with a captured current browse ID or search Path | Visible for the selected item; hidden and selected identity cleared on Close, new query, page change or Clear |

## Required Actions

| Action | Preconditions | Entry point and event | Source and stable ID | Transition and postcondition | Mutation write set | Receipt proof set | Observer and evidence |
|---|---|---|---|---|---|---|---|
| A-BROWSE | Blank submitted query and caller-authorized source | Screen load | Direct `Contract Exhibits`; row identity `ID:Number` | `galTroRows.Items` reads the live source with no mixed query, local cap, helper filter or sort. Unindexed items are included by the source contract. No rendered rows produce only the approved neutral message, not a definite empty/error claim. | N/A | N/A | `galTroRows` and neutral no-row state; S-BROWSE, S-EMPTY, S-BROWSE-DELAYED, S-DENIED, S-SORT-DISABLED |
| A-REFRESH-BROWSE | Blank submitted query; explicit Refresh action is available | Existing browse-mode `btnTroClearFilters.OnSelect` | Direct `Contract Exhibits`; same `ID:Number` source | Clear prior browse-error state, invoke `Refresh('Contract Exhibits')`, and set the error state only if that explicit call raises a caught error. Do not claim Refresh proves a separate asynchronous Gallery read completed. | N/A | N/A | `lblCexBrowseError` clears on a successful explicit Refresh and remains visible after a caught failure regardless of rows; S-REFRESH, S-ERROR |
| A-SEARCH | Nonblank query | `btnCexSearch.OnSelect` | `ContractExhibitsDocumentSearch.Run(text:String, number:Number)`; query snapshot and result locator `Path:String` | Start at offset 0, parse actual response, show rows/no-match/error; pass all terms in any order. Search gallery uses only the committed normalized page table. | N/A | N/A | `galCexSearchRows` and explicit state; S-SEARCH, S-SEARCH-BLANK, S-NOMATCH, S-ERROR, S-UNAVAILABLE, S-PERMITTED, S-DENIED, S-SORT-DISABLED |
| A-CLEAR | A submitted search/page/no-match/error state | Search-mode `btnTroClearFilters.OnSelect` | Screen-local search state; N/A | Clear input/query/page/flags/search error and selected details; return to direct browse. Any caught Refresh failure during the return uses the separate browse-error surface. | N/A | N/A | Search input, `galCexSearchRows`, `galTroRows` and browse status; S-CLEAR, S-ERROR |
| A-NEXT | Search success, `hasMore`, not limited, next offset <=50,000 | `btnCexNext.OnSelect` | Same query + numeric offset; row `Path:String` | Fetch offset +25; commit only valid response; never fetch past 50,000 | N/A | N/A | `galCexSearchRows`/page status; S-PAGE, S-NEXT-END, S-LIMIT, S-ERROR |
| A-PREVIOUS | Search success and offset >0 | `btnCexPrevious.OnSelect` | Same query + numeric offset | Fetch offset -25; never below zero; commit only valid response | N/A | N/A | `galCexSearchRows`/page status; S-PREVIOUS, S-PREV-FIRST, S-ERROR |
| A-SELECT-DETAILS | Current browse/search row is explicitly activated | Browse: existing `btnTroRowOpen`; Search: new `btnCexSearchDetails` | Browse raw `ID:Number`; search exact `Path:String`; capture name/target from that gallery's row | Show full-name details with source label and matching identity; do not use implicit gallery selection or branch row bindings across different schemas | N/A | N/A | `conCexDetails`; S-DETAILS-BROWSE, S-DETAILS-SEARCH, S-DETAILS-RESET |
| A-CLOSE-DETAILS | Details are visible | New `btnCexCloseDetails.OnSelect` | Selected browse ID or search Path | Hide details and clear all selected identity/name/target; preserve query/page | N/A | N/A | `conCexDetails` and local state; S-DETAILS-CLOSE |
| A-OPEN | Details are visible and selected target is nonblank | New `btnCexOpen.OnSelect` | Browse `ID` + `{Link}`; search `Path` (not `ListId`) | Open exactly the item represented by the displayed identity/name; no synthetic URL | N/A | N/A | Details identity and platform target; S-OPEN, S-OPEN-NOLINK, S-DENIED |

## Data Entry Label Contracts

| Required input | Persistent visible label | Shared field region |
|---|---|---|
| `txtTroSearch` document query | Exact literal `Search document text` | New `conCexSearchField` containing label and input |

## Functional Test Scenarios

| Scenario | Given | When | Then | Evidence surface | Boundary or negative case |
|---|---|---|---|---|---|
| S-BROWSE | Permitted items exist, including an unindexed item | Open screen with blank query | Direct-source `galTroRows` includes actual items without mock rows/helper filtering | `galTroRows` | Runtime completeness pending |
| S-EMPTY | Caller-visible library is empty | Open the screen | Neutral text says no rows are currently visible and the library may be empty, loading or unavailable; Refresh remains reachable | `conTroEmpty` and Refresh action | No definite empty claim |
| S-BROWSE-DELAYED | No browse rows have rendered yet, including a delayed or unobserved Gallery fetch failure | Open or remain on browse view | The same neutral message and Refresh appear; no definite empty or async-error claim is made | `conTroEmpty`, `galTroRows` and Refresh action | Does not claim Gallery query completion |
| S-REFRESH | Browse mode is active | Activate Refresh library and the explicit `Refresh('Contract Exhibits')` call returns without a caught error | Clear prior browse-error status and retain direct-source browsing; do not claim the separate Gallery query has completed | `lblCexBrowseError` and `galTroRows` | Gallery read may remain pending/unobserved |
| S-SEARCH | Indexed document matches all query terms | Submit `CIO reviewed`, then reversed term order | Flow receives full query; only actual returned page displays, with actual title/file/path | Flow, `galCexSearchRows`, status | Index lag/OCR and all-term behavior require runtime verification |
| S-SEARCH-BLANK | Query is empty or whitespace | Attempt Search | No flow call occurs; blank-query mode remains direct `galTroRows` browse | Search control and browse gallery | Search is disabled or visibly gated |
| S-NOMATCH | Flow returns `status=ok`, `results='[]'`, `hasMore=false` | Submit a no-match query | Show no-match, not error | `galCexSearchRows` and search empty state | Do not fabricate a row |
| S-ERROR | Explicit browse `Refresh` raises a caught error, or search invocation/status/JSON/page shape fails | Activate Refresh, submit or page a query | Caught Refresh failure appears as a visible browse error even if old browse rows remain; search errors stay distinct; malformed rows are not shown and failed page cursor is not advanced | `lblCexBrowseError`, search status and paging state | An asynchronous Gallery failure without a caught Refresh error stays in the neutral no-row state |
| S-CLEAR | Query, later page, no-match or search error is active | Clear search | Query, page rows, offset, flags and search error reset; direct browse returns; any caught Refresh failure appears separately | Input, both galleries and browse status | No reseed or stale search rows |
| S-PAGE | Offset 0 response has `hasMore=true` | Next | Same query requests offset 25; page updates only on valid success | Flow and `galCexSearchRows` | Failed page leaves truthful cursor |
| S-PREVIOUS | Current successful offset is 25 | Previous | Same query requests offset 0 and returns first page | Flow and `galCexSearchRows` | Never negative |
| S-PREV-FIRST | Current successful offset is 0 | Inspect/attempt Previous | Previous is disabled/hidden; no negative offset is requested | Pager and `locCexOffset` | No request below zero |
| S-NEXT-END | Current successful response has `hasMore=false` | Inspect/attempt Next | Next is disabled/hidden; no additional call is made | Pager and response flags | Distinct from the 50,000 offset ceiling |
| S-LIMIT | Search approaches StartRow maximum | Continue Next while allowed | Offset may reach 50,000; no request above it; limit is visible and Next unavailable | Pager and response flags | No inferred overall result total |
| S-DETAILS-BROWSE | A live browse row is explicitly selected | Activate its Details action | Details show full `{FilenameWithExtension}`, source `Contract Exhibits`, and that row's raw numeric `ID` | `conCexDetails` | No implicit default selection, display-name lookup or cross-row identity |
| S-DETAILS-SEARCH | A search result row is explicitly selected | Activate its Details action | Details show full returned `Filename`, source `Contract Exhibits`, and exact returned `Path` locator | `conCexDetails` | Search response has no item ID; `ListId` is not an item ID |
| S-DETAILS-CLOSE | Selected details are visible | Activate Close details | Hide details and clear selected identity/name/target; preserve current query/page | `conCexDetails` | No stale selection remains |
| S-DETAILS-RESET | Details are open for item A | Select item B, submit a new query, page, or clear | Rebind only to explicitly selected B or close/reset before query/page context changes; never show A under B | Panel and selected state | No stale ID/path/open target |
| S-OPEN | Selected details show an item with its actual target | Activate Open item in details | Opens the target belonging to the displayed selected identity | `btnCexOpen` and detail identity | No mock URL or ID |
| S-OPEN-NOLINK | Selected details have no usable link/path | Attempt open | No fabricated launch; action disabled or truthful unavailable result | Details Open action | `ListId` is not a link |
| S-UNAVAILABLE | Business metadata absent | Render browse and search rows | Owner/status/category/amount/due all show `Unavailable`; no false filters/sorts | Both row templates and headings | Author is not business Owner |
| S-PHONE | Narrow phone viewport | Browse, select details, close, search and page | Only the active browse or search gallery displays; compact rows may ellipsize; details, neutral no-row copy, Refresh and explicit-refresh error remain reachable through existing outer scrolling | Root, both mutually exclusive galleries, status and details | Builder supplies numeric budgets; very long names may extend vertical scrolling |
| S-DESKTOP | Full-screen desktop viewport | Browse, select details, close and search | Only the active gallery displays; compact table remains intact and expanded details show full name/identity with reachable Close/Open | Header, both galleries, pager and details | Builder supplies numeric budgets |
| S-PERMITTED | User-supplied assumption says per-user access is validated | Browse/search as permitted caller | Static screen preserves caller-scoped connection requirements; runtime must show only caller-authorized content | Data-source and flow run-only config | Runtime-only acceptance; assumption is not independent test evidence and does not block writing screen YAML |
| S-DENIED | Caller lacks access to an item | Browse/search/open | No shared admin/service privilege reveals it | Source/flow/open outcome | Runtime-only acceptance; published flow currently references admin, a deployment gate rather than a static-authoring blocker |
| S-SORT-DISABLED | Browse or search rows are available | Inspect Title/Modified headings | Headings are static, sort actions are hidden, browse uses direct source order and search retains flow order | Static headings, hidden sort buttons and both galleries | No delegation or ordering claim is made |

Runtime evaluation: NOT RUN.

## Imagery Assignments

None.

## Relevant Data Source Schemas

- `Contract Exhibits` — Connected, reported Writable/Delegatable; app behavior is read-only. Fields used:
  - `ID`: Number; stable source identity.
  - `Title`: String.
  - `Created`, `Modified`: DateTime; `Modified` is displayed but not sorted in this plan.
  - `{FilenameWithExtension}`: String.
  - `{Link}`: String; actual browse open target.
  - `{IsFolder}`: Boolean; do not filter folders away.
- Do not use unpopulated helper columns as complete file filters. Do not substitute `Author`/Created By for a business-owner field.
- Live browse classification: connected, live, read-only in this UI, unbounded/maximum unknown; direct delegable gallery source, no local collection or cap. Library additions/removals/metadata and caller permission changes invalidate displayed browse data.
- Flow page classification: current-query search response, maximum 25 records per service page; total result count unknown, offset ceiling 50,000. Search index changes, query changes, permission changes and paging invalidate page content. Do not treat a page size as a dataset maximum.
- Normalized page shape, all Text unless stated: `Title`, `Filename`, `Path`, `LastModifiedTime`, `ListId`. `ListId` is not a unique item key. Actual flow response nests each field under `Cells.results` records with `Key` and `Value`; malformed or over-limit data must not be silently truncated.
- Missing business metadata fields: owner, status, category, amount and due date are unavailable; they must remain visibly unavailable, never seeded.

## Relevant API Details

- Exact connector/API: `ContractExhibitsDocumentSearch`.
- Exact operation: `Run(text:String, number:Number)`.
- Inputs: `text` is the complete search query; `number` is numeric StartRow/offset.
- Outputs: `status:String`, `results:String` (JSON text), `hasMore:Boolean`, `limitReached:Boolean`, `message:String`.
- Runtime response evidence supplied: successful owner-run query `CIO reviewed`, offset 0, with SharePoint Search POST success; `status=ok`; JSON string result rows use `Cells.results` Key/Value entries for Title, Path, Filename, LastModifiedTime and ListId; `hasMore=false`, `limitReached=false`. No-match returned `status=ok`, `results='[]'`, `hasMore=false`.
- Paging contract: 25-row offset increments; StartRow maximum 50,000. App call, parser, errors and multi-page behavior are not runtime-verified.
- Operational limitation: flow currently Stopped; published reference points to admin; saved unpublished draft points to svc-pp-spo; run-only configuration was reported as provided by each run-only user. Do not start, publish, or change it. Preserve requirement for caller-owned SharePoint/run-only connection; the user's prior-validation statement is an assumption, not observed identity evidence.

## Required Variants

- New `GroupContainer` search-field, paging and selected-details groups: `AutoLayout`.
- New `conCexSearchRow`: `GroupContainer` `AutoLayout`; it is the search gallery's sole row-template child.
- Existing `galTroRows` and new `galCexSearchRows`: `Gallery` `Vertical`; the new gallery uses the same fixed row viewport as the existing gallery.
- No ModernButton variant is required.

## Control Decisions

- Exact `describe_control` query `Gallery` — target existing `galTroRows` and new `galCexSearchRows`; preserve the existing `Control: Gallery`, `Variant: Vertical`, name and version/keyword contract; new gallery uses `Control: Gallery`, `Variant: Vertical`. Keep both viewport-bounded and mutually exclusive in the existing `conTroBody` bounds. Browse `Items` is the direct live source; search `Items` is only `locCexRows`.
- Exact query `ModernTextInput` — target existing `txtTroSearch`; preserve `Control: ModernTextInput`, name and existing version/keyword contract. Its new submitted-query semantics do not authorize a control upgrade.
- Exact query `ModernButton` — targets new `btnCexSearch`, `btnCexSearchDetails`, `btnCexPrevious`, `btnCexNext`, `btnCexOpen`, and `btnCexCloseDetails`; use returned creation keyword `Control: ModernButton`. It cannot contain child controls; keep all actions pointer/keyboard reachable.
- Exact query `ModernText` — targets new `lblCexSearchLabel`, `lblCexPage`, `lblCexBrowseError`, `lblCexDetailsName`, `lblCexDetailsIdentity`, and search row roles `lblCexSearchName`, `lblCexSearchModified`, `lblCexSearchOwner`, `lblCexSearchCategory`, `lblCexSearchStatus`, `lblCexSearchAmount`, and `lblCexSearchDue`; use returned creation keyword `Control: ModernText`.
- Exact query `GroupContainer` — targets new `conCexSearchField`, `conCexPaging`, `conCexDetails`, and `conCexSearchRow`, all `Variant: AutoLayout`; preserve current AutoLayout/ManualLayout keywords and variants on retained containers.
- Exact query `Classic/Button` — target existing `btnTroRowOpen`; preserve `Control: Classic/Button`, name and existing version/keyword contract while replacing placeholder behavior with a visible `Details` row action. Do not change its control family.
- Existing screen controls retain names and creation keywords unless specifically listed under Controls to Remove. Current YAML has no explicit version suffix on these instances; do not add or normalize one.
- Material constraints: keep compact source-specific rows under their own mutually exclusive galleries in the same existing `conTroBody` viewport; do not use conditional/mixed Items formulas, local browse staging, or a new scroll owner. Modern buttons are leaves; the visible search label shares a field group with its input; browse/search Details handlers capture only the row's own schema and feed the same typed selected-item state. A no-row browse state is neutral; explicit Refresh failure has an independent visible status.
