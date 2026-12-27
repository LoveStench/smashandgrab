import glob,os
from fontTools.ttLib import TTFont
from PIL import Image,ImageDraw,ImageFont
os.makedirs('ttf',exist_ok=True)
for d in sorted(glob.glob('fonts/*/package')):
    n=d.split('/')[1]
    for w in ('400','700'):
        for f in glob.glob(f'{d}/files/{n}-latin-{w}-normal.woff2'):
            t=TTFont(f);t.flavor=None;t.save(f'ttf/{n}-{w}.ttf')
