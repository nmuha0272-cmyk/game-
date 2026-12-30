"""Makes a model file smaller: its pictures get at most this big and are saved as JPEG
(pictures with see-through parts stay PNG).   python3 tools/shrink_glb.py in.glb out.glb 2048"""
import io,json,struct,sys
from PIL import Image
Image.MAX_IMAGE_PIXELS=None
src,dst,big=sys.argv[1],sys.argv[2],int(sys.argv[3])
d=open(src,"rb").read(); n=struct.unpack("<I",d[12:16])[0]; j=json.loads(d[20:20+n]); b=d[28+n:]
views=j["bufferViews"]; parts=[b[v.get("byteOffset",0):v.get("byteOffset",0)+v["byteLength"]] for v in views]
normal={j["textures"][m["normalTexture"]["index"]].get("source") for m in j.get("materials",[]) if "normalTexture" in m}
for k,im in enumerate(j.get("images",[])):
    if "bufferView" not in im: continue
    p=Image.open(io.BytesIO(parts[im["bufferView"]])); most=big if k not in normal else big//2
    p.thumbnail((most,most),Image.LANCZOS); o=io.BytesIO()
    if p.mode in("RGBA","LA","P") and p.convert("RGBA").getextrema()[3][0]<250: p.convert("RGBA").save(o,"PNG",optimize=True); im["mimeType"]="image/png"
    else: p.convert("RGB").save(o,"JPEG",quality=90); im["mimeType"]="image/jpeg"
    if len(o.getvalue())<len(parts[im["bufferView"]]) or im["mimeType"]=="image/jpeg": parts[im["bufferView"]]=o.getvalue()
out=bytearray()
for v,p in zip(views,parts):
    while len(out)%4: out.append(0)
    v["byteOffset"]=len(out); v["byteLength"]=len(p); out+=p
while len(out)%4: out.append(0)
j["buffers"]=[{"byteLength":len(out)}]; t=json.dumps(j,separators=(",",":")).encode(); t+=b" "*(-len(t)%4)
open(dst,"wb").write(struct.pack("<4sII",b"glTF",2,28+len(t)+len(out))+struct.pack("<I4s",len(t),b"JSON")+t+struct.pack("<I4s",len(out),b"BIN\0")+out)
print(dst,round(len(d)/1e6,1),"->",round((28+len(t)+len(out))/1e6,1),"MB")
