# Canvas App Original Request Contract

Contract version: 1
Target device: Responsive

## Original Request

"Okay, I noticed the app appears to be mobile layout - I would like a responsive canvas app that works on mobile and full screen. I added a new screen scrlistbrowse. This is a template I'd like to design everything around."

Approved clarification: Use scrListBrowse as the new repository screen and restyle the other screens. Make it the start screen; populate its template with the existing live SharePoint search, results, open, and upload actions. Restyle Document access and Upload to match. Return navigation leads to the new browse screen; retain the old Repository screen as a fallback. Preserve existing behavior and the upload limitation; do not add file-upload capability. Design for phone and desktop widths; display settings may require Studio adjustment.

## Change and Preservation Contract

- Requested delta: Replace the placeholder browse experience with the existing live repository flow in the template's visual language; make all active screens usable at phone and desktop widths.
- Allowed changes: scrListBrowse, Screen2, Screen3, app StartScreen, and necessary navigation and responsive layout changes. Retain Screen1 as an unmodified fallback unless a strictly necessary coupled repair is identified.
- Preserve: Contract Exhibits live source and existing filter and fields; search and zero-result status; selected-document navigation and SharePoint open behavior; existing upload input and explicit no-storage limitation; existing control identities and versions where possible; light/dark theme tokens; other app initialization and feedback.
- Dependencies: browse search produces varSearchTerm, selection produces varSelectedDocument consumed on Screen2; browse upload navigates Screen3; both return to scrListBrowse. App StartScreen must point to the template. The user-created template initializes gblThemeName.
- Assumptions: The current YAML's source binding and controls are existing contracts, not permission to change source, add mock data, or implement an unverified upload. App display settings are not represented in synchronized YAML and must be verified separately; do not claim runtime responsiveness from static inspection.
- Evidence: Compile and inspect changed screen and app formulas and accessibility/checker diagnostics as applicable. Trace search, no results, item selection, SharePoint link, upload limitation, and return navigation. Check geometry for narrow and wide viewports.

## Capability Inventory

| Requirement key | Original request clause | Capability family | Required outcome / scope | Required action(s) | Scenario(s) | Specialized contract mappings |
| --- | --- | --- | --- | --- | --- | --- |
| R1 | Responsive app that works on mobile and full screen | App shell and navigation | Reachable, readable layout at phone and desktop widths across active screens | A1-responsive | T1-phone, T2-desktop | N/A |
| R2 | Use scrListBrowse as the new repository screen | Data exploration; app shell and navigation | Start at template-based browse with existing live search and results; navigate to selected document and upload | A2-search, A3-open, A4-upload-nav | T3-search, T4-empty, T5-select, T6-upload-nav | Existing Contract Exhibits live binding |
| R3 | Design everything around the new template | App shell and navigation | Active browse, document access, and upload screens use cohesive template palette and responsive layout | A1-responsive, A5-return | T1-phone, T2-desktop, T7-return | Preserve existing upload limitation |
