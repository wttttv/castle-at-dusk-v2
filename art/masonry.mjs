// Stonework for the occupied wall. The opening, arch blocks and supporting
// piers share the same centre line. Draw at native size, without antialiasing.
import { Pixels, mix, random } from './pixels.mjs'
const { round, sqrt, abs, min, max } = Math
const dice = random(2113)
const c = ['0d0e20','17162c','212039','2a2944','37334e','48435d','655971','908095']
const wall = new Pixels(384,192)
wall.rect(0,0,384,192,c[1])
for (let y=0;y<192;y+=16) {
  const offset=dice(33)
  for(let u=0;u<384;) {
    let n=24+4*dice(6)
    if(384-u-n<24) n=384-u
    const base=mix(c[2],c[3],dice(10)*0.065)
    const face=new Pixels(n,16)
    face.rect(1,1,n-1,15,base)
    face.rect(2,1,n-3,1,mix(base,c[4],0.64))
    face.rect(1,2,1,7,c[3])
    face.rect(n-1,2,1,14,c[1])
    face.rect(2,14,n-3,2,mix(base,c[1],0.5))
    for (let i=0;i<6;i++) face.rect(2+dice(n-7),3+dice(10),1+dice(4),1,mix(base,c[dice(2)?1:4],0.33))
    if(!dice(5)) {
      const x=6+dice(n-12)
      face.path([[x,1],[x-3,4],[x,6],[x-3,10],[x-2,12]],c[1])
      face.dot(x-1,8,c[4])
      face.rect(x,1,4,1,c[2])
    }
    for (const x of [u-offset,384+u-offset]) wall.blit(face,x,y)
    u+=n
  }
}
wall.save('courses')

// The centre 112x208 part is the live lancet. Successive voussoirs follow
// its two radii. Uneven header stones key the flat jambs into the brick bond.
const cut = new Pixels(160,224)
const arch=(w,y,h)=>round(y>=h?w:sqrt(max(0,4*w*w-3*w*w*(1-y/h)**2))-w)
for(let side of [-1,1]) {
  const stripe=(r,y,w,col)=>cut.rect(side>0?80+r:81-r-w,y,w,1,col)
  for(let y=0;y<224;y++) {
    const outer=arch(70,y,109)
    const inner=y<16?0:arch(52,y-16,93)
    const joint=(round(y+(outer-70)*0.52)+256)%16
    const bevel=mix(c[4],c[5],(Math.floor((y+outer)/23)%3)*0.12)
    if (y>108) {
      const width=(Math.floor(y/16)%2===0)?9:3
      stripe(68,y,width,y%16===0?c[1]:y%16===1?c[4]:c[3])
    }
    stripe(inner,y,outer-inner+1,c[0])
    stripe(inner+1,y,outer-inner-1,joint===0?c[0]:joint===1?c[5]:bevel)
    stripe(outer-2,y,2,c[2])
    stripe(outer-4,y,1,joint===0?c[1]:c[5])
    if(y>=9) {
      const line=arch(61,y-9,100)
      stripe(line-1,y,3,c[2])
      stripe(line,y,1,joint===0?c[1]:c[5])
    }
    if(y>=16) stripe(inner,y,3,c[0])
  }
  const x=80+63*side
  for(const [w,y,h,i] of [[11,105,6,0],[10,106,2,5],[8,109,3,3],[7,111,1,5],[8,212,7,1],[7,213,3,4],[9,217,5,3]]) cut.rect(x-w,y,w*2+1,h,c[i])
}
cut.poly([[73,6],[80,0],[87,6],[84,18],[76,18]],c[0])
cut.poly([[75,6],[80,2],[85,6],[83,16],[77,16]],c[5])
cut.poly([[77,7],[80,4],[83,7],[80,13]],c[2])
cut.dot(80,7,'ae765a')
cut.save('embrasure')

const apron=new Pixels(160,160)
for (let side of [-1,1]) {
  const x=80+side*61
  for(let y=0;y<160;y++){
    const gap=y%16
    const w=gap<7?12:10
    apron.rect(x-w,y,2*w,1,c[gap===0?0:gap===1?5:3])
    apron.rect(x-8,y,15,1,c[1])
    apron.rect(x-6,y,10,1,c[3])
    apron.rect(x-6,y,2,1,c[5])
    apron.rect(x-2,y,2,1,c[2])
    apron.rect(x+4,y,2,1,c[4])
  }
  for(const [w,y,h,i] of [[16,9,5,1],[15,10,2,4],[13,13,5,2],[12,14,1,5],[10,18,4,3],[9,19,1,5]]) apron.rect(x-w,y,w*2,h,c[i])
}
for(const [x,y,w,h,t] of [[2,0,156,9,0],[3,1,154,3,5],[4,2,152,2,4],[6,5,148,3,2],[9,7,142,1,5],[13,9,134,3,1],[25,12,110,4,2],[26,13,108,1,4],[28,16,104,4,1]]) apron.rect(x,y,w,h,c[t])
for(let i=0;i<5;i++){
  const x=40+i*20
  for(let y=0;y<44;y++){
    const half=arch(9,y,13)
    apron.rect(x-half,19+y,2*half+1,1,c[3])
    apron.rect(x-half+1,19+y,2*half-1,1,c[1])
    if(half>2)apron.rect(x+half-2,19+y,1,1,c[4])
  }
  apron.rect(x-10,63,20,1,c[4])
  apron.rect(x-10,64,20,2,c[1])
}
apron.save('sill')

// Alternating chain links with a warm, narrow rim visible against a dark pier.
const iron=new Pixels(10,18)
for (let y of [0,9]) {
  const w=y===0?4:2
  iron.rect(5-w,y+1,w*2,8,c[0])
  iron.rect(6-w,y,w*2-2,10,c[0])
  iron.rect(6-w,y+2,w*2-2,6,'625267')
  iron.rect(7-w,y+3,w*2-4,4,c[0])
  iron.rect(6-w,y+2,1,4,'a07b67')
  iron.rect(4,y+1,2,1,'886661')
  iron.rect(4,y+7,2,4,c[0])
  iron.rect(4,y+7,1,4,'8b756f')
}
iron.save('lamp_chain')
