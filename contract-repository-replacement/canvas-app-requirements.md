# Canvas App Original Request Contract

Contract version: 1
Target device: Responsive

## Original Request

"I am looking to connect the library to this new application template. I have added the data source with a connector service account (svc-pp-spo@erock.com). It has access to the library. There is no upload option, just showing the library and all it's items. The library is currently empty, but it will contain PDFs and other documents that represent customer contracts. We need to try and let this search function find text in these documents and return them as results. That is the main function. I know many columns will be empty at first, but I will get with the business customer and request needed metadata later. Carefully follow instructions provided by the powerappsui website to implement our library as the data source."

The user selected all search words in any order, per-user SharePoint permissions, and visible unavailable placeholders for absent metadata. The user approved preserving the responsive table, replacing sample rows with live library browsing, opening item links, using a paged document-search flow, and making unsupported filters and sorts non-misleading. There is no upload functionality.

## Change and Preservation Contract

- Requested delta: Replace seeded sample rows and metadata-only prefix search with live Contract Exhibits browsing and indexed content search. Example: searching `CIO reviewed` finds `Generative AI Policy.pdf` if the caller is permitted.
- Allowed changes: `scrTableReadOnly.pa.yaml`, necessary `App.pa.yaml` shared state, and the added `ContractExhibitsDocumentSearch` flow binding. Adapt existing labels, search, filters, rows, empty states and navigation; add minimal controls for search, paging and error states as necessary. Do not modify the SharePoint library.
- Preserve: Existing screen identity, supported control types and versions, unrelated app formulas, visual palette, responsive shell and scroll ownership. No sample data in the live result view; no upload or unsupported record mutations.
- Affected dependencies: Connected `Contract Exhibits`; the existing screen and `nfSeedTblItems`, `nfTbl*` formulas; the Power Apps-triggered flow. The coordinator owns shared app state and compilation; the screen builder owns only the screen.
- Feasibility: The connected library exposes ID, Title, Created, Modified, `{FilenameWithExtension}`, `{Link}`, `{IsFolder}` and helper columns; the helper columns are not reliably populated. Do not use the helpers as a complete file filter or rely on nondelegable system-field filters for a complete library. Blank browsing must use the live source, including not-yet-indexed items, and not a truncated local collection. Verify folder behavior and paging at runtime.
- Search flow: `ContractExhibitsDocumentSearch.Run(text: String, number: Number)` returns `status`, `results` (JSON string), `hasMore` (Boolean), `limitReached` (Boolean), and `message`. Offset increases by 25; SharePoint limits StartRow to 50000. The intended result JSON is an array of SharePoint result rows whose `Cells.results` contains `Key` and `Value`; relevant keys are `Filename`, `Title`, `Path`, `LastModifiedTime`, and `ListId`. The flow is enabled for testing and its SharePoint connection is configured as provided by each run-only user. The POST flow itself and its output shape remain untested; do not claim runtime success.
- Security: App browsing and flow searches must honor each caller's own SharePoint access. The service-account connection was used for the stopped draft only; run-only connection behavior and direct browsing must be verified with one permitted and one restricted account before release.
- Evidence: Successful content search, blank browsing independent of indexing, open link, no results, error and clear paths, paging including the limit, accessible controls and phone/desktop layout, and permitted/restricted identities. Search indexing may lag and scanned files may require OCR. Unsupported metadata, filters and sorts must not imply that they work.

## Capability Inventory

| Requirement key | Original request clause | Capability family | Required outcome / scope | Required action(s) | Scenario(s) | Specialized contract mappings |
| --- | --- | --- | --- | --- | --- | --- |
| R-BROWSE | Show the live library and all its items without upload | Data lifecycle; Integration | Direct, nontruncated live browsing including unindexed items; preserve caller permissions | A-BROWSE | S-BROWSE; S-EMPTY; S-ERROR | Live unbounded source; folder behavior requires runtime verification |
| R-SEARCH | Find document text using all entered words in any order | Data exploration; Integration | Search indexed library documents via the flow; expose success, empty and errors | A-SEARCH; A-CLEAR | S-SEARCH; S-NOMATCH; S-ERROR; S-CLEAR | Indexing lag and OCR limitations |
| R-PAGING | Preserve search result access beyond one page | Data exploration | Next and previous pages, 25-row offsets, visible 50000-offset limit | A-NEXT; A-PREVIOUS | S-PAGE; S-LIMIT | Search results are not a complete unindexed browse |
| R-OPEN | Open an actual selected document or library item | Files; Data lifecycle | Use the selected row's actual link, not a mock ID | A-OPEN | S-OPEN | Stable source link or search Path |
| R-METADATA | Missing business metadata must be visibly unavailable | App shell; Data lifecycle | No seeded category, status, owner, amount or due date; do not offer unsupported filters or sorts as working | A-BROWSE; A-SEARCH | S-UNAVAILABLE | No inferred business fields |
| R-RESPONSIVE | Work on mobile and full screen using the read-only table template | App shell | Preserve template visual style with reachable controls | A-BROWSE; A-SEARCH; A-OPEN | S-PHONE; S-DESKTOP | Existing responsive shell |
| R-SECURITY | Respect each user's SharePoint permissions | Security; Integration | Use caller connections for browsing and search, without sharing service-account access | A-BROWSE; A-SEARCH | S-PERMITTED; S-DENIED | Two-identity runtime gate before release |
