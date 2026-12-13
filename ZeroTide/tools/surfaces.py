"""Generate repeatable, tileable PBR sets. Run from the project root with NumPy, Pillow and SciPy."""
import numpy as np
from scipy.ndimage import map_coordinates, gaussian_filter
from PIL import Image
from pathlib import Path
out=Path('art')
out.mkdir(exist_ok=True)
n=4096
y,x=np.indices((n,n),dtype='f')/n
rng=np.random.default_rng(907)
def noise(a,b=None):
    b=b or a
    return map_coordinates(rng.normal(size=(b,a)).astype('f'),(y*b,x*a),order=3,mode='grid-wrap')
def save(name,array,step=1):
    a=np.clip(np.round(array/step)*step,0,255).astype('uint8')
    Image.fromarray(a).save(out/(name+'.png'),compress_level=6)
def surface(name,color,value,height,rough,scale):
    h=gaussian_filter(height,0.72,mode='wrap')
    u,v=[(np.roll(h,1,j)-np.roll(h,-1,j))*(scale*1.52) for j in (1,0)]
    normal=np.dstack((u,-v,np.ones_like(h)))
    normal/=np.linalg.norm(normal,axis=2,keepdims=True)
    save(name+'_normal',127.5+127.5*normal,3)
    save(name+'_rough',rough,5)
    tint=np.array(color,dtype='f')*value[...,None]
    tint[:,:,0]+=noise(8)*3
    save(name+'_color',tint,3)
    print(name,flush=True)
large=noise(5)
chips=noise(160)
grit=noise(1070)
speck=noise(1820)
wash=noise(24)
# Rounded, staggered paving with chipped corners, tilted faces and recessed joints.
v=(y+.0018*noise(22)+chips*.00055)*14
row=np.floor(v).astype(np.int16)
u=(x+.002*noise(21)+noise(198)*.0004)*8+.5*(row%2)
block=rng.normal(size=(14,8)).astype('f')[row%14,np.floor(u).astype(np.int16)%8]
a=(np.abs(u%1-.5)-.406)*1.75
b=np.abs(v%1-.5)-.376
sdf=np.hypot(a.clip(0),b.clip(0))+np.minimum(0,np.maximum(a,b))-.087
edge=np.clip(-sdf*11+.28,0,1)
pav=1-(1-edge)**2
pits=(grit+.4*speck-1.42).clip(0,1)
h=pav*(.8+.085*block+.052*wash+.032*chips)+.014*grit-.041*pits
surface('stone',[144,143,139],.59+pav*.38+.086*block+.063*large+.043*wash+.039*chips+.041*grit-.099*pits,h,202-39*pav+12*wash+14*grit,4.6)
# Occlusion of joints, low-frequency wet patches and sediment in the gutters.
wet=(.45+.27*noise(4)+.125*noise(18)+.05*chips).clip(0,1)
dirt=((1-pav)*.74+.28*noise(7)+.09*noise(98)+.045*speck).clip(0,1)
save('stone_mask',np.dstack((wet*255,dirt*255,pav*255)),4)
del row,u,v,edge,pav,sdf,a,b,block,pits,h,wet,dirt
# Long fibres, growth rings, sawn board joints, knot swirls and oxidized nails.
t=y+noise(4,2)*.008+noise(49,4)*.0019
knot=np.zeros_like(y)
for cx,cy in [(.29,.32),(.72,.57),(.54,.91),(.86,.06)]:
    dx=(x-cx+.5)%1-.5
    dy=(y-cy+.5)%1-.5
    d=np.hypot(dx*8,dy*22)
    t+=dy*1.35*np.exp(-d*d*2)
    knot+=np.exp(-d*d*4)
grain=np.sin(2*np.pi*(t*104+noise(5,32)*.18))*.54+np.sin(t*1120*np.pi)*.22
grain+=noise(9,280)*.6+noise(52,740)*.21+noise(60,1620)*.092
j=np.minimum((y*7)%1,1-y*7%1)
bevel=(j*31).clip(0,1)**.55
board=rng.uniform(-.08,.08,7).astype('f')[(y*7).astype(int)]
pin=(np.hypot(np.abs(x-.5)-.439,(j-.19)/7)<.0045)
h=.4*bevel+.012*grain+.006*speck-.13*knot-.1*pin
surface('wood',[163,119,82],(.39+.61*bevel)*(.99+board+.094*grain+.07*wash+.043*grit-.5*knot-.44*pin),h,161+18*grain+12*grit+58*(1-bevel),5.0)
del dx,dy,d,t,knot,board,grain,j,pin,bevel,h
p=x*288+.14*noise(7)+.02*chips
q=y*288+.14*noise(9)+.02*noise(160)
wx=np.cos(2*np.pi*p)
wy=np.cos(2*np.pi*q)
cross=np.sin(np.pi*p)*np.sin(np.pi*q)
weave=.34*(wx+wy)+.78*cross+.11*np.sin(2*np.pi*(p+q)*2.)
h=.06*weave+.007*speck+.05*wash
surface('linen',[225,219,206],.86+.093*weave+.017*grit+.032*large+.012*chips,h,213+11*weave+7*speck,4.1)
# A stain sheet with independently scattered satellites for projected decals.
yy,xx=np.indices((512,512))/256-1
dist=np.hypot(xx,yy)
ang=np.arctan2(yy,xx)
d=dist-(.43+.06*np.cos(ang*5)+.03*np.sin(ang*18)+.017*np.cos(ang*57))
for i in range(90):
    theta=rng.random()*np.pi*2
    r=rng.uniform(.31,.92)
    d=np.minimum(d,np.hypot(xx-r*np.cos(theta),yy-r*np.sin(theta))-rng.uniform(.004,.062))
save('stain',np.dstack((96+dist*16,6+4*dist,10+6*dist,np.clip(-d*160,0,1)*239)))
