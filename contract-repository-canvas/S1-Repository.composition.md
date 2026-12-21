Revision: 1
Inputs:
- C:\Users\DakotaRuhl\Documents\PS-DR\contract-repository-canvas\create-design.md (Revision 1)
- C:\Users\DakotaRuhl\Documents\PS-DR\contract-repository-canvas\create-functionality.md (Revision 1)
- C:\Users\DakotaRuhl\Documents\PS-DR\contract-repository-canvas\create-screens.md (Revision 1)

# S1 — Repository

Required requirements/actions: R1, R2, R5, R6, R7; A1, A2, A6. Source stable regions: Z1, Z2, Z3.

## Concrete arrangement

Fixed top chrome contains the app identity and current **Repository** title. Below it, the main reading column places **S1.R1 Repository context** first, then **S1.R2 Browse and search results**, with **S1.R3 Repository status** adjacent to the relevant action/result boundary and above results when it carries an error, limitation, or loading state. The upload action is in the context/action area, not buried after the list.

S1.R1 is content-sized. It shows the SharePoint site/library identity, a persistent labeled search input, the search action, and an upload-start action. S1.R2 takes the remaining height and is the independent scroll owner for a long list. S1.R3 is content-sized and remains visible before substantial scrolling for active status. The ancestor page constrains the results region between fixed chrome and the bottom viewport.

Before substantial scrolling, users can see the source identity, search input/action, upload action, active status, and the first result. This prioritizes find/open over exposing many records at once.

## Region specification

### S1.R1 — Repository context (source Z1)
- Purpose/priority: establish the repository and provide the primary find and upload actions.
- Grouping/hierarchy: source identity is a small context line; search label/input/action is the primary group; upload is a distinct secondary action.
- States/actions: blank term means browse; nonblank term searches filename and available metadata only; upload enters S3 while preserving context. Selection is made on the result item, not by changing the search field.
- Narrow behavior: stack search input and action, then keep upload reachable; never remove the persistent label or source identity.

### S1.R2 — Browse and search results (source Z2)
- Purpose/priority: show filenames first and available relevant metadata second, with each item offering its open/select action at the item location.
- Grouping/hierarchy: each result is a separate readable row/card; filename is the heading, metadata is supporting content, and the open action is adjacent or immediately following it.
- States: loading, ready/browse, searching, search results, empty repository, no match, selected document, and stale/missing result on return. Empty repository explicitly differs from no match.
- Narrow behavior: one-column items; metadata wraps beneath filename; required filename remains fully accessible.
- Accessibility: logical order is filename, metadata, then open/select action. Item actions have accessible names containing the filename.

### S1.R3 — Repository status (source Z3)
- Purpose/priority: make loading, failure, no-match, entitlement, connector, schema, and unsupported-search outcomes observable.
- Content: distinguish “no items in the library” from “no matches for [term]” and from failed retrieval. The full-text limitation says: “Search supports filenames and available library metadata. Full-text PDF/body search is not available in this standard scenario.” Licensing/connector messages say the operation could not be completed under the tenant configuration and no Premium alternative was silently used.
- Placement/states: status appears directly above the affected results; after return from S2/S3, the confirmed outcome remains visible without replacing the originating query.
- Accessibility: status is announced when it changes and has explicit text/severity, not color alone.

## Focus, scrolling, and transitions

Focus enters the search label/input on launch; on return it restores the originating focus context where possible, otherwise the Repository title/status. Results scroll independently while fixed chrome and the active status remain available. Selecting an item moves to S2 with that exact record; the S2 return restores the same query/results/selection. Starting upload moves to S3 with the same context. No confirmation is placed below the list.
