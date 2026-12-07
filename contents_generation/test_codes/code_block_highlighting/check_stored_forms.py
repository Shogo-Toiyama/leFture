from collections import Counter
import json
import os
from pathlib import Path
import sys

from dotenv import load_dotenv
from supabase import create_client

BACKEND = Path(__file__).resolve().parents[3] / "lefture_backend"
sys.path.insert(0, str(BACKEND))
from app.services.helpers.markdown_fences import split_fenced_code

load_dotenv(BACKEND / ".env")
client = create_client(os.environ["SUPABASE_URL"], os.environ["SUPABASE_SECRET_KEY"])

for table, field in (
    ("deep_notes", "note_contents"),
    ("review_cards", "card_content"),
    ("chat_messages", "content"),
):
    query = client.table(table).select(field).not_.is_(field, "null").order("created_at", desc=True).limit(30)
    if table == "chat_messages":
        query = query.eq("role", "assistant").eq("status", "complete")
    else:
        query = query.is_("deleted_at", "null")
    if table == "review_cards":
        query = query.filter("card_content", "cs", json.dumps([{"type": "code"}]))
    rows = query.execute().data
    counts = Counter()
    for row in rows:
        value = row[field]
        if isinstance(value, str):
            pieces = list(split_fenced_code(value))
            assert "".join(text for text, _ in pieces) == value
            counts["fences"] += sum(is_fence for _, is_fence in pieces)
        elif isinstance(value, list):
            for block in value:
                if isinstance(block, dict) and block.get("type") == "code":
                    counts["structured code"] += 1
                    counts["with language"] += int(bool(block.get("language")))
    print(table, len(rows), dict(counts))
