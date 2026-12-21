Revision: 1
Inputs:
- C:\Users\DakotaRuhl\Documents\PS-DR\contract-repository-canvas\create-functionality.md (Revision 1)

# Screen graph

The app uses the existing SharePoint site `https://enchantedrock.sharepoint.com/sites/ProjectManagement` and document library `Contract Exhibits`. The library is the source of truth. This is a new Canvas app in the blank dedicated workspace; it does not alter the existing Code App or claim that its planned, not-yet-implemented full-text PDF search is available here.

Landing screen: S1 Repository

Navigation graph:

- S1 Repository → S2 Document access when a listed document is selected for opening.
- S1 Repository → S3 Upload when the user starts a document upload.
- S2 Document access → S1 Repository on return, cancellation, or failure.
- S3 Upload → S1 Repository after cancellation, success, or failure.
- S1 remains the home for browsing and searching; S2 and S3 are related task contexts, not alternate repositories.

## S1 — Repository

Stable regions: Z1 Repository context, Z2 Browse and search results, Z3 Repository status.

Purpose: Provide the landing experience for browsing `Contract Exhibits`, searching by filename or available library metadata, selecting a document to open, and starting an upload.

Owned requirements and actions:

- R1; A1 — Browse documents.
- R2; A2 — Search repository.
- R5; A6 — Use standard SharePoint connector scenarios within Microsoft 365 entitlement limits.
- R6; A2, A6 — Keep the required search baseline to filename and available metadata; do not promise full-text PDF/body search.
- R7; A6 — Keep the experience in this new Canvas app and preserve the existing Code App boundary.

Information needed:

- The fixed SharePoint site and `Contract Exhibits` library identity.
- Returned document items, each with filename and available relevant library metadata.
- Current search term, where a nonblank term is applied only to filename and available metadata.
- Repository access status and any connector, tenant-policy, entitlement, schema, or unsupported-search limitation message.
- For each selected item, its usable repository access information and enough identity to restore that same item when returning from a related screen.

In-screen states:

- **Loading repository**: the initial read or a refresh is in progress; no completed result is implied.
- **Ready / browse results**: readable items are shown with filename and available relevant metadata. A blank search term retains browse behavior and does not imply body search.
- **Empty repository**: the library read succeeded and contains no items. This is distinct from a failed read and from no matches.
- **Searching**: a nonblank filename or available-metadata term is being evaluated.
- **Search results**: only matching repository items are shown with filename and available relevant metadata.
- **No match**: the query completed successfully but no repository items match. The active term remains visible so the user can revise or clear it.
- **Browse/search failure**: retrieval or query failed, was denied, or the source was unavailable. State that browsing/search could not be completed; do not present stale or partial data as a successful result.
- **Unsupported search limitation**: the requested query is outside the permitted standard SharePoint scenario, including body/full-text PDF search. Explain that filename and available metadata search is the supported baseline; do not substitute an unverified premium or full-text capability.
- **Entitlement or connector limitation**: tenant licensing, connector policy, permissions, or library schema prevents the operation. State the limitation and that the app does not require or silently invoke a Premium alternative.
- **Selected document**: the chosen record and its current repository context are retained while the user proceeds to S2. Selection does not itself claim that opening succeeded.

Entry and exit navigation:

- Entry is the app launch and every return from S2 or S3. On initial entry, load the library; on return, restore the originating browse/search context and selected record when it still exists.
- Selecting a document enters S2 with that exact record.
- Starting an upload enters S3 while retaining the current query/result context.
- Back/return from S2 restores this screen, the originating search term and result context, and the same selected record when applicable. It does not delete or change the item.
- Return from S3 restores the originating context; a successful upload additionally surfaces the created or updated item, while a canceled or failed upload leaves the repository unchanged unless SharePoint reports a definite source change.

## S2 — Document access

Stable regions: Z4 Selected document, Z5 Access status.

Purpose: Request and represent opening one selected repository document through the available SharePoint-supported access path.

Owned requirements and actions:

- R3; A3 — Open document.
- R5, R7; A6 — Use the permitted standard SharePoint path and keep this app separate from the existing Code App.

Information needed:

- The exact selected repository item from S1, including filename and usable repository access information.
- The originating S1 search term/result context and selected record identity for return.
- The access result and any missing, inaccessible, unsupported, connector, permission, or entitlement explanation.

In-screen states:

- **Opening**: the selected item is being requested; no successful access is claimed yet.
- **Opened / access handed off**: the document is shown through the available SharePoint-supported access behavior.
- **Missing document**: the selected item no longer resolves in the library.
- **Inaccessible document**: permissions or access policy prevents opening.
- **Unsupported document access**: the item or access behavior is not supported by the permitted scenario.
- **Access failure**: connectivity or another source error prevents opening. The failure is observable and does not masquerade as success.
- **Canceled/returned**: the user leaves without changing the repository item.
- **Entitlement or connector limitation**: the required standard SharePoint access path is unavailable under the tenant configuration; expose the limitation rather than invoking an unverified Premium path.

Entry and exit navigation:

- Entry comes only from S1 with one selected record.
- Return, cancellation, or any failure goes to S1 with the originating query/result context and selected record restored. The record is not silently replaced by another result.
- A successful handoff may leave the app through the SharePoint-supported access path; returning to the app goes to S1 with the same originating context. Opening never deletes or changes the item.

## S3 — Upload document

Stable regions: Z6 Upload context, Z7 Upload status.

Purpose: Collect a local document and supported library metadata, submit it to `Contract Exhibits`, and report the authoritative SharePoint outcome.

Owned requirements and actions:

- R4; A4 — Start document upload.
- R4; A5 — Complete document upload.
- R5; A6 — Use the standard SharePoint connector scenario without requiring a Premium license.

Information needed:

- The selected local document.
- Supported library metadata, including any fields required by the discovered library schema.
- The originating S1 query/result context and selected record, if any.
- Submission progress and SharePoint’s final created or updated item, or its rejection reason.

In-screen states:

- **Upload ready**: no submission has occurred; required document and supported metadata can be supplied.
- **Missing or invalid input**: no document, required metadata, or valid metadata is available. Identify what prevents submission; do not imply a stored item.
- **Validating**: file and metadata are being checked against known SharePoint rules.
- **Submitting**: the document is being sent to `Contract Exhibits`; completion is not claimed until SharePoint responds.
- **Upload success**: SharePoint accepted the submission. Show the created or updated repository item and its result, including available filename and metadata.
- **Upload failure**: SharePoint rejected or could not complete the submission because of permission, duplicate name, size/type, metadata validation, connectivity, or another source rule. State that storage is not claimed; SharePoint’s final state is authoritative.
- **Upload limitation**: tenant licensing, connector policy, library schema, or unsupported operation prevents submission through the permitted standard scenario. Expose that limitation and do not substitute an unverified Premium path.
- **Canceled before submission**: the user abandons the upload before submission; the repository remains unchanged.
- **Canceled or returned after an uncertain submission**: report that the final source state must be verified rather than claiming success or failure beyond the SharePoint response.

Entry and exit navigation:

- Entry comes from S1 and carries its current query/result context.
- Cancellation before submission returns to S1 with the same browse/search context and selected record; it does not create an item.
- Success returns to S1 with the originating context and the exact created or updated item surfaced in the results. The originating term is not replaced merely because the upload succeeded.
- Failure or limitation returns to S1 with the originating context and a visible outcome; no item is presented as stored unless SharePoint confirmed it.

# Representative round trips

1. **Browse → open → return**: S1 loads the library, the user selects record X, and S2 opens X. Returning from S2 restores the same S1 result context, search term (including blank), and record X. A failure or cancellation also returns to X’s repository context and leaves X unchanged.
2. **Search → open → return**: S1 has a nonblank filename/metadata term and matching records. Selecting record Y opens S2. Back restores that term, its matching-result context, and Y, not the unfiltered browse list or a different record.
3. **Search → upload → success**: S1 has an active term and selected record Z. S3 retains that context while the user submits a document. On confirmed success, S1 restores the term and selected Z and surfaces the exact created/updated upload result. It does not silently reset to an unrelated browse context.
4. **Empty/no-match → upload → return**: An empty repository or a successful no-match query leads to S3. Cancel returns to the same empty or no-match state and its query (if any). A confirmed upload returns to that context with the new item result; the app does not mislabel the prior state as a failed read.
5. **Failure/limitation → related visit → back**: From any S1 browse, search, or limitation state, a selected record may visit S2 or an upload may visit S3. Back restores the originating semantic context and exact selected record. Error and limitation messages remain observable on return; they do not become false success states.

# Coverage

- R1: S1 ready, empty, loading, and browse-failure states; A1 owned by S1.
- R2: S1 searching, search-results, no-match, and search-failure states; A2 owned by S1.
- R3: S2 opening, opened, missing, inaccessible, unsupported, failure, and canceled states; A3 owned by S2.
- R4: S3 validation, submitting, success, failure, and cancellation states; A4 and A5 owned by S3.
- R5: S1, S2, and S3 entitlement/connector limitation states; A6 has reachable outcomes in each affected context.
- R6: S1 unsupported-search limitation and blank-term browse state; A2/A6 explicitly avoid promising full-text PDF/body search.
- R7: S1 landing and all related return paths remain within the new Canvas app and do not modify or claim functionality from the existing Code App.

Status: Ready
Artifact: C:\Users\DakotaRuhl\Documents\PS-DR\contract-repository-canvas\create-screens.md
Revision: 1
