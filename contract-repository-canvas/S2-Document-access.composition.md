Revision: 1
Inputs:
- C:\Users\DakotaRuhl\Documents\PS-DR\contract-repository-canvas\create-design.md (Revision 1)
- C:\Users\DakotaRuhl\Documents\PS-DR\contract-repository-canvas\create-functionality.md (Revision 1)
- C:\Users\DakotaRuhl\Documents\PS-DR\contract-repository-canvas\create-screens.md (Revision 1)

# S2 — Document access

Required requirements/actions: R3, R5, R7; A3, A6. Source stable regions: Z4, Z5.

## Concrete arrangement

Fixed top chrome shows **Document access** and a visible **Back to Repository** path. The content column places **S2.R1 Selected document** first and **S2.R2 Access status** immediately below it. There is no unrelated document list. S2.R1 is content-sized and S2.R2 is content-sized; the page scroll owner is the task content only if the selected filename/metadata or status wraps on a narrow view.

The selected filename and repository metadata remain above the open action, so the confirmation/error is spatially tied to that action. The open action is the main content action and is reachable before substantial scrolling.

## Region specification

### S2.R1 — Selected document (source Z4)
- Purpose/priority: confirm the exact item being opened and provide the open/return actions.
- Grouping/hierarchy: filename is the heading; available metadata and repository identity are supporting details; open is primary; back/cancel is secondary.
- States/actions: opening disables duplicate activation and makes no success claim; successful handoff uses the available SharePoint-supported access path; return/cancellation leaves the item unchanged.
- Narrow behavior: metadata stacks and wraps; filename remains fully readable. Open and back actions stack in an intentional order.
- Accessibility: focus order is title, metadata, open, back. The open action names the selected filename.

### S2.R2 — Access status (source Z5)
- Purpose/priority: report opened/handed off, missing, inaccessible, unsupported, connectivity failure, cancellation, or entitlement/connector limitation.
- Content: failure text says the document could not be opened and gives the observable reason when known; limitation text says the permitted standard SharePoint path is unavailable and does not invoke an unverified Premium path.
- Placement: status is directly below the selected document action and remains visible without a list scroll.
- Accessibility: status receives focus after the access request resolves; success and failure use explicit text and icon/semantics, not color alone.

## Focus, scrolling, and transitions

On entry, focus lands on the selected document heading or status, then the open action. On opening, focus moves to the status; on failure or cancellation, **Back to Repository** is immediately reachable. All return paths restore S1's originating search term, results, and selected record. A successful handoff may leave the app through the supported access path; returning still restores S1. There is no modal confirmation requirement; the status at the action location is the confirmation.
