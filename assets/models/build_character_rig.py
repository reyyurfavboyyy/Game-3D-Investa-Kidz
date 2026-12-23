import bpy, math, os
from mathutils import Vector, Quaternion
from math import radians
bpy.ops.wm.read_factory_settings(use_empty=True)
base=os.path.dirname(os.path.abspath(__file__))
bpy.ops.import_scene.fbx(filepath=os.path.join(base,"Model-Character-Investa-Kidz.fbx"))
obj=next(o for o in bpy.data.objects if o.type=="MESH")
obj.name="InvestaKidzMesh"
# Make transformed source coordinates independent of old FBX parent.
mat=obj.matrix_world.copy()
obj.parent=None
obj.matrix_world.identity()
for v in obj.data.vertices: v.co=mat @ v.co
mesh=obj.data
# Palette used provisionally: source did not contain texture or vertex colors.
skin=(0.67,0.38,0.20,1); hair=(0.055,0.025,0.015,1); shirt=(0.07,0.40,0.68,1)
shorts=(0.035,0.08,0.17,1); sock=(0.82,0.85,0.88,1); shoe=(0.035,0.065,0.09,1)
pack=(0.84,0.35,0.045,1); eye=(0.025,0.016,0.012,1)
colors=mesh.color_attributes.new(name="CharacterPalette",type='FLOAT_COLOR',domain='POINT')
def color(p):
    x,y,z=p; a=abs(x)
    # Sculpted hair on top/back; face and ears preserve the original geometry.
    if z>0.17:
        if z>0.405 or (z>0.265 and y<0.015) or (z>0.31 and a>0.116 and y<0.08): return hair
        if 0.27<z<0.326 and 0.034<a<0.084 and y>0.118: return eye
        return skin
    if a>0.173 and z>-0.185 and z<0.115: return skin
    if z> -0.145:
        if y< -0.075 and a<0.114 and z<0.145: return pack
        return shirt
    if z> -0.27: return shorts
    if z> -0.412: return skin if z> -0.385 else sock
    return shoe
for v in mesh.vertices: colors.data[v.index].color=color(v.co)
material=bpy.data.materials.new("Investa_Palet_Sementara")
material.use_nodes=True
nodes=material.node_tree.nodes
bsdf=nodes.get("Principled BSDF")
attr=nodes.new("ShaderNodeVertexColor"); attr.layer_name=colors.name
material.node_tree.links.new(attr.outputs["Color"],bsdf.inputs["Base Color"])
bsdf.inputs["Roughness"].default_value=.84
mesh.materials.clear(); mesh.materials.append(material)
for polygon in mesh.polygons: polygon.material_index=0
# Preserve the original FBX file; skin a derived copy using position-based weights.
arm_data=bpy.data.armatures.new("KidzRig")
arm=bpy.data.objects.new("KidzRig",arm_data)
bpy.context.collection.objects.link(arm)
bpy.context.view_layer.objects.active=arm
arm.select_set(True)
bpy.ops.object.mode_set(mode='EDIT')
bones={}
def bone(name,head,tail,parent=None):
    b=arm_data.edit_bones.new(name); b.head=Vector(head)*1.6075+Vector((0,0,.797)); b.tail=Vector(tail)*1.6075+Vector((0,0,.797)); b.use_deform=True
    if parent: b.parent=bones[parent]
    bones[name]=b
bone("Hip",(0,0,-.19),(0,0,-.09))
bone("Spine",(0,0,-.09),(0,0,.15),"Hip")
bone("Head",(0,0,.15),(0,0,.42),"Spine")
for side,s in [("L",1),("R",-1)]:
    bone("UpperArm_"+side,(s*.125,.025,.095),(s*.215,.035,-.005),"Spine")
    bone("Forearm_"+side,(s*.215,.035,-.005),(s*.293,.035,-.116),"UpperArm_"+side)
    bone("Hand_"+side,(s*.293,.035,-.116),(s*.329,.035,-.149),"Forearm_"+side)
    bone("Thigh_"+side,(s*.067,.035,-.205),(s*.068,.035,-.318),"Hip")
    bone("Shin_"+side,(s*.068,.035,-.318),(s*.066,.035,-.433),"Thigh_"+side)
    bone("Foot_"+side,(s*.066,.035,-.433),(s*.066,.126,-.465),"Shin_"+side)
bpy.ops.object.mode_set(mode='OBJECT')
groups={b.name:obj.vertex_groups.new(name=b.name) for b in arm_data.bones}
def clamp(t): return max(0,min(1,t))
def blend(a,b,t): return {a:1-clamp(t),b:clamp(t)}
for v in mesh.vertices:
    x,y,z=v.co; a=abs(x); side="L" if x>=0 else "R"
    if a>.12 and -.19<z<.155:
        if a<.165: w=blend("Spine","UpperArm_"+side,(a-.12)/.045)
        elif a<.25: w=blend("UpperArm_"+side,"Forearm_"+side,(a-.19)/.06)
        else: w=blend("Forearm_"+side,"Hand_"+side,(a-.27)/.037)
    elif z>.13: w=blend("Spine","Head",(z-.13)/.065)
    elif z>-.18: w=blend("Hip","Spine",(z+.18)/.13)
    elif z>-.285: w=blend("Hip","Thigh_"+side,(-z-.18)/.08)
    elif z>-.38: w=blend("Thigh_"+side,"Shin_"+side,(-z-.285)/.07)
    else: w=blend("Shin_"+side,"Foot_"+side,(-z-.38)/.072)
    for name,value in w.items():
        if value>1e-6: groups[name].add([v.index],value,'REPLACE')
for v in mesh.vertices: v.co = v.co*1.6075 + Vector((0,0,.797))
mesh.update()
modifier=obj.modifiers.new("KidzSkin","ARMATURE"); modifier.object=arm
obj.parent=arm
# Animasi v7: pose berfase, rotasi lokal, breathing, aksen tumit dan tangan.
def pose(name,rx=0,ry=0,rz=0):
    p=arm.pose.bones[name]; q=p.bone.matrix_local.to_quaternion()
    local=lambda axis,degree:Quaternion(q.inverted() @ Vector(axis),radians(degree))
    p.rotation_mode='QUATERNION'
    p.rotation_quaternion=local((1,0,0),rx) @ local((0,1,0),ry) @ local((0,0,1),rz)

def reset():
    for p in arm.pose.bones:
        p.rotation_mode='QUATERNION'; p.rotation_quaternion=Quaternion(); p.location=(0,0,0)

def hip_offset(z=0,x=0,y=0):
    hp=arm.pose.bones["Hip"]
    hp.location=hp.bone.matrix_local.to_quaternion().inverted() @ Vector((x,y,z))

def idle(t,talk=False):
    wave=math.sin(t*math.tau)
    breath=math.sin(t*math.tau*2) if talk else wave
    hip_offset(.008*breath,.008*wave)
    pose("Hip",0,1.4*wave,0)
    pose("Spine",-1.5-1.8*breath,-1.0*wave,1.5*wave)
    pose("Head",1.5*math.sin(t*math.tau+.6),0,-2.5*wave)
    for side,s in [("L",1),("R",-1)]:
        pose("UpperArm_"+side,-3+1.5*breath,s*24,1.8*wave)
        pose("Forearm_"+side,-10-2*breath,0,0)
        pose("Thigh_"+side,1.5+s*wave,0,0)
        pose("Shin_"+side,-3.5-1.5*breath,0,0)
        pose("Foot_"+side,2,0,0)
    if talk:
        gesture=(1+math.sin(t*math.tau))/2
        pose("UpperArm_R",22+20*gesture,-16,-8)
        pose("Forearm_R",38+15*gesture,0,-10)
        pose("Hand_R",8*wave,0,5*wave)
        pose("Head",5*math.sin(t*math.tau*2),0,-4*wave)

def gait(t,run=False):
    wave=math.cos(math.tau*t)
    bounce=math.cos(math.tau*2*t)
    hip_offset((.018 if run else .012)*bounce, (.012 if run else .009)*math.sin(math.tau*t))
    pose("Hip",-2 if run else 0,1.8*wave,5*wave)
    pose("Spine",(-12 if run else -3)+2*bounce,-2*wave,-7*wave if run else -4*wave)
    pose("Head",6 if run else 2,0,3*wave)
    for side,s in [("L",1),("R",-1)]:
        ph=(t+(0 if s==1 else .5))%1
        # Contact, support, passing, swing and extension are distinct phases.
        drive=math.cos(math.tau*ph)
        swing=max(0,math.sin(math.tau*ph))
        rear=max(0,-drive)
        thigh=(45 if run else 27)*drive+5*swing
        knee=-(8+(62 if run else 43)*swing+(15 if run else 5)*rear)
        ankle=12*rear-8*swing
        pose("Thigh_"+side,thigh,0,0)
        pose("Shin_"+side,knee,0,0)
        pose("Foot_"+side,ankle,0,0)
        pose("UpperArm_"+side,-(40 if run else 26)*drive,s*23,2*s*wave)
        pose("Forearm_"+side,(55 if run else 14)+(15 if run else 8)*swing,0,0)
        pose("Hand_"+side,-5*drive,0,0)

# Natural jump poses: thighs and knees flex in opposite directions; shoes stay
# planted during loading/landing. Flight height comes ONLY from the game physics.
# Pose tuple: spine, head, left thigh/knee/ankle, right thigh/knee/ankle,
# left shoulder/elbow, right shoulder/elbow.
POSES = {
    "neutral":   (-1,  1,  1,-3, 2,    1,-3, 2,   -3,-8, -3,-8),
    "dip":       (-20, 7, 34,-65,31,  34,-65,31, -26,10,-26,10),
    "push":      (-8,  3,  5,-8,-9,   4,-8,-9,   31,20, 29,21),
    "apex":      (-5,  1, 14,-26, 4,  10,-20, 2,   22,26, 19,24),
    "contact":   (-5,  2,  7,-13,6,    6,-12,6,    9,14,  7,14),
    "absorb":    (-17, 6, 33,-61,28,  31,-59,28, -10,19,-12,18),
    "run_in":    (-10, 3, 18,-23,5,  -13,-13,20, -17,38, 25,36),
    "run_dip":   (-15, 5, 26,-48,22, -8,-43,16, -30,36, 20,43),
    "run_push":  (-11, 4, 18,-18,-6,-18,-10,-10, -20,42, 35,35),
    "run_apex":  (-7,  2, 28,-37, 4,-13,-52, 8,  -9,37, 23,29),
    "run_touch": (-9,  3, 22,-20,-2, -9,-21, 7,   7,36,-14,35),
    "run_absorb":(-19, 6, 32,-54,22, -5,-37,15,  -5,38, 15,39),
    "run_recover":(-8, 3, 13,-21,8,   -7,-15,9, -10,32, 18,31),
}
def eased(a,b,t):
    t=max(0,min(1,t)); t=t*t*(3-2*t)
    return tuple(x+(y-x)*t for x,y in zip(a,b))

def sample_pose(keys,t):
    for i in range(len(keys)-1):
        p0,n0=keys[i]; p1,n1=keys[i+1]
        if t<=p1:
            return eased(POSES[n0],POSES[n1],(t-p0)/max(.001,p1-p0))
    return POSES[keys[-1][1]]

JUMP_KEYS={
    "JumpPrep": [(0,"neutral"),(.56,"dip"),(1,"push")],
    "Jump": [(0,"push"),(.82,"apex"),(1,"apex")],
    "Fall": [(0,"apex"),(.8,"contact"),(1,"contact")],
    "Land": [(0,"contact"),(.27,"absorb"),(.73,"neutral"),(1,"neutral")],
    "JumpPrepRun": [(0,"run_in"),(.48,"run_dip"),(1,"run_push")],
    "JumpRun": [(0,"run_push"),(.85,"run_apex"),(1,"run_apex")],
    "FallRun": [(0,"run_apex"),(.9,"run_touch"),(1,"run_touch")],
    "LandRun": [(0,"run_touch"),(.30,"run_absorb"),(.88,"run_recover"),(1,"run_recover")],
}
GROUNDED={"JumpPrep","JumpPrepRun","Land","LandRun"}
def jump_pose(t,kind):
    p=sample_pose(JUMP_KEYS[kind],t)
    spine,head,tl,kl,al,tr,kr,ar,ul,el,ur,er=p
    pose("Spine",spine,0,0);pose("Head",head,0,0)
    for side,s,thigh,knee,ankle,shoulder,elbow in [
        ("L",1,tl,kl,al,ul,el),("R",-1,tr,kr,ar,ur,er)]:
        pose("Thigh_"+side,thigh,0,0)
        pose("Shin_"+side,knee,0,0)
        pose("Foot_"+side,ankle,0,0)
        pose("UpperArm_"+side,shoulder,s*24,0)
        pose("Forearm_"+side,elbow,0,0)
        pose("Hand_"+side,-3,0,0)
    if kind in GROUNDED:
        # Solve approximate hip drop/shift from the supporting leg rather than
        # arbitrarily pushing the entire character underground.
        l1=.182;l2=.185
        leg_l=(l1*math.cos(radians(tl))+l2*math.cos(radians(tl+kl)),l1*math.sin(radians(tl))+l2*math.sin(radians(tl+kl)))
        leg_r=(l1*math.cos(radians(tr))+l2*math.cos(radians(tr+kr)),l1*math.sin(radians(tr))+l2*math.sin(radians(tr+kr)))
        support=max(leg_l,leg_r,key=lambda val:val[0])
        hip_offset(support[0]-l1-l2,0,-support[1])
    else:
        # No vertical root animation in flight. CharacterBody3D handles gravity.
        hip_offset(0)

arm.animation_data_create()
scene=bpy.context.scene;scene.render.fps=30
actions=[]
clips=[("Idle",90,18),("Walk",24,16),("Run",18,16),("JumpPrep",5,8),("Jump",9,12),("Fall",9,12),("Land",8,12),("JumpPrepRun",4,8),("JumpRun",9,12),("FallRun",9,12),("LandRun",7,10),("Talk",72,18)]
for name,duration,steps in clips:
    action=bpy.data.actions.new(name)
    action.use_fake_user=True
    arm.animation_data.action=action
    for k in range(steps+1):
        t=k/steps
        frame=1+duration*t
        reset()
        if name=="Idle": idle(t)
        elif name=="Talk": idle(t,True)
        elif name=="Walk": gait(t)
        elif name=="Run": gait(t,True)
        else: jump_pose(t,name)
        for p in arm.pose.bones:
            p.keyframe_insert(data_path="rotation_quaternion",frame=frame,group=p.name)
            p.keyframe_insert(data_path="location",frame=frame,group=p.name)
    if name in GROUNDED:
        # Correct the actual skinned sole against the floor at every authored key.
        # Limits keep the adjustment subtle and do not alter collision geometry.
        hp=arm.pose.bones["Hip"]
        local_z=hp.bone.matrix_local.to_quaternion().inverted() @ Vector((0,0,1))
        for k in range(steps+1):
            fr=1+duration*k/steps
            scene.frame_set(int(fr),subframe=fr-int(fr))
            bpy.context.view_layer.update()
            evaluated=obj.evaluated_get(bpy.context.evaluated_depsgraph_get())
            temp=evaluated.to_mesh()
            floor_z=min((evaluated.matrix_world@v.co).z for v in temp.vertices)
            evaluated.to_mesh_clear()
            correction=max(-.055,min(.055,.003-floor_z))
            hp.location+=local_z*correction
            hp.keyframe_insert(data_path="location",frame=fr,group=hp.name)
    actions.append(action)

# NLA tracks guarantee all actions are exported as distinct clips.
arm.animation_data.action=None
for action in actions:
    track=arm.animation_data.nla_tracks.new()
    track.name=action.name
    strip=track.strips.new(action.name,1,action)
    track.mute=True
# Normalize origin and size via armature parent transform (rest FBX height .995m).
arm.scale=(1,1,1)
arm.location=(0,0,0)
# Export selected rig + mesh only; old empty nodes excluded.
bpy.ops.object.select_all(action='DESELECT');obj.select_set(True);arm.select_set(True);bpy.context.view_layer.objects.active=arm
scene.frame_set(1)
out=os.path.join(base,"InvestaKidz-Rigged.glb")
bpy.ops.export_scene.gltf(filepath=out,export_format='GLB',use_selection=True,export_animations=True,export_animation_mode='ACTIONS',export_skins=True,export_vertex_color='MATERIAL')
print("RIGGED",out,os.path.getsize(out),"bones",len(arm_data.bones),"actions",[a.name for a in actions])
