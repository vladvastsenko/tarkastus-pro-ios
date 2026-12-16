# Tarkastus Pro directory transfer appSchema 1 (pilot)

This is the product-record adapter only. It follows [candidate VLADIXFR v1](https://github.com/vladvastsenko/mynest--ios/blob/2cd14f0c57160f52188a2e56319888bcdde20740/docs/CROSS_PLATFORM_TRANSFER_V1.md). It neither implements the encrypted container nor reads a provider file. There is intentionally no import/export menu or way to import unverified JSON. This branch is not Android↔iOS support.

For the single records entry, use a strict UTF-8 JSON object with exactly these top-level keys:

| Key | Required value |
| --- | --- |
| schemaVersion | integer 1, equal to outer appSchema |
| application | string tarkastus.pro, equal to outer app |
| inspectors | array of inspector objects |
| clients | array of client objects |
| sites | array of site objects |

Inspector fields: `id`, `name`, `certificateNumber`, `phone`, `email`.
Client fields: `id`, `name`, `businessId`, `address`, `postalCode`, `city`, `contactPerson`, `phone`, `email`.
Site fields: `id`, `clientId`, `name`, `address`, optionally `fieldDefinitions` (array of objects with exactly `id` and `label`, omitted means empty; no null). Retain field order. Other listed keys are required and text may be empty. ID fields are hyphenated UUID strings; hex case is not identity. Text values use exact UTF-8 contents, without trimming, normalization or case folding. A product wire parser must reject extra fields, duplicate object keys and explicit nulls before passing typed values to this adapter; Foundation's synthesized decoding for local Codable storage is not a strict wire parser.

ID uniqueness applies separately to inspectors, clients, sites and field definitions within each owning site. Each site must carry its client in the same source payload, even when re-importing. An inspector is not automatically assigned to any site. The adapter rejects attachments, supports up to 10,000 directory rows plus up to 10,000 site field definitions, and rejects text exceeding 4 KiB UTF-8 or containing NUL. The prospective local snapshot is capped at 4 MiB including metadata. Unknown outer or product schema fails closed.

Snapshot merge first validates source, destination and final links. Existing identical IDs are skipped; a different record at any existing ID rejects the entire import, including otherwise valid records. Distinct IDs with equal names are independent. Confirm using the preview for this destination/revision only. Commit uses a single atomic write to iOS-protected `transfer-directory-v1.json`; an unchanged reimport makes no write. Neither the report state nor backup, active profile, PDF files, Drive settings or Drive authorization are referenced by the adapter.

[Android Pro source](https://github.com/vladvastsenko/tarkastuspro/blob/b014823056691eb9c56ffe1f0f36032c92cc986e/tarkastus/src/main/java/fi/vladi/tarkastuspoytakirja/model/InspectionReport.kt) carries the mapped UUIDs and the listed directory values. Android signature strokes, signature path and active settings aggregate are explicitly excluded. [iOS preferences](https://github.com/vladvastsenko/tarkastus-pro-ios/blob/1f9c981d6ecd31da2a5fd3b9ab97d7e6fd5224ca/TarkastusPro/Models/ProPreferences.swift) manage one active inspector profile without a directory ID; existing draft customer/site labels are not directory IDs and the adapter does not invent a match or rewrite them. Exports from this first-stage adapter contain only its own stored directory. Integrating directory selection in native editors and authenticating the archive are separate steps. No reports, signature/logos, PDFs, native backups, encryption keys, settings or provider credentials move.
