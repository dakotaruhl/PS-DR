Revision: 1
Inputs:
- C:\Users\DakotaRuhl\Documents\PS-DR\contract-repository-canvas\create-design.md (Revision 1)
- C:\Users\DakotaRuhl\Documents\PS-DR\contract-repository-canvas\create-functionality.md (Revision 1)
- C:\Users\DakotaRuhl\Documents\PS-DR\contract-repository-canvas\create-screens.md (Revision 1)

# S3 — Upload document

Required requirements/actions: R4, R5; A4, A5, A6. Source stable regions: Z6, Z7.

## Concrete arrangement

Fixed top chrome shows **Upload document** and a visible **Back to Repository** path. The content column places **S3.R1 Upload context** first and **S3.R2 Upload status** directly below the submit/cancel action group. S3.R1 is content-sized; S3.R2 is content-sized and may take remaining space when a validation or SharePoint error is long. The form content is the page scroll owner; fixed chrome remains in place.

The required document input and supported metadata fields appear in one deliberate vertical form, followed by validation/submission and cancel actions. The submit action and its status are kept together so confirmation is never below an unrelated long form. Before substantial scrolling, the document input, required metadata, submit, and cancel actions are reachable.

## Region specification

### S3.R1 — Upload context (source Z6)
- Purpose/priority: collect a local document and supported library metadata for `Contract Exhibits`.
- Grouping/hierarchy: file selection is primary; discovered required/editable metadata follows in labeled groups; submit is primary and cancel/back is secondary.
- States/actions: upload ready, missing/invalid input, validating, submitting, and canceled before submission. Explain file/name/type/size or required-metadata validation inline near the affected field and in status.
- Narrow behavior: single-column fields, wrapped helper text, and full-width actions; labels stay visible above inputs. Do not hide supported metadata merely to fit the narrow view.
- Accessibility: focus follows document, each metadata field, submit, cancel; errors are associated with fields and summarized in status.

### S3.R2 — Upload status (source Z7)
- Purpose/priority: report authoritative SharePoint outcome after validation/submission.
- States/content: success shows the created/updated filename and available metadata; failure states that storage is not claimed and identifies permission, duplicate-name, size/type, connectivity, or metadata rejection when known; uncertain cancellation says final source state must be verified. Limitation text identifies licensing, connector, schema, or unsupported-operation constraints and says no Premium alternative is substituted.
- Placement: directly below the action group and above any return-to-repository action, so success/failure is encountered immediately after submit.
- Accessibility: status receives focus after SharePoint responds, uses explicit success/error/limitation wording, and remains readable when wrapped.

## Focus, scrolling, and transitions

On entry, focus lands on the upload heading/status, then the document input. After validation, focus moves to the first invalid field or status summary. After SharePoint responds, focus moves to S3.R2; the result includes a reachable return action. Submission prevents duplicate activation while pending. Cancel before submission returns to S1 unchanged; confirmed success returns to S1 with the exact created/updated item surfaced; failure/limitation returns with the visible outcome and never claims storage. The originating query/result context and selected record are preserved in every return.
