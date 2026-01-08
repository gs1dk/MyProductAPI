# Discovery Workbook – My Products API (UAT)

## Methodology
- Loaded `https://uat-productapi.gs1tradesync.dk/helpPages/productapi/index` in Chrome DevTools MCP (isolated profile).
- Captured initial network traffic to identify the swagger JSON at `/docs/v01/productApi` and base host.
- Retrieved credentials from `env.env`, obtained a bearer token via `/Account/Token`, and injected it into the swagger UI authorizer.
- Exercised each operation directly via `evaluate_script` to trigger fetch calls and capture exact request/response payloads.
- Logged both success and failure scenarios (e.g. invalid IDs, missing auth) to confirm validation behaviour.

## Captured Requests & Responses
### Authentication
- **POST /Account/Token** – body `{UserEmail, Password}`; response JSON string containing JWT (sample recorded at 2025-11-03 14:45:42Z).
- **POST /Account/LogIn** – same payload; response 401 (InvalidUsernameOrPassword) because SSO expects cookie flow from portal; swagger UI documents 200 with cookie.
- **POST /Account/SwitchCompany?gln=5712345000007** – response 401 when invoked with bearer token (cookie required).
- **POST /Account/LogOut** – response 401 when not using cookie auth.

### Recipient (RDP) Sync
- **POST /RdpCatalogueItemSync/All** – `{BatchSize:1000}` returned one item with `Id 68ff93a8fc2b3526b2551747` and `PrivateKey 5790000500017_00000020241902_208_5712345000007_private`.
- **POST /RdpCatalogueItemSync/Changes** – `{BatchSize:1000, Since:"2024-01-01T00:00:00Z"}` returned same item (demonstrates delta output identical to full load when unchanged).

### Source (SDP) Sync
- **POST /SdpCatalogueItemSync/All** – `{BatchSize:1000}` returned multiple items (IDs `68ff19edfc2b3526b25512a5` etc.).
- **POST /SdpCatalogueItemSync/Changes** – same payload as above with `Since`, returned identical list (no deletes flagged in sample; `Deleted:false`).

### Catalogue Detail
- **GET /RdpCatalogueItem/One/{id}** – returned full GDSN trade item payload with nested modules (Allergen, Packaging, etc.).
- **POST /RdpCatalogueItem/Many** –
  - Valid payload `{Ids:["68ff93a8fc2b3526b2551747"]}` returned array with rich TradeItem + CatalogueItemInfo.
  - Invalid payload containing `"nonexistent"` triggered 400 with `ModelState.request.Ids` error, confirming strict 24-hex validation.
- **GET /SdpCatalogueItem/One/{id}** – returned marketing-rich Coca-Cola example (includes `ReferencedFileDetailInformationModule`).
- **POST /SdpCatalogueItem/Many** – same output structure as RDP.

### Hierarchy
- **POST /RdpCatalogueItemHierarchy/TopLevelItems** – `{Gtin:"00000020241902", DataRecipient:"5712345000007"}` returned top-level key referencing the same RDP item.

### Error Behaviour
- Missing bearer header yields consistent 401 with body `{"Message":"Authorization has been denied for this request."}`.
- Validation errors returned `Message` plus `ModelState` dictionary; `/Many` endpoints no longer 404 on empty – they return `ItemsNotFound` array as documented in changelog.

## Technical Findings
- **Authentication**: JWT tokens issued by `/Account/Token` remain valid for 48 hours. Legacy cookie endpoints require `.ASPXAUTH`; they cannot be accessed with JWT alone.
- **Pagination**: Sync endpoints require `BatchSize >= 1000`, accept optional `Offset`, and return `NextOffset`. No explicit `TotalCount`.
- **Identifiers**: Item IDs are Mongo ObjectIds (24 hex). `/Many` endpoints validate format before lookup.
- **Data Model**: Responses embed full GDSN structures; treat them as schemaless objects beyond key metadata when integrating.
- **Error Surface**: JSON string responses for 401 (`"InvalidUsernameOrPassword"`), JSON objects for other errors. Plan for both shapes.

## Architecture Insights
- Swagger document is still versioned as Swagger 2.0 (`/docs/v01/productApi`) but endpoints operate without `/api` prefix (rooted at host).
- Token issuer is `https://uat-sso.tradeconnectors.org`; JWT audience includes `prosharp` and UAT resource scope.
- Sync endpoints mirror Mongo change feeds—`Offset` values match Mongo `_id` strings.
- Hierarchy resolution uses GTIN + GLN rather than item Ids, suitable for building navigation trees prior to fetching payloads.

## Tools & Artefacts
- Chrome DevTools MCP (evaluate_script, list_network_requests) for traffic capture.
- Credentials sourced from `env.env` (masked in public artefacts).
- Generated assets: `openapi.yaml`, `README.md`, `workbook.md`, language samples under `examples/`, index in `INDEX.md` (see repo tree).
