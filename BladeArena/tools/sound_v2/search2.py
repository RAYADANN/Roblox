import sys,json,urllib.request,urllib.parse
def search(q,pages=3,maxdur=99):
    tok=None;out=[]
    for _ in range(pages):
        p={"searchCategoryType":"Audio","query":q,"maxPageSize":100}
        if tok:p["pageToken"]=tok
        d=json.load(urllib.request.urlopen("https://apis.roblox.com/toolbox-service/v2/assets:search?"+urllib.parse.urlencode(p),timeout=30))
        for a in d.get("creatorStoreAssets",[]):
            c=a["creator"];s=a["asset"]
            if c["name"] in("ProSoundEffects","APMOfficial","Roblox") and (s.get("durationSeconds") or 0)<=maxdur:
                out.append((s["id"],c["name"][:4],s.get("durationSeconds"),s.get("category"),s["name"]))
        tok=d.get("nextPageToken")
        if not tok:break
    return out
