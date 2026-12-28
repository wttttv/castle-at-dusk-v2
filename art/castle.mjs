// The same chisel marks, star motif and bevels recur in playable stone and scenery.
import { Pixels, mix, random } from './pixels.mjs'
const rand = random(7315)
const {min, max, abs, sin, cos, sqrt, round, floor, PI} = Math
const iron = '101022', black = '090919', blue = '303048', silver = '898397'
const bronze = '734346', gold = 'd88950', ivory = 'ffe9ac'
const stone = ['0e0e20','17172e','1e1e37','2b2944','35344e','494462','605870','756881','bcb2ac']
function star(p,x,y,r,c,light) {
  p.poly([[x,y-r],[x+2,y-2],[x+r-1,y],[x+1,y+1],[x,y+r],[x-1,y+1],[x-r+1,y],[x-2,y-2]],c)
  p.line(x,y-2,x,y+1,light)
  p.dot(x-1,y,light)
}
function bricks(w,h,sz,pal) {
  const p = new Pixels(w,h)
  p.rect(0,0,w,h,pal[0])
  for (let y=0;y<h;y+=sz) {
    const row = new Pixels(w,sz)
    row.rect(0,0,w,sz,pal[0])
    for (let x=0;x<w;) {
      let n = sz+rand(sz*2)
      if (w-x-n < sz) n=w-x
      const shade = 1+rand(2)
      row.rect(x+1,1,n-1,sz-2,pal[shade])
      row.rect(x+1,2,1,sz-4,pal[shade+1])
      row.rect(x+2,1,n-4,1,pal[shade+1])
      row.rect(x+2+rand(n/2-2),1,rand(n/2-1),1,pal[shade+2])
      row.rect(x+2,sz-1,n-3,1,pal[1])
      for(let j=0;j<5;j++) {
        const a=x+1+rand(n-7), b=1+rand(sz-3)
        row.rect(a,b,1+rand(5),1,pal[rand(3)+1])
        if(!rand(3)) row.dot(a+1,b+1,pal[shade+1])
      }
      if(!rand(3)) {
        const i=x+4+rand(n-8)
        row.path([[i,1],[i-2,3],[i-1,4],[i-4,7]],pal[0])
        row.dot(i-2,4,pal[4])
      }
      x+=n
    }
    const offset=rand(w)
    p.blit(row,-offset,y)
    p.blit(row,w-offset,y)
  }
  return p
}
bricks(192,96,16,stone).save('ashlar')
bricks(192,120,12,['161629','1b1b31','1e1e36','22213a','282842']).save('mortar')
const caps = new Pixels(192,60)
for(let which=0;which<3;which++) {
  const p = new Pixels(192,20)
  p.rect(0,0,192,20,black)
  p.rect(0,13,192,1,stone[3])
  p.rect(0,15,192,1,stone[4])
  p.rect(0,16,192,2,stone[2])
  const tint = [['504862','7e7280','aa9691','dfbe99','ffe2b7'],
    ['594259','94636b','ce855b','f8be74','fff7c0'],['3d4561','5c6684','868ba3','c6c6c8','fff1ce']][which]
  for(let i=0;i<8;i++){
    const x=i*24
    p.rect(x,0,24,11,stone[2])
    p.rect(x+1,1,23,9,tint[0])
    p.rect(x+2,1,21,5,tint[1])
    p.rect(x+1,0,22,3,tint[2])
    p.rect(x+2,0,20,1,tint[3])
    p.rect(x+1,1,1,7,tint[2])
    p.rect(x+2,4,1,5,tint[1])
    p.rect(x+2+rand(10),0,3+rand(8),1,tint[4])
    p.rect(x+4,3,8+rand(10),1,tint[0])
    p.rect(x+2,10,19,1,stone[3])
    for(let n=0;n<6;n++) p.rect(x+2+rand(18),4+rand(5),rand(4),1,tint[rand(3)])
    if(i===2 || i===5) p.path([[x+19,0],[x+16,3],[x+17,4],[x+15,6]],stone[3])
    p.rect(x,15,3,2,stone[2])
    if(which===1) {
      p.rect(x,0,24,5,'90273f')
      p.rect(x,0,24,1,'ffaf66')
      p.rect(x,2,24,2,'672034')
      p.rect(x,5,24,1,gold)
      p.rect(x+6,3,11,1,'b03342')
      p.rect(x,2,3,2,'d1623e')
      p.dot(x+1,2,ivory)
    }
  }
  caps.blit(p,0,which*20)
}
caps.save('coping')
const bracket = new Pixels(40,56)
for(let y=0;y<52;y++) {
  const w=y<5?20:y<9?18:y<14?15:y<31?12-Math.floor((y-14)*0.13):max(1,10-Math.floor((y-31)*0.5))
  bracket.rect(20-w,y,w*2,1,black)
  bracket.rect(21-w,y,w*2-2,1,stone[2])
  bracket.rect(22-w,y,w-2,1,stone[4])
  bracket.dot(22-w,y,stone[5])
  if([1,5,10,12,30,33].includes(y)) bracket.rect(21-w,y,w*2-2,1,stone[6])
}
bracket.rect(14,14,12,15,iron)
star(bracket,20,21,6,bronze,gold)
bracket.save('corbel')

// Pointed arch bounded by two intersecting circles. All radii are in native pixels.
const arch = (w,y,h)=>y>=h?w:sqrt(max(0,(2*w)**2 - 3*w*w*(1-y/h)**2))-w
function lancet(p,x,y,w,h,foot,c) {
  for(let j=0;j<foot;j++) {
    const r=round(arch(w,j,h))
    p.rect(x-r,j+y,r*2+1,1,c)
  }
}
function column(p,x,y,h,w) {
  for(let j=0;j<h;j++) {
    const t=j<6?1.48:j<10?1.25:j<15?1.05:0.91
    const a=round(w*t)
    p.rect(x-a,y+j,2*a+1,1,stone[0])
    p.rect(x-a+2,y+j,2*a-3,1,stone[2])
    p.rect(x-a+3,y+j,a-1,1,stone[4])
    p.rect(x-a+3,y+j,2,1,stone[5])
    p.rect(x-round(a*.43),y+j,2,1,stone[1])
    p.rect(x-1,y+j,round(w*.32),1,stone[3])
    p.rect(x+round(a*.58),y+j,1,1,stone[4])
    if ([1,5,8,13,15].includes(j) || j%38===34)
      p.rect(x-a+1,y+j,2*a-2,1,stone[j===5||j%38===34?1:6])
    if (j>16 && !rand(6)) p.rect(x+2-a+rand(2*a-5),y+j,2,1,stone[3])
  }
}
const arcade=new Pixels(256,592)
for(let i=0;i<2;i++) {
  const x=i*256
  column(arcade,x,144,448,18)
  for(let j=0;j<141;j++) {
    const r=round(arch(128,j,140))
    for (const side of [-1,1]) {
      const px=128+r*side
      arcade.rect(min(px,px+side*1),j,2,1,stone[0])
    }
  }
}
for(const [offset,w,s] of [[0,127,0],[1,126,4],[3,124,3],[7,120,4],[9,118,2],[11,116,3],[16,112,1],[20,108,5],[22,106,3],[24,104,1],[30,100,2]]) {
  for(let y=offset;y<145;y++) {
    const r=round(arch(w,y-offset,145-offset))
    for(const dir of [-1,1]){
      const x=128+dir*r
      const joint = (y+round((w-r)*.42))%17===0
      arcade.rect(x-(dir===1?10:1),y,12,1,stone[joint&&offset===11?0:s])
    }
  }
}
for(const x of [0,256]) {
  const y=142
  arcade.rect(x-27,y,55,2,stone[0])
  arcade.rect(x-26,y+1,52,1,stone[6])
  arcade.rect(x-11,y+9,22,24,stone[1])
  star(arcade,x,y+18,11,stone[5],stone[7])
}
arcade.save('arcade')

function chain(p,x,y,n) {
  for(let j=0;j<n;j++){
    const v=y+j*7
    p.rect(x-2,v,5,7,black)
    p.rect(x-1,v+1,3,4,stone[3])
    p.rect(x,v+2,1,3,black)
    p.rect(x-1,v,1,3,stone[5])
    p.rect(x,v+5,1,3,stone[4])
  }
}
// The deep wall has no glass. Every sunlit opening lives in the level itself.
// Keep the randomly generated detail independent of the other sprite sheets.
const ribs=new Pixels(256,528)
{
  const dice=random(704), c=['101026','181831','1e203c','242744','303453','434664','5f607a']
  for(let row=0; row<33; row++){
    const y=row*16
    for(let k=0;k<8;k++){
      const left=((k*32+(row%2)*16)%256)
      const tone=mix(c[2],c[3],dice(9)/10)
      for(const x of [left-256,left]){
        ribs.rect(x,y,32,16,c[1])
        ribs.rect(x+1,y+1,31,14,tone)
        ribs.rect(x+2,y+1,29,1,c[4])
        ribs.rect(x+2,y+2,1,7,c[3])
        ribs.rect(x+1,y+13,30,2,c[2])
      }
      if(dice(4)===1) ribs.path([[left+7,y+1],[left+12,y+4],[left+10,y+6],[left+14,y+11]],c[1])
      for(let d=0;d<3;d++) ribs.rect(left+dice(28),y+3+dice(11),dice(4)+1,1,dice(3)===0?c[4]:c[2])
    }
  }
  for(const x of [39,167]){
    for(let u=-27;u<28;u++){
      const d=abs(u)
      ribs.rect(x+u,0,1,528,mix(c[0],c[2],d/28))
    }
    for(const [w,t] of [[15,0],[13,3],[11,4],[9,2],[6,1],[4,3],[3,4]]){
      ribs.rect(x-w,0,w*2,528,c[t])
      ribs.rect(x-w,0,1,528,c[min(t+1,5)])
    }
    for(let y=25;y<528;y+=132){
      ribs.rect(x-18,y,36,13,c[0])
      ribs.rect(x-16,y+1,32,8,c[3])
      ribs.rect(x-16,y+1,32,1,c[5])
      ribs.rect(x-11,y+3,22,4,c[2])
      for(let u of [-12,11]) ribs.rect(x+u,y+4,2,2,c[5])
      star(ribs,x,y+5,7,c[4],c[6])
    }
  }
}
ribs.save('triforium')
const chains=new Pixels(32,320)
chain(chains,16,0,46)
chains.save('chain')

// Carved tracery. The amber/blue panes have translucent centres for the live sky shader.
function rose(p,x,y,r) {
  for (const [size,c] of [[r,black],[r-2,bronze],[r-3,iron],[r-5,'5d334b']])
    p.oval(x,y,size,size,c)
  for(let i=0;i<8;i++){
    const a=PI*i/4
    const v=(a,d)=>[x+cos(a)*d,y+sin(a)*d]
    p.poly([v(a,1),v(a-.33,r*.46),v(a,r-5),v(a+.33,r*.46)],iron)
    p.poly([v(a,2),v(a-.24,r*.56),v(a,r-6),v(a+.24,r*.56)],
      i%2?'f08c63':'8bb9e7')
    p.dot(...v(a,r-8),ivory)
    p.dot(...v(a+PI/8,r-2),gold)
  }
  p.oval(x,y,5,5,iron)
  star(p,x,y,4,gold,ivory)
}
const sash = new Pixels(112,208)
for(const [x,y,c] of [[54,1,black],[52,3,stone[4]],[51,5,stone[3]],[49,8,stone[2]],[46,12,stone[1]],
                       [44,15,stone[5]],[42,18,stone[3]],[39,22,iron],[37,25,bronze],[36,27,iron],[33,31,'2b213a']])
  lancet(sash,56,y,x,93-y,201-y,c)
for(const side of [-1,1]){
  const cx=56+side*16
  lancet(sash,cx,70,15,33,125,iron)
  lancet(sash,cx,73,14,30,121,bronze)
  lancet(sash,cx,75,13,28,118,iron)
  lancet(sash,cx,77,11,26,114,0)
  for(let j=77;j<191;j++){
    const w=round(arch(11,j-77,26))
    for(let i=-w;i<=w;i++){
      const n=(j-76+144+i*2)%48, r=(j-76+144-i*2)%48
      const bar=n<3||r<3
      const c=bar?'281c37c9':((n<24)!==(r<24))?'c181922e':'51539325'
      sash.dot(cx+i,j,c)
      if(!bar && abs(i)>=w-1) sash.dot(cx+i,j,j%6<3?'ffb376b0':'b2797580')
    }
  }
  for(const y of [106,151,184]){
    sash.rect(cx-12,y,25,2,'281c37d3')
    sash.dot(cx,y,gold)
  }
  column(sash,56+side*46,88,111,6)
  star(sash,56+side*26,68,6,bronze,gold)
}
rose(sash,56,56,21)
star(sash,56,22,6,bronze,gold)
for(let i=0;i<6;i++) sash.rect(2+i,196+i*2,108-i*2,2,stone[[1,5,3,2,1,0][i]])
for(let i=0;i<9;i++) sash.rect(10+i*11,199,6,1,bronze)
sash.save('lancet')

const gates = new Pixels(96*11,128)
for(let k=0;k<3;k++){
  const p=new Pixels(96,128)
  const open=k===1
  for(const [a,b,c] of [[44,1,black],[42,3,stone[5]],[40,6,stone[3]],[36,10,iron],
      [34,12,open?gold:stone[4]],[33,14,stone[1]],[30,18,open?bronze:stone[3]],[28,20,black]])
    lancet(p,48,b,a,61-b,128-b,c)
  for(let y=24;y<128;y++) {
    const w=round(arch(25,y-24,37))
    for(let j=-w;j<=w;j++) {
      const col=(j+27)%9
      if(open) {
        const a=min(1,(y-25)/88)
        const band=y>85 ? 1-floor((y-86)/6)/7 : 1
        const hue=mix('ffe6a4','65394b',min(1,abs(j)/33+a*.81))
        p.dot(j+48,y,mix(iron,hue,y%6===1 && y>85?.9:band))
      } else if (k===2) p.dot(j+48,y,col<2?stone[1]:col===2?stone[5]:black)
      else p.dot(j+48,y,col===0?'221a29':col===1?'7e4442':mix('582e3a','2e1f31',rand(5)/10+abs(j)/60))
    }
  }
  for(let s of [-1,1]){
    column(p,48+s*38,58,70,7)
    for(const y of [53,67,103,114]) {
      if(open) continue
      const w=y===53||y===114?20:27, x=s===-1?22:74-w
      p.rect(x,y,w,5,iron)
      p.rect(x+1,y+1,w-2,1,bronze)
      p.rect(x+(s===-1?2:w-4),y+1,2,2,gold)
    }
    if(!open) {
      p.oval(48+s*7,87,4,5,bronze)
      p.oval(48+s*7,87,3,4,iron)
      p.rect(48+s*7-1,82,3,3,gold)
    }
    p.rect(48+s*38-10,120,21,8,stone[2])
    p.rect(48+s*38-11,120,22,2,stone[5])
  }
  p.oval(48,24,12,12,iron)
  p.oval(48,24,10,10,open?gold:stone[4])
  p.oval(48,24,9,9,black)
  star(p,48,24,8,open?gold:bronze,open?ivory:gold)
  if(open) {
    for(let y=0;y<3;y++){
      p.rect(17-y*3,118+y*4,63+y*6,4,stone[3])
      p.rect(17-y*3,118+y*4,63+y*6,1,gold)
    }
  }
  gates.blit(p,k*96,0)
}
// The portcullis rises behind the pointed arch. Crop each bar to the
// opening, leaving the jambs still as the room beyond fills with light.
for(let i=0;i<8;i++){
  const p=new Pixels(96,128)
  const lift=[0,3,9,20,34,52,68,81][i],floor=117-lift
  for(let y=0;y<128;y++)for(let x=0;x<96;x++){
    let c=gates.at(96+x,y)
    if((c&255)===0)continue
    const inside=y>34&&y<118&&abs(x-48)<=round(arch(25,y-24,37))
    if(inside){
      c=mix(iron,c,.13+.87*i/7)
      const col=(x+2)%10
      const length=floor-y
      if(length>0&&col<5&&length>abs(col-2)*2){
        c=[black,stone[4],stone[5],stone[2],black][col]
        if(length===6||length===5)c=gold
      }
      if([10,32,55].some(d=>length>=d&&length<=d+5)){
        const band=length>=55?55:length>=32?32:10
        c=[black,iron,stone[3],stone[3],bronze,black][length-band]
        if(col===2&&length===band+3)c=ivory
      }
    }
    p.dot(x,y,c)
  }
  if(floor>81){
    star(p,48,floor-30,10,iron,black)
    p.oval(48,floor-30,6,6,black)
    star(p,48,floor-30,5,'ed475c',ivory)
  }
  gates.blit(p,(i+3)*96,0)
}
gates.save('gates')
const lights = new Pixels(32*8,48)
for(let i=0;i<8;i++) {
  const p=new Pixels(32,48)
  p.oval(16,6,3,4,black)
  p.oval(16,6,2,3,bronze)
  p.oval(16,6,1,2,iron)
  p.poly([[16,6],[24,14],[24,17],[21,33],[16,41],[11,33],[8,17],[8,14]],black)
  p.poly([[16,8],[23,15],[9,15]],bronze)
  p.line(16,8,10,14,gold)
  p.poly([[10,16],[22,16],[20,31],[12,31]],'a84320')
  p.poly([[11,16],[21,16],[19,31],[13,31]],'ff902e')
  p.oval(16,26,3,5,'ffd35a')
  p.poly([[14,27],[16+sin(i*PI/4)*2,19+cos(i*PI/2)*2],[19,26],[17,30],[15,30]],'fff8b6')
  p.rect(16,23,2,5,'fffce5')
  p.line(11,17,13,31,'783934')
  p.line(21,17,19,31,'783934')
  for(const [y,w] of [[13,10],[16,8],[31,8],[34,6],[37,4]]){
    p.rect(16-w,y,w*2+1,3,iron)
    p.rect(17-w,y,w*2-1,1,bronze)
    p.rect(17-w,y,w,1,gold)
    p.dot(18-w,y,ivory)
  }
  p.rect(15,39,3,4,bronze)
  p.dot(15,39,gold)
  lights.blit(p,i*32,0)
}
lights.save('lantern')
const glow=new Pixels(160,160)
for(let j=0;j<160;j++)
  for(let i=0;i<160;i++) {
    const t=max(0,1-Math.hypot(j-80,i-80)/80)
    glow.dot(i,j,0xffffff00+round(t*t*t*255))
  }
glow.save('halo')

// A distant bastion on the horizon, smaller than the walkable battlements.
const skyline=new Pixels(672,236)
for(let step=0;step<2;step++){
  const wall=step?'25203b':'423254'
  for(let n=0;n<26;n++){
    const w=4+rand(12), x=20+rand(632), y=99+step*37+rand(46)
    const peak=y-3*w-rand(21)
    skyline.rect(x-w,y,w*2+1,236-y,wall)
    skyline.rect(x-w-2,y-2,w*2+5,4,iron)
    skyline.rect(x-w,y+2,2,236-y,mix(wall,'b56a6c',0.24))
    skyline.rect(x,peak-9,1,14,wall)
    skyline.poly([[x,peak],[x-w-2,y-2],[x+w+2,y-2]],wall)
    skyline.line(x,peak,x-w-2,y-2,mix(wall,'d88671',0.38))
    if(w>12) {
      skyline.poly([[x+1,peak-8],[x+22,peak-5],[x+1,peak-2]],'a3344f')
      skyline.dot(x,peak-9,ivory)
    }
    for(let k=y+7;k<205;k+=11) for(let j=x-w+4;j<x+w-1;j+=6) {
      const lit=!rand(4)
      skyline.rect(j,k,2,5,lit?'f8a362':iron)
      if(lit) skyline.rect(j,k-1,1,3,ivory)
    }
  }
  for(let j=0;j<672;j+=12) skyline.rect(j,183-6*step,8,7,wall)
  skyline.rect(0,188-6*step,672,55,wall)
}
skyline.save('spires')
const ornaments=new Pixels(128*4,144)
column(ornaments,64,5,139,14)
for(let j of [7,20,127,132,137]){
  ornaments.rect(44,j,40,4,stone[1])
  ornaments.rect(45,j,38,1,stone[5])
}
star(ornaments,64,41,9,bronze,gold)
for(let i=0;i<36;i++){
  const x=130+rand(108), y=142-rand(12)
  const w=4+rand(14)
  ornaments.rect(x,y,w,144-y,stone[1])
  ornaments.rect(x+1,y+1,w-2,143-y,stone[3])
  ornaments.rect(x+1,y,w-2,1,stone[5])
}
for(const [x,y] of [[163,123],[178,136],[210,132]]){
  ornaments.oval(x,y,7,6,'856b64')
  ornaments.rect(x-4,y+2,8,7,'ae9178')
  ornaments.oval(x-2,y-2,4,3,'b5977a')
  ornaments.oval(x-3,y+1,2,1,iron)
  ornaments.oval(x+3,y+1,2,1,iron)
  ornaments.dot(x,y+3,iron)
  for(const s of [-2,1]) ornaments.rect(x+s,y+7,1,2,iron)
}
for(const [x,y] of [[145,127],[148,130],[152,124],[232,128],[237,134]]) {
  ornaments.rect(x,y-8,3,11,ivory)
  ornaments.rect(x+2,y-8,1,11,bronze)
  ornaments.oval(x+1,y-12,1,3,'ff942a')
  ornaments.dot(x+1,y-12,'fffac2')
}
chain(ornaments,320,0,10)
for(let s of [-1,1]) {
  ornaments.line(320,56,320+32*s,98,iron,2)
  ornaments.line(320,57,320+30*s,98,bronze)
}
for(let i=0;i<8;i++){
  const a=i*PI/4, x=320+round(cos(a)*34), y=101+round(sin(a)*7)
  ornaments.rect(x-2,y-12,4,11,'c99a73')
  ornaments.rect(x-2,y-12,2,9,ivory)
  ornaments.oval(x,y-16,2,4,'ff862c')
  ornaments.oval(x,y-15,1,2,'fff2af')
  ornaments.oval(x,y,4,3,bronze)
}
for(let x=-38;x<=38;x++){
  const y=round(8*sqrt(1-(x/38)**2))+102
  ornaments.rect(320+x,y,1,6,iron)
  ornaments.dot(320+x,y,gold)
  ornaments.dot(320+x,y+4,bronze)
}
star(ornaments,320,119,9,bronze,gold)
// Crouching stone sentinel with folded wings.
const gargoyle=new Pixels(128,144)
for(const s of [-1,1]){
  const wing=new Pixels(128,144)
  wing.poly([[62,89],[31,55],[14,52],[29,63],[19,61],[37,78],[24,75],[48,101],[57,112]],stone[1])
  wing.path([[61,87],[31,57],[18,54]],stone[5],2)
  for(let j=0;j<5;j++) wing.line(32+j*5,60+j*6,39+j*4,81+j*5,stone[3],3)
  wing.line(44,100,55,121,stone[4],8)
  wing.line(54,80,54,123,stone[3],6)
  wing.line(52,80,52,124,stone[5],1)
  wing.poly([[57,78],[52,61],[63,73]],stone[5])
  gargoyle.blit(wing,0,0,s===1)
}
gargoyle.oval(64,84,12,13,stone[3])
gargoyle.oval(64,79,10,7,stone[4])
gargoyle.rect(61,81,6,11,stone[5])
for(let s of [-1,1]) gargoyle.rect(63+6*s,82,3,2,gold)
gargoyle.rect(42,123,45,21,stone[2])
for(let y of [122,126,140]) {
  gargoyle.rect(37,y,55,5,stone[1])
  gargoyle.rect(37,y,54,2,stone[5])
}
ornaments.blit(gargoyle,384,0)
ornaments.save('reliefs')

const fog=new Pixels(384,216)
for(let y=0;y<216;y++)
  for(let x=0;x<384;x++) {
    const d=((x-191.5)/192)**2+((y-107.5)/108)**2
    fog.dot(x,y,0x0b091b00+round(min(156,58*max(0,d-.37)**1.25+32*(y/216)**8+115*(1-y/216)**9)))
  }
fog.save('vignette')
