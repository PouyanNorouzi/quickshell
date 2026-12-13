import re, sys, json
src=open("Frame.dc.html").read()
P=json.loads(sys.argv[1])
for fn,p in P.items():
    s=src
    s=s.replace('.on{width:36px;background:#ececec}','.on{width:36px;background:@ACC}')
    s=s.replace('.tg.act{background:#ececec;color:#18191c}','.tg.act{background:@ACC;color:@ON}')
    s=s.replace('border-radius:3px;background:#ececec}','border-radius:3px;background:@ACC}')
    s=s.replace('background:#ececec;color:#18191c;border-radius:6px','background:@ACC;color:@ON;border-radius:6px')
    s=s.replace('height:62%;border-radius:3px;background:#ececec','height:62%;border-radius:3px;background:@ACC')
    s=s.replace('rgba(255,255,255,.06)','@PAN')
    s=s.replace('#ececec',p["text"]).replace('#18191c',p["frame"]).replace('#a1a1aa',p["muted"]).replace('#3b3d42','#2f3338')
    s=s.replace('@ACC',p["accent"]).replace('@ON',p["on"]).replace('@PAN',p["panel"])
    s=re.sub(r'\s*<div class="cap"[^\n]*</div>','',s)
    s=s.replace('<title>B · Attached frame</title>','<title>%s</title>'%p["name"])
    sw=lambda c,l:'<div style="display:flex;flex-direction:column;gap:4px;align-items:flex-start"><div style="width:40px;height:28px;border-radius:7px;background:%s;border:1px solid rgba(255,255,255,.15)"></div><span style="font-size:10px;color:%s">%s</span><span style="font-size:10px;font-family:\'JetBrains Mono\',monospace;color:%s">%s</span></div>'%(c,p["text"],l,p["muted"],c)
    legend=('\n  <div style="position:absolute;left:80px;top:70px;width:420px;border-radius:18px;background:%s;border:1px solid rgba(255,255,255,.12);padding:16px;display:flex;flex-direction:column;gap:14px;color:%s">'
      '<b style="font-size:15px">%s</b><div style="display:flex;gap:12px;flex-wrap:wrap">%s</div>'
      '<div style="display:flex;gap:8px;flex-wrap:wrap;font-size:12px">'
      '<span style="border-radius:999px;padding:5px 10px;background:%s;color:%s;font-weight:600">Focus locked</span>'
      '<span style="border-radius:999px;padding:5px 10px;border:1px solid %s;color:%s;font-weight:600">● Mic live</span>'
      '<span style="border-radius:999px;padding:5px 10px;border:1px solid %s;color:%s;font-weight:600">Network down</span>'
      '<span style="border-radius:999px;padding:5px 10px;color:%s">Muted text</span></div></div>\n')%(p["frame"],p["text"],p["name"],
        "".join([sw(p["frame"],"Frame"),sw(p["panel"],"Panel"),sw(p["text"],"Text"),sw(p["muted"],"Muted"),sw(p["accent"],"Accent"),sw(p["warn"],"Warning"),sw(p["alert"],"Alert")]),
        p["accent"],p["on"],p["alert"],p["alert"],p["warn"],p["warn"],p["muted"])
    i=s.rfind('</div>\n</x-dc>'); s=s[:i]+legend+s[i:]
    open(fn+".dc.html","w").write(s); print(fn,len(s))
