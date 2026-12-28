// Attacks travel to the right. Mirror around the contact point for the other side.
// The centre of each 64x48 cell is the collision centre, including the trail.
import { Pixels, random } from './pixels.mjs'
const { round, sin, cos, PI }=Math
const strip=new Pixels(8*64,3*48)
const ink='180f29', white='fff6cf', amber='ffbc47', gold='ffe28c'
for(let n=0;n<8;n++){
  const t=PI*n/4
  const p=new Pixels(64,48)
  const rand=random(104+n)
  // The shock of a shield hitting stone advances behind a chipped crescent.
  for(let i=0;i<8;i++){
    const x=rand(27)+3,y=34-rand(19)
    p.line(x,y,x+rand(10)+5,y,i%2?'f879293e':'ffb54381',2)
  }
  for(const [d,c,w] of [[-8,'c844209d',6],[-4,'fd842b',5],[0,'ffe598',4],[2,white,2]]){
    const arc=[]
    for(let i=0;i<12;i++){
      const a=i/11
      arc.push([19+20*sin(a*1.86)+d+sin(t+a*4)*2,7+29*a])
    }
    p.path(arc,c,w)
  }
  p.poly([[14,36],[23,31],[16,23],[30,30],[33,20],[42,36]],'ff8a2c')
  p.poly([[10,37],[26,33],[24,27],[36,34],[42,32],[50,37]],gold)
  p.line(8,38,51,38,white,2)
  for(let i=0;i<7;i++){
    const a=((n+3*i)%8)/8
    const x=41-32*a+rand(7),y=37-(11+rand(14))*sin(a*PI)
    p.rect(x,y,3,3,ink)
    p.line(x,y,x+2,y,amber)
  }
  strip.blit(p,n*64,0)

  const plume=new Pixels(64,48)
  const flap=sin(t)
  for(const s of [-1,1]){
    const j=round(s*(8+3*flap))
    plume.poly([[7,24+j*1.8],[29,24+j],[42,24],[24,24+j*.45]],'687fe6')
    plume.line(7,24+j*1.8,31,24+j*.74,'c7dafa',2)
    plume.line(4,23+j,15,23+j*.5,'759bef94')
  }
  const ridge=[[2,24+flap*2],[14,20],[23,18],[36,19],[50,24],[29,31],[16,29],[5,26]]
  plume.poly(ridge,ink);plume.path(ridge,'7992e1')
  plume.poly([[8,24],[20,20],[32,19],[47,24],[27,29]],'6270b1')
  plume.path([[11,23],[22,19],[32,19],[48,24],[30,27]],'a3d8ff',2)
  for(let i=0;i<5;i++){
    plume.line(10+i*4,20-i%2,16+i*4,24,ink)
    plume.line(10+i*4,28+i%2,16+i*4,24,'3c4382')
  }
  plume.line(11,24,50,24,'f1faff',2)
  plume.dot(46,23,white)
  strip.blit(plume,n*64,48)

  const blaze=new Pixels(64,48)
  // A low crown of flame travelling along the actual steps in the throne room.
  for(let i=0;i<12;i++){
    const x=rand(35)+2, y=29-rand(24)
    blaze.rect(x,y,2,2,i%3?'f8612999':'ffa538')
  }
  blaze.poly([[3,33],[26,26],[5,12],[30,20],[26,3],[43,24],[48,36]],'b0123799')
  for(let j=0;j<4;j++){
    const x=9+9*j,dy=sin(t-1.42*j)*4
    const h=[18,9,7,17][j]+dy
    const top=x-7+cos(t+j)*4
    blaze.poly([[x-4,38],[x+2,24],[top,h],[x+11,h+10],[x+13,30],[x+9,38]],'e43428')
    blaze.poly([[x-4,37],[x+6,30],[top+3,h+7],[x+10,h+12],[x+11,37]],'ff772e')
    blaze.poly([[x,37],[x+5,23+dy],[x+10,35]],amber)
  }
  blaze.poly([[4,38],[24,32],[20,25],[32,30],[31,21],[46,38]],white)
  blaze.line(5,38,50,38,gold,2)
  strip.blit(blaze,n*64,96)
}
strip.save('surges')
