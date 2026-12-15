import sys, math
from PIL import Image
src, dst = sys.argv[1], sys.argv[2]
im=Image.open(src); im=im.resize((im.width, round(im.height*math.sqrt(2))), Image.LANCZOS)
bg=Image.new('RGBA', im.size, (73,66,52,255)); bg.alpha_composite(im); bg.resize((bg.width*2,bg.height*2), Image.LANCZOS).save(dst)
