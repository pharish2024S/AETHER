"""Generate the stylized star texture, independent of the scene's lighting."""
from pathlib import Path
from PIL import Image
import numpy as np
from scipy.ndimage import gaussian_filter
rng = np.random.default_rng(420)
v = np.zeros((512,1024))
for radius in (0.9,2,5,13,30):
    level = gaussian_filter(rng.normal(size=v.shape),radius,mode="wrap")
    v += level/level.std()
v = np.clip(0.53 + v/13.0,0,1)
rgb = np.stack([235+20*v,66+184*v,4+175*v*v],axis=-1)
Image.fromarray(rgb.astype('uint8')).save(Path(__file__).resolve().parents[1]/'assets'/'sun.png')
