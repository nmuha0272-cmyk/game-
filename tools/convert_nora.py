"""Megane: stand her up, drop hidden parts, put the painted textures on, rename bones, save a game-size .glb
args: fbx texdir outdir"""
import bpy,sys,math,bmesh
from mathutils import Vector,Matrix
from mathutils.bvhtree import BVHTree
F,T,OUT=sys.argv[1:4]
bpy.ops.wm.read_factory_settings(use_empty=True); sc=bpy.context.scene
bpy.ops.import_scene.fbx(filepath=F); O=bpy.data.objects
for n in ("Underwear_Bottoms","CC_Base_EyeOcclusion","CC_Base_TearLine"): O.remove(O[n],do_unlink=True)
arm=next(o for o in O if o.type=="ARMATURE"); arm.animation_data_clear()
for pb in arm.pose.bones: pb.matrix_basis=Matrix()
bpy.context.view_layer.update()
ms=[o for o in O if o.type=="MESH"]
for o in ms:
    if o.data.shape_keys: o.shape_key_clear()
bone=lambda n: arm.matrix_world@arm.data.bones[n].head_local
def turn():
    h,t=bone("CC_Base_Head"),bone("CC_Base_L_ToeBase"); d=h-t
    ax=max(range(3),key=lambda i:abs(d[i])); print("up axis",ax,d); return ax,d[ax]
# the bones came in turned a quarter away from the body: put both upright, straight into the points
R=Matrix.Rotation(math.radians(-90),4,"X")
W={o:o.matrix_world.copy() for o in ms}; A=arm.matrix_world.copy()
for o in ms: o.parent=None; o.data.transform(W[o],shape_keys=True); o.matrix_world=Matrix()
arm.matrix_world=Matrix(); arm.data.transform(R@A)
for o in ms: o.parent=arm; o.matrix_parent_inverse=Matrix()
bpy.context.view_layer.update(); turn()
for o in ms: zs=[(o.matrix_world@v.co) for v in o.data.vertices]; print(o.name,"z",round(min(z.z for z in zs),2),round(max(z.z for z in zs),2),"y",round(min(z.y for z in zs),2),round(max(z.y for z in zs),2),len(zs))
print("HEAD",bone("CC_Base_Head"),"TOE",bone("CC_Base_L_ToeBase"))
def world(o): M=o.matrix_world; return BVHTree.FromPolygons([M@v.co for v in o.data.vertices],[list(p.vertices) for p in o.data.polygons])
cloth=[world(O["Pants_Shirt_Aesthetician"]),world(O["High_Heels"])]
b=O["CC_Base_Body"]; me=b.data; names=[m.name for m in me.materials]; M=b.matrix_world
import json
hh=BVHTree.FromPolygons([v.co for v in me.vertices],[list(p.vertices) for p in me.polygons if names[p.material_index]=="Std_Skin_Head"])
for i in {i for p in me.polygons if names[p.material_index]=="Std_Eyelash" for i in p.vertices}:
    v=me.vertices[i]; v.co=hh.find_nearest(v.co)[0].lerp(v.co,.32)   # shorter, natural lashes
sp=O["Side_part_mid"]; si=[i for i,m in enumerate(sp.data.materials) if "Scalp" in m.name][0]
cap=BVHTree.FromPolygons([v.co for v in sp.data.vertices],[list(p.vertices) for p in sp.data.polygons if p.material_index==si]); hu=me.uv_layers[0].data; hi=names.index("Std_Skin_Head"); pts={}
for p in me.polygons:
    if p.material_index==hi:
        for l,i in zip(p.loop_indices,p.vertices): pts[tuple(hu[l].uv)]=min(cap.find_nearest(me.vertices[i].co)[3],.05)
json.dump([(*k,v) for k,v in pts.items()],open(OUT+"/cap.json","w"))
ey=O["CC_Base_Eye"]; et=BVHTree.FromPolygons([v.co for v in ey.data.vertices],[list(p.vertices) for p in ey.data.polygons]); lid={}
for p in me.polygons:
    if p.material_index==hi:
        for l,i in zip(p.loop_indices,p.vertices): lid[tuple(hu[l].uv)]=min(et.find_nearest(me.vertices[i].co)[3],.05)
json.dump([(*k,v) for k,v in lid.items()],open(OUT+"/lid.json","w"))
bm=bmesh.new(); bm.from_mesh(sp.data); bmesh.ops.delete(bm,geom=[f for f in bm.faces if f.material_index==si],context="FACES"); bm.to_mesh(sp.data); bm.free()
hid={v.index for v in me.vertices if any(t.ray_cast(M@v.co-v.normal*.004,v.normal,.07)[0] is not None for t in cloth)}
cov={i for i,n in enumerate(names) if n in("Std_Skin_Body","Std_Skin_Leg","Std_Skin_Arm")}; leg={i for i,n in enumerate(names) if n in("Std_Skin_Leg","Std_Nails","Std_Skin_Body")}
kill={p.index for p in me.polygons if names[p.material_index]=="Std_Eyelash" or (p.material_index in cov and all(i in hid for i in p.vertices)) or (p.material_index in leg and (M@p.center).z<(.3 if names[p.material_index]=="Std_Nails" else .06))}
bm=bmesh.new(); bm.from_mesh(me); bm.faces.ensure_lookup_table(); bmesh.ops.delete(bm,geom=[bm.faces[i] for i in kill],context="FACES"); bm.to_mesh(me); bm.free()
from collections import Counter; print("REMOVED",len(kill),"LEFT",Counter(names[p.material_index] for p in me.polygons))
for o in ms:
    for i,m in enumerate(o.data.materials):
        u=o.data.uv_layers[0].data; L=[u[l].uv for p in o.data.polygons if p.material_index==i for l in p.loop_indices]
        if L: print("UV",o.name,m.name,[round(f(q[k] for q in L),2) for k in(0,1) for f in(min,max)])
def mat(m,pic,rough=.6,normal=None,rmap=None,alpha=False,colour=None):
    m.use_nodes=True; nt=m.node_tree; nt.nodes.clear(); out=nt.nodes.new("ShaderNodeOutputMaterial"); s=nt.nodes.new("ShaderNodeBsdfPrincipled"); nt.links.new(s.outputs[0],out.inputs[0]); s.inputs["Roughness"].default_value=rough
    def tex(f,data=False):
        n=nt.nodes.new("ShaderNodeTexImage"); n.image=bpy.data.images.load(f"{T}/{f}",check_existing=True)
        if data: n.image.colorspace_settings.name="Non-Color"
        return n
    if colour: s.inputs["Base Color"].default_value=(*colour,1)
    if pic:
        t=tex(pic); nt.links.new(t.outputs[0],s.inputs["Base Color"])
        if alpha: r=nt.nodes.new("ShaderNodeMath"); r.operation="ROUND"; nt.links.new(t.outputs[1],r.inputs[0]); nt.links.new(r.outputs[0],s.inputs["Alpha"])
    if normal: n=nt.nodes.new("ShaderNodeNormalMap"); nt.links.new(tex(normal,True).outputs[0],n.inputs["Color"]); n.inputs[0].default_value=.8; nt.links.new(n.outputs[0],s.inputs["Normal"])
    if rmap: q=nt.nodes.new("ShaderNodeSeparateColor"); nt.links.new(tex(rmap,True).outputs[0],q.inputs[0]); nt.links.new(q.outputs[1],s.inputs["Roughness"])
    m.use_backface_culling=not alpha
import os
for m in bpy.data.materials:
    n=m.name
    if "Head" in n: mat(m,"head.jpg",normal="head_n.png",rmap="head_r.jpg")
    elif "Skin_Arm" in n: mat(m,"arm.jpg",.6)
    elif "Skin" in n: mat(m,"body.jpg",.6)
    elif "Nails" in n: mat(m,"nails.jpg",.4)
    elif "Std_Eye_" in n: mat(m,"eye.jpg",.12)
    elif "Eyelash" in n: mat(m,"lash.png",.8,alpha=True)
    elif "Scalp" in n: mat(m,"scalp.png",.8,alpha=True)
    elif "BabyHair" in n or n=="Hair_Transparency": mat(m,"hair_bangs.png",.82,alpha=True)
    elif "Hair" in n: mat(m,"hair_long.png",.82,alpha=True)
    elif "pants" in n: mat(m,"cloth.jpg",.9,rmap="cloth_r.jpg")
    elif "Heels" in n or "heel" in n.lower(): mat(m,"shoes.jpg",.45)
    elif "Teeth" in n: mat(m,"teeth.jpg",.3)
    elif "Tongue" in n: mat(m,None,.4,colour=(.4,.12,.12))
    print("MAT",n)
# the clear shell over the eye isn't needed
e=O["CC_Base_Eye"]; idx={i for i,m in enumerate(e.data.materials) if "Cornea" in m.name}
bm=bmesh.new(); bm.from_mesh(e.data); bmesh.ops.delete(bm,geom=[f for f in bm.faces if f.material_index in idx],context="FACES"); bm.to_mesh(e.data); bm.free()
for o in ms: 
    if o.data.shape_keys: o.shape_key_clear()
ren={"Hip":"Hips","Waist":"Spine","Spine01":"Spine1","Spine02":"Spine2","NeckTwist01":"Neck","Head":"Head"}
for a,s in(("L","Left"),("R","Right")): ren.update({f"{a}_Clavicle":s+"Shoulder",f"{a}_Upperarm":s+"Arm",f"{a}_Forearm":s+"ForeArm",f"{a}_Hand":s+"Hand",f"{a}_Thigh":s+"UpLeg",f"{a}_Calf":s+"Leg",f"{a}_Foot":s+"Foot",f"{a}_ToeBase":s+"ToeBase"})
for k,v in ren.items(): arm.data.bones["CC_Base_"+k].name="mixamorig_"+v
top=max((o.matrix_world@v.co).z for o in ms for v in o.data.vertices); low=min((o.matrix_world@v.co).z for o in ms for v in o.data.vertices); print("TALL",low,top)
K=Matrix.Scale(.98/(top-low),4)@Matrix.Translation((0,0,-low))
for o in ms: o.data.transform(K,shape_keys=True)
arm.data.transform(K); bpy.context.view_layer.update()
# arms straight out to the sides: the game's walking code starts from there
for s,x in(("Left",1),("Right",-1)):
    p=arm.pose.bones[f"mixamorig_{s}Arm"]; d=arm.data.bones[f"mixamorig_{s}Hand"].head_local-arm.data.bones[f"mixamorig_{s}Arm"].head_local
    q=Vector((d.x,0,d.z)).rotation_difference(Vector((x*.985,0,-.17))); print("ARM",s,math.degrees(q.angle)); p.rotation_mode="QUATERNION"; r=arm.data.bones[p.name].matrix_local.to_quaternion(); p.location=(0,0,0); p.scale=(1,1,1); p.rotation_quaternion=r.inverted()@q@r
    bpy.context.view_layer.update(); print("POSE",s,p.head,arm.pose.bones[f"mixamorig_{s}Hand"].head)
# relaxed hands: every finger a little bent, the outer ones more
for s,x in(("L",1),("R",-1)):
    for f,a in(("Index",13),("Mid",18),("Ring",22),("Pinky",26)):
        for n in(1,2,3):
            p=arm.pose.bones.get(f"CC_Base_{s}_{f}{n}")
            if p is None: print("NO FINGER",s,f,n); continue
            p.rotation_mode="QUATERNION"; r=arm.data.bones[p.name].matrix_local.to_quaternion(); p.rotation_quaternion=r.inverted()@Matrix.Rotation(math.radians(a*x),3,"Y").to_quaternion()@r
bpy.context.view_layer.update()
from collections import defaultdict
for o in ms:
    c=defaultdict(float)
    for v in o.data.vertices:
        for g in v.groups: c[o.vertex_groups[g.group].name]+=g.weight
    if "Side" in o.name: print("HAIRW",o.name,sorted(((round(b),a) for a,b in c.items()),reverse=True)[:6])
bpy.ops.wm.save_as_mainfile(filepath=OUT+"/megane.blend")
bpy.ops.export_scene.gltf(filepath=OUT+"/megane.glb",export_format="GLB",export_yup=True,export_animations=False,export_morph=False,export_image_format="AUTO",export_apply=False,export_rest_position_armature=False)
# hair stays full from far away: show even half-see-through strands
import struct
f=OUT+"/megane.glb"; b=open(f,'rb').read(); n=struct.unpack('<I',b[12:16])[0]; j=json.loads(b[20:20+n]); rest=b[20+n:]
for m in j['materials']:
    if m.get('alphaMode')=='MASK' and 'Hair' in m['name']: m['alphaCutoff']=.32; print(m['name'])
s=json.dumps(j,separators=(',',':')).encode(); s+=b' '*(-len(s)%4)
open(f,'wb').write(b'glTF'+struct.pack('<II',2,20+len(s)+len(rest))+struct.pack('<I',len(s))+b'JSON'+s+rest)
# test pictures
w=bpy.data.worlds.new("w"); w.use_nodes=True; w.node_tree.nodes["Background"].inputs[0].default_value=(.35,.36,.4,1); sc.world=w
l=bpy.data.lights.new("s","SUN"); l.energy=2.5; lt=bpy.data.objects.new("s",l); lt.rotation_euler=(.9,.2,.5); sc.collection.objects.link(lt)
sc.render.engine="CYCLES"; sc.cycles.samples=16; sc.render.resolution_x=560; sc.render.resolution_y=760
cam=bpy.data.cameras.new("c"); co=bpy.data.objects.new("c",cam); sc.collection.objects.link(co); sc.camera=co; cam.clip_start=.01
hz=(arm.matrix_world@arm.data.bones["mixamorig_Head"].head_local).z
for k,at,d,r,lens in (("a",Vector((0,0,.5)),(.3,-1,.05),2,50),("b",Vector((0,0,hz+.03)),(.25,-1,0),.6,85),("c",Vector((0,0,.5)),(-.3,1,.05),2,50)):
    co.location=at+Vector(d).normalized()*r; co.rotation_euler=(at-co.location).to_track_quat("-Z","Y").to_euler(); cam.lens=lens; sc.render.filepath=f"{OUT}/{k}.png"; bpy.ops.render.render(write_still=True)
