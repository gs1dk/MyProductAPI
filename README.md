# My Products API v2.0 (GS1 Denmark UAT)

## Overview
- Host: `https://uat-productapi.gs1tradesync.dk`
- Purpose: sync recipient (RDP) and source (SDP) catalogue items from the GS1 Denmark data pool.
- Captured: 2025-11-03 via Chrome DevTools MCP using the swagger UI at `/helpPages/productapi/index`.
- Authentication: bearer JWT (`/Account/Token`) or legacy cookie (`/Account/LogIn`). JWTs and cookies stay valid for 48 hours.

## Authentication
1. **Bearer token (recommended)**
   ```bash
   curl -s https://uat-productapi.gs1tradesync.dk/Account/Token \
     -H 'Content-Type: application/json' \
     -d '{"UserEmail":"<user>","Password":"<pass>"}'
   ```
   Copy the returned token (JSON string) and send it as `Authorization: Bearer <token>`.
2. **Cookie session (legacy)** – call `/Account/LogIn` with the same payload. On success you receive a `.ASPXAUTH` cookie to reuse. Cookie-only operations (`/Account/SwitchCompany`, `/Account/LogOut`) require this mode.

## Quick Start
1. Request a token and export it (see `examples/get-token.sh`), or let the samples log in by providing `API_USER_EMAIL`/`API_PASSWORD`.
2. Call `/RdpCatalogueItemSync/All` or `/SdpCatalogueItemSync/All` with a `BatchSize` of at least 1000 to pull catalogue keys.
3. Use `/RdpCatalogueItem/Many` or `/SdpCatalogueItem/Many` to hydrate full item details.
4. Capture `NextOffset` and repeat until empty. Persist offsets to resume later and use `/Changes` endpoints for delta sync.

## Endpoint Summary
| Method | Path | Tag | Auth | Notes |
| --- | --- | --- | --- | --- |
| POST | /Account/Token | Account | none | Returns JWT string in body. |
| POST | /Account/LogIn | Account | none | Sets `.ASPXAUTH` cookie. |
| POST | /Account/SwitchCompany | Account | cookie | Switches GLN within cookie session. |
| POST | /Account/LogOut | Account | cookie | Ends cookie session. |
| POST | /RdpCatalogueItemSync/All | Recipient Sync | bearer | Batch of recipient item keys. `BatchSize` ≥ 1000. |
| POST | /RdpCatalogueItemSync/Changes | Recipient Sync | bearer | Changed recipient keys since `Since`. |
| POST | /SdpCatalogueItemSync/All | Source Sync | bearer | Batch of source item keys. |
| POST | /SdpCatalogueItemSync/Changes | Source Sync | bearer | Changed source keys since `Since`. |
| GET | /RdpCatalogueItem/One/{id} | Recipient Catalogue Items | bearer | Full recipient catalogue item. |
| POST | /RdpCatalogueItem/Many | Recipient Catalogue Items | bearer | Fetch multiple recipient items. IDs must be 24 hex chars. |
| POST | /RdpCatalogueItemHierarchy/TopLevelItems | Recipient Hierarchy | bearer | Resolve top-level keys for a GTIN. |
| GET | /SdpCatalogueItem/One/{id} | Source Catalogue Items | bearer | Full source catalogue item. |
| POST | /SdpCatalogueItem/Many | Source Catalogue Items | bearer | Fetch multiple source items. |

## Common Use Cases
- **Initial recipient sync:** iterate `/RdpCatalogueItemSync/All` storing each `Id` + `PrivateKey`, then hydrate details via `/RdpCatalogueItem/Many`.
- **Incremental updates:** persist `NextOffset` per endpoint and call `/Changes` with the last seen timestamp.
- **Hierarchy navigation:** fetch top-level GTIN keys with `/RdpCatalogueItemHierarchy/TopLevelItems` before requesting details.
- **Cookie-only administration:** after logging in via `/Account/LogIn`, call `/Account/SwitchCompany?gln=<GLN>` to rotate company context.

See `openapi.yaml` for full request/response schemas and check `examples/` for working snippets in Bash (`token.sh`), JavaScript (`fetch-rdp.js`), and Python (`sync.py`). Each sample prints how to adapt the workflow from SDP to RDP by swapping the path prefix.
