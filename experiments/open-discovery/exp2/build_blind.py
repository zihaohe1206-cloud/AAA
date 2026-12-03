import json, random

a_data = json.load(open("experiments/open-discovery/exp2/live-baseline/merged.json"))
a_top12 = [l for l in a_data["leads"] if not l.get("Known")][:12]
c_data = json.load(open("experiments/open-discovery/exp2/c-live-out.json"))
c_top12 = [x["lead"] for x in c_data["picked"]]

# Deduplicate union by normalized URL / Project / Key
union = {}
a_ids = set()
c_ids = set()

def norm_uid(lead):
    return (lead.get("Project") or lead.get("Url") or lead.get("Key")).rstrip("/").lower()

for l in a_top12:
    u = norm_uid(l)
    a_ids.add(u)
    if u not in union:
        union[u] = {"title": l["Title"], "url": l["Url"], "project": l.get("Project"), "snippet": l.get("Snippet", ""), "uid": u}

for l in c_top12:
    u = norm_uid(l)
    c_ids.add(u)
    if u not in union:
        union[u] = {"title": l["Title"], "url": l["Url"], "project": l.get("Project"), "snippet": l.get("Snippet", ""), "uid": u}
    elif l.get("Snippet") and not union[u].get("snippet"):
        union[u]["snippet"] = l["Snippet"]

items = list(union.values())
rng = random.Random(20261204)
rng.shuffle(items)

blind_public = []
answer_key = {}
for idx, it in enumerate(items, 1):
    bid = f"B{idx:02d}"
    blind_public.append({
        "id": bid,
        "title": it["title"],
        "url": it["url"],
        "project": it["project"],
        "snippet": it["snippet"][:300] if it["snippet"] else "",
    })
    answer_key[bid] = {
        "uid": it["uid"],
        "in_A": it["uid"] in a_ids,
        "in_C": it["uid"] in c_ids,
        "title": it["title"],
    }

json.dump(blind_public, open("experiments/open-discovery/exp2/blind-pool.json", "w"), ensure_ascii=False, indent=2)
json.dump(answer_key, open("experiments/open-discovery/exp2/blind-key.json", "w"), ensure_ascii=False, indent=2)
overlap = len(a_ids & c_ids)
print(f"Blind pool built: A={len(a_ids)}, C={len(c_ids)}, overlap={overlap}, union={len(blind_public)}")
