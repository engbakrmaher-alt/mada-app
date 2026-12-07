"""يولّد مجسّمات glb بسيطة (بألوان) لعرضها بالواقع المعزز عبر Scene Viewer على أندرويد.
الناتج في landing/models/ ويُنشر مع موقع GitHub Pages."""
import json, math, struct, os, sys

def box(w,h,d,c,at=(0,0,0)):
    x,y,z=w/2,h/2,d/2
    v=[(-x,-y,-z),(x,-y,-z),(x,y,-z),(-x,y,-z),(-x,-y,z),(x,-y,z),(x,y,z),(-x,y,z)]
    v=[(a+at[0],b+at[1],cc+at[2]) for a,b,cc in v]
    f=[(0,2,1),(0,3,2),(4,5,6),(4,6,7),(0,1,5),(0,5,4),(3,7,6),(3,6,2),(0,4,7),(0,7,3),(1,2,6),(1,6,5)]
    return (v,f,c)

def sphere(r,c,at=(0,0,0),seg=16,rings=10,scale=(1,1,1)):
    v=[];f=[]
    for i in range(rings+1):
        th=math.pi*i/rings
        for j in range(seg):
            ph=2*math.pi*j/seg
            v.append((r*math.sin(th)*math.cos(ph)*scale[0]+at[0], r*math.cos(th)*scale[1]+at[1], r*math.sin(th)*math.sin(ph)*scale[2]+at[2]))
    for i in range(rings):
        for j in range(seg):
            a=i*seg+j;b=i*seg+(j+1)%seg;cc=(i+1)*seg+j;d=(i+1)*seg+(j+1)%seg
            if i>0: f.append((a,cc,b))
            if i<rings-1: f.append((b,cc,d))
    return (v,f,c)

def cylinder(r,h,c,at=(0,0,0),seg=16,r2=None):
    top=r if r2 is None else r2
    v=[];f=[]
    for j in range(seg):
        a=2*math.pi*j/seg
        v.append((r*math.cos(a)+at[0],-h/2+at[1],r*math.sin(a)+at[2]))
        v.append((top*math.cos(a)+at[0],h/2+at[1],top*math.sin(a)+at[2]))
    for j in range(seg):
        a=j*2;b=((j+1)%seg)*2
        f+= [(a,a+1,b),(b,a+1,b+1)]
    bc=len(v); v.append((at[0],-h/2+at[1],at[2])); tc=len(v); v.append((at[0],h/2+at[1],at[2]))
    for j in range(seg):
        a=j*2;b=((j+1)%seg)*2
        f.append((bc,a,b))
        if top>0: f.append((tc,b+1,a+1))
    return (v,f,c)

def ring(r1,r2,c,at=(0,0,0),seg=40,tilt=0.0):
    v=[];f=[]
    for j in range(seg):
        a=2*math.pi*j/seg
        for r in (r1,r2):
            x,y,z=r*math.cos(a),0,r*math.sin(a)
            y,z=y*math.cos(tilt)-z*math.sin(tilt), y*math.sin(tilt)+z*math.cos(tilt)
            v.append((x+at[0],y+at[1],z+at[2]))
    for j in range(seg):
        a=j*2;b=((j+1)%seg)*2
        f+=[(a,b,a+1),(b,b+1,a+1),(a,a+1,b),(b,a+1,b+1)]
    return (v,f,c)

def rgb(h): return [((h>>16)&255)/255,((h>>8)&255)/255,(h&255)/255,1.0]

def write_glb(path, parts, scale=0.25):
    # نجمع الأجزاء حسب اللون (لكل لون مادة)
    groups={}
    for v,f,c in parts: groups.setdefault(c,[]).append((v,f))
    bin_=b''; views=[]; accs=[]; prims=[]; mats=[]
    for mi,(c,lst) in enumerate(groups.items()):
        verts=[];idx=[]
        for v,f in lst:
            o=len(verts); verts+= [(a*scale,b*scale,cc*scale) for a,b,cc in v]; idx+= [(a+o,b+o,cc+o) for a,b,cc in f]
        # المتجهات العمودية (تقريبية لكل رأس)
        nrm=[[0,0,0] for _ in verts]
        for a,b,cc in idx:
            p,q,r=verts[a],verts[b],verts[cc]
            ux,uy,uz=q[0]-p[0],q[1]-p[1],q[2]-p[2]; vx,vy,vz=r[0]-p[0],r[1]-p[1],r[2]-p[2]
            n=(uy*vz-uz*vy,uz*vx-ux*vz,ux*vy-uy*vx)
            for k in (a,b,cc):
                nrm[k][0]+=n[0];nrm[k][1]+=n[1];nrm[k][2]+=n[2]
        nrm=[(x/(l or 1),y/(l or 1),z/(l or 1)) for x,y,z in nrm for l in [math.sqrt(x*x+y*y+z*z)]]
        pos=b''.join(struct.pack('<3f',*p) for p in verts)
        nb=b''.join(struct.pack('<3f',*n) for n in nrm)
        ib=b''.join(struct.pack('<3I',*t) for t in idx)
        mins=[min(p[i] for p in verts) for i in range(3)]; maxs=[max(p[i] for p in verts) for i in range(3)]
        for data,target in ((pos,34962),(nb,34962),(ib,34963)):
            while len(bin_)%4: bin_+=b'\0'
            views.append({'buffer':0,'byteOffset':len(bin_),'byteLength':len(data),'target':target}); bin_+=data
        vb=len(views)-3
        accs.append({'bufferView':vb,'componentType':5126,'count':len(verts),'type':'VEC3','min':mins,'max':maxs})
        accs.append({'bufferView':vb+1,'componentType':5126,'count':len(verts),'type':'VEC3'})
        accs.append({'bufferView':vb+2,'componentType':5125,'count':len(idx)*3,'type':'SCALAR'})
        a0=len(accs)-3
        prims.append({'attributes':{'POSITION':a0,'NORMAL':a0+1},'indices':a0+2,'material':mi})
        mats.append({'pbrMetallicRoughness':{'baseColorFactor':rgb(c),'metallicFactor':0.0,'roughnessFactor':0.7},'doubleSided':True})
    while len(bin_)%4: bin_+=b'\0'
    gltf={'asset':{'version':'2.0','generator':'Mada'},'scene':0,'scenes':[{'nodes':[0]}],'nodes':[{'mesh':0}],
          'meshes':[{'primitives':prims}],'materials':mats,'accessors':accs,'bufferViews':views,'buffers':[{'byteLength':len(bin_)}]}
    js=json.dumps(gltf,separators=(',',':')).encode()
    while len(js)%4: js+=b' '
    out=struct.pack('<III',0x46546C67,2,12+8+len(js)+8+len(bin_))+struct.pack('<II',len(js),0x4E4F534A)+js+struct.pack('<II',len(bin_),0x004E4942)+bin_
    open(path,'wb').write(out)

GOLD,ORANGE,INK,WHITE,BROWN=0xFFC94D,0xFF9F43,0x2A2340,0xFFFFFF,0x9C6B45
def eyes(y,z,g,r=0.07): return [sphere(r,WHITE,(-g,y,z),8,6),sphere(r,WHITE,(g,y,z),8,6),sphere(r*.55,INK,(-g,y,z+r*.6),8,6),sphere(r*.55,INK,(g,y,z+r*.6),8,6)]
def legs(c,w,d,h): return [cylinder(0.11,h,c,(x,h/2,z),8) for x,z in ((-w,-d),(w,-d),(-w,d),(w,d))]

models={
 'lion': [sphere(0.75,GOLD,(0,1.05,0),scale=(1,.8,1.35))]+legs(GOLD,.4,.6,.7)+[sphere(0.18,ORANGE,(math.cos(i*.628)*.55,1.75+math.sin(i*.628)*.55,.85)) for i in range(10)]+[sphere(.5,GOLD,(0,1.75,1.05)),sphere(.2,0xFFE2A8,(0,1.62,1.45)),sphere(.07,INK,(0,1.7,1.6))]+eyes(1.88,1.42,.18),
 'elephant': [sphere(1,0xA6A9C8,(0,1.5,0),scale=(1,.85,1.3))]+legs(0xA6A9C8,.5,.7,1.0)+[sphere(.62,0xA6A9C8,(0,2.1,1.25)),cylinder(.18,1.2,0xA6A9C8,(0,1.4,1.75),8,.12),sphere(.5,0xC5C8E6,(-.65,2.15,1.1),scale=(.25,1,1)),sphere(.5,0xC5C8E6,(.65,2.15,1.1),scale=(.25,1,1))]+eyes(2.3,1.75,.25),
 'penguin': [sphere(.6,INK,(0,.85,0),scale=(1,1.35,.95)),sphere(.5,WHITE,(0,.8,.22),scale=(.85,1.2,.8)),sphere(.38,INK,(0,1.85,.05)),sphere(.12,ORANGE,(0,1.8,.45),scale=(1,.6,1.8)),sphere(.18,ORANGE,(-.25,.08,.2),scale=(1,.3,1.4)),sphere(.18,ORANGE,(.25,.08,.2),scale=(1,.3,1.4))]+eyes(1.95,.33,.14),
 'bear': [sphere(.8,BROWN,(0,1.1,0),scale=(1,1.05,.9))]+legs(BROWN,.4,.35,.5)+[sphere(.5,BROWN,(0,2.1,.2)),sphere(.15,BROWN,(-.38,2.5,.15)),sphere(.15,BROWN,(.38,2.5,.15)),sphere(.2,0xE3C29B,(0,2.0,.62)),sphere(.06,INK,(0,2.05,.8))]+eyes(2.22,.6,.17),
 'earth': [sphere(1.2,0x4FA3F7,(0,1.3,0),24,16),sphere(1.22,0x5CC77A,(0.3,1.6,0.2),10,6,(1,.5,.6)),sphere(1.22,0x5CC77A,(-.5,1.0,.3),10,6,(.5,.6,.8))],
 'saturn': [sphere(1,0xF0D79A,(0,1.4,0),24,16),ring(1.3,2.0,0xE8C98A,(0,1.4,0),tilt=0.35)],
 'suhail': [cylinder(.2,1.3,0x3D4A8F,(-.25,.65,0)),cylinder(.2,1.3,0x3D4A8F,(.25,.65,0)),box(.36,.2,.6,INK,(-.25,.1,.1)),box(.36,.2,.6,INK,(.25,.1,.1)),cylinder(.62,1.5,0xFF7A6B,(0,2.05,0),16,.55),cylinder(.15,1.3,0xFF7A6B,(-.8,2.05,0)),cylinder(.15,1.3,0xFF7A6B,(.8,2.05,0)),sphere(.17,0xF2C29B,(-.8,1.35,0)),sphere(.17,0xF2C29B,(.8,1.35,0)),cylinder(.18,.3,0xF2C29B,(0,2.95,0)),sphere(.62,0xF2C29B,(0,3.55,0),18,12),sphere(.66,0x3A2A20,(0,3.75,-.08),16,8,(1,.75,1)),sphere(.16,0xC2425A,(0,3.27,.56),10,6,(1.3,.35,.5)),sphere(.15,GOLD,(.25,2.4,.55))]+eyes(3.65,.52,.22,.12),
 'teddy': [sphere(.7,BROWN,(0,.7,0)),sphere(.5,BROWN,(0,1.7,0)),sphere(.18,BROWN,(-.35,2.1,0)),sphere(.18,BROWN,(.35,2.1,0)),sphere(.18,0xE3C29B,(0,1.6,.45)),sphere(.05,INK,(0,1.66,.62))]+eyes(1.8,.42,.16,.08),
}
out=sys.argv[1] if len(sys.argv)>1 else 'landing/models'
os.makedirs(out,exist_ok=True)
for name,parts in models.items():
    write_glb(os.path.join(out,name+'.glb'),parts)
    print(name, os.path.getsize(os.path.join(out,name+'.glb')))
