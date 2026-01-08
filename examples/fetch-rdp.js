#!/usr/bin/env node
/**
 * Minimal SDP workflow for GS1 Denmark My Products (UAT).
 * Mirrors examples/sync.py: fetch a batch of SDP keys, then hydrate details.
 * To target RDP endpoints instead, replace the `Sdp` prefix with `Rdp` in the paths below.
 */

const API_HOST = process.env.API_HOST ?? 'https://uat-productapi.gs1tradesync.dk';
const API_TOKEN = process.env.API_TOKEN;

if (!API_TOKEN) {
  console.error('Set API_TOKEN to a bearer token before running this script.');
  process.exit(1);
}

async function post(path, body) {
  const response = await fetch(`${API_HOST}${path}`, {
    method: 'POST',
    headers: {
      'Authorization': `Bearer ${API_TOKEN}`,
      'Content-Type': 'application/json',
    },
    body: JSON.stringify(body),
  });
  if (!response.ok) {
    const text = await response.text();
    throw new Error(`${response.status} ${response.statusText}: ${text}`);
  }
  return response.json();
}

(async () => {
  console.log('Running SDP workflow (swap Sdp->Rdp in paths to hit recipient endpoints)');

  const sync = await post('/SdpCatalogueItemSync/All', { BatchSize: 1000 });
  const items = Array.isArray(sync.Items) ? sync.Items : [];
  console.log(`Fetched ${items.length} source keys`);
  if (sync.NextOffset) {
    console.log('Next offset:', sync.NextOffset);
  }

  const ids = items.map((item) => item?.Id).filter(Boolean).slice(0, 5);
  if (!ids.length) {
    throw new Error('No SDP items returned; try adjusting BatchSize or filters.');
  }

  const many = await post('/SdpCatalogueItem/Many', { Ids: ids });
  const first = many.Items?.[0] ?? {};
  console.log('Sample SDP item Id:', first.CatalogueItemInfo?.Id ?? 'n/a');
  console.log('GTIN:', first.TradeItem?.Gtin ?? 'n/a');
})();
