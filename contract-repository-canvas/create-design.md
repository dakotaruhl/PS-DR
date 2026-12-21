Revision: 1
Inputs:
- C:\Users\DakotaRuhl\Documents\PS-DR\contract-repository-canvas\create-functionality.md (Revision 1)
- C:\Users\DakotaRuhl\Documents\PS-DR\contract-repository-canvas\create-screens.md (Revision 1)

# Shared visual design

## Product hierarchy and identity

The app is a focused contract-exhibit repository, not a general dashboard. The persistent identity is **Contract Repository** with the source context **https://enchantedrock.sharepoint.com/sites/ProjectManagement / Contract Exhibits**. The primary task is finding a repository item; upload is a secondary task exposed from the repository context. This is a new Canvas app in the blank dedicated workspace; it does not alter the existing Code App.

Every screen uses the same compact top chrome: app name at the start, current task title next, and a clear return path to **Repository** where applicable. Source and licensing/search-limit messages are supporting information, never hidden in an overflow-only location.

## Type, spacing, and density

- Use a clear text scale: 28 px page title, 20 px section heading, 16 px item/title text, 14 px body and field labels, and 12 px supporting/status text.
- Use an 8 px spacing rhythm. Page gutters are 32 px on wide views and 16 px on narrow views; gaps between major regions are 24 px, field groups 16 px, and label-to-value spacing 6–8 px.
- Results are compact but readable: each document item has a distinct title line and a metadata line or wrapped metadata block. Do not truncate required filenames without an accessible full value.
- Status messages have enough padding and line height to remain readable when wrapped; they must not be conveyed by color alone.

## Color and contrast

Use a restrained neutral surface with one dark text color, a clear accent for primary actions and links, and semantic status treatments for success, warning/limitation, and error. Maintain at least 4.5:1 contrast for normal text and 3:1 for large text and boundaries. Use a visible non-color focus indicator. Error, entitlement, and full-text-search limitation messages use an icon or explicit label plus text.

## Navigation and shared sizing

The repository is the home destination. S2 and S3 retain a visible **Back to Repository** action and a task title. Navigation chrome is fixed while the task content scrolls. A return preserves the originating query, result context, and selected item as specified by create-screens Revision 1.

Primary actions have a consistent minimum target of 44 by 44 px. Persistent labels remain beside or above inputs; placeholders are not the only labels. Document filenames, metadata, and status outcomes remain readable at 200% text enlargement.

## Viewports and responsive adaptation

Reasoning anchors are a wide 1440 x 900 view and narrow 375 x 812 and 320 x 720 views. These are not support limits.

- Wide views use a centered reading column with a bounded results area; the repository search/action row and upload fields can use available horizontal space without becoming a dashboard grid.
- At 375 px, major regions stack vertically. Search and its action remain together, upload becomes a single-column form, and metadata wraps below filenames.
- At 320 px, gutters and gaps reduce to 16 px/12 px where needed, secondary metadata progressively wraps, and supporting explanatory text remains available below the main action. No required action is hidden solely to preserve a one-line layout.
- Fixed chrome does not expand into a large navigation drawer or displace the main task. Results and long forms own their content scrolling; the page itself is not a competing second scroll owner.

## Shared interaction and accessibility intent

Reading/focus order follows task title and context, primary inputs, primary action, status/limitation message, then results or supporting details. Focus moves to the task title/status on screen transition and to the confirmation status after a completed upload or failed action. Opening a document is an explicit action at its item location; it never silently changes or deletes repository data.

Confirmation is inline at the action's location or in the next task screen, not below an unrelated long list. If an operation is pending, its action is visibly unavailable or clearly marked pending and duplicate submission is prevented. Loading, empty, no-match, error, and limitation outcomes occupy the same meaningful content area as the result they replace.

## Explicit capability messaging

The supported baseline is filename and available SharePoint library metadata search. The app must explicitly say that full-text PDF/body search is not available in this standard scenario and must not imply that a filename/metadata search examined document contents. The app should support the requested experience without requiring a Premium license, subject to tenant entitlement and connector policy; it must not promise eligibility that has not been verified. When licensing, connector policy, permissions, schema, or tenant configuration blocks an operation, state the specific limitation and that the app does not silently invoke a Premium alternative. These messages are shared visual decisions; each composition specifies their placement and state behavior.
