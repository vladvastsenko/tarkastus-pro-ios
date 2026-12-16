# Consistent names for finished Pro PDFs

New iOS exports use **control type or free-form document title + underscore + site detail.pdf**. Existing iOS drafts have a single editable Site field, so it supplies the detail. A missing site does not cause a made-up detail, customer name, date, or internal UUID to be inserted.

The first export uses the plain name; if it is taken, the next export is named ` (2)`, then ` (3)`, without changing earlier files. Unsafe name characters are sanitized and UTF-8 length is bounded. Existing archived files and drafts are not renamed. Preview files remain private, and Drive upload permissions are unchanged.

This is the desired common contract: the signed Android waterproofing exporter already uses the control title and site address. Its current firestop, moisture and free-form exporters still use a different site/address helper. This iOS change does not alter Android.

Combined reports take the localized combined-control title and the combined draft's own Site field; they never derive a file name from a selected source report. Group navigation, saved source links, review fingerprints, historical PDFs and backup formats are untouched.
