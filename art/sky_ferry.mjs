// Ridge-to-ridge cable car. The lower deck is the only solid edge.
import { Pixels, mix } from './pixels.mjs'
const { round, PI, cos, sin } = Math
const ink='0e0b21', dark='221931', iron='564059', light='a0766c', gilt='efac5a', brass='91543c', red='922238'
const atlas=new Pixels(448,384)
const gem=(p,x,y,w,h,c)=>p.poly([[x,y-h],[x+w,y],[x,y+h],[x-w,y]],c)
function beam(p,x,y,u,v,w,color){
  p.line(x,y,u,v,ink,w+4)
  p.line(x,y,u,v,color,w)
  p.line(x,y-2,u,v-2,mix(color,gilt,.32),2)
}
function bolt(p,x,y){
  p.oval(x,y,5,5,ink);p.oval(x,y,3,3,brass);p.oval(x,y,2,2,gilt)
  p.rect(x,y,2,2,brass)
}
function wheel(p,x,y,r,t){
  for(const [d,c] of [[0,ink],[3,brass],[4,gilt],[6,dark],[8,ink]])p.oval(x,y,r-d,r-d,c)
  for(let i=0;i<8;i++){
    const a=PI*(i/4+t/32)
    const u=x+round((r-5)*cos(a)), v=y+round((r-5)*sin(a))
    p.line(x,y,u,v,brass,4)
    p.line(x,y,u,v,light)
    p.rect(u-1,v-1,2,2,gilt)
  }
  p.oval(x,y,7,7,ink)
  bolt(p,x,y)
}
function crane(){
  const p=new Pixels(96,312)
  // 312 high. The wheel axle sits 266 above the foot of the taller tower.
  for(let x of [38,57]){
    beam(p,x,49,x,308,10,'473247')
    for(let i=0;i<10;i++){
      p.line(x-2,64+24*i,x+3,64+24*i,dark,2)
      p.dot(x-3,65+24*i,light)
    }
    p.rect(x-4,56,2,248,iron)
  }
  for(let y=66;y<302;y+=32){
    beam(p,38,y,57,y+17,4,iron)
    beam(p,38,y+17,57,y,3,iron)
    beam(p,31,y+23,64,y+23,6,brass)
    p.rect(42,y+20,10,7,dark)
    p.rect(44,y+22,6,2,gilt)
  }
  for(let d of [-1,1]){
    beam(p,48+d*11,212,48+d*32,309,9,iron)
    beam(p,48+d*12,269,48+d*34,309,6,brass)
    p.rect(48+d*31-13,300,26,12,ink)
    p.rect(48+d*31-11,303,22,4,light)
    bolt(p,48+d*31,298)
  }
  p.rect(26,299,44,13,ink)
  p.rect(29,301,38,7,iron)
  p.rect(30,302,36,2,light)
  gem(p,48,20,11,20,ink);gem(p,48,21,6,15,brass);gem(p,48,17,3,11,gilt)
  beam(p,18,67,78,67,7,brass)
  wheel(p,48,46,26,0)
  return p
}
function deck(){
  const p=new Pixels(160,176)
  for(let s of [-1,1]){
    const x=80+63*s,u=80+42*s
    // Forged suspension links pivot from the metal yoke, not the skyline.
    p.line(x,142,u,39,ink,7)
    for(let i=0;i<11;i++){
      const v=round(u+(x-u)*i/10)
      p.rect(v-4,39+9*i,9,12,ink)
      p.rect(v-3,39+9*i,7,10,i%2?light:brass)
      p.rect(v-2,41+9*i,5,6,dark)
      p.line(v,46+9*i,v+1,51+9*i,gilt)
    }
    beam(p,x-7*s,123,x,141,5,brass)
    beam(p,x,134,x,142,7,brass)
    bolt(p,x,138)
  }
  beam(p,30,39,130,39,7,iron)
  for(let i=0;i<7;i++)p.rect(47+i*11,36,4,7,brass)
  for(let x of [40,120])bolt(p,x,39)
  gem(p,80,43,17,16,ink);gem(p,80,42,13,12,brass)
  gem(p,80,43,10,10,dark);gem(p,80,42,5,7,'75e4ef')
  // Surface is row 144. Stripes identify a boardable edge.
  p.rect(6,144,148,19,ink)
  p.rect(8,145,144,3,'ffdc8a')
  p.rect(9,148,142,4,brass)
  for(let i=0;i<8;i++){
    const x=12+17*i
    p.rect(x,153,15,7,iron)
    p.rect(x,154,14,2,'705061')
    p.rect(x,157,13,2,dark)
  }
  for(let s of [-1,1]){
    const x=80+57*s
    p.poly([[x-12,152],[x+12,152],[x,173]],ink)
    p.poly([[x-8,154],[x+8,154],[x,168]],brass)
    bolt(p,x,155)
    p.line(80+s*22,162,x,162,ink,4)
    p.line(80+s*23,161,x,161,brass,2)
  }
  p.rect(55,150,50,17,ink)
  p.rect(57,151,46,14,red)
  p.rect(57,151,46,2,gilt)
  p.rect(57,163,46,2,brass)
  for(let i=-1;i<=1;i++)p.path([[i*9+76,155],[i*9+80,158],[i*9+76,161]],gilt,2)
  return p
}
atlas.blit(crane(),0,0)
atlas.blit(deck(),112,0)
for(let i=0;i<8;i++)wheel(atlas,135+44*(i%4),211+44*Math.floor(i/4),18,i)
atlas.save('sky_ferry')
