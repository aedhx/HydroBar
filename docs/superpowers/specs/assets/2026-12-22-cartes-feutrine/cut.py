import sys
from PIL import Image, ImageFilter, ImageDraw
im=Image.open(sys.argv[1]).convert('RGB')
r,g,b=im.split()
m=b.point(lambda v:255 if v>62 else 0)
# trous intérieurs : on inonde l'extérieur
f=m.copy(); ImageDraw.floodfill(f,(0,0),128,thresh=10)
a=f.point(lambda v:0 if v==128 else 255).filter(ImageFilter.MedianFilter(5)).filter(ImageFilter.MinFilter(3)).filter(ImageFilter.GaussianBlur(1.2))
im.putalpha(a); im=im.crop(a.getbbox()); im.save(sys.argv[2]); print(im.size)
