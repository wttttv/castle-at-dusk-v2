// Oil miniatures. The gilt surrounds never move, only the paintings do.
import { Pixels, mix, random } from './pixels.mjs'

const ink = '131127', hair = '24172c', wine = '752043', red = 'c34755', ochre = 'b76b42'
const gold = 'dea354', pale = 'ffe4a3', skin = 'daa382', white = 'f7d8b8'
const blue = '323555', slate = '58628a', sky = '8fa9c1', foam = 'c6e4e0'
const w = 54, h = 72, W = 76, H = 94
const drift = [0,1,1,1,0,-1,-1,-1]
const phase = [0,0,1,2,2,2,1,0]

function ground(top, bottom, moon, x=31) {
  const b = new Pixels(w,h)
  for (let y=0;y<h;y++) b.rect(0,y,w,1,mix(top,bottom,y/h))
  const rng = random(1732)
  for (let i=0;i<34;i++) b.dot(rng(w),rng(41),mix(bottom,pale,rng(52)/100))
  if (moon) {
    b.oval(x,23,17,17,mix(top,moon,.28))
    b.oval(x,23,15,15,moon)
    b.oval(x-3,19,10,10,mix(moon,pale,.28))
  }
  return b
}

function countess(f) {
  const b=ground('412039','b13c48','d99153',26)
  b.oval(28,30,17,22,hair)
  b.oval(27,24,16,14,ink)
  b.poly([[13,27],[21,56],[8,65],[1,56]],ink)
  b.poly([[38,16],[49,51],[51,64],[32,50]],ink)
  b.poly([[23,34],[32,32],[33,48],[40,51],[22,62],[14,50],[23,47]],skin)
  b.poly([[22,35],[35,28],[33,41],[27,46],[22,42]],ochre)
  b.poly([[15,24],[24,18],[36,25],[33,36],[26,41],[20,39],[16,34]],white)
  b.poly([[31,23],[37,25],[34,36],[26,41],[31,34]],skin)
  b.path([[16,26],[20,25],[22,26]],wine)
  b.path([[25,26],[29,25],[32,26]],wine)
  b.path([[22,29],[21,33],[23,33]],skin)
  b.rect(21,36,5,1,red)
  for (const x of [19,28]) {
    b.rect(x-2,28,5,1,hair)
    if (f!==4) b.rect(x+drift[f]-1,29,2,2,wine)
  }
  b.poly([[8,26],[16,13],[25,10],[34,12],[43,22],[38,31],[33,25],[24,20],[13,26]],hair)
  b.path([[12,21],[18,14],[24,14],[29,16],[37,17]],'63304a',2)
  b.poly([[14,9],[21,14],[24,4],[28,14],[37,8],[34,17],[16,17]],gold)
  b.rect(16,16,19,2,ochre)
  b.rect(23,11,3,5,red)
  b.dot(24,12,pale)
  b.line(37,31,37+drift[f],38,gold)
  b.oval(37+drift[f],39,1,2,white)
  b.poly([[0,56],[15,49],[27,60],[39,48],[53,57],[53,72],[0,72]],wine)
  b.poly([[0,53],[9,39],[17,52],[28,63],[41,49],[49,40],[53,51],[46,72],[8,72]],hair)
  b.path([[1,52],[9,39],[17,52],[28,63],[41,49],[49,40],[53,51]],red,2)
  b.path([[0,59],[14,55],[28,65],[42,55],[53,59]],ochre)
  for(let i=0;i<9;i++) b.oval(17+i*2.7,51+Math.sin(i*Math.PI/8)*5,1,1,white)
  b.oval(28,65,3,4,gold)
  b.oval(28,65,2,3,f===2?white:red)
  return b
}

function raven(f) {
  const b=ground('312749','ae5361','edb969',31)
  b.path([[0,63],[39,59],[53,54]],ink,4)
  b.path([[1,61],[39,57],[53,52]],ochre)
  b.oval(23,41,12,16,ink)
  b.poly([[23,52],[13,64],[0,70],[13,43]],ink)
  b.poly([[25,27],[40,27],[37,46],[31,40],[26,50]],ink)
  const t=phase[f]
  b.oval(32,23+t,10,10,ink)
  b.poly([[37,20+t],[47,22+t],[52,28+t],[46,26+t],[35,28+t]],hair)
  b.path([[38,20+t],[47,23+t],[51,27+t]],slate)
  b.path([[24,22+t],[28,16+t],[36,16+t],[40,19+t]],slate,2)
  b.oval(36,21+t,2,2,red)
  if (f!==6) b.rect(36,20+t,2,2,pale)
  b.poly([[9,52],[18,34],[28,30],[25,41],[19,49]],blue)
  for(let i=0;i<3;i++) b.line(10+i*3,50,18+i*3,37,slate)
  b.path([[25,35],[32,39],[37,37]],gold)
  b.oval(34,41,2,2,red)
  for (const x of [22,30]) b.path([[x-2,53],[x,58],[x+3,59],[x+4,61]],gold)
  return b
}

function voyage(f) {
  const b=ground('21274d','d86665','efac68',36)
  const t=drift[f]
  for(let i=0;i<5;i++) b.rect((i*33+t*3)%68-8,11+i*6,18,2,slate)
  b.poly([[0,32],[7,37],[16,45],[29,48],[43,43],[53,35],[53,55],[0,55]],blue)
  b.rect(0,49,w,24,'252744')
  for(let i=0;i<7;i++) {
    b.rect(0,51+3*i,w,1,slate)
    b.rect(30+drift[(f+i)%8]*3,51+3*i,11-i,1,gold)
    b.rect((f*2+i*17)%64-9,52+3*i,10,1,sky)
  }
  b.poly([[4,45+t],[32,48+t],[46,44+t],[36,53+t],[14,54+t]],ink)
  b.line(6,47+t,39,48+t,ochre,2)
  for (const x of [16,28]) {
    const y=x===16?23:12
    b.line(x,y+t,x,49+t,ink,2)
    b.poly([[x,y+t],[x-11,y+2+t*2],[x,y+5+t]],red)
    b.poly([[x+2,y+5+t],[x+2,43+t],[x+12+t,43+t],[x+14+t,34+t]],white)
    b.path([[x+4,y+12+t],[x+7+t,36+t],[x+5,43+t]],ochre)
  }
  return b
}

function sentinel(f) {
  const b=ground('283155','28637a','82b1bc',24)
  b.oval(25,27,13,16,ink)
  b.oval(25,26,12,15,slate)
  b.poly([[15,20],[21,13],[27,11],[23,24],[22,41],[15,36]],sky)
  b.poly([[24,21],[41,25],[37,39],[26,46],[16,39],[12,26]],blue)
  b.path([[13,23],[26,21],[39,24],[40,28],[25,26],[14,28]],gold,2)
  b.line(20,29,37,27,ink,4)
  b.line(27+2*drift[f],28,31+2*drift[f],28,red)
  b.rect(28+2*drift[f],27,2,2,pale)
  b.poly([[25,31],[39,30],[36,38],[26,44]],sky)
  for(let i=0;i<3;i++) b.line(28+3*i,33,27+3*i,40-i,blue)
  b.path([[12,30],[19,37],[24,39]],slate,2)
  b.oval(24,12,4,3,gold)
  b.path([[23,10],[16,5],[8,7],[3+drift[f],21+phase[f]]],wine,6)
  b.path([[24,9],[15,3],[8,5],[4+drift[f],18+phase[f]]],red,3)
  b.poly([[0,55],[16,43],[37,42],[53,52],[53,71],[0,71]],ink)
  b.poly([[9,44],[29,49],[43,40],[45,52],[30,61],[9,55]],wine)
  b.path([[8,44],[27,51],[41,43]],red,3)
  b.poly([[0,59],[8,48],[17,49],[26,58],[19,70],[0,71]],slate)
  b.path([[1,58],[9,49],[17,50],[25,58]],sky,3)
  b.path([[0,65],[15,65],[24,61]],gold,2)
  b.path([[26,61],[38,62],[52,57]],ochre,2)
  b.oval(31,60,3,4,gold)
  return b
}

function familiar(f) {
  const b=ground('40254c','ab5d58','cf7952')
  b.rect(0,60,w,12,hair)
  b.rect(0,61,w,2,gold)
  b.oval(26,45,11,16,ink)
  b.oval(24,29,12,10,ink)
  for (const x of [13,29]) {
    b.poly([[x,27],[x,12],[x+7,22],[x+6,30]],ink)
    b.poly([[x+1,22],[x+1,16],[x+5,21]],wine)
    const y=f===1?1:2
    b.oval(x+3,28,3,y,'9dcc9a')
    b.rect(x+3+drift[f],26,1,5,ink)
    b.line(x+3,34,x-2+12*(x===29?1:0),32,slate)
  }
  b.rect(22,32,3,1,red)
  b.path([[18,39],[29,40],[34,39]],wine,3)
  b.oval(24,42,2,2,gold)
  b.path([[32,56],[41,54],[46+drift[f]*2,46],[44+drift[f]*3,38],[45+drift[f]*4,34]],ink,5)
  b.line(23,50,21,59,slate)
  b.rect(17,58,6,2,white)
  b.rect(26,58,5,2,white)
  return b
}

function lighthouse(f) {
  const b=ground('1e2340','755796','afc8cf',17)
  b.poly([[0,62],[17,48],[29,53],[43,42],[53,51],[53,71],[0,71]],blue)
  for(const [x,y,s] of [[11,38,10],[34,24,11],[26,33,9],[18,23,12],[39,42,8]]){
    b.rect(x,y,s,62-y,ink)
    b.rect(x,y,3,61-y,slate)
    b.poly([[x-2,y],[x+s/2,y-s*1.5],[x+s+1,y]],hair)
    b.line(x-2,y,x+s/2,y-s*1.5,red)
    b.rect(x-1,y,s+2,2,sky)
    for (let a=y+4; a<58; a+=7) b.rect(x+4,a,2,3,(a+x+Math.floor(f/3))%5===0?gold:blue)
  }
  b.poly([[0,65],[12,54],[27,57],[46,48],[53,56],[53,71],[0,71]],hair)
  for (let i=0;i<4;i++) {
    const x=(i*17+2*f)%64-6, y=15+i*8+drift[f]
    b.path([[x-3,y-drift[f]],[x,y+1],[x+3,y-drift[f]]],ink)
  }
  return b
}

function frame(art,j) {
  const b=new Pixels(W,H)
  const brass=j%2===0 ? 'ba8051':'998064'
  const light=j%2===0 ? gold:'d5b987'
  for(const [i,c] of [[0,ink],[2,'553238'],[3,brass],[5,hair],[7,ochre],[8,light],[9,ink]])
    b.rect(i,i,W-2*i,H-2*i,c)
  b.rect(3,3,W-6,1,light)
  b.rect(3,4,1,H-8,light)
  for(let i=11;i<W-9;i+=4) for(const y of [5,H-6]) b.dot(i,y,light)
  for(let i=11;i<H-9;i+=4) for(const x of [5,W-6]) b.dot(x,i,light)
  for(const x of [6,W-7]) for(const y of [6,H-7]) {
    b.oval(x,y,5,5,hair)
    b.oval(x,y,4,4,ochre)
    b.oval(x-1,y-1,2,2,brass)
    b.dot(x-1,y-2,pale)
  }
  b.blit(art,11,11)
  const rng=random(46313)
  for(let y=0;y<h;y++) for(let x=0;x<w;x++){
    const edge=Math.pow(Math.hypot((x-26)/36,(y-34)/47),3)
    b.dot(11+x,11+y,mix(art.at(x,y),ink,.06+.33*edge+rng(8)/100))
  }
  b.rect(29,85,18,6,hair)
  b.rect(30,86,16,4,brass)
  b.rect(32,88,12,1,ochre)
  return b
}

const sheet=new Pixels(W*8,H*6)
for(const [row,paint] of [countess,raven,voyage,sentinel,familiar,lighthouse].entries())
  for(let f=0;f<8;f++) sheet.blit(frame(paint(f),row),W*f,H*row)
sheet.save('portraits')
