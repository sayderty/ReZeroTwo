"""Build the articulated cast library with Blender 4.3+ in background mode.
blender --background --factory-startup --python tools/wardrobe.py
Coordinates in control cages are in metres, Y up, facing -Z.
"""
import bpy
import bmesh
from math import sin,cos,pi,tau
from mathutils import Vector
from pathlib import Path
from collections import defaultdict

bpy.ops.object.select_all(action="SELECT")
bpy.ops.object.delete(use_global=False)
parts=defaultdict(lambda:[[],[]])
def cage(group,mat,rings):
    verts,faces=parts[group+'__'+mat]
    first=len(verts)
    n=len(rings[0])
    for ring in rings:
        assert len(ring)==n
        verts.extend((x,-z,y) for x,y,z in ring)
    faces.append(list(range(first,first+n))[::-1])
    for j in range(len(rings)-1):
        a=first+j*n
        for i in range(n):
            x=a+i; y=a+(i+1)%n
            faces.append((x,y,y+n,x+n))
    faces.append(list(range(len(verts)-n,len(verts))))

def loft(group,mat,rows,n=12,fold=0):
    sections=[]
    for row in rows:
        y,w,d,z,x=(*row,0,0)[:5]
        ring=[]
        for i in range(n):
            a=tau*i/n
            f=1+fold*cos(7*a+.7*y)
            ring.append((x+w*cos(a)*f,y,z+d*sin(a)*f))
        sections.append(ring)
    cage(group,mat,sections)

def thread(group,mat,points,r,n=7):
    points=list(map(Vector,points))
    path=[]
    ref=Vector((0,0,1))
    for j,p in enumerate(points):
        tangent=(points[min(j+1,len(points)-1)]-points[max(0,j-1)]).normalized()
        if abs(tangent.dot(ref))>.966:
            ref=Vector((1,0,0))
        a=tangent.cross(ref).normalized()
        ref=a.cross(tangent).normalized()
        rad=r[j] if type(r) in (list,tuple) else r
        path.append([p+rad*(a*cos(tau*i/n)+ref*sin(tau*i/n)) for i in range(n)])
    cage(group,mat,path)

def pearl(g,m,c,s):
    x,y,z=c; w,h,d=s
    loft(g,m,[(y+h*sin(a),w*cos(a),d*cos(a),z,x) for a in [-1.37,-.92,-.32,.32,.92,1.37]],10)

def ring(g,m,p,rx,rz,r):
    x,y,z=p
    thread(g,m,[(x+rx*cos(tau*i/28),y,z+rz*sin(tau*i/28)) for i in range(29)],r)

# Longitudinal tailoring. Avoid a hard edge at the hip or a hinge at the collar.
for body,cloth in [('runner','track'),('scout','teal'),('warden','pearl'),('keeper','obsidian')]:
    g=body+'Chest'
    loft(g,cloth,[(-.365,.143,.112),(-.325,.236,.153),(-.24,.232,.157),(-.182,.215,.143),(-.108,.189,.137),(.014,.213,.148),(.104,.244,.157),(.179,.259,.157),(.222,.248,.14),(.261,.162,.109),(.279,.085,.084)],18,.028)
    loft(g,'skin',[(.23,.091,.092),(.34,.083,.086),(.41,.084,.085)])
    if body=='runner':
        loft(g,'track',[(.209,.151,.117),(.299,.146,.114),(.309,.133,.107)])
        ring(g,'flint',(0,.30,0),.142,.111,.008)
        thread(g,'flint',[(0,.3,-.118),(0,.2,-.146),(0,.12,-.16),(0,-.085,-.146),(0,-.175,-.153),(0,-.298,-.163)],.008)
        for side in (-1,1):
            for h,col,w in [(0,'pearl',.025),(-.036,'flint',.013)]:
                thread(g,col,[(side*x,y+h,z) for x,y,z in [(.246,.185,-.04),(.191,.148,-.105),(.131,.102,-.139),(.082,.069,-.154),(.016,.017,-.155)]],w)
            thread(g,'flint',[(side*.18,-.21,-.105),(side*.164,-.145,-.101),(side*.108,-.106,-.119)],.009)
        ring(g,'flint',(0,-.297,0),.235,.163,.012)
    else:
        loft(g,'tar',[(-.21,.242,.16),(-.16,.241,.16),(-.126,.223,.155)])
        pearl(g,'gold',(0,-.171,-.162),(.059,.035,.017))
        thread(g,'gold',[(-.186,.205,-.1),(-.113,.113,-.155),(0,.053,-.173),(.103,.111,-.158),(.188,.207,-.099)],.009)
        pearl(g,'signal',(0,.071,-.178),(.023,.039,.014))
        if body=='scout':
            # Quilted hood on the shoulders, double row of toggles, ochre satchel.
            pearl(g,'moss',(0,.151,.157),(.224,.211,.119))
            ring(g,'teal',(0,.234,0),.236,.165,.053)
            for s in (-1,1):
                thread(g,'rope',[(s*.066,.248,-.189),(s*.058,.147,-.17),(s*.085,.054,-.179)],.007)
                for j in range(3): pearl(g,'gold',(s*.057,.04-.055*j,-.153),(.011,.013,.012))
            thread(g,'umber',[(-.186,.239,-.098),(-.09,.135,-.166),(.071,-.002,-.16),(.195,-.16,-.098)],.021)
            pearl(g,'copper',(.206,-.214,-.089),(.087,.117,.068))
        if body=='warden':
            loft(g,'pearl',[(-.84,.411,.321,.032),(-.82,.419,.334,.032),(-.63,.357,.255,.036),(-.44,.318,.223,.011),(-.25,.25,.191),(-.178,.205,.152)],32,.091)
            loft(g,'violet',[(-.807,.424,.335,.031),(-.773,.423,.33,.033),(-.741,.407,.323,.032)],32,.086)
            for s in (-1,1):
                thread(g,'violet',[(s*.082,-.203,-.166),(s*.106,-.482,-.222),(s*.177,-.805,-.29)],.019)
                pearl(g,'violet',(s*.207,.19,0),(.106,.092,.146))
                pearl(g,'gold',(s*.207,.209,-.118),(.048,.021,.033))
        if body=='keeper':
            for j in range(4):
                thread(g,'iron',[(-.19,.175-j*.053,-.087),(0,.138-j*.051,-.18),(.19,.175-j*.053,-.087)],.012)
            ring(g,'violet',(0,.233,0),.248,.166,.049)

# Pleated mantle with a heavy hem and a recessed cowl.
for name,mat in [('warden','iris'),('keeper','violet')]:
    g=name+'Cape'
    rows=[]
    for t in (0,.025,.13,.32,.61,.92,.975,1.):
        ringpoints=[]
        for j in range(40):
            a=tau*j/40
            x=(.285+.18*t)*cos(a)
            y=-t*(1.12 if name=='keeper' else .986)+.036*cos(6*a)*t
            z=.046+.198*t+.05*sin(a)+.045*sin(11*cos(a)+t)+.108*(1-abs(cos(a)))
            ringpoints.append((x,y,z))
        rows.append(ringpoints)
    cage(g,mat,rows)
    thread(g,'gold',rows[-1][:21],.011)
    pearl(g,mat,(0,-.008,.101),(.234,.187,.134))
    ring(g,mat,(0,.074,.076),.194,.118,.053)
    pearl(g,'obsidian',(0,.078,.073),(.144,.102,.107))

# IK attachment points match figure.gd. Each sleeve has puckering, a cuff and piping.
for name,mat in [('runner','track'),('keeper','obsidian'),('warden','iris'),('scout','moss')]:
    for s,side in [(-1,'L'),(1,'R')]:
        g=name+'Arm'+side
        loft(g,mat,[(.077,.026,.032),(.054,.075,.084),(.01,.088,.092),(-.052,.086,.091),(-.14,.072,.077),(-.24,.067,.067),(-.272,.077,.071),(-.318,.067,.069),(-.353,.043,.044)],16,.037)
        f=name+'Sleeve'+side
        loft(f,mat,[(.042,.042,.044),(.014,.07,.07),(-.044,.072,.072),(-.086,.072,.07),(-.205,.054,.058),(-.207,.065,.066),(-.242,.051,.056),(-.26,.063,.065),(-.298,.045,.05)],16,.042)
        cuff='flint' if name=='runner' else 'tar'
        loft(f,cuff,[(-.268,.056,.055),(-.286,.052,.054),(-.316,.049,.048),(-.325,.044,.045)])
        if name=='runner':
            for z,c,w in [(0,'flint',.017),(-.032,'pearl',.009)]:
                thread(g,c,[(s*x,y,z) for x,y in [(.033,.06),(.084,.019),(.086,-.072),(.071,-.165),(.067,-.218),(.07,-.32)]],w)
                thread(f,c,[(s*x,y,z) for x,y in [(.056,.013),(.069,-.044),(.072,-.081),(.059,-.153),(.052,-.212),(.057,-.262)]],w)
            for y in [-.288,-.306]: ring(f,'pearl',(0,y,0),.051,.051,.0036)
        g=name+'Thigh'+side
        f=name+'Shin'+side
        trouser='track' if name=='runner' else 'obsidian'
        loft(g,trouser,[(.07,.064,.071),(.024,.116,.118),(-.104,.108,.122),(-.21,.095,.106),(-.345,.077,.086),(-.398,.09,.085),(-.48,.064,.065)],16,.019)
        loft(f,trouser,[(.052,.068,.071),(-.008,.086,.085),(-.097,.087,.09,.017),(-.147,.083,.092,.021),(-.32,.056,.062),(-.378,.071,.061),(-.438,.055,.051)],16,.023)
        if name=='runner':
            thread(g,'flint',[(s*x,y,0) for x,y in [(.109,.015),(.11,-.082),(.093,-.206),(.08,-.32),(.086,-.41)]],.014)
            thread(f,'flint',[(s*x,y,0) for x,y in [(.081,.01),(.091,-.15),(.064,-.29),(.059,-.416)]],.013)
            ring(f,'pearl',(0,-.394,0),.064,.062,.007)

# Separate palms, phalanges, knuckles and nails. One relaxed pose and one grip.
for s,side in [(-1,'L'),(1,'R')]:
    for grip in (False,True):
        g=('grip' if grip else 'hand')+side
        loft(g,'skin',[(.024,.033,.039),(-.012,.03,.044),(-.046,.027,.059),(-.087,.025,.054),(-.102,.021,.047)],12)
        for j in range(4):
            z=-.047+.026*j; l=[.081,.089,.084,.067][j]
            curl=.053 if grip else .017
            tip=(-s*curl,-.091-l*(.61 if grip else 1),z+.003*j)
            thread(g,'skin',[(0,-.074,z),(.004*s,-.098,z),(s*.002,-.09-l*.43,z),(-s*curl*.46,-.09-l*.77,z),tip],[.014,.014,.013,.012,.01])
            pearl(g,'skin',(.014*s,-.084,z),(.013,.018,.014))
            pearl(g,'nail',(tip[0]+s*.005,tip[1]+.005,tip[2]),(.006,.009,.007))
        thread(g,'skin',[(0,-.024,-.028),(-s*.024,-.045,-.061),(-s*.043,-.063,-.075),(-s*.066,-.097,-.058)],[.022,.023,.019,.012])
    g='shoe'+side
    loft(g,'pearl',[(-.123,.067,.129,-.059),(-.119,.08,.157,-.059),(-.09,.081,.167,-.06),(-.081,.078,.152,-.065)],16)
    loft(g,'track',[(-.092,.078,.16,-.062),(-.067,.079,.161,-.059),(-.036,.078,.148,-.055),(-.02,.067,.098,-.009),(.04,.071,.084,.006),(.057,.066,.074,.013)],18)
    thread(g,'flint',[(s*.055,-.002,.048),(s*.077,-.033,-.027),(s*.072,-.084,-.127),(s*.061,-.074,-.173)],.014)
    for j in range(5):
        h=.026-j*.014; z=-.068-j*.018
        thread(g,'pearl',[(-.043,h-.012,z),(0,h+.003,z-.009),(.043,h-.012,z)],.005)
    # Decorative twin crescent daggers on the masked keeper.
    g='crescent'+side
    pearl(g,'gold',(0,-.086,-.078),(.028,.073,.026))
    thread(g,'obsidian',[(0,-.086,.072),(0,-.086,-.092)],.02)
    thread(g,'silver',[(0,-.063,-.098),(0,-.076,-.155),(0,-.093,-.239),(s*.012,-.063,-.316),(s*.026,-.012,-.373)],[.033,.044,.035,.02,.002],6)
    thread(g,'iris',[(s*.015,-.088,-.109),(s*.032,-.073,-.16),(s*.025,-.091,-.229),(s*.02,-.067,-.297)],.005)

# Facial planes, ears, lids, irises. The two couriers have different hair silhouettes.
for name in ['scout','warden']:
    g=name+'Head'
    loft(g,'skin',[(-.158,.048,.065,-.047),(-.13,.086,.099,-.033),(-.064,.122,.128,-.012),(.011,.142,.149),(.113,.147,.147,.008),(.165,.094,.108,.012),(.181,.041,.067,.014)],18)
    loft(g,'skin',[(-.054,.02,.014,-.141),(-.044,.021,.026,-.148),(.013,.01,.012,-.145)],10)
    for s in (-1,1):
        pearl(g,'skin',(s*.137,-.017,.006),(.025,.05,.024))
        pearl(g,'pearl',(s*.055,.002,-.137),(.041,.02,.009))
        pearl(g,'ruby' if name=='scout' else 'sea',(s*.054,.002,-.145),(.015,.017,.007))
        pearl(g,'eye',(s*.054,.002,-.151),(.006,.012,.004))
        pearl(g,'pearl',(s*.051,.008,-.154),(.004,.004,.003))
        thread(g,'tar',[(s*.018,.006,-.144),(s*.053,.026,-.148),(s*.096,.013,-.118)],.005)
        thread(g,'tar',[(s*.023,.036,-.148),(s*.059,.049,-.139),(s*.099,.044,-.111)],.008)
        pearl(g,'gold',(s*.147,-.058,.002),(.012,.025,.013))
    pearl(g,'tar',(0,-.091,-.134),(.048,.011,.008))
    if name=='scout':
        # Asymmetric flax crest over dark cropped sides, copper temple plate.
        pearl(g,'copper',(0,.071,.028),(.166,.144,.16))
        pearl(g,'copper',(0,.003,.091),(.153,.109,.081))
        for j in range(9):
            x=-.09+j*.024
            thread(g,'flax' if j%3 else 'honey',[(x,.119,.13),(x-.05,.246,.05),(x-.051,.205,-.105),(x+.043,.134,-.16),(x+.054,.062+.022*cos(j),-.15)],[.039,.044,.036,.027,.002])
        for s in (-1,1):
            loft(g,'pearl',[(-.114,.002,.001,-.141,s*.029),(-.089,.009,.005,-.142,s*.031)],8)
        thread(g,'gold',[(-.15,.053,.077),(-.17,.102,-.007),(-.137,.087,-.103)],.011)
        pearl(g,'signal',(-.136,.09,-.107),(.021,.017,.017))
    else:
        pearl(g,'silverhair',(0,.103,.028),(.168,.126,.163))
        for j in range(13):
            a=pi*j/12.
            x=.142*cos(a)
            thread(g,'silverhair' if j%3 else 'silver',[(x*.6,.186,0),(x,.117,.13*sin(a)),(x,.011,.152*sin(a)+.045),(x*.57,-.092,.207),(x*.27,-.206,.241)],[.05,.049,.047,.045,.02])
        for side in (-1,1):
            for j in range(11):
                pearl(g,'silverhair' if j%2 else 'silver',(side*(.04+sin(j*2.7)*.016),-.15-j*.045,.258+j*.013),(.054-j*.002,.065,.052))
            thread(g,'silverhair',[(0,.2,-.067),(.14*side,.149,-.112),(.151*side,.001,-.093),(.114*side,-.242,-.123)],[.064,.055,.034,.002])
        ring(g,'gold',(0,-.514,.366),.086,.061,.012)
        pearl(g,'signal',(0,.127,-.161),(.012,.028,.011))

# Apply Catmull-Clark once to secondary trim, twice to large cloth and skin panels.
for name,(verts,faces) in parts.items():
    data=bpy.data.meshes.new(name)
    data.from_pydata(verts,[],faces)
    bm=bmesh.new()
    bm.from_mesh(data)
    bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces))
    bm.to_mesh(data)
    bm.free()
    for poly in data.polygons: poly.use_smooth=True
    obj=bpy.data.objects.new(name,data)
    bpy.context.collection.objects.link(obj)
    sub=obj.modifiers.new('Tailoring','SUBSURF')
    sub.subdivision_type='CATMULL_CLARK'
    sub.levels=sub.render_levels=2 if len(verts)<320 and not name.endswith(('gold','flint','iron')) else 1
out=Path(__file__).resolve().parent.parent/'art'/'wardrobe.glb'
bpy.ops.export_scene.gltf(filepath=str(out),export_format='GLB',export_apply=True,export_yup=True,export_materials='NONE',export_animations=False,export_cameras=False,export_lights=False)
print('SUBDIVIDED FORMS',len(parts))
