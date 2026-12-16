# Finished PDF options

The editor already had a local Save confirmation and a Share action only after that save. Both finished actions now appear in one native confirmation; Cancel performs neither. A saved PDF remains openable from the editor or the existing on-device archive. Share prepares a unique temporary PDF only after selection and opens the iOS share sheet without creating a duplicate within the local archive or persisting an extra draft. The temporary file is cleaned on dismiss or activity completion.

The existing entitlement/network checks, current exact-version inspector review, combined source checks and PDF validation apply to both actions. Archive writes retain non-overwrite behavior. Sync/Drive permissions are unchanged: the iOS share sheet may offer user-installed providers, but it does not represent in-app Drive sync. Draft rendering, preview and Files export remain separate.

Simulator tests exercise the temporary-file boundary plus pre-existing review, PDF, and launch checks. Physical-device provider availability and completed external delivery require manual device testing.
