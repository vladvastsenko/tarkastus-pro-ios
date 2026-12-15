# Google Drive development configuration

- iOS bundle ID: fi.vladi.tarkastuspro.
- Create a dedicated Google OAuth client of type iOS for this bundle ID. Do not copy Cloud's ID.
- For a debug build supply the client ID and its reversed URL scheme as Xcode build settings PRO_GOOGLE_CLIENT_ID and PRO_GOOGLE_REVERSED_CLIENT_ID.
- Enable the Drive API and configure the OAuth consent screen/test users in the associated Google Cloud project.
- Full Drive scope is currently necessary for selecting existing company folders; production restricted-scope verification and Premium gating must be completed before public use.
- Release builds keep the connection disabled. Default debug builds also keep it disabled until an actual client ID is configured.
- Shared company folder uses TarkastusPro_PDF. Account/folder binding is persisted before transfer. Existing PDFs are preserved on conflicts; no shared editable drafts and no automatic publication of draft previews.
- Personal backup uses TarkastusPro_Private_iOS, validated as privately owned/unshared. Backups are JSON and not encrypted. Local backup export is available. Remote upload and restore are development-only. Local and remote restore require an empty report archive, validate attachments, preserve prior settings in a local recovery copy, and atomically commit the new archive and preferences. Local restore is disabled when already bound to a company; remote restore must match the Google account and company binding. Neither Android backup compatibility nor production Drive availability is claimed.
