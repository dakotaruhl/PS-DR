SOX EVIDENCE: SHA-256 FILE INTEGRITY VERIFICATION
================================================

PURPOSE
The Entra user and group membership export includes a SHA-256 hash recorded
in the PowerShell execution log. This hash is a fingerprint of the exported
Excel workbook (.xlsx) when the script completed. It can help verify that
the workbook has not changed since the original hash was recorded.

SHA-256 is not encryption. It does not hide the workbook's contents or
prevent editing.

EVIDENCE PROVIDED
- EntraUserGroups_<timestamp>.xlsx: Exported users and direct group memberships.
- EntraUserGroups_<timestamp>.log: Execution transcript with the original
  SHA256 value and extraction details.

Keep the log in a controlled location. If both the workbook and the log
could be replaced, matching hashes alone do not prove authenticity.

HOW TO VERIFY THE WORKBOOK
1. Save the original .xlsx file locally. Do not open and resave it.
2. Open PowerShell on Windows.
3. Run this command, replacing the path with the actual workbook path:

   (Get-FileHash -LiteralPath 'C:\Evidence\EntraUserGroups_<timestamp>.xlsx' -Algorithm SHA256).Hash

4. Open the accompanying .log file and find the line starting with SHA256:.
5. Compare the calculated value with the recorded value. They should match
   exactly (letter case does not matter).

INTERPRETING RESULTS
MATCH: The workbook bytes match the version represented by the original,
trusted hash.

MISMATCH: The workbook differs from the hashed version. Request the original
file and investigate before relying on it. Even saving the workbook in
Excel can change its hash.

IMPORTANT SOX / IPE LIMITATION
A matching hash supports file integrity only. It does not prove that all
users or group assignments were captured, that the data is accurate, or
that the extraction scope was appropriate. Completeness and accuracy
must be tested separately.
