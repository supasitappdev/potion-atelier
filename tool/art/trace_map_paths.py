"""Traces the light path on each chapter map (debug sheet + JSON of points).

Usage: python3 -I tool/art/trace_map_paths.py
Reads the original PNG maps from /tmp/art (the unzipped delivery); writes
/tmp/trace.json and /tmp/sheets/trace.png to check by eye. The smoothed,
halved point list is pasted into lib/ui/art/map_paths.g.dart.
"""
import glob, os, json
from PIL import Image, ImageDraw, ImageFilter
import numpy as np
seeds={'map_chapter1_awakening.png':(0.55,0.52),'map_chapter2_forest.png':(0.5,0.5),
 'map_chapter3_moonlit.png':(0.55,0.5),'map_chapter4_crystal.png':(0.55,0.5),'map_chapter5_celestial.png':(0.5,0.5)}
out={}; sheet=Image.new('RGB',(5*360,640))
for i,f in enumerate(sorted(glob.glob('/tmp/art/assets/images/map/*.png'))):
    n=os.path.basename(f)
    img=Image.open(f).convert('RGB').filter(ImageFilter.GaussianBlur(3))
    a=np.array(img).astype(int); H,W=a.shape[:2]
    # find seed: nearest bright pixel run around the seed row
    sy=int(seeds[n][1]*H)
    def runs_at(y,ref):
        d=np.sqrt(((a[y]-ref)**2).sum(1)); xs=np.where(d<38)[0]
        if len(xs)==0: return []
        return [r for r in np.split(xs,np.where(np.diff(xs)>4)[0]+1) if len(r)>=60]
    # reference color: most common bright color on seed row
    row=a[sy]; lum=row.sum(1); ref=row[np.argsort(lum)[-200:]].mean(0)
    pts=[]
    # walk up and down from seed with continuity
    for direction in (-1,1):
        prev=None; y=sy
        while 0<=y<H:
            rs=runs_at(y,ref)
            if rs:
                if prev is None: r=max(rs,key=len)
                else:
                    r=min(rs,key=lambda r:abs(r.mean()-prev))
                    if abs(r.mean()-prev)>120: r=None
                if r is not None:
                    prev=r.mean(); pts.append((y,prev))
                    ref=0.9*ref+0.1*a[y,int(prev)]
            y+=direction*24
    pts.sort(reverse=True)  # bottom first
    out[n]=[(round(x/W,3),round(y/H,3)) for y,x in pts]
    im=Image.open(f).convert('RGB').resize((360,640)); d=ImageDraw.Draw(im)
    for x,y in out[n]: d.ellipse([x*360-3,y*640-3,x*360+3,y*640+3],fill=(255,0,0))
    sheet.paste(im,(i*360,0))
sheet.save('/tmp/sheets/trace.png'); json.dump(out,open('/tmp/trace.json','w'))
