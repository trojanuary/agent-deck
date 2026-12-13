# Draws Resources/AppIcon.png (1024 px): a deck of agent cards, the front one a terminal.
# Run from the repo root: python3 scripts/make-icon.py (needs Pillow). build-app.sh turns it into AppIcon.icns.
from PIL import Image, ImageDraw, ImageFilter
S=2048
def rr(size, box, r, fill):
    m=Image.new('L',size,0); ImageDraw.Draw(m).rounded_rectangle(box,r,fill=255); return m
img=Image.new('RGBA',(S,S),(0,0,0,0))
# body: macOS icon grid, 824/1024 of canvas
pad=int(S*100/1024); box=(pad,pad,S-pad,S-pad); rad=int(S*185/1024)
# shadow
sh=Image.new('RGBA',(S,S),(0,0,0,0)); sh.putalpha(rr((S,S),(pad,pad+30,S-pad,S-pad+30),rad,255).filter(ImageFilter.GaussianBlur(40)).point(lambda v:int(v*0.45)))
img=Image.alpha_composite(img,sh)
# gradient background
g=Image.new('RGBA',(S,S))
top=(46,54,74); bot=(20,24,36)
d=ImageDraw.Draw(g)
for y in range(S):
    t=y/S; d.line([(0,y),(S,y)],fill=tuple(int(top[i]*(1-t)+bot[i]*t) for i in range(3))+(255,))
body=Image.new('RGBA',(S,S),(0,0,0,0)); body.paste(g,(0,0),rr((S,S),box,rad,255))
img=Image.alpha_composite(img,body)
# subtle top highlight edge
hl=Image.new('RGBA',(S,S),(0,0,0,0)); ImageDraw.Draw(hl).rounded_rectangle(box,rad,outline=(255,255,255,40),width=6)
img=Image.alpha_composite(img,hl)
# cards: fanned deck
def card(angle, color, dx, dy, front=False):
    w,h=980,1240
    c=Image.new('RGBA',(w+200,h+200),(0,0,0,0))
    sd=Image.new('RGBA',c.size,(0,0,0,0)); sd.putalpha(rr(c.size,(100,130,100+w,130+h),110,255).filter(ImageFilter.GaussianBlur(35)).point(lambda v:int(v*0.5)))
    c=Image.alpha_composite(c,sd)
    cd=ImageDraw.Draw(c); cd.rounded_rectangle((100,100,100+w,100+h),110,fill=color)
    if front:
        x0,y0=100,100
        # header bar dots
        for i,col in enumerate([(255,95,87),(254,188,46),(40,200,64)]):
            cx=x0+130+i*95; cd.ellipse((cx-28,y0+110-28,cx+28,y0+110+28),fill=col)
        cd.line((x0,y0+220,x0+w,y0+220),fill=(220,224,232),width=6)
        # prompt chevron >
        lw=70; px=x0+170; py=y0+470
        cd.line((px,py,px+170,py+150),fill=(30,36,52),width=lw); cd.line((px+170,py+150,px,py+300),fill=(30,36,52),width=lw)
        for (ex,ey) in [(px,py),(px+170,py+150),(px,py+300)]:
            cd.ellipse((ex-lw/2,ey-lw/2,ex+lw/2,ey+lw/2),fill=(30,36,52))
        # cursor underscore
        cd.rounded_rectangle((px+290,py+260,px+560,py+330),35,fill=(30,36,52))
        # status rows
        rows=[(251,191,91),(140,188,255),(74,222,128)]
        for i,col in enumerate(rows):
            yy=y0+880+i*110
            cd.ellipse((x0+150,yy,x0+210,yy+60),fill=col)
            cd.rounded_rectangle((x0+260,yy+10,x0+260+[520,420,600][i],yy+50),20,fill=(214,219,229))
    c=c.rotate(angle,resample=Image.BICUBIC,expand=True)
    return c,dx,dy
cx,cy=S//2,S//2+30
for ang,col,dx,dy,f in [(14,(124,92,255),150,-20,False),(6,(20,184,166),70,-10,False),(-4,(248,249,252),-20,10,True)]:
    c,dx,dy=card(ang,col+(255,),dx,dy,f)
    img.alpha_composite(c,(cx-c.width//2+dx,cy-c.height//2+dy))
# clip everything to body plus shadow region: cards stay inside body
mask=rr((S,S),box,rad,255)
out=Image.new('RGBA',(S,S),(0,0,0,0))
out=Image.alpha_composite(out,sh)
inner=Image.new('RGBA',(S,S),(0,0,0,0)); inner.paste(img,(0,0),mask)
out=Image.alpha_composite(out,inner)
out.resize((1024,1024),Image.LANCZOS).save('Resources/AppIcon.png')

