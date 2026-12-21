# Screen Plan: Screen3

## Assignment

- Action: Modify
- Target file: `C:\Users\DakotaRuhl\Documents\PS-DR\contract-repository-responsive\Screen3.pa.yaml`
- YAML key: `Screen3`
- Control name prefix: `upl`

## Current State

Upload screen with `conUploadShell` AutoLayout root, existing one-file `ModernAttachments` input, instructions, Submit, Cancel, status, explicit limitation that no verified file-create operation is available, and `OnVisible` clearing `varUploadStatus`.

## Change and Preservation Contract

- **Requested delta:** Restyle Upload to match the browse template, keep phone/desktop actions reachable, and route Back/Cancel to `scrListBrowse`.
- **Allowed changes:** Screen3 palette/visual properties, necessary local responsive layout/reflow, and the two return targets. No source write, connector, flow, file-create operation or new upload capability.
- **Preserve:** Screen key, existing control names/types/creation keywords/AutoLayout variants, attachment selection and `MaxAttachments =1`, existing help/limitation text, exact submit handler and status observer, `IsUploading` display gate, `OnVisible` reset, and no-storage limitation. Do not infer clearing selected attachments on return.
- **Dependencies:** Shared navigation/theme/state contracts in `canvas-app-shared.md`; browse navigates here; returns go to `scrListBrowse`; `varUploadStatus` remains the status source.
- **Evidence:** T1/T2/T6/T8/T9/T10. Builder reports final formula and geometry evidence. Static inspection cannot validate runtime attachment behavior or Studio display settings.

## Changes

1. Restyle screen and existing controls with the shared `nfTheme` tokens, spacing, typography, surfaces and action hierarchy. Keep the existing screen organization and control names.
2. Preserve `ModernAttachments` as one local attachment selector, `AcceptedFileTypes: =[]`, `MaxAttachments: =1`, all existing accessible/instruction text, and the existing submit status behavior. Do not call or add any file-create operation.
3. Change the existing Back and Cancel navigation to the exact target `scrListBrowse` with `ScreenTransition.None`; cancellation remains non-submitting.
4. Preserve the existing `OnVisible` reset for `varUploadStatus`, Submit visibility/enabled behavior, and exact status observer. Do not add a reset claim for the selected attachment or search/selected-record state.
5. Retain `conUploadShell` as the sole root; preserve full-parent Width/Height, Stretch alignment and Scroll overflow; set `LayoutMinWidth: =0` and `LayoutMinHeight: =0`. Direct root children remain `FillPortions: =0`. Reflow the existing chrome/actions and fit the attachment control on phone and desktop.

## Layout and Visual Impact

- Applied policies: `ResponsiveRoot`, `NestedVisibleChildren`, `TouchTarget44`, `HorizontalReflow`, `ScrollableRoot`, `LongestLabelFit`, `ContrastPairs`.
- Breakpoint source: Use nested actual parent width for any local branch. Do not assume `App.Width` is physical host width. Keep default/wide branch safe if the narrow branch does not activate.
- Instance-specific measurements: Verify 320×568 and 1280×800 plus all actual branch thresholds. Builder calculates attachment minimums, section heights, action row wrapping/stacking, and status text height. Root remains the only page scroll owner.
- Text fit: Keep upload instructions, Submit, Cancel/Back, status and limitation copy readable. Limitation and status may wrap; full meaning must remain visible. `ModernAttachments` stays within parent bounds.
- Accessibility: Preserve existing AccessibleLabels; keep focus/interaction order usable after reflow; ensure Submit, Cancel/Back and the attachment target are reachable and at least 44px; maintain text/background contrast.
- Visual contract: `nfTheme` palette and shared roles in `canvas-app-shared.md`; no imagery. Submit is the focal action; Cancel/Back secondary; limitation/status prominent and truthful.
- Record presentation: N/A; no record surface.

## Required Record Fields

None.

## Controls to Add

None.

## Controls to Remove

None.

## Properties to Update

- `Screen3.Fill: =nfTheme.Canvas` (replace the existing fixed fill with the shared canvas token).
- `conUploadFiles.Fill: =nfTheme.Surface` so the existing attachment surface follows the shared light/dark palette.
- `conUploadBack.OnSelect: =Navigate(scrListBrowse, ScreenTransition.None)`.
- `conUploadCancel.OnSelect: =Navigate(scrListBrowse, ScreenTransition.None)`.
- Restyle existing surfaces/text/actions using shared `nfTheme` tokens; keep current controls and local hierarchy.
- Preserve `Screen3.OnVisible: =Set(varUploadStatus, "")`.
- Preserve `conUploadFiles.AcceptedFileTypes: =[]`, `MaxAttachments: =1`, existing attachments contract, `conUploadSubmit.DisplayMode`, exact `conUploadSubmit.OnSelect`, and status formula.
- Keep `conUploadShell` sole top-level root with exact full-parent sizing and scroll ownership; add minimum dimensions/overflow only as required for responsive behavior.

Exact existing bindings to preserve (except the explicitly changed return targets):

```yaml
Screen3.OnVisible: =Set(varUploadStatus, "")
conUploadFiles.AcceptedFileTypes: =[]
conUploadFiles.MaxAttachments: =1
conUploadSubmit.DisplayMode: =If(conUploadFiles.IsUploading, DisplayMode.Disabled, DisplayMode.Edit)
conUploadSubmit.OnSelect: |-
  =If(
      CountRows(conUploadFiles.Attachments) = 0,
      Set(varUploadStatus, "Error: Select a document before submitting. No storage change was made."),
      Set(varUploadStatus, "Limitation: The connected Contract Exhibits source is writable, but this Canvas session does not expose a verified SharePoint file-create operation for ModernAttachments. The file was not submitted and storage is not claimed. No Premium alternative was invoked.")
  )
conUploadStatus.Text: |-
  =If(IsBlank(varUploadStatus), "Ready: select one document. The file is not stored until a verified SharePoint response confirms the operation.", varUploadStatus)
```

## State-Driven Surface Visibility

None newly declared.

## Required Actions

| Action | Preconditions | Entry point and event | Source and stable ID | Transition and postcondition | Mutation write set | Receipt proof set | Observer and evidence |
| --- | --- | --- | --- | --- | --- | --- | --- |
| A1-responsive | Screen3 rendered at phone or desktop width | Existing attachment selector, Submit, Cancel/Back | N/A | Attachment and all actions/status remain reachable and readable | N/A | N/A | Rendered screen at T1/T2 |
| A6-upload-no-storage | Screen3 visible; no attachment or one attachment selected | Existing Submit button; preserve its exact handler | Local ModernAttachments selection; no canonical file-write source or stable ID | Empty selection sets existing validation status. One selected file sets existing limitation status. Neither branch stores/submits a file or claims success. | None; expressly no data-source write | Feedback: Preserve — existing visible `varUploadStatus` text for both branches and static proof that the handler has no storage call | Existing Submit formula and status text; T8/T9 |
| A7-return-upload | Screen3 visible; attachment may be selected | Existing Back/Cancel buttons | N/A | Navigate to `scrListBrowse` without submitting or claiming attachment reset | N/A | N/A | Existing navigation event and browse destination; T10 |

## Data Entry Label Contracts

None newly added. Preserve the existing visible “Select a document” heading and upload instructions adjacent to the attachment control.

## Mutation Lifecycle Evidence

None. The existing Submit action deliberately does not mutate a data source; retain its limitation feedback.

## Mutation Field Ledger

None. No storage field is written.

## Functional Test Scenarios

| Scenario | Given | When | Then | Evidence surface | Boundary or negative case |
| --- | --- | --- | --- | --- | --- |
| T1-phone | Screen3 at 320×568 | Select or submit a file; use Cancel/Back | Attachment input and every action/status remain reachable; content scrolls with no horizontal clip | Final rendered screen | Default/wide branch also safe if host doesn't activate a narrow branch |
| T2-desktop | Screen3 at 1280×800 | Inspect attachment/actions/status | Matching template style; full limitation and status remain readable | Final rendered screen | Test exact breakpoint thresholds |
| T6-upload-nav | Browse screen visible | Activate Upload document | Screen3 opens; existing one-file control and limitation are present | Screen3 | Navigation alone stores nothing |
| T8-empty-submit | No attachment selected | Activate Submit upload | Existing selection error appears and says no storage change was made | `varUploadStatus` and existing status observer | No success notification/claim |
| T9-selected-file-limitation | One local file is selected | Activate Submit upload | Existing limitation explains no verified file-create operation; no file is stored or submitted | Preserved handler/status | No Premium alternative and no mock write |
| T10-cancel-return | Screen3 visible with or without a selected attachment | Activate Cancel or Back | Navigate to `scrListBrowse`; no Submit event; no assertion that attachment has been cleared | Navigation handlers and destination | Search/selection context remains unchanged |

## Imagery Assignments

None.

## Relevant Data Source Schemas

None. Existing ModernAttachments selection does not write to the connected Contract Exhibits source.

## Relevant API Details

No APIs are called; the authoring session exposed zero APIs. No SharePoint file-create operation is verified.

## Required Variants

Preserve existing `GroupContainer -> AutoLayout`. No new variant.

## Control Decisions

- Exact queries made: `describe_control("GroupContainer")` for `conUploadShell`, `conUploadChrome`, `conUploadChromeTitle`, `conUploadContext`, `conUploadActions`, and `conUploadStatusRegion`; preserve AutoLayout and current hierarchy.
- `describe_control("ModernAttachments")` for existing `conUploadFiles`; preserve current `Control: ModernAttachments`, accessible label, selection behavior and `MaxAttachments: =1`. Returned outputs include `Attachments` and `IsUploading`; no file-create operation is described.
- `describe_control("ModernButton")` for `conUploadBack`, `conUploadSubmit` and `conUploadCancel`; preserve types, names, targets except approved return destination.
- `describe_control("ModernText")` for `conUploadAppName`, `conUploadHeading`, `conUploadContextTitle`, `conUploadContextHelp`, `conUploadStatusLabel`, and `conUploadStatus`; preserve type and message semantics.
- Do not upgrade/rename existing instances; current YAML has no explicit version suffix. No new controls or variant migration.
- Metadata reports a default 400px `ModernAttachments` child minimum width, wider than the phone content region; builder must use a supported fitting `LayoutMinWidth`/width and prove the rendered attachment input remains usable at 320px. Existing Search/action rows also reflow; do not rely on wide defaults.
- Discovery constraint: only one connected Contract Exhibits source and zero APIs were found. Writable source capability is not evidence that ModernAttachments can create a SharePoint file. Preserve the explicit limitation and do not substitute another resource.
