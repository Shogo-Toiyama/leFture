"""Read the deployed schema without fetching user rows or requiring a user JWT."""
import json
import sys
from pathlib import Path

import httpx
from dotenv import dotenv_values


if __name__ == "__main__":
    root = Path(__file__).resolve().parents[3]
    env = dotenv_values(root / "lefture_backend" / ".env")
    with httpx.Client(
        base_url=env["SUPABASE_URL"],
        headers={"apikey": env["SUPABASE_SECRET_KEY"]},
        timeout=8,
    ) as client:
        paths = {
            "galaxy_stars_column": "/rest/v1/chat_messages?select=galaxy_stars&limit=0",
            "star_count_rpc": "/rest/v1/rpc/get_my_galaxy_star_counts?select=total_stars",
        }
        for name, path in paths.items():
            try:
                response = client.get(path)
                print(json.dumps({"check": name, "http_status": response.status_code}))
            except httpx.TransportError as error:
                print(json.dumps({"check": name, "transport_error": type(error).__name__}))
                sys.exit(1)
