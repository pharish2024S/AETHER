"""Optional offline texture generator. Run with numpy, scipy and Pillow."""
from pathlib import Path
import numpy as np
from PIL import Image
from scipy.ndimage import map_coordinates

OUT = Path(__file__).resolve().parents[1] / "assets"
rng = np.random.default_rng(8435)

def field(x, y, cols, rows):
    grid = rng.normal(size=(rows, cols))
    return map_coordinates(grid, [y * rows, x * cols], order=3, mode="grid-wrap")

def save(name, rgb):
    Image.fromarray(np.clip(rgb, 0, 255).astype('uint8')).save(OUT / (name + ".png"))

def palette(v, colors):
    return np.stack([np.interp(v, np.linspace(0, 1, len(c)), c) for c in zip(*colors)], -1)

y, x = np.mgrid[0:1024, 0:2048] / 1024
x /= 2
# Turbulent zonal bands, vortices and a stylized storm.
warp = .004*field(x,y,24,30) + .0015*field(x,y,80,90)
u, v = x.copy(), y + warp
for cx,cy,r in [(.26,.42,.014),(.61,.54,.018),(.91,.39,.017),(.16,.67,.015),(.5,.62,.053)]:
    dx, dy = (x-cx)*1.26, y-cy
    angle = 3.8*np.exp(-(dx**2+dy**2)/r**2)
    u += (dx*(np.cos(angle)-1) - dy*np.sin(angle))/1.26
    v += dy*(np.cos(angle)-1) + dx*np.sin(angle)
a = .70 + .12*np.cos(17*np.pi*(v-.5)) + .085*field(u,v,1,146)
for cy,width in ((.42,.022),(.58,.024),(.345,.013),(.68,.009)):
    a -= .39*np.exp(-((v-cy)/width)**2)
a -= .27*np.minimum(1,((v-.5)/.3)**2)
a += .049*field(u,v,14,230) + .042*field(u,v,170,540) + .017*rng.normal(size=u.shape)
rgb = palette(a, [(85,48,45),(161,91,56),(210,159,113),(246,222,185),(255,250,235)])
d = np.hypot((x-.5)*1.48, y-.62+warp*.42)/.029
w = np.clip((1-d)*6,0,.76)[...,None]
rgb = rgb*(1-w) + (np.array([186,75,40])+field(u,v,150,350)[...,None]*12)*w
save("jupiter",rgb)
for name,colors in {
    'io':[(139,63,24),(252,198,83),(255,247,194)],
    'europa':[(124,72,57),(225,208,176),(234,243,255)],
    'ganymede':[(62,50,40),(160,143,124),(225,215,190)],
    'callisto':[(31,30,35),(103,96,88),(203,198,185)]
}.items():
    xx,yy=x[::4,::4],y[::4,::4]
    value=.5+sum(s*field(xx,yy,2*k,k) for s,k in [(.13,5),(.09,19),(.085,60),(.082,125)])
    save(name,palette(value, colors))
sky = np.empty((*x.shape,3))
sky[:]=[4,8,16]
sky+=np.exp(-((y-.50-.15*np.sin(2*np.pi*x))/.055)**2)[...,None]*np.array([6,9,16])*(.65+.22*field(x,y,38,22)[...,None])
for _ in range(7200):
    i,j=rng.integers(0,2048),rng.integers(2,1022)
    if rng.random()>np.sin(j*np.pi/1024): continue
    sky[j,i]+=rng.uniform(0.5,1.)*rng.random()**2*np.array([221,231,255])
save('stars',sky)
