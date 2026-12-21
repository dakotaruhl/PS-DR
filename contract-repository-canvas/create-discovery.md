Revision: 2
Inputs:
- C:\Users\DakotaRuhl\Documents\PS-DR\contract-repository-canvas\create-functionality.md (Revision 1)
- C:\Users\DakotaRuhl\Documents\PS-DR\contract-repository-canvas\create-screens.md (Revision 1)
- C:\Users\DakotaRuhl\Documents\PS-DR\contract-repository-canvas\create-design.md (Revision 1)
- C:\Users\DakotaRuhl\Documents\PS-DR\contract-repository-canvas\S1-Repository.composition.md (Revision 1)
- C:\Users\DakotaRuhl\Documents\PS-DR\contract-repository-canvas\S2-Document-access.composition.md (Revision 1)
- C:\Users\DakotaRuhl\Documents\PS-DR\contract-repository-canvas\S3-Upload-document.composition.md (Revision 1)
- C:\Users\DakotaRuhl\Documents\PS-DR\contract-repository-canvas\App.pa.yaml (current blank app; read-only input)
- C:\Users\DakotaRuhl\Documents\PS-DR\contract-repository-canvas\Screen1.pa.yaml (current blank app; read-only input)
- C:\Users\DakotaRuhl\Documents\PS-DR\contract-repository-canvas\create-discovery.md (Revision 1)
- Active Canvas authoring session evidence (2026-12-14): data source `Contract Exhibits`, Connected, Writable, Delegatable

# Discovery result

Target environment: `62de1dae-885c-ef41-84dc-9a67b8a6ec01`.
Requested source: SharePoint site `https://enchantedrock.sharepoint.com/sites/ProjectManagement`,
document library `Contract Exhibits`.

The active Canvas authoring session now exposes the real `Contract Exhibits` source as
Connected, Writable, and Delegatable. The verified source schema has 31 columns,
including `ID` Number, `Title` String, `Created`/`Modified` DateTime, `Author` and
`Editor` Records, `OData__ExtendedDescription` String, `{FilenameWithExtension}`,
`{FullPath}`, `{Link}`, `{Name}`, `{Path}`, and `{VersionNumber}` Strings, plus
`{IsFolder}` Boolean and other returned SharePoint fields. This replaces the
Revision 1 authoring-session gap. No separate API is exposed in the session
(`Available APIs: 0`); the connected SharePoint source is the authoritative
read/write contract.

## Region/action-to-candidate mapping

| Stable region/action | Exact candidate query identity | Material fit and limitation |
|---|---|---|
| S1/Z1, search | `ModernTextInput` (React family) | Provides text output, search type, delayed/focus-out output, required state, and accessible label. It cannot contain child controls. Filter only returned filename and metadata fields. |
| S1/Z1, upload-start; S2/Z4, open/back; S3/Z6, submit/cancel | `ModernButton` (React family) | Provides `OnSelect`, disabled/edit/view display modes, accessible label, and primary/secondary/outline appearances. It cannot contain children. |
| S1/Z2, browse/search results | `Gallery`, `Variant: Vertical` (Classic family) | Supports child controls, item selection, item-level open actions, and a scrollbar; suitable for filename, metadata, and open action rows. Builders must configure and validate the selected variant. |
| S1/Z2, card alternative | `ModernCardGallery` (React family) | Provides table `Items`, selected record, loading/empty text, accessible item labels, and scrollbar, but cannot contain children. Use only if the card-level selection is sufficient; `Gallery` is the safer candidate for explicit item open actions. |
| S1/Z3, S2/Z5, S3/Z7, status | `ModernText` (React family) | Suitable for readable status and limitation text; status announcement/focus behavior must be validated during build. |
| Shared shell and scroll owners | `GroupContainer`, `Variant: AutoLayout` (Classic family) | Supports child containment, child focus, vertical/horizontal layout, and vertical overflow scrolling. Feasible for fixed chrome plus one deliberate content/list scroll owner per screen. |
| S2/Z4, document access handoff | `ModernLink` (React family) | Accepts a URL and wrapped link text, so it can hand off the returned `{Link}` or equivalent URL. It is not a document viewer and must not be used when no usable URL is returned. |
| S3/Z6, local file selection | `ModernAttachments` (React family) | Provides attachment table output, add/remove/error events, accepted types, and size/count limits. It supplies the file input but does not replace the SharePoint source write operation. |

## Verified SharePoint data and action contract

The source identifier is exactly `Contract Exhibits`; its verified capabilities are
Connected, Writable, and Delegatable. The schema contract includes:

- Stable identity: `ID` Number; repository title: `Title` String.
- Filename/path/access: `{FilenameWithExtension}`, `{Name}`, `{FullPath}`,
  `{Link}`, and `{Path}` Strings; `{IsFolder}` Boolean.
- Audit/metadata: `Created` and `Modified` DateTime, `Author` and `Editor`
  Records, `OData__ExtendedDescription` String, and `{VersionNumber}` String.
- Additional returned fields include content type, drive and identifier fields,
  moderation/sensitivity fields, thumbnail data, checkout fields, and image tags.

Browse is feasible by binding results to the connected source, excluding folders
when the item contract requires files, and rendering filename plus returned relevant
metadata. Search is feasible against `{FilenameWithExtension}`, `{Name}`, `Title`,
`OData__ExtendedDescription`, and other explicitly returned searchable metadata.
Blank input retains browse behavior. Delegation is available, but the precise
delegation of each predicate and runtime row/page behavior remains a builder/runtime
validation concern; the app must not imply that body contents were searched.

Open is feasible as a SharePoint handoff using the returned `{Link}` when present,
with `{FullPath}` or another returned repository URL as a fallback only when its
runtime behavior is verified. Missing URL, permission failure, stale item, or
unsupported access remains an observable failure. A PDF viewer is optional and
cannot generalize access to all file types.

Upload is feasible through the verified Writable `Contract Exhibits` source:
`ModernAttachments` can collect the local file, and the configured SharePoint
write path can create/update the library item with only supported fields. The
session exposes no API operation metadata, so exact Power Fx operation shape,
required/editable column rules, duplicate-name behavior, file-size/type limits,
and uncertain-completion handling remain to be verified during configuration.
SharePoint remains authoritative; no success is shown before its response.
`OData__ExtendedDescription` and other fields are not assumed editable merely
because they are returned by the schema.

Full-text PDF/body search is explicitly out of scope. The supported baseline is
filename and returned-library-metadata search; no Premium, indexing, or body-search
alternative is substituted.

## Data bounds and scroll/paging feasibility

S1/Z2 is an **unbounded connected SharePoint library list**. Exact maximum is
**unknown**: the connected schema and Delegatable capability are verified, but
the current session provides no row count, connector page-size contract, or
per-predicate delegation proof. Invariants are that browse results are a subset
of non-folder items returned from `Contract Exhibits`, and nonblank search results
match the selected filename/returned-metadata predicate. Any change to library
size, source schema, delegation behavior, paging/row limits, or query predicate
invalidates this decision.

Use the bounded results viewport with `Gallery` as the independent list scroll
owner; preserve server/delegated filtering where supported and do not assume the
whole library is loaded. Paging or refresh behavior must surface source failures
and must not present partial results as a complete repository. S2 and S3 retain
task-content scrolling only when wrapping requires it.

## Composition feasibility and confirmation

The Revision 1 composition remains feasible with a fixed shared shell, fixed
navigation chrome, one content/list scroll owner per screen, and status directly
at the affected action. S1/Z2 owns list scrolling; S2 and S3 own task-content
scrolling as needed. S2 and S3 retain visible Back to Repository actions.

No custom modal is required. Confirmation remains inline in S2/Z5 or S3/Z7,
which keeps focus placement, background behavior, and return behavior explicit.
Pending actions disable duplicate submission; resolved status receives focus.
The discovered `GroupContainer` containment/focus contract supports this
composition without a background-blocking overlay.

## Mock-data contingency

No mock replacement is needed for the normal connected-source flow. If the
connected source is unavailable during build or demonstration, a clearly labeled
local contingency may use stable `ID`, `Title`, `FileName`, `Link`, `FullPath`,
`Path`, `Modified`, `Editor`, `Description`, and `IsFolder` fields to exercise
browse, filename/metadata filtering, open-link simulation, and upload-result
states. Such records and mutations are not live SharePoint data, do not prove
permissions or licensing, and do not persist cross-device. The real source must
remain authoritative when available.

## Conformance mappings and decisions

- R1/A1 → S1/Z1-Z3: connected `Contract Exhibits`, `Gallery` Vertical,
  `ModernText`, `ModernButton`, and `GroupContainer`; loading, empty, and
  failed-read states remain distinct.
- R2/A2/R6 → S1/Z1-Z3: filter `{FilenameWithExtension}`, `{Name}`, `Title`,
  `OData__ExtendedDescription`, and other returned metadata; full-text/body
  search is an explicit limitation.
- R3/A3 → S2/Z4-Z5: `ModernLink` or `ModernButton` with returned `{Link}` or
  verified fallback URL; source permissions and URL availability govern success.
- R4/A4-A5 → S3/Z6-Z7: `ModernAttachments` plus `ModernButton` and the
  connected Writable source; exact write parameters and library validation remain
  configuration/runtime checks.
- R5/A6 → all screens: connected standard SharePoint source; no Premium
  alternative is silently substituted.
- R7 → all screens: the blank Canvas app remains separate from the existing Code App.
- Design/composition → fixed shell, one content/list scroll owner, visible source
  and limitation text, 44 px action-target intent, wrapped metadata, and status
  focus after completion/failure. Confirmation remains inline.

Document-dependent choices: control nesting, focus, and scroll behavior depend on
the described control identities and must be rechecked if the catalog changes.
Search/upload field editability, operation parameters, duplicate behavior, and
delegation/paging depend on the connected SharePoint contract and must be
rechecked if the source schema, source identity, or session capabilities change.

## Approval

Status: Approved
Revision tuple: functionality@1, screens@1, design@1, S1-Repository.composition@1, S2-Document-access.composition@1, S3-Upload-document.composition@1, discovery@2
Evidence: User approved the refreshed plan using the verified Writable and Delegatable `Contract Exhibits` source, with filename/metadata search and no full-text PDF search.

## Completion

Status: Ready
Artifact: C:\Users\DakotaRuhl\Documents\PS-DR\contract-repository-canvas\create-discovery.md
Revision: 2
