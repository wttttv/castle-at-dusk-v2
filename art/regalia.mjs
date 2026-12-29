// The last sovereign. All poses share a planted left heel and a fixed staff grip.
// 160 × 128 tiles, 8 frames in each row. Drawn with the same inks as court.mjs.
import { Pixels, mix, random } from './pixels.mjs'
const { round, min, max, sin, cos, abs, PI } = Math
const ink = '100c20', blue = '171632', blood = '310d2e', rust = '703540'
const steel = ['181830','2c2d4d','50577b','838db1','d8dfe9']
const wine = ['330b27','5f1031','95163d','d22945','ff6157']
const gilt = ['693039','af5940','d38748','ffd176','fff9c0']
const glint = 'fff9db'
const gems = [
  ['541139','ac204e','f5335a','ff8760','ffe4a3'],
  ['4a221e','ad4e28','ff8f35','ffc651','fff7b2'],
  ['292855','33528e','4395db','64f1fa','e0ffff']
]
const kite=(p,x,y,w,h,c)=>p.poly([[x,y-h],[x+w,y],[x,y+h],[x-w,y]],c)
const radial=(x,y,r,a)=>[x+cos(a)*r,y+sin(a)*r]
const eyes=(p,x,y,shade,size)=>{
  kite(p,x,y,size+2,size+4,ink)
  kite(p,x,y,size+1,size+3,gilt[3])
  kite(p,x,y,size,size+2,shade[0])
  kite(p,x,y,size-1,size+1,shade[2])
  kite(p,x-1,y-1,max(1,size-3),max(1,size-1),shade[3])
  p.rect(x-1,y-2,2,2,glint)
}

function sovereign(row,f) {
  const p=new Pixels(160,128)
  const wave=f*PI/4, wind=sin(wave)
  const charge=row===1, cast=row===2, broken=row===3, ash=row===4, thrust=row===5
  const raised=charge ? [0,2,5,11,15,20,20,21][f] : cast ? [21,18,8,-2,-5,-5,-3,0][f] : 0
  const slump=ash ? [0,3,7,9,15,22,29,39][f] : broken ? 4 : 0
  const lean=thrust ? [0,-2,-4,-7,4,9,5,0][f] : cast ? [-3,-3,0,9,10,7,3,1][f] : charge ? -round(raised/6) : ash ? -round(slump/5) : 0
  const x=79+lean, y=68+slump+round(1.6*wind+lean*0.47)
  const hand=thrust ? [106, 88] : [x+28+max(0,6*Number(cast)-abs(f-4)*2),y+11-raised+round(2*cos(wave))]
  const sx=hand[0], sy=hand[1]
  const drape=cast||charge||thrust?10:4
  // Several panels with independent trailing edges, gold lining, animated hem.
  for(let fold=0;fold<5;fold++){
    const flap=round(sin(wave+fold*0.56)*drape)
    const end=20+fold*15+flap
    const base=119-flap*0.5+(fold%2?7:0)
    const line=[[x-5,y-7],[x-31+flap,y-6],[x-38+flap,y+17],[end+5,base-19],[end-13,base]]
    p.poly([...line,[end+13,base-5],[x+5,y+9]],ink)
    p.poly([[x-8,y-5],[x-29+flap,y-3],[x-36+flap,y+16],[end+7,base-16],[end-8,base-2],
      [end+11,base-6],[x,y+7]],wine[fold%2?1:2])
    p.path([[x-21,y+4],[end+11,base-14],[end-3,base-3]],wine[3],2)
    p.path([[end-10,base-2],[end+4,base-7],[end+12,base-9]],gilt[2])
    if(fold%2===0)kite(p,end+8,base-10,2,4,gilt[3])
  }
  // Armoured boots. Lower plates remain planted as the torso falls.
  for(const s of [-1,1]){
    const a=80+s*13, k=80+s*12+4
    p.path([[80,89],[k,104],[a,122]],ink,14)
    p.path([[80,89],[k,104],[a,122]],steel[1],11)
    p.poly([[a-6,119],[a+3,119],[a+9,122],[a+12,126],[a-7,126]],ink)
    p.line(a-6,124,a+9,124,steel[2],2)
    p.path([[a-4,120],[a+4,119],[a+9,123]],gilt[2])
    for(let i=0;i<4;i++){
      const u=a+round((k-a)*(1-i/4)), v=102+4*i
      p.poly([[u-6,v-3],[u+5,v-3],[u+4,v+3],[u,v+6],[u-5,v+2]],ink)
      p.path([[u-5,v],[u,v+3],[u+5,v-1]],steel[2],3)
      p.line(u+1,v+2,u+4,v,steel[4])
      p.line(u-4,v,u+4,v-1,i?steel[1]:gilt[3])
    }
  }
  // Crimson tabard, angular breastplate and a gem in a bat-shaped clasp.
  p.poly([[x-12,y+16],[x+11,y+17],[x+14,y+38],[x+5,y+49],[x-12,y+42]],ink)
  for(const s of [-1,1]){
    p.poly([[x,y+21],[x+s*10,y+17],[x+5+s*9,y+36],[x+5,y+47]],wine[s>0?3:2])
    p.path([[x+5,y+46],[x+5+s*8,y+36],[x+s*8,y+22]],gilt[2])
    p.path([[x+5,y+39],[x+5+s*4,y+34],[x+4+s*4,y+28]],wine[4])
  }
  p.poly([[x-20,y-8],[x-6,y-15],[x+9,y-12],[x+18,y-5],[x+11,y+17],[x-7,y+24],[x-16,y+12]],ink)
  for(let n=0;n<5;n++){
    const w=10+n*1.6, v=y+16-n*5
    p.poly([[x-w,v-6],[x,v-2],[x+w,v-6],[x+w-1,v+2],[x+2,v+6],[x-w+2,v+1]],steel[1])
    p.path([[x-w+1,v-2],[x+2,v+3],[x+w-1,v-2]],steel[2],3)
    p.path([[x-w+1,v],[x+2,v+5],[x+w-1,v]],n===0||n===4?gilt[3]:gilt[1])
    p.line(x+3,v+2,x+w-3,v-2,steel[4])
  }
  for(const s of [-1,1]){
    const u=x+s*18, v=y-7
    const elbow=[x+s*21,y+15+(s>0?-raised*.4:wind)]
    const grip=s>0?hand:[x-15,y+25+round(2*wind)]
    p.path([[u,v],elbow,grip],ink,13)
    p.path([[u,v],elbow,grip],steel[1],9)
    p.path([[u+3,v],[elbow[0]+3,elbow[1]],grip],steel[3],2)
    p.line(elbow[0]-5,elbow[1],elbow[0]+4,elbow[1]-1,gilt[2],3)
    p.oval(...grip,6,6,ink)
    p.oval(...grip,5,5,steel[2])
    for(let i=0;i<3;i++)p.line(grip[0]-3+i*3,grip[1]+3,grip[0]-3+i*3,grip[1]-2,steel[4])
    // Pauldrons fan out from the gorget.
    for(let j=2;j>=0;j--){
      const m=u+s*j*3, h=v+j*5
      const rim=[[m-s*9,h],[m-s*3,h-9],[m+s*4,h-6],[m+s*13,h+3],[m+s*2,h+6],[m-s*6,h+4]]
      p.poly(rim,ink)
      p.poly([[m-s*7,h],[m-s*3,h-7],[m+s*4,h-4],[m+s*9,h+2],[m+s*1,h+4],[m-s*5,h+2]],steel[j?1:2])
      p.path([[m-s*7,h],[m-s*3,h-7],[m+s*4,h-4],[m+s*9,h+2]],j?gilt[2]:gilt[3],2)
      p.line(m+s*2,h+4,m+s*11,h+2,gilt[1])
      p.line(m-s*4,h-4,m+s*2,h-2,steel[4])
    }
    p.poly([[x+3,y],[x+s*16,y-10],[x+s*11,y-1],[x+s*12,y+3],[x+2,y+7]],gilt[2])
    p.path([[x+2,y+2],[x+s*12,y-5],[x+s*9,y]],gilt[4])
    p.path([[x+2,y+4],[x+s*9,y+1],[x+s*7,y+4]],ink)
  }
  eyes(p,x+2,y+3,gems[0],4)
  // High collar, masked face and a detached five-spired crown.
  const h=y-25+round(sin(wave-.75))
  p.poly([[x-8,h+17],[x-22,h+4],[x-13,h+7],[x-6,h+4],[x+13,h+5],[x+18,h+4],[x+10,h+16]],wine[1])
  p.path([[x-7,h+15],[x-21,h+4],[x-6,h+9]],gilt[2])
  p.oval(x,h,12,15,ink)
  p.oval(x+1,h-1,10,12,steel[2])
  p.poly([[x-7,h-6],[x+11,h-6],[x+9,h+10],[x+5,h+15],[x-5,h+6]],ink)
  for(const s of [-1,1]){
    p.poly([[x+4,h-5],[x+3+s*10,h-9],[x+3+s*8,h-1],[x+4,h+1]],steel[1])
    p.line(x+4,h-3,x+3+s*9,h-7,gilt[3],2)
    p.line(x+4+s*2,h+1,x+4+s*7,h-1,charge?'a6faff':'ff4842',2)
    p.dot(x+4+s*4,h,glint)
    p.path([[x+3+s*8,h+1],[x+4+s*4,h+6],[x+5,h+12]],steel[3])
  }
  kite(p,x+4,h+1,2,9,gilt[2])
  p.line(x+4,h-2,x+4,h+6,gilt[4])
  const head=h-14+round(sin(wave+1)*1.5)-min(6,raised*.3)
  const crown=[[x-12,head+2],[x-19,head-12],[x-9,head-6],[x-9,head-16],[x-4,head-8],
    [x+1,head-20],[x+6,head-8],[x+11,head-15],[x+11,head-5],[x+20,head-11],[x+12,head+2]]
  p.poly(crown,blood);p.path(crown,gilt[0],4);p.path(crown,gilt[3],2);p.path(crown,gilt[4])
  p.rect(x-12,head,25,5,ink);p.rect(x-11,head,23,3,gilt[2]);p.rect(x-11,head,23,1,gilt[4])
  eyes(p,x+2,head-2,gems[0],3)
  for(const s of [-1,1])kite(p,x+2+s*8,head,1,3,gilt[4])
  // For the lunge the shaft pivots on the same wrist in royal_arms.gd.
  if(thrust) {
    for(let n=0;n<3;n++)p.line(sx-3,sy-3+3*n,sx+3,sy-3+3*n,steel[4],2)
    return p
  }
  // A forked staff. The orb and the gauntlet share the grip track.
  const tilt=0.09+0.07*wind+(cast?.28:0)
  const shaft=d=>[sx+d*tilt,sy-d]
  p.line(...shaft(-34),...shaft(37),ink,6)
  p.line(...shaft(-33),...shaft(37),gilt[1],4)
  p.line(...shaft(-33),...shaft(37),gilt[3],1)
  for(const d of [-33,-28,-8,7,26,32])p.line(shaft(d)[0]-4,shaft(d)[1],shaft(d)[0]+3,shaft(d)[1],gilt[3],2)
  let [u,v]=shaft(39)
  for(const s of [-1,1]){
    p.path([[u,v+12],[u+10*s,v-1],[u+11*s,v-8]],ink,5)
    p.path([[u,v+12],[u+10*s,v-1],[u+11*s,v-8]],gilt[2],3)
    p.path([[u,v+12],[u+10*s,v-1],[u+11*s,v-8]],gilt[4])
  }
  eyes(p,u,v,charge?gems[2]:gems[0],charge?7:5)
  for(let k=0;k<3;k++)p.line(sx-3,sy-3+3*k,sx+3,sy-3+3*k,steel[3],2)
  if(ash){
    const rng=random(129)
    for(let j=0;j<p.h;j++)for(let i=0;i<p.w;i++){
      if(!p.at(i,j))continue
      const m=(j+f*20-128+rng(18))
      if(m>0)p.dot(i,j,m<6?gilt[3]:0)
    }
  }
  return p
}
const sheet=new Pixels(8*160,128*6)
for(let i=0;i<8;i++)for(let row=0;row<6;row++)sheet.blit(sovereign(row,i),160*i,128*row)
sheet.save('sovereign')

// From left to right — rose window, astrolabe, raven. Also used at the shrine and in the HUD.
const relics=new Pixels(3*56,56)
for(let i=0;i<3;i++){
  const p=new Pixels(56,56), g=gems[i]
  for(const [r,c] of [[22,ink],[20,gilt[1]],[19,gilt[3]],[18,ink],[16,g[1]],[15,blue]])p.oval(28,28,r,r,c)
  if(i===0){
    for(let n=0;n<8;n++){
      const a=n*PI/4,v=(r,t=0)=>radial(28,28,r,a+t)
      p.poly([v(4),v(16,-.31),v(21),v(16,.31)],g[1])
      p.path([v(7),v(16,-.31),v(21),v(16,.31)],g[3])
      p.line(...v(9),...v(15),g[2],2)
    }
  } else if (i===1){
    for(let n=0;n<12;n++){
      const v=r=>radial(28,28,r,n*PI/6)
      p.line(...v(18),...v(22),g[2],4)
      p.line(...v(11),...v(14),g[3],2)
    }
    p.path([[16,22],[28,28],[33,13]],gilt[4],2)
  } else {
    for(const s of [-1,1]){
      const v=(x,y)=>[28+x*s,28+y]
      for(let n=0;n<4;n++){
        const d=9-n*3
        p.poly([v(3,8),v(12,d),v(25,-9-3*n),v(14,-6-3*n),v(3,-2)],ink)
        p.path([v(4,4-n),v(13,d-2),v(24,-8-3*n)],g[2+n%2],2)
      }
    }
  }
  eyes(p,28,28,g,6)
  kite(p,28,5,3,5,gilt[3]);kite(p,28,51,2,4,gilt[3])
  relics.blit(p,56*i,0)
}
relics.save('relics')

const spells=new Pixels(64*8,64*3)
for(let f=0;f<8;f++)for(let row=0;row<3;row++){
  const p=new Pixels(64,64), pal=gems[row===0?0:2]
  if(row<2){
    // Curved edge and an orbiting gem make the moving hitbox distinct from the dotted preview.
    for(let n=0;n<3;n++){
      const a=f*PI/12+n*PI*2/3,v=(r,d=0)=>radial(32,32,r,a+d)
      p.poly([v(5),v(15,-.4),v(23,-1.32),v(19,0),v(14,.46)],ink)
      p.poly([v(6),v(15,-.29),v(22,-1.25),v(18,0),v(14,.34)],pal[2])
      p.path([v(22,-1.25),v(17,0),v(10,.2)],pal[4],2)
    }
    p.oval(32,32,8,8,ink)
    eyes(p,32,32,pal,5)
  }else{
    for(const side of [-1,1]){
      p.poly([[32,60],[32+side*7,23],[32+side*3,8],[32,3]],ink)
      p.poly([[32,56],[32+side*5,23],[32+side*2,8],[32,4]],side==1?steel[2]:steel[4])
      p.line(32,51,32+side*4,24,side==1?gilt[3]:glint)
      p.path([[32,21],[32+side*13,14],[32+side*15,8]],ink,5)
      p.path([[32,21],[32+side*13,14],[32+side*15,8]],gilt[3],3)
      p.line(32+side*6,7,32+side*7,3+round(2*cos(f*PI/4)),pal[3])
    }
    eyes(p,32,19,pal,4)
  }
  spells.blit(p,64*f,64*row)
}
spells.save('royal_spells')
