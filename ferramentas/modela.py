# Modelos do jogo, em coordenadas do Godot (x direita, y cima, -z frente). Saem em ferramentas/modelos/*.glb:
#   ferramentas/blender/blender -b --factory-startup --python-exit-code 1 -P ferramentas/modela.py -- "$PWD/ferramentas/modelos"
# Depois, ferramentas/converte_modelos.gd passa tudo para objetos/modelos/.
# Material = parte: A, B e C são as cores de quem usa; E escuro, W branco, L brilho, R vermelho, G vidro; x_rrggbb é cor fixa.
import bpy, math, sys
from mathutils import Vector, Matrix, Euler
S=sys.argv[sys.argv.index('--')+1]
def conv(p): return Vector((p[0],-p[2],p[1]))
mats={}
def mat(n):
    if n not in mats: mats[n]=bpy.data.materials.new(n)
    return mats[n]
partes=[]
def malha(vs,fs,m):
    me=bpy.data.meshes.new('p'); me.from_pydata([conv(v) for v in vs],[],fs); me.materials.append(mat(m))
    me.polygons.foreach_set('use_smooth',[True]*len(me.polygons)); me.update()
    o=bpy.data.objects.new('p',me); bpy.context.collection.objects.link(o)
    import bmesh; b=bmesh.new(); b.from_mesh(me); bmesh.ops.remove_doubles(b,verts=b.verts,dist=1e-5); bmesh.ops.recalc_face_normals(b,faces=b.faces); b.to_mesh(me); b.free()
    partes.append(o); return o
def sg(v,e): return math.copysign(abs(v)**e,v)
def blob(m,c,t,e=1.0,giro=(0,0,0),f=None,n=24,k=12):
    """superelipsoide: e=1 bola, e=0.3 caixa bem redonda"""
    g=max(t); q=.72 if g>1.5 else .6 if g>.8 else .5 if g>.3 else .42
    n=max(6,round(n*q/2)*2); k=max(4,round(k*q))
    R=Euler(giro,'XYZ').to_matrix(); vs=[];fs=[]
    for i in range(k+1):
        a=-math.pi/2+math.pi*i/k
        for j in range(n):
            b=2*math.pi*j/n
            p=Vector((sg(math.cos(a),e)*sg(math.cos(b),e),sg(math.sin(a),e),sg(math.cos(a),e)*sg(math.sin(b),e)))
            if f: p=Vector(f(p))
            p=R@Vector((p.x*t[0]/2,p.y*t[1]/2,p.z*t[2]/2))+Vector(c); vs.append(p)
    for i in range(k):
        for j in range(n): fs.append((i*n+j,(i+1)*n+j,(i+1)*n+(j+1)%n,i*n+(j+1)%n))
    return malha(vs,fs,m)
def torno(m,c,perfil,giro=(0,0,0),n=28):
    n=18 if max(p[0] for p in perfil)>.3 else 12
    """gira o perfil (raio,altura) em volta de y"""
    R=Euler(giro,'XYZ').to_matrix(); vs=[];fs=[]; k=len(perfil)
    for r,h in perfil:
        for j in range(n):
            b=2*math.pi*j/n; vs.append(R@Vector((r*math.cos(b),h,r*math.sin(b)))+Vector(c))
    for i in range(k-1):
        for j in range(n): fs.append((i*n+j,(i+1)*n+j,(i+1)*n+(j+1)%n,i*n+(j+1)%n))
    return malha(vs,fs,m)
def rosca(m,c,R0,r,giro=(0,0,0),ach=1.0,n=28,k=12,arco=2*math.pi,ini=0):
    n=max(6,round(n*(.6 if R0>.3 else .45))); k=6 if r>.05 else 4
    R=Euler(giro,'XYZ').to_matrix(); vs=[];fs=[]; cheio=arco>6.28; N=n if cheio else n+1
    for i in range(N):
        a=ini+arco*i/n
        for j in range(k):
            b=2*math.pi*j/k; q=R0+r*math.cos(b); vs.append(R@Vector((q*math.cos(a),r*ach*math.sin(b),q*math.sin(a)))+Vector(c))
    for i in range(n):
        for j in range(k): fs.append((i*k+j,((i+1)%N)*k+j,((i+1)%N)*k+(j+1)%k,i*k+(j+1)%k))
    if not cheio:
        fs+= [tuple(range(k)),tuple(n*k+j for j in range(k))]
    return malha(vs,fs,m)
def cano(m,pts,r,k=8):
    vs=[];fs=[];P=[Vector(p) for p in pts]; n=len(P); rr=r if isinstance(r,(list,tuple)) else [r]*n
    for i,p in enumerate(P):
        d=(P[min(i+1,n-1)]-P[max(i-1,0)]).normalized(); u=d.cross(Vector((0,1,0.01))); u=(u if u.length>1e-3 else Vector((1,0,0))).normalized(); w=d.cross(u)
        for j in range(k):
            b=2*math.pi*j/k; vs.append(p+(u*math.cos(b)+w*math.sin(b))*rr[i])
    for i in range(n-1):
        for j in range(k): fs.append((i*k+j,(i+1)*k+j,(i+1)*k+(j+1)%k,i*k+(j+1)%k))
    fs+=[tuple(range(k)),tuple((n-1)*k+j for j in range(k))]
    o=malha(vs,fs,m)
    for q,x in((P[0],rr[0]),(P[-1],rr[-1])): blob(m,q,(2*x,)*3,n=12,k=8)
    return o
def olho(c,t,giro=(0,0,0),dx=0.0):
    c=Vector(c); blob('W',c,(t,t*1.15,t*.5),giro=giro)
    blob('E',c+Vector((dx,-t*.03,-t*.17)),(t*.58,t*.7,t*.26),giro=giro,n=16,k=10)
    blob('L',c+Vector((dx+t*.1,t*.14,-t*.285)),(t*.2,t*.22,t*.08),n=10,k=6)
def roda(c,r,l,frente=1):
    G=(0,0,math.pi/2)
    torno('E',c,[(r*.62,-l/2),(r*.86,-l/2),(r*.97,-l*.36),(r,-l*.15),(r,l*.15),(r*.97,l*.36),(r*.86,l/2),(r*.62,l/2)],G)
    for s in(-1,1):
        torno('C',Vector(c)+Vector((s*l*.5,0,0)),[(0.001,-s*.03),(r*.2,-s*.03),(r*.26,s*.01),(r*.34,s*.05),(r*.5,s*.0),(r*.64,-s*.04)],(0,0,-math.pi/2))
        for i in range(5):
            a=i*2*math.pi/5; blob('W',Vector(c)+Vector((s*l*.5,math.cos(a)*r*.47,math.sin(a)*r*.47)),(.06,r*.17,r*.17),n=10,k=6)
def fecha(nome):
    bpy.ops.object.select_all(action='DESELECT')
    for o in partes: o.select_set(True)
    bpy.context.view_layer.objects.active=partes[0]; bpy.ops.object.join(); o=bpy.context.object; o.name=nome
    me=o.data
    a=me.color_attributes.new('AO','BYTE_COLOR','CORNER'); me.color_attributes.active_color=a; me.color_attributes.render_color_index=0
    sc=bpy.context.scene; sc.render.engine='CYCLES'; sc.cycles.samples=24; sc.render.bake.target='VERTEX_COLORS'
    sc.world=sc.world or bpy.data.worlds.new('w'); sc.world.light_settings.distance=.7
    for m in me.materials: m.use_nodes=True
    bpy.ops.object.bake(type='AO')
    bpy.ops.export_scene.gltf(filepath=f'{S}/{nome}.glb',export_format='GLB',use_selection=True,export_yup=True,export_vertex_color='ACTIVE',export_all_vertex_colors=False)
    print('FEITO',nome,sum(len(p.vertices)-2 for p in me.polygons),'triangulos')
    bpy.data.objects.remove(o); partes.clear()
bpy.ops.wm.read_factory_settings(use_empty=True)

# ---- carro: corpo gordinho, capô baixo, cabine de vidro, aerofólio macio
def corpo(p):
    x,y,z=p; w=1-.16*max(0,-z)**2-.08*max(0,z)**3
    if y>0: y*=(.62+.38*min(1,max(0,(z+1.0)*1.0)))
    return (x*w,y,z)
blob('A',(0,-.08,0),(1.86,.92,3.9),.42,f=corpo,n=36,k=18)
blob('E',(0,-.42,0),(1.7,.3,3.6),.4,n=20,k=8)
def cab(p): x,y,z=p; q=1-.24*max(0,y); return (x*q,y,z*q+ .06*max(0,y))
blob('G',(0,.5,.28),(1.42,.95,1.95),.5,f=cab,n=28,k=14)
blob('A',(0,.9,.34),(1.16,.24,1.42),.55,n=28,k=10)
for s in(-1,1):
    cano('A',[(s*.69,.32,-.58),(s*.62,.62,-.42),(s*.52,.88,-.2)],.055,8); cano('A',[(s*.69,.32,1.16),(s*.62,.62,1.03),(s*.52,.88,.86)],.07,8)
    for z in(-1.2,1.2):
        rosca('A',(s*.84,-.36,z),.5,.14,(0,0,math.pi/2),1.5,n=18,arco=math.pi*1.1,ini=-math.pi*.55)
        rosca('B',(s*.98,-.36,z),.5,.055,(0,0,math.pi/2),1.0,n=18,arco=math.pi*1.1,ini=-math.pi*.55)
    olho((s*.34,.56,-.66),.5,(-.35,0,0),-s*.03)
    blob('x_ffe27a',(s*.6,.02,-1.72),(.36,.3,.26),n=16); rosca('W',(s*.6,.02,-1.74),.17,.045,(math.pi/2,0,0))
    rosca('E',(s*.58,.1,1.84),.17,.06,(math.pi/2,0,0)); blob('R',(s*.58,.1,1.86),(.32,.32,.2),n=16)
    cano('B',[(s*.6,.3,1.5),(s*.62,.52,1.6),(s*.62,.74,1.72)],.06,8)
    torno('W',(s*.35,-.3,1.9),[(.07,0),(.13,.0),(.13,.16),(.08,.16),(.06,.05)],(math.pi/2,0,0))
    blob('B',(s*.9,.3,-.38),(.26,.18,.14))
blob('C',(0,.8,1.74),(1.95,.15,.52),.5,(-.12,0,0),n=28,k=8)
for s in(-1,1): blob('B',(s*.96,.84,1.74),(.13,.38,.56),.5,n=16,k=8)
blob('W',(0,-.3,-1.86),(1.5,.26,.3),.6,n=24,k=10); blob('W',(0,-.3,1.84),(1.6,.28,.28),.6,n=24,k=10)
blob('E',(0,-.06,-1.9),(.6,.16,.12),.7)
torno('E',(0,.1,1.9),[(.2,0),(.25,.06),(.27,.2),(.21,.22),(.17,.1),(.001,.06)],(math.pi/2,0,0))
blob('C',(0,.235,-1.2),(.42,.1,1.2),.6,(.13,0,0),n=20,k=8)
fecha('carro')
roda((0,0,0),.42,.38); fecha('carro_roda')

# ---- moto
def tanque(p): x,y,z=p; return (x*(1-.35*max(0,z)),y*(1-.3*max(0,z)),z)
blob('A',(0,.3,-.28),(.78,.72,1.35),.8,f=tanque,n=28,k=14); blob('E',(0,-.18,.02),(.58,.58,.95),.6)
blob('B',(0,.53,.62),(.52,.24,1.05),.6,(.08,0,0),n=22,k=10); blob('A',(0,.34,.95),(.56,.4,1.15),.7,(-.12,0,0),n=24,k=12)
blob('C',(0,.66,1.38),(.95,.11,.36),.55,(-.15,0,0),n=22,k=8); blob('C',(0,.36,-.3),(.8,.14,.9),.7,n=20,k=8)
blob('C',(0,.3,-1.2),(.36,.13,.95),.7,(.12,0,0),n=18,k=8); blob('C',(0,.33,1.12),(.38,.14,.8),.7,(-.2,0,0),n=18,k=8)
blob('A',(0,.5,-.86),(.66,.5,.42),.7,n=22,k=12)
rosca('E',(0,.37,1.5),.11,.045,(math.pi/2,0,0)); blob('R',(0,.37,1.5),(.24,.24,.16),n=14)
for s in(-1,1):
    cano('E',[(s*.2,.6,-.82),(s*.22,.2,-.98),(s*.22,-.3,-1.15)],[.07,.07,.06],8); blob('W',(s*.24,-.3,-1.15),(.12,.2,.2),n=10)
    cano('B',[(s*.17,-.1,.25),(s*.22,-.28,.7),(s*.22,-.3,1.1)],.07,8); blob('W',(s*.24,-.3,1.1),(.12,.2,.2),n=10)
    cano('E',[(s*.1,.72,-.8),(s*.38,.8,-.74),(s*.62,.76,-.62)],.05,8); blob('C',(s*.66,.755,-.6),(.3,.17,.17),.8,(0,-s*.35,0),n=12,k=8)
    cano('W',[(s*.3,-.22,.05),(s*.36,-.2,.6),(s*.36,-.12,1.25)],[.09,.11,.14],8); blob('E',(s*.36,-.11,1.37),(.2,.2,.12),n=12,k=6)
    olho((s*.2,.58,-1.02),.38,(0,-s*.1,0),-s*.02); blob('x_ffe27a',(s*.16,.3,-1.08),(.18,.16,.1),n=10,k=6)
fecha('moto')
def rodona(r,l):
    roda((0,0,0),r,l)
rodona(.5,.32); fecha('moto_roda')

# ---- drone
blob('A',(0,.05,0),(.98,.62,1.3),.85,n=30,k=16); blob('G',(0,.22,-.1),(.66,.42,.82),.9); rosca('C',(0,.14,-.1),.36,.05,(0,0,0),1,n=28)
blob('B',(0,-.18,.0),(.8,.3,1.05),.7,n=22,k=10)
for s in(-1,1):
    olho((s*.2,.1,-.58),.32,(0,0,0),-s*.015)
    rosca('E',(s*.24,.08,.6),.09,.035,(math.pi/2,0,0)); blob('R',(s*.24,.08,.6),(.18,.18,.14),n=12)
    cano('E',[(s*.36,-.42,-.42),(s*.36,-.45,0),(s*.36,-.42,.42)],.05,8); cano('B',[(s*.28,-.22,-.15),(s*.36,-.44,-.18)],.04,8); cano('B',[(s*.28,-.22,.15),(s*.36,-.44,.18)],.04,8)
    for f in(-1,1):
        p=Vector((.78*s,.1,.68*f)); cano('B',[p*.35,p*.7+Vector((0,.03,0)),p],[.12,.09,.08],8)
        torno('E',p,[(.001,-.1),(.13,-.1),(.15,-.05),(.14,.1),(.07,.16),(.001,.16)])
        rosca('C',p+Vector((0,.12,0)),.5,.045,n=30,k=6)
        for g in range(3):
            a=g*2.094+.5; cano('E',[p+Vector((math.cos(a)*.1,.05,math.sin(a)*.1)),p+Vector((math.cos(a)*.48,.12,math.sin(a)*.48))],.018,6)
fecha('drone')
for g in range(3):
    a=g*2.094; blob('W',(math.cos(a)*.23,0,math.sin(a)*.23),(.44,.035,.13),.8,(0,-a,.0),n=12,k=6)
blob('A',(0,.015,0),(.15,.13,.15),n=12,k=8)
fecha('drone_helice')

# ---- trânsito: A lataria, B detalhe, C faróis; centro embaixo, no chão
def rodas(x,zs,r=.38,l=.3):
    for z in zs:
        for s in(-1,1):
            G=(0,0,math.pi/2); torno('E',(s*x,r,z),[(r*.55,-l/2),(r*.88,-l/2),(r,-l*.25),(r,l*.25),(r*.88,l/2),(r*.55,l/2)],G)
            torno('W',(s*(x+l*.5),r,z),[(.001,-s*.02),(r*.3,-s*.02),(r*.6,s*.02),(r*.64,s*.06)],(0,0,-math.pi/2))
def lanternas(x,y,zf,zt):
    for s in(-1,1): blob('C',(s*x,y,zf),(.36,.28,.16),n=14,k=8); blob('R',(s*x,y,zt),(.34,.22,.14),.8,n=14,k=8)
def parachoque(l,y,zf,zt):
    for z in(zf,zt): blob('W',(0,y,z),(l,.22,.24),.6,n=20,k=8)
def teto(p): x,y,z=p; q=1-.2*max(0,y); return (x*q,y,z*q)
blob('A',(0,.72,0),(1.8,.72,4.2),.42,n=30,k=14); blob('E',(0,.42,0),(1.6,.3,3.8),.4,n=18,k=6)
blob('G',(0,1.16,.2),(1.5,.82,2.2),.5,f=teto,n=26,k=12); blob('A',(0,1.5,.24),(1.24,.18,1.7),.55,n=24,k=8)
for s in(-1,1): cano('A',[(s*.72,1.0,.2),(s*.56,1.5,.22)],.06,8); blob('B',(s*.93,1.02,-.55),(.2,.15,.12),n=10,k=6)
blob('B',(0,1.66,.24),(.6,.2,.3),.5,n=16,k=8); lanternas(.62,.8,-2.06,2.06); parachoque(1.6,.5,-2.08,2.08); rodas(.8,(-1.3,1.3)); fecha('sedan')
blob('A',(0,1.2,.1),(1.9,1.7,4.3),.36,n=32,k=16); blob('E',(0,.42,.1),(1.7,.3,4.0),.4,n=18,k=6)
blob('G',(0,1.5,-1.92),(1.5,.62,.4),.5,(-.12,0,0),n=22,k=10); blob('B',(0,1.0,.1),(1.94,.24,4.34),.36,n=32,k=6)
for s in(-1,1):
    for z in(-1.1,.1,1.3): blob('G',(s*.93,1.55,z),(.12,.52,.86),.5,n=18,k=8)
    blob('B',(s*1.0,1.25,-1.7),(.2,.26,.14),n=10,k=6)
blob('G',(0,1.55,2.22),(1.3,.52,.12),.5,n=18,k=8); lanternas(.66,.82,-2.05,2.24); parachoque(1.7,.5,-2.08,2.26); rodas(.84,(-1.3,1.45)); fecha('van')
blob('A',(0,.84,-.1),(1.85,.7,4.3),.42,n=30,k=14); blob('E',(0,.5,-.1),(1.6,.3,3.9),.4,n=18,k=6)
blob('G',(0,1.4,-.45),(1.55,.86,1.5),.5,f=teto,n=26,k=12); blob('A',(0,1.76,-.43),(1.3,.18,1.15),.55,n=22,k=8)
for s in(-1,1): blob('A',(s*.82,1.2,1.15),(.2,.34,1.8),.5,n=16,k=8); blob('B',(s*.95,1.25,-1.05),(.2,.17,.12),n=10,k=6); cano('A',[(s*.74,1.2,-.4),(s*.6,1.74,-.42)],.06,8)
blob('A',(0,1.2,2.0),(1.7,.34,.18),.5,n=18,k=8); blob('B',(0,1.18,1.1),(1.4,.1,1.6),.4,n=18,k=6)
for x,z in((-.35,.75),(.3,.95),(-.1,1.5)): blob('C',(x,1.42,z),(.6,.56,.6),n=14,k=9)
lanternas(.64,.92,-2.2,2.0); parachoque(1.7,.58,-2.22,2.04); rodas(.84,(-1.35,1.25),.44,.34); fecha('picape')

# ---- bichos
def bicho(nome,cor,clara,extra,pes=True,olhos=True):
    def pera(p): x,y,z=p; q=1-.2*y; return(x*q,y,z*q)
    blob(cor,(0,.62,.12),(1.15,1.25,1.05),f=pera,n=28,k=16); blob(clara,(0,.58,-.16),(.78,.92,.62))
    def cara(p): x,y,z=p; q=1+.1*max(0,-y); return(x*q,y,z)
    blob(cor,(0,1.62,-.08),(1.5,1.24,1.2),.9,f=cara,n=32,k=18)
    for s in(-1,1):
        if olhos: olho((s*.33,1.68,-.63),.36,(0,-s*.2,0),-s*.015)
        blob('x_ff8fa3',(s*.53,1.4,-.56),(.24,.15,.1),giro=(0,-s*.5,0),n=14,k=8)
        if not pes: continue
        cano(cor,[(s*.46,.92,-.1),(s*.56,.66,-.3),(s*.4,.5,-.52)],[.16,.15,.15]); blob(clara,(s*.4,.5,-.55),(.3,.27,.26))
        blob(cor,(s*.4,.17,-.34),(.46,.34,.72)); blob(clara,(s*.4,.2,-.68),(.32,.28,.16))
        for d in(-.09,0,.09): blob('x_ff8fa3',(s*.4+d,.24+(.05 if d==0 else 0),-.755),(.07,.07,.04),n=8,k=6)
    if nome in('gato','cachorro'): blob(clara,(0,1.38,-.62),(.56,.38,.36))
    extra(cor,clara)
def boca(y,z):
    for s in(-1,1): rosca('E',(s*.085,y,z),.085,.022,(math.pi/2,0,0),n=10,k=6,arco=math.pi,ini=0)
def gato(c,l):
    for s in(-1,1):
        torno(c,(s*.48,2.0,-.02),[(.3,0),(.27,.12),(.17,.34),(.06,.5),(.001,.52)],(0,0,-s*.28),n=20); torno('x_ff8fa3',(s*.47,2.03,-.1),[(.19,0),(.17,.1),(.1,.27),(.03,.38),(.001,.39)],(-.05,0,-s*.28),n=16)
        for d in(-.06,.06): cano('W',[(s*.3,1.4+d*.3,-.74),(s*.72,1.42+d*2,-.68)],.014,6)
    blob('x_ff6f8a',(0,1.48,-.81),(.15,.1,.09)); boca(1.39,-.82)
    cano(c,[(.2,.3,.6),(.55,.35,.85),(.8,.7,.9),(.75,1.1,.85),(.9,1.35,.8)],[.13,.13,.13,.13,.12]); blob(l,(.9,1.38,.8),(.28,.32,.28))
    for z,w in((-.45,.5),(-.25,.72)): blob('x_e0762a',(0,2.2-(0.05 if z<-.3 else 0),z),(.09,.06,.3),n=10,k=6)
bicho('gato','x_ff9a3d','x_fff0d8',gato); fecha('gato')
def cao(c,l):
    for s in(-1,1): blob('x_8a5a34',(s*.76,1.56,-.02),(.3,.98,.52),.9,(0,0,s*.2))
    blob('E',(0,1.5,-.83),(.25,.18,.15)); blob('L',(.04,1.55,-.9),(.07,.04,.03),n=8,k=6); boca(1.37,-.83); blob('x_ff6f8a',(0,1.24,-.74),(.2,.26,.1))
    cano(c,[(0,.35,.6),(0,.6,.82),(0,.95,.85)],[.14,.12,.07]); rosca('R',(0,1.1,0),.42,.075,n=24); blob('C',(0,1.0,-.46),(.18,.2,.09))
    blob('x_8a5a34',(.36,1.76,-.55),(.5,.56,.28))
bicho('cachorro','x_d89a58','x_fff0d8',cao); fecha('cachorro')

def vaca(c,l):
    for s in(-1,1):
        cano('x_ffe0a8',[(s*.42,2.1,0),(s*.6,2.3,0),(s*.58,2.5,0)],[.11,.09,.05],8); blob(c,(s*.86,1.9,0),(.52,.26,.16),.9,(0,0,-s*.25)); blob('x_ff9fc0',(s*.88,1.9,-.06),(.34,.15,.1),.9,(0,0,-s*.25))
        blob('E',(s*.13,1.42,-.88),(.1,.13,.06),n=10,k=6)
    blob('x_ff9fc0',(0,1.36,-.64),(.86,.56,.5),.85); rosca('E',(0,1.29,-.88),.15,.02,(math.pi/2,0,0),n=14,arco=math.pi,ini=0)
    blob('E',(.36,1.76,-.5),(.52,.58,.36)); blob('E',(-.45,.85,.25),(.52,.6,.62)); blob('E',(.42,.5,.42),(.42,.46,.5)); blob('E',(-.45,2.0,.2),(.5,.4,.5))
    rosca('R',(0,1.1,0),.42,.07,n=24); blob('C',(0,.97,-.47),(.24,.26,.18))
    cano(c,[(0,.35,.6),(.25,.6,.85),(.4,.95,.9)],[.07,.06,.05],8); blob('E',(.42,1.02,.9),(.2,.26,.2))
bicho('vaca','x_fffaf0','x_ffe6ee',vaca); fecha('vaca')
def porco(c,l):
    for s in(-1,1):
        torno(c,(s*.46,2.02,-.08),[(.26,0),(.24,.1),(.15,.26),(.04,.36),(.001,.37)],(-.35,0,-s*.35),n=16); blob('x_c9557c',(s*.1,1.44,-.93),(.1,.15,.06),n=10,k=6)
    torno('x_ff7fa8',(0,1.42,-.66),[(.27,0),(.28,.06),(.28,.2),(.24,.25),(.001,.25)],(-math.pi/2,0,0)); rosca('E',(0,1.17,-.74),.14,.022,(math.pi/2,0,0),n=12,arco=math.pi,ini=0)
    cano(c,[(0,.5,.62),(.12,.62,.74),(0,.72,.8),(-.1,.62,.86),(0,.52,.92)],.05,8)
bicho('porco','x_ff9fc0','x_ffc4d8',porco); fecha('porco')
def pato(c,l):
    blob('x_ff8a1f',(0,1.46,-.8),(.66,.2,.56),.8,(.1,0,0),n=18); blob('x_f0700f',(0,1.33,-.74),(.5,.14,.42),.8,n=16)
    for s in(-1,1): blob(c,(s*.62,.72,.1),(.24,.72,.72),.9,(.25,0,s*.3)); blob('x_ff8a1f',(s*.34,.12,-.5),(.46,.2,.66),.8)
    for x,y,z in((0,2.3,-.02),(.12,2.24,.12),(-.12,2.24,.12)): blob(c,(x,y,z),(.18,.42,.18),giro=(.4,0,-x*3))
    blob(c,(0,.55,.72),(.5,.36,.5),giro=(-.5,0,0))
bicho('pato','x_ffdc3c','x_fff0a0',pato,pes=False); fecha('pato')
def sapo(c,l):
    for s in(-1,1):
        blob(c,(s*.4,2.16,-.18),(.62,.6,.56)); olho((s*.4,2.2,-.42),.42,(0,-s*.1,0),-s*.02); blob(c,(s*.58,.34,.2),(.56,.6,.8)); blob('x_2aa84a',(s*.36,1.95,.3),(.24,.16,.22))
    rosca('x_1f7a38',(0,1.62,-.44),.46,.03,(math.pi/2-.25,0,0),n=20,arco=math.pi*.8,ini=math.pi*.1); blob('x_ff6f8a',(0,1.17,-.7),(.26,.14,.1))
bicho('sapo','x_4fd368','x_d6f7a8',sapo,olhos=False); fecha('sapo')

# ---- boneco
# A cabelo, B camisa, C pele
P='C'; J='x_3f6fd8'; blob('B',(0,.95,0),(.86,.86,.66),.8); blob(J,(0,.58,0),(.74,.42,.6),.7)
for s in(-1,1):
    cano(J,[(s*.19,.5,0),(s*.2,.22,0)],[.16,.14]); blob('W',(s*.21,.09,-.07),(.32,.22,.5),.8)
    cano(J,[(s*.2,.66,-.3),(s*.22,1.0,-.33),(s*.22,1.24,-.18)],.05,8); blob('W',(s*.21,.9,-.345),(.1,.1,.05),n=10,k=6)
    olho((s*.24,1.84,-.5),.28,(0,-s*.18,0),-s*.01); blob('x_ff8f8f',(s*.38,1.64,-.45),(.2,.13,.08),giro=(0,-s*.6,0),n=12,k=8); blob(P,(s*.6,1.76,0),(.2,.26,.18))
cano('B',[(-.38,1.18,0),(-.58,.95,0),(-.6,.72,-.04)],[.12,.11,.1]); blob(P,(-.6,.6,-.05),(.25,.27,.25))
blob(P,(0,1.78,0),(1.16,1.08,1.04),.9,n=32,k=18); blob('x_ff9f78',(0,1.72,-.55),(.14,.12,.1))
rosca('x_b5483a',(0,1.6,-.5),.13,.026,(math.pi/2,0,0),n=12,k=6,arco=math.pi*.8,ini=math.pi*.1)
blob('A',(0,2.0,.08),(1.24,.86,1.08),.9,n=32)
for x,y,z,t in((-.3,2.14,-.42,.46),(.05,2.2,-.47,.5),(.36,2.12,-.4,.4),(.05,2.46,-.05,.4)): blob('A',(x,y,z),(t,t*.66,t*.7))
fecha('boneco')
cano('B',[(0,0,0),(.02,.3,0),(0,.58,0)],[.13,.12,.11]); blob(P,(0,.74,0),(.29,.31,.27)); blob(P,(-.13,.74,-.03),(.12,.2,.12))
fecha('boneco_braco')

# ---- árvore (altura 1) e nuvem (largura ~2)
cano('x_9a6238',[(0,0,0),(.015,.2,0),(0,.45,0)],[.055,.04,.035],10)
for x,y,z,t,c in((0,.62,0,.5,'A'),(.17,.52,.06,.34,'A'),(-.17,.54,-.04,.36,'A'),(.02,.53,.18,.33,'A'),(0,.53,-.19,.33,'A'),(.03,.84,0,.34,'A')): blob(c,(x,y,z),(t,t*.9,t),n=14,k=9)
fecha('arvore')
for x,y,t in((0,.12,.95),(.55,0,.66),(-.55,.02,.7),(.95,-.06,.42),(-.95,-.05,.44),(.25,.28,.6)): blob('W',(x,y,0),(t,t*.8,t*.8),n=18,k=12)
fecha('nuvem')
