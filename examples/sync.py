#!/usr/bin/env python3
"""
Quick SDP/RDP catalogue workflow for the GS1 Denmark My Products UAT API.

Set API_TOKEN with a bearer token (see examples/get-token.sh) and run:
    python examples/sync.py

The SDP block uses /SdpCatalogueItem endpoints; to adapt for RDP swap the
/Sdp prefix with /Rdp in the post() calls below.
"""

from __future__ import annotations

import os
import sys
from typing import Dict, Iterable

import requests

API_HOST = os.getenv("API_HOST", "https://uat-productapi.gs1tradesync.dk")
API_TOKEN = os.getenv("API_TOKEN")

if not API_TOKEN:
    sys.exit("Set API_TOKEN (see examples/get-token.sh) before running.")

HEADERS = {
    "Authorization": f"Bearer {API_TOKEN}",
    "Content-Type": "application/json",
}


def post(path: str, payload: Dict) -> Dict:
    response = requests.post(f"{API_HOST}{path}", headers=HEADERS, json=payload, timeout=60)
    response.raise_for_status()
    return response.json()


def show_sample(prefix: str, friendly: str, fallback_id: str) -> None:
    """Fetch sync keys then hydrate details for the given prefix."""
    sync = post(f"/{prefix}CatalogueItemSync/All", {"BatchSize": 1000})
    items: Iterable[Dict] = sync.get("Items", [])
    ids = [item.get("Id") for item in items if item.get("Id")] or [fallback_id]
    print(f"{friendly}: fetched {len(ids)} ids (showing up to {len(ids[:5])})")

    detail = post(f"/{prefix}CatalogueItem/Many", {"Ids": ids[:5]})
    first = detail.get("Items", [{}])[0]
    info = first.get("CatalogueItemInfo", {})
    gtin = first.get("TradeItem", {}).get("Gtin")
    print(f"{friendly}: sample Id {info.get('Id')} GTIN {gtin}")


def main() -> None:
    show_sample("Sdp", "SDP workflow", "68ff19edfc2b3526b25512a5")
    # To run the recipient flow, uncomment the next line:
    # show_sample("Rdp", "RDP workflow", "68ff93a8fc2b3526b2551747")


if __name__ == "__main__":
    main()
