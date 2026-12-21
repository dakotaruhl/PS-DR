# Canvas App Plan

## Mode

EDIT

## Requirements

Use the immutable approved contract in `C:\Users\DakotaRuhl\Documents\PS-DR\contract-repository-integration-sync\canvas-app-requirements.md` (Contract version 1; Responsive). The approved delta replaces seeded rows and metadata-only prefix search with live Contract Exhibits browsing, indexed all-words-in-any-order search through `ContractExhibitsDocumentSearch`, actual-item opening, truthful unavailable metadata, and working paging. The original intent and approval remain coordinator-owned and unchanged.

## Change and Preservation Contract

| Field | Contract |
|---|---|
| Requested delta | Replace seeded rows and title/item-key prefix search with all-items live SharePoint browsing and indexed content search. Keep compact rows but allow the filename to ellipsize; selecting a row expands accessible details with its full real name, correct source identity, actual open action and close action. |
| Allowed changes | Modify only `scrTableReadOnly.pa.yaml`: replace the seed call and sample-bound gallery, remove unsupported filters/sorts, add search/paging, selected-item details/close/open, live fields, truthful unavailable metadata, and error/empty/boundary states. No library, connection or flow edits. |
| Preserve | Screen key `scrTableReadOnly`, existing control names/keywords/versions unless removed as unsupported, Light/Dark `nfTheme`, responsive root, `conTroGutter` scroll ownership, gallery/table structure and compact rows. Row filename may ellipsize; selected details must show the full value. Do not expose unverified Title/Modified sort actions; retain static headings and direct source order. No upload, CRUD, helpers, mocks or unrelated App formula changes. |
| Affected dependencies | `Contract Exhibits`, `ContractExhibitsDocumentSearch.Run`, existing `nfSeedTblItems()` call, `galTroRows`, selected-row identity/details/open/close state, row fields/open handler, legacy filters/sorts and empty-state observers. This dispatch owns the screen only; the coordinator owns shared App/editor changes and final integration. |
| Assumptions and limitations | The API operation and schemas are tool-confirmed, so the screen can be authored against the existing API. The user expressly supplies per-user validation as an assumption for this static implementation; neither the browse connection identity nor caller tests were independently observed. Preserve caller-connection security without changing connections. The flow is Stopped and its published reference points to admin; its saved unpublished draft points to svc-pp-spo and run-only was reported as provided by each user. This prevents a runtime-ready/security-verified search claim, but does not prevent writing screen behavior that handles the stopped/non-ok/error response. Do not start, publish, or modify the flow. |
| Evidence required | Builder statically wires every action and visible failure/boundary state. Folder opening, flow invocation, JSON normalization, paging and independent caller permissions require runtime verification before any deployment claim. Runtime evaluation: NOT RUN. |

## Original Request Capability Inventory

| Requirement key | Original request clause | Capability family | Required outcome / scope | Required action(s) | Observer(s) | Scenario(s) |
|---|---|---|---|---|---|---|
| R-BROWSE | Show the live library and all its items without upload | Data lifecycle; Integration | Direct, delegable, unbounded browse from `Contract Exhibits`, including not-yet-indexed items; use caller permissions; do not filter on unpopulated helpers | A-BROWSE; A-REFRESH-BROWSE | `galTroRows` bound directly to the connected source; row fields, neutral no-row state and explicit-refresh error status | S-BROWSE; S-EMPTY; S-BROWSE-DELAYED; S-REFRESH; S-ERROR; S-DENIED |
| R-SEARCH | Find document text using all entered words in any order | Data exploration; Integration | Submit the full nonblank query to the search flow; show actual returned page, no-match, error and clear paths; indexing/OCR caveats remain truthful | A-SEARCH; A-CLEAR | `galCexSearchRows`, query/page status, and flow response state | S-SEARCH; S-SEARCH-BLANK; S-NOMATCH; S-ERROR; S-CLEAR; S-PERMITTED; S-DENIED |
| R-PAGING | Preserve search result access beyond one page | Data exploration | 25-row offsets; previous and next are distinct; honor `hasMore`, `limitReached` and the 50,000 StartRow ceiling without truncating or duplicating a page | A-NEXT; A-PREVIOUS | `galCexSearchRows`, page status, `locCexOffset` and flow response flags | S-PAGE; S-PREVIOUS; S-PREV-FIRST; S-NEXT-END; S-LIMIT; S-ERROR |
| R-OPEN | Open an actual selected document or library item | Files; Data lifecycle | Open the selected item's actual SharePoint `{Link}` in browse mode or search result `Path`; never use a mock ID | A-OPEN | `conCexDetails` and `btnCexOpen` bound to the explicitly selected row identity/target | S-OPEN; S-DENIED; S-OPEN-NOLINK |
| R-METADATA | Missing business metadata must be visibly unavailable | App shell; Data lifecycle | Show `Unavailable` for absent owner, status, category, amount and due date; do not invent values or make unsupported filters/sorts look actionable | A-BROWSE; A-SEARCH | Visible browse/search row fields; filter and sort affordances | S-UNAVAILABLE |
| R-RESPONSIVE | Work on mobile and full screen using the read-only table template | App shell | Preserve the responsive table shell and scroll owner; keep query, paging, row identity, unavailable fields and open action reachable at phone and desktop widths | A-BROWSE; A-SEARCH; A-OPEN | `conTroRoot`, `conTroGutter`, search controls, mutually exclusive browse/search galleries and row actions | S-PHONE; S-DESKTOP |
| R-SECURITY | Respect each user's SharePoint permissions | Security; Integration | Browse and search must use the invoking user's own SharePoint access, never a shared admin/service-account privilege | A-BROWSE; A-SEARCH | Connected source and flow run-only connection behavior | S-PERMITTED; S-DENIED |
| R-SORT-VALID | Regression-sensitive existing Title/Modified sort affordances | Data exploration | Do not claim or expose sorting while delegation of the conditional sort is unverified; retain static headings and direct source order. Search remains in flow order. | A-BROWSE; A-SEARCH | Static browse/search headings; no active sort affordance | S-SORT-DISABLED |
| R-DETAILS | Approved clarification: expandable details for selected documents | Data lifecycle; App shell | Keep compact rows; on selection show full actual file name, correct source identity and a close action; details and opening remain bound to the selected source row | A-SELECT-DETAILS; A-CLOSE-DETAILS; A-OPEN | `conCexDetails`, selected identity state and detail fields | S-DETAILS-BROWSE; S-DETAILS-SEARCH; S-DETAILS-CLOSE; S-DETAILS-RESET; S-PHONE; S-DESKTOP |

## Requirement Coverage

| Requirement | Planned affordance | Fidelity |
|---|---|---|
| Browse every library item, including items not yet indexed | Direct `Contract Exhibits` gallery Items binding when query is inactive; no local collection, record cap, helper filter or sample rows | Exact static source contract; runtime completeness and folder behavior pending |
| Search all words in any order | Explicit Search action passes the complete query to `ContractExhibitsDocumentSearch.Run` | Exact requested interaction; flow's matching semantics require runtime verification |
| Search result paging | Separate Previous/Next actions using offsets of 25, `hasMore`, `limitReached` and the 50,000 offset boundary | Exact contract; multi-page runtime behavior pending |
| Open the actual item | Browse uses `{Link}`; search uses the returned `Path` | Exact target binding intent; runtime link behavior pending |
| Show absent business metadata as unavailable | Display literal `Unavailable`; do not map synthetic Owner/Status/Category/Amount/DueDate values | Exact |
| Responsive read-only table | Retain screen shell, existing root/scroll strategy and gallery; reflow affected row content without hiding required values/actions | Exact intent; builder supplies viewport measurements |
| Per-user access | Preserve caller-scoped data-source and flow requirements; no connection edits | User-supplied assumption is sufficient for static screen authoring only; independent verification not performed; current flow configuration is a separate runtime/deployment limitation |
| Truthful browse sort | Keep static Title/Modified headings but hide their unverified sort actions; browse reads the direct source without a local sort, and search retains flow order | Exact approved safety behavior; ordering controls remain disabled pending delegation evidence |
| Full filename and source identity | Compact row may ellipsize; select to expand accessible details showing full source-backed name and identity, plus close/open actions | Exact |

## Required Record Fields

| Field key | Screen | Record surface | Required field | Source field | Presentation requirement |
|---|---|---|---|---|---|
| BROWSE-ID | Contract Exhibits | Browse row | Stable source identity | `Contract Exhibits.ID` — Number | Retain raw ID for row identity; never display as a substitute for title/filename |
| BROWSE-TITLE | Contract Exhibits | Browse row | Library title | `Title` — String | Show actual title when populated; use actual filename as the visible identity fallback if title is blank |
| BROWSE-FILENAME | Contract Exhibits | Compact browse row | Actual file name | `{FilenameWithExtension}` — String | May ellipsize in compact row; selected-item details show the complete value |
| BROWSE-MODIFIED | Contract Exhibits | Browse row | Last modified | `Modified` — DateTime | Show the actual date/time value in the existing table style |
| BROWSE-KIND | Contract Exhibits | Browse row | Folder/document indication | `{IsFolder}` — Boolean | Distinguish the source value; do not filter folders out |
| BROWSE-LINK | Contract Exhibits | Selected details action | Actual open target | `{Link}` — String | Launch the selected browse row's actual link; no substituted/mock target |
| SEARCH-TITLE | Contract Exhibits | Search row | Search-result title | Parsed `Title` — String | Show the actual result title; if absent, do not fabricate one |
| SEARCH-FILENAME | Contract Exhibits | Compact search row | Search-result file name | Parsed `Filename` — String | May ellipsize in compact row; selected-item details show the complete value |
| SEARCH-MODIFIED | Contract Exhibits | Search row | Search-result modified time | Parsed `LastModifiedTime` — String | Show the returned value; do not present as a typed DateTime unless normalized by the builder |
| SEARCH-PATH | Contract Exhibits | Selected details identity/action | Actual search result path/locator | Parsed `Path` — String | Show and launch the selected result's exact path; `ListId` is not an item ID |
| BROWSE-DETAIL-NAME | Contract Exhibits | Selected browse details | Full actual document name | `{FilenameWithExtension}` — String | Display full value with wrapping; never ellipsize the details value |
| BROWSE-DETAIL-ID | Contract Exhibits | Selected browse details | Correct source identity | `Contract Exhibits.ID` — Number | Display actual numeric item ID with source label; keep selection bound by raw ID |
| SEARCH-DETAIL-NAME | Contract Exhibits | Selected search details | Full actual document name | Parsed `Filename` — String | Display full value with wrapping; never ellipsize the details value |
| SEARCH-DETAIL-PATH | Contract Exhibits | Selected search details | Correct search-result identity/locator | Parsed `Path` — String | Display exact source path with source label; response has no item ID and `ListId` is not one |
| META-OWNER | Contract Exhibits | Browse and search row | Business owner | No business-owner field in the source/flow contract | Visible literal `Unavailable`; do not substitute Created By/Author |
| META-STATUS | Contract Exhibits | Browse and search row | Business status | Not present in the source/flow contract | Visible literal `Unavailable`; no status filter/sort |
| META-CATEGORY | Contract Exhibits | Browse and search row | Business category | Not present in the source/flow contract | Visible literal `Unavailable`; no category filter |
| META-AMOUNT | Contract Exhibits | Browse and search row | Contract amount | Not present in the source/flow contract | Visible literal `Unavailable`; no amount sort |
| META-DUE | Contract Exhibits | Browse and search row | Due date | Not present in the source/flow contract | Visible literal `Unavailable`; no due-date sort |

## State-Driven Surface Visibility

| Surface key | Owner screen | Surface control | State predicate | Visible and hidden states |
|---|---|---|---|---|
| SF-NO-ROWS | Contract Exhibits | Existing `conTroEmpty` | No browse rows are currently rendered and no explicit Refresh error is recorded, or search has a current loading/empty/error state with no page rows | Browse text is neutral: library may be empty, loading or unavailable, with Refresh; search distinguishes Loading, successful no-match and flow error. Never assert a successful empty browse read from a blank Gallery. |
| SF-BROWSE-REFRESH-ERROR | Contract Exhibits | New `lblCexBrowseError` | An explicit `Refresh('Contract Exhibits')` call raised a caught error | Visible as an error regardless of whether previously loaded browse rows remain; hidden after a successful explicit refresh or entering search mode |
| SF-SEARCH-PAGING | Contract Exhibits | New `conCexPaging` | A submitted query has a usable page state; controls individually gated by offset/flags | Visible only in active search mode; hidden in blank-query browse mode |
| SF-SELECTED-DETAILS | Contract Exhibits | New `conCexDetails` | Explicit row action has captured a valid browse ID or search Path for the current page/mode | Visible for the selected item; hidden and selection identity cleared on Close, new query, page change or Clear |

## Action Contracts

| Requested action | Preconditions | Entry point | Owner screen | Control and event | Source and stable ID | Transition and postcondition | Mutation write set | Receipt proof set | Observer and evidence |
|---|---|---|---|---|---|---|---|---|---|
| A-BROWSE | Screen is available; use the caller's authorized source connection | Initial screen | Contract Exhibits | Existing screen load; no upload or mutation | Live source; row identity `ID:Number` | `galTroRows.Items` reads the direct connected source without a conditional table expression, local collection, cap, helper filter or sort. No rendered rows produce only the approved neutral message, not a definite empty/error claim. | N/A | N/A | `galTroRows` and neutral no-row surface; S-BROWSE, S-EMPTY, S-BROWSE-DELAYED, S-DENIED, S-SORT-DISABLED |
| A-REFRESH-BROWSE | Blank submitted query; explicit Refresh action is available | Existing browse-mode refresh action | Contract Exhibits | Existing `btnTroClearFilters.OnSelect`, labeled `Refresh library` in browse mode | Live source; same `ID:Number` identity | Clear prior explicit-refresh error, invoke `Refresh('Contract Exhibits')`, and set the visible browse-error state only if that explicit call raises a caught error. A successful Refresh does not prove a separate asynchronous Gallery fetch completed. | N/A | N/A | `lblCexBrowseError` clears on a successful explicit Refresh and remains visible after a caught failure regardless of rows; S-REFRESH, S-ERROR |
| A-SEARCH | Trimmed query is nonblank; query is captured at submission | Search field and Search button | Contract Exhibits | New `btnCexSearch.OnSelect` (builder-owned formula) | `ContractExhibitsDocumentSearch.Run(text:String, number:Number)`; query snapshot and result locator `Path:String` | Reset offset to 0; call with complete query; accept only `status=ok` and valid JSON; normalize no more than the service's 25-row page without silently dropping records; show returned rows or distinct no-match/error state | N/A | N/A | Search gallery `galCexSearchRows`, visible status and response flags; S-SEARCH, S-SEARCH-BLANK, S-NOMATCH, S-ERROR, S-UNAVAILABLE, S-PERMITTED, S-DENIED, S-SORT-DISABLED |
| A-CLEAR | A submitted query/page, no-match or search-error state | Existing search-mode clear action | Contract Exhibits | Existing `btnTroClearFilters.OnSelect`, labeled `Clear search` in search mode | Screen-local query/page state; N/A | Clear input, query, page rows, offset, flags and search error; return to the direct browse gallery. A caught Refresh failure during that return uses the same explicit browse-error observer. | N/A | N/A | Search input, `galTroRows` and browse status; S-CLEAR, S-ERROR |
| A-NEXT | Active successful query; `hasMore=true`; not `limitReached`; target offset is at most 50,000 | New Next button | Contract Exhibits | New `btnCexNext.OnSelect` | Same submitted query; current `locCexOffset:Number`; `Path:String` identifies each open target | Request offset +25; advance only after a valid response; do not issue another page beyond the 50,000 offset ceiling; on failure retain a truthful retryable cursor/error state | N/A | N/A | `galCexSearchRows` and page status reflect the requested successful page only; S-PAGE, S-NEXT-END, S-LIMIT, S-ERROR |
| A-PREVIOUS | Active successful query; offset >0 | New Previous button | Contract Exhibits | New `btnCexPrevious.OnSelect` | Same submitted query; current `locCexOffset:Number` | Request offset -25, never below 0; update page state only after valid response | N/A | N/A | Search gallery and page status show the earlier page; S-PREVIOUS, S-PREV-FIRST, S-ERROR |
| A-SELECT-DETAILS | Current browse/search row is explicitly activated | Compact row Details action | Contract Exhibits | Browse: existing `btnTroRowOpen`; search: new `btnCexSearchDetails` | Browse gallery: raw `ID:Number`; search gallery: exact returned `Path:String` locator; capture name/target from the activated row | Capture only the activated row's source identity/name/target and show its details; no implicit Gallery.Selected/default selection or cross-source Items formula | N/A | N/A | `conCexDetails` shows the matching full name and identity; S-DETAILS-BROWSE, S-DETAILS-SEARCH, S-DETAILS-RESET |
| A-CLOSE-DETAILS | Details panel is visible for a captured item | New Close details button | Screen-local selected-item context | New `btnCexCloseDetails.OnSelect` | Selected source identity is the captured browse ID or search Path | Hide details and clear all selected-item values; leave current browse/search query and page intact | N/A | N/A | `conCexDetails` hidden and no stale selected identity; S-DETAILS-CLOSE |
| A-OPEN | Details are visible and their current selected row has a nonblank actual target | Open item button inside details | Browse: `Contract Exhibits.ID:Number`, `{Link}:String`; search: `Path:String` locator | New `btnCexOpen.OnSelect` | Open exactly the item represented by the displayed selected identity/name. If target is blank, do not launch a fabricated URL; permission behavior remains caller-scoped | N/A | N/A | Detail identity and platform open target; S-OPEN, S-OPEN-NOLINK, S-DENIED |

## Mutation Lifecycle Evidence

None — all requested actions are read, search, paging, clear or open; no record mutation is requested.

## Mutation Field Ledger

None — no mutation actions.

## Functional Test Matrix

| Scenario | Given | When | Then | Evidence surface | Boundary or negative case |
|---|---|---|---|---|---|
| S-BROWSE | Library contains permitted items, including an item not yet indexed | Open the screen with a blank query | Actual library entries appear from the direct source, without helper-field filtering, local cap or seeded rows | `galTroRows` and current row fields | Unindexed items still appear; runtime/source permissions remain to be verified |
| S-EMPTY | Caller-visible library is empty | Open the screen | Neutral text says the library may be empty, loading or unavailable, with an explicit Refresh path; it does not assert a completed empty read | `conTroEmpty` and Refresh action | No false empty classification |
| S-BROWSE-DELAYED | No browse rows have rendered yet, including a delayed or unobserved Gallery fetch failure | Open or remain on the browse view | The neutral message says the library may be empty, loading or unavailable and offers Refresh; no definite empty or async-error claim is made | `conTroEmpty`, `galTroRows` and Refresh action | The app does not claim Gallery read completion |
| S-REFRESH | Browse is active and no explicit-refresh error is currently recorded | Activate Refresh library and the explicit `Refresh('Contract Exhibits')` call returns without a caught error | Clear prior browse-error status; retain direct-source browse; do not claim this proves the separate Gallery query has completed | `lblCexBrowseError` and `galTroRows` | Gallery read may still be pending/unobserved |
| S-SEARCH | Caller can access a document matching all terms | Submit `CIO reviewed`, then submit those words in reversed order | Flow is called with each complete query; only actual returned rows are shown, including `Generative AI Policy.pdf` when it is returned and permitted | Flow response, `galCexSearchRows`, search status | Search index delay and OCR limitations are disclosed; order behavior is runtime verification, not asserted here |
| S-NOMATCH | Submitted query has no indexed matches | Submit the query | `status=ok`, `results=[]`, `hasMore=false` is shown as no matches, not as an error | Empty-state/status text and response state | Distinguish from a failed call |
| S-ERROR | Explicit browse `Refresh` raises a caught error, or search invocation/status/JSON/page shape fails | Activate Refresh, submit or page a query | A caught Refresh failure appears as a visible browse error even if old browse rows remain; search failures remain distinct, malformed rows are not shown, and failed page cursor is not advanced | `lblCexBrowseError`, search status and paging state | A delayed/asynchronous Gallery fetch without a caught explicit Refresh error is not mislabeled; it remains in the neutral no-rows state |
| S-CLEAR | Search, no-match, error or later-page state is active | Activate Clear search | Query, result page, offset, flags and search error clear; direct live browse is restored; a caught Refresh failure is shown separately | Search input, `galTroRows` and browse status | Does not reseed or retain stale search rows |
| S-PAGE | At offset 0, service reports `hasMore=true` | Activate Next | Same query is sent at offset 25; valid returned page replaces the prior page and page status updates | API call, `locCexOffset`, gallery | No local truncation; page fetch error does not falsely advance |
| S-PREVIOUS | At offset 25 after a successful page | Activate Previous | Same query is sent at offset 0; page status and rows return to the first page | API call, `locCexOffset`, gallery | Offset never drops below 0 |
| S-PREV-FIRST | Current successful offset is 0 | Inspect/attempt Previous | Previous is disabled/hidden; no negative offset is requested | Pager and `locCexOffset` | No request below zero |
| S-NEXT-END | Current successful response has `hasMore=false` | Inspect/attempt Next | Next is disabled/hidden; no additional call is made | Pager and response flags | Distinct from the 50,000 offset ceiling |
| S-LIMIT | Search reaches the maximum allowed StartRow | Continue paging while the flow reports more | Offset 50,000 is the maximum; Next is not offered/called beyond it and a clear limit state is visible | `limitReached`, `hasMore`, page status | At offset 49,975 a valid next request to 50,000 may occur; no request above 50,000 |
| S-DETAILS-BROWSE | A live browse row is explicitly activated | Select the row | Expand details with the full actual `{FilenameWithExtension}`, source `Contract Exhibits`, and that row's raw numeric `ID` | `conCexDetails` and captured browse ID | No Gallery.Selected/default selection or cross-row identity |
| S-DETAILS-SEARCH | A search result row is explicitly activated | Select the row | Expand details with the full returned `Filename`, source `Contract Exhibits`, and exact returned `Path` locator | `conCexDetails` and captured search Path | Flow does not return item ID; `ListId` must not be presented as one |
| S-DETAILS-CLOSE | Selected details are visible | Activate Close details | Hide details and clear selected identity/name/target; preserve current query/page | `conCexDetails` and local state | No stale selection remains |
| S-DETAILS-RESET | Details are open for item A | Select item B, submit another query, page, or clear | Details either rebind only to explicitly selected B or close/reset before query/page context changes; never show A under B's row | Detail panel and selected identity | No stale source ID/path or open target |
| S-OPEN | Selected details show a current browse/search item with an actual link/path | Activate Open item in details | The target belonging to the displayed selected identity is opened | `btnCexOpen` and detail identity | Folder behavior and caller-permission behavior require runtime verification |
| S-OPEN-NOLINK | Selected details have no usable link/path | Activate or inspect Open item | No fabricated target is launched; action is unavailable or visibly reports target unavailable | Details action | Must not use `ListId` or a synthetic URL |
| S-UNAVAILABLE | Browse/search rows have no business owner/status/category/amount/due values | Render rows | All five values read `Unavailable`; no mock data, unsupported filters, or false sort affordances appear | Row fields and headers | Do not substitute Author/Created By for business owner |
| S-PHONE | Narrow phone viewport | Browse, select details, close, search and page | Compact rows may ellipsize; expanded details show the complete name and correct identity, with Close/Open reachable through existing outer scrolling | Existing shell, compact gallery row and details panel | Builder reports numeric budgets; very long names may extend the vertical scroll |
| S-DESKTOP | Full-screen desktop viewport | Browse, select details, close and search | Compact table remains intact; expanded details show full name/identity and reachable Close/Open actions | Header, rows and details panel | Builder reports affected numeric budgets |
| S-PERMITTED | User-supplied assumption: per-user access is validated | Browse and search as a permitted caller | Static implementation preserves caller-scoped connection requirements; runtime must show only caller-authorized content | Data-source and flow connection configuration | Runtime-only acceptance; assumption is not independent test evidence and does not block static YAML authoring |
| S-DENIED | Caller is not authorized for an item | Browse, search or open | No admin/service-account privilege is substituted; unauthorized content is not exposed and any denial follows caller-authorized behavior | Data-source/flow result or platform open | Runtime-only acceptance; published admin reference remains an unresolved deployment gate; not a static-authoring blocker |
| S-SEARCH-BLANK | Search input is blank or whitespace | Activate/attempt Search | No flow call occurs; blank-query mode remains the direct `galTroRows` browse, and Search is unavailable or visibly gated | Search control and `galTroRows` | No accidental empty-query search |
| S-SORT-DISABLED | Browse or search rows are available | Inspect Title/Modified headings | Headings are static, sort actions are hidden, browse uses the direct source's order and search retains flow order | Static headings, hidden sort buttons and both galleries | No delegation or ordering claim is made |
Runtime evaluation: NOT RUN.

## Data Entry Label Contracts

| Required input | Persistent visible label | Shared field region |
|---|---|---|
| Document-text query (`txtTroSearch`) | Exact text: `Search document text` | New `conCexSearchField` AutoLayout group; visible label and existing input are colocated |

## Layout Budget Contracts

| Screen / container | Applied policies | Instance-specific measurements | Protected controls |
|---|---|---|---|
| `scrTableReadOnly` / existing root and scroll content | ResponsiveRoot (preserve existing valid root), NestedVisibleChildren, ScrollableRoot, HorizontalReflow, TouchTarget44, ContrastPairs | Preserve `conTroRoot.Width = Parent.Width`, `Height = Parent.Height`; preserve `conTroGutter` as the sole vertical scroll owner. Builder computes actual search/pager/details/error-status minimums and numeric budgets at narrow phone and desktop widths; details full name/identity wrap and remain reachable without nested scrolling. | Search, Refresh/Clear, Previous/Next, neutral no-row state, explicit-refresh error, selected details, full filename/source identity, separate Close/Open, all five unavailable values |
| `galTroRows` and `galCexSearchRows` row templates | GalleryRows, LongestLabelFit | Existing `galTroRows` remains `Variant: Vertical` and directly bound to the live source; new search gallery uses `Variant: Vertical` and is bound only to `locCexRows`. Both occupy the existing `conTroBody` bounds and are mutually exclusive. Current viewport is 480 px with 48 px rows; builder supplies numeric bounds, row/action budgets and phone reflow evidence. Compact filenames may ellipsize. | Browse `ID`/Modified/kind and search `Path`/returned fields; visible Details action and five `Unavailable` values |

## Viewport Containment Contracts

| Screen | Root control | Layout variant | Width binding | Height binding | Overflow policy |
|---|---|---|---|---|---|
| `scrTableReadOnly` | Existing sole visible root `conTroRoot` | AutoLayout / Vertical | `conTroRoot.Width: =Parent.Width` | `conTroRoot.Height: =Parent.Height` | Preserve existing nested scroll owner `conTroGutter.LayoutOverflowY: =LayoutOverflow.Scroll`; do not add another scroll owner |

## Working Directory

`C:\Users\DakotaRuhl\Documents\PS-DR\contract-repository-integration-sync`

## Discovery Summary

- Existing screens: `scrTableReadOnly`
- Layout: Existing responsive AutoLayout shell with nested scroll owner; gallery row templates use AutoLayout row content.
- Data sources: Connected `Contract Exhibits`; API `ContractExhibitsDocumentSearch`.
- Tool evidence: source is Connected and reports Writable/Delegatable; read schema lists `ID:Number`, `Title:String`, `Created:DateTime`, `Modified:DateTime`, `{FilenameWithExtension}:String`, `{Link}:String`, `{IsFolder}:Boolean`. Flow `Run(text:String, number:Number)` returns `hasMore:Boolean`, `limitReached:Boolean`, `message:String`, `results:String`, `status:String`.
- Connection evidence: actual identity of the connected browse source was not observed. The immutable requirements document says the source was added with svc-pp-spo. The user's explicit per-user-validation assumption permits static screen authoring without connection changes; caller-scoped runtime behavior remains unverified.
- Flow runtime evidence supplied by user: owner run with query `CIO reviewed`, offset 0, SharePoint Search POST succeeded, `status=ok`, result is a JSON string containing SharePoint rows with `Cells.results` Key/Value records for Title, Path, Filename, LastModifiedTime and ListId; `hasMore=false`, `limitReached=false`; no-match returns `status=ok`, `results='[]'`, `hasMore=false`. The API remains discoverable for static binding while the flow is Stopped. App invocation, multi-page, parse, error and independent caller-identity tests remain unverified; runtime search must not be represented as operational until separately authorized deployment validation.

## Dispatch

| Action | Screen | Target File | YAML Key | Name Prefix | Screen Brief |
|---|---|---|---|---|---|
| Modify | Contract Exhibits | `C:\Users\DakotaRuhl\Documents\PS-DR\contract-repository-integration-sync\scrTableReadOnly.pa.yaml` | `scrTableReadOnly` | `Cex` | `C:\Users\DakotaRuhl\Documents\PS-DR\contract-repository-integration-sync\scrTableReadOnly.screen-plan.md` |

## App Changes

### Before builders

None.

### After builders

None.

## Editor State Changes

- `ScreensOrder: [scrTableReadOnly]`
- `ComponentDefinitionsOrder: None` (no component definitions are present)
