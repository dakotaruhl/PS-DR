Revision: 1
Inputs:
- create-functionality.md@1
- create-screens.md@1
- create-design.md@1
- S1-Repository.composition.md@1
- S2-Document-access.composition.md@1
- S3-Upload-document.composition.md@1
- create-discovery.md@2
- Approved revision tuple: functionality@1, screens@1, design@1, S1-Repository.composition@1, S2-Document-access.composition@1, S3-Upload-document.composition@1, discovery@2

## Screens

| Logical ID | YAML key | Target path | Unique prefix | Composition |
|---|---|---|---|---|
| S1 | Screen1 | C:\Users\DakotaRuhl\Documents\PS-DR\contract-repository-canvas\Screen1.pa.yaml | conRepo | S1-Repository.composition.md@1 |
| S2 | Screen2 | C:\Users\DakotaRuhl\Documents\PS-DR\contract-repository-canvas\Screen2.pa.yaml | conAccess | S2-Document-access.composition.md@1 |
| S3 | Screen3 | C:\Users\DakotaRuhl\Documents\PS-DR\contract-repository-canvas\Screen3.pa.yaml | conUpload | S3-Upload-document.composition.md@1 |

## Shared data/state

- Canonical source: `Contract Exhibits` (connected SharePoint document library; Connected, Writable, Delegatable).
- Source invariants: use only records from the connected source; exclude `{IsFolder}` items from document rows; do not claim body/full-text search.
- Stable identity: `ID` Number.
- Display fields: `{FilenameWithExtension}`, `{Name}`, `Title`, `{Path}`, `{FullPath}`, `{Link}`, `OData__ExtendedDescription`, `Created`, `Modified`, `{VersionNumber}`.
- App state:
  - `varSearchTerm` Text, default `""`; owned by Screen1 search input and preserved across related-screen returns.
  - `varSelectedDocument` Record from `Contract Exhibits`, default `Blank()`; owned by Screen1 selection and consumed by Screen2.
  - `varRepositoryStatus` Text, default `"Loading repository"`; owned by Screen1 browse/search state.
  - `varRepositoryError` Text, default `""`; owned by Screen1 and related operation failures.
  - `varUploadStatus` Text, default `""`; owned by Screen3 upload result and surfaced on return.
- Persistence scope: SharePoint source is cross-device source of truth; app variables are session-scoped context only.

## Dataset bounds

- `Contract Exhibits`: live/unbounded connected list. Exact maximum unknown. Browse/search results must remain a bounded scrolling gallery, preserve delegated filtering where supported, and must not present a client-side cap as the complete repository.

## Cross-screen actions

| Action | Source -> destination | Context and outcome |
|---|---|---|
| A1/A2 Browse/search | Screen1 stays on Screen1 | `varSearchTerm` drives the canonical filtered source; blank term browses files; loading, empty, no-match, error, and metadata-only limitation are visible. |
| A3 Open document | Screen1 -> Screen2 | Set `varSelectedDocument` to the selected source record; Screen2 uses `{Link}` when present and returns without changing the source. |
| A4/A5 Upload | Screen1 -> Screen3 -> Screen1 | Preserve `varSearchTerm` and selected context; Screen3 reports validation/submission result from the source; success/failure is surfaced on return. |
| Back/return | Screen2/Screen3 -> Screen1 | Preserve search term and selected record; do not reseed or clear repository state. |

## Shared presentation

- Theme: `=PowerAppsTheme`.
- Fixed shell: `GroupContainer` with `Variant: AutoLayout`, vertical direction, zero layout minimums, explicit padding, and no shadow unless intentionally set.
- Primary controls: `ModernButton`; secondary/back controls use `ButtonAppearance.Outline` or `ButtonAppearance.Subtle`.
- Search: `ModernTextInput`, `TextInputType.Search`, persistent visible text label, delayed output.
- Results: `Gallery`, `Variant: Vertical`, bounded height, visible scrollbar, one-column rows with filename, metadata, and contextual open action.
- Status: `ModernText` with explicit status wording; no color-only messaging.
- Open handoff: `ModernLink` bound to returned `{Link}` only when present.
- Upload: `ModernAttachments` plus a submit `ModernButton`; exact source write formula must be validated during screen implementation and may expose a standard-connector limitation if the control/source contract cannot create files.

## Initialization

- Coordinator-owned in `App.pa.yaml`: `StartScreen = Screen1` and app-level defaults for search, selection, repository status/error, and upload status.
- Screen1 owns initial source read/search state without navigation from `App.OnStart` or `Screen1.OnVisible`.
- Screen builders own screen-local pending/validation state and navigation formulas only within their assigned screens.

## Build status

- Screen1: Implemented; final compile pending.
- Screen2: Implemented; final compile pending.
- Screen3: Implemented with transparent standard-connector upload limitation; final compile pending.
- Shared initialization: Written and previously compiled successfully.
- Diagnostics: latest syntax diagnostics repaired; final compile pending.
- Runtime evaluation: not run.
