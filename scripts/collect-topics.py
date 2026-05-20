"""Collect tech topics from free RSS feeds and APIs."""
import json
import xml.etree.ElementTree as ET
from datetime import datetime
from pathlib import Path
import urllib.request
import ssl

RSS_FEEDS = [
    "https://blog.google/technology/developers/rss/",
    "https://opensource.googleblog.com/feeds/posts/default?alt=rss",
    "https://github.blog/feed/",
    "https://feeds.feedburner.com/oreilly/radar",
]

OUTPUT = Path(__file__).parent.parent / "data" / "topics.json"

def fetch_rss(url: str) -> list[dict]:
    """Fetch and parse an RSS feed, return list of topic dicts."""
    ctx = ssl.create_default_context()
    req = urllib.request.Request(url, headers={"User-Agent": "Mozilla/5.0"})
    with urllib.request.urlopen(req, context=ctx, timeout=30) as resp:
        data = resp.read()
    root = ET.fromstring(data)
    items = []
    for item in root.findall(".//item"):
        title = item.findtext("title", "")
        link = item.findtext("link", "")
        pub_date = item.findtext("pubDate", "")
        if title:
            items.append({"title": title, "link": link, "source": url, "pubDate": pub_date})
    return items

def main():
    all_topics = []
    for feed in RSS_FEEDS:
        try:
            topics = fetch_rss(feed)
            all_topics.extend(topics)
            print(f"  {feed}: {len(topics)} topics")
        except Exception as e:
            print(f"  {feed}: FAILED ({e})")

    # Deduplicate by title
    seen = set()
    unique = []
    for t in all_topics:
        if t["title"] not in seen:
            seen.add(t["title"])
            unique.append(t)

    OUTPUT.parent.mkdir(parents=True, exist_ok=True)
    result = {"collected_at": datetime.now().isoformat(), "topics": unique[:20]}
    OUTPUT.write_text(json.dumps(result, ensure_ascii=False, indent=2), encoding="utf-8")
    print(f"Saved {len(unique[:20])} unique topics to {OUTPUT}")

if __name__ == "__main__":
    main()
