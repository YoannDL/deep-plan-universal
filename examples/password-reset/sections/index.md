<!-- SECTION_MANIFEST: ["section-01-data-model.md", "section-02-request-endpoint.md", "section-03-reset-endpoint.md", "section-04-rate-limiting.md"] -->

# Section Index

Sample index for the password-reset example. In a real run the agent writes this
file in Phase 7; `generate-sections.sh` then reads the manifest above.

| Section | Depends on | Can run in parallel with |
|---|---|---|
| 01 Data model (reset tokens table, migration) | - | - |
| 02 Request endpoint (issue token, send email) | 01 | 04 |
| 03 Reset endpoint (verify token, set password, revoke sessions) | 01 | 04 |
| 04 Rate limiting | - | 02, 03 |
