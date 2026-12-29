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
  const brass=['ba8051','998064','91513e','8c7694'][j%4]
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
  if([6,8,10,12,14,17].includes(j)){
    for(let y=10;y<H-9;y++)for(let x=10;x<W-9;x++){
      const d=Math.hypot((x-37.5)/28,(y-46.5)/37)
      if(d<.95)continue
      const color=d<.99?ink:d<1.02?light:d<1.07?brass:d<1.18?hair:ink
      b.dot(x,y,color)
      if(d>1.22 && (x+y)%8===0) b.dot(x,y,brass)
    }
  }
  b.rect(29,85,18,6,hair)
  b.rect(30,86,16,4,brass)
  b.rect(32,88,12,1,ochre)
  return b
}

// The families on the west wall, the night sky and the little cabinet of curiosities.
function stag(f){
  const b=ground('161b33','32838a','ffca80',20), head=drift[f]
  for(let x of [3,9,47,51]){
    b.rect(x,0,x<8?4:2,72,ink)
    b.path([[x,33],[x-8,20],[x-10,13]],ink,2)
  }
  b.poly([[0,62],[24,56],[53,63],[53,71],[0,71]],ink)
  b.poly([[5,69],[17,53],[22,31],[32,35],[39,62],[46,72]],blue)
  b.poly([[15,67],[22,44],[29,55],[39,60],[39,71]],'568683')
  for(let s of [-1,1]){
    let x=25+5*s+head
    b.path([[x,37],[x+s*6,27],[x+s*9,13],[x+s*6,6]],pale,2)
    b.path([[x+s*8,22],[x+s*14,15],[x+s*15,6]],gold,2)
    b.path([[x+s*4,28],[x,19],[x,11]],gold)
    b.poly([[x,38],[x+s*11,34+head],[x+s*5,42]],sky)
  }
  b.poly([[15+head,32],[32+head,34],[38,41],[41,49],[35,52],[24,46],[20,55]],foam)
  b.poly([[17+head,34],[25+head,39],[25,44],[20,54]],sky)
  b.oval(31+head,40,2,f===5?0:1,ink);b.dot(31+head,40,ochre)
  b.oval(39,48,3,2,ink);b.dot(38,47,white)
  b.path([[18,53],[25,58],[32,53]],gold,2);b.oval(25,60,2,3,pale)
  return b
}
function apothecary(f) {
  const b=ground('382139','965345'), x=27
  for(let j=0;j<3;j++){
    b.rect(0,20*j+10,w,3,hair)
    for(let i=0;i<5;i++){
      const u=11*i+5, y=20*j+7
      b.rect(u-3,y-9,6,12,mix(ink,ochre,.4));b.rect(u-1,y-12,3,6,ink)
    }
  }
  b.rect(0,61,w,11,ink)
  b.oval(x,47,20,19,ink);b.rect(19,20,17,20,ink)
  b.oval(x,47,18,17,'193347');b.rect(22,20,11,17,blue)
  const c='6cffff'
  b.oval(x,48,16,14,'197882')
  b.rect(11,32,33,12,'193347')
  b.oval(x,44+drift[f],16,3,c);b.oval(x,44+drift[f],13,2,'45c6b7')
  b.rect(19,18,16,6,ink);b.rect(21,19,12,3,sky);b.rect(23,14,9,6,ochre)
  b.path([[21,33],[14,38],[12,44],[13,50]],foam,2)
  b.path([[40,52],[37,57],[29,60]],'44d7b6')
  for(let j=0;j<5;j++){
    const u=23+j*2+drift[(f+j)%8],v=56-(f*3+j*5)%24
    b.oval(u,v,1,1,foam)
  }
  b.line(12,65,41,65,'288080'); b.line(21,68,31,68,'467d85')
  return b
}
function bat(f) {
  const b=ground('241933','8c4a59','efd6ae',31)
  let t=[0,1,4,8,11,8,4,1][f]
  b.rect(0,4,w,5,ink);b.line(0,8,w,8,ochre)
  for(const s of [-1,1]){
    b.line(27+2*s,17,27+4*s,7,hair,2)
    let x=27+13*s
    b.poly([[27,21],[x,14],[x+s*t,18+t],[27+s*16,46],[27+s*8,58],[27,38]],ink)
    b.poly([[27,22],[x,17],[x+s*t,20+t],[27+s*6,42]],wine)
    b.path([[x,16],[x+s*t,19+t],[x+s*3,40]],red)
  }
  b.oval(27,30,7,14,ink);b.oval(27,43,9,8,hair)
  for(const s of [-1,1]){
    b.poly([[27+4*s,46],[27+10*s,53],[27+9*s,40]],hair)
    b.rect(27+4*s-1,45,2,2,f===3?red:pale)
    b.line(27+s*2,36,27+s*4,31,slate)
  }
  return b
}
function rose(f) {
  const b=ground('231128','572438')
  b.poly([[14,70],[22,57],[20,48],[34,48],[32,57],[40,70]],ink)
  b.oval(27,53,9,4,brassOil);b.oval(27,53,7,3,ink)
  b.rect(15,68,25,2,gold)
  const x=25+drift[f]
  b.path([[26,55],[28,39],[x,24]],'55927d',3)
  for(let [i,y] of [[-1,42],[1,36]]) {
    b.poly([[28,y+4],[28+i*9,y+3],[28+i*17,y-5],[28+i*6,y-4]],'296356')
    b.line(28,y+4,28+i*14,y-4,'6b9480')
  }
  for(let j=0;j<6;j++){
    const a=2*Math.PI*j/6, r=8+phase[f]
    const u=Math.round(x+Math.cos(a)*r),v=Math.round(24+Math.sin(a)*r)
    b.oval(u,v,8,7,'95183e');b.oval(u,v-1,7,5,red)
    b.path([[u-6,v-3],[u-3,v-6],[u+2,v-6]],'ff9492')
  }
  b.oval(x,24,10,9,wine)
  b.path([[x-8,28],[x-7,20],[x,16],[x+7,20],[x+6,25],[x+1,29],[x-3,25],[x-1,21],[x+2,23]],'ff897e',2)
  b.oval(42+drift[f]*2,32+4*f,2,3,red)
  return b
}
const brassOil='bd8445'
function owl(f){
  const b=ground('182037','47768a','fff4c6',35), k=drift[f]
  b.oval(26,52,15,20,ink);b.oval(26,52,13,19,ochre)
  b.oval(26,52,8,18,'d6b883')
  for(let i=0;i<3;i++)b.path([[22,45+5*i],[26,47+5*i],[30,45+5*i]],ochre,2)
  b.oval(26+k,30,19,15,ink)
  for(let s of [-1,1]){
    const x=26+s*8+k
    b.poly([[x-s*4,22],[x+s*11,10],[x+s*9,31]],ink)
    b.oval(x,30,9,10,'d6b883');b.oval(x,30,7,7,hair)
    if(f===5){b.line(x-4,31,x+4,31,ochre);continue}
    b.oval(x,30,5,5,gold);b.oval(x+k,30,3,4,ink);b.dot(x-1+k,28,white)
  }
  b.poly([[23+k,35],[29+k,35],[26+k,41]],'ffb23f')
  b.path([[0,68],[26,63],[54,59]],hair,6)
  for(let x of [20,23,29,32])b.line(x,60,x+1,65,gold,2)
  return b
}
function hourglass(f){
  const b=ground(blue,wine),x=26
  for(let s of [-1,1]){
    b.rect(x+s*18-1,10,4,52,ink)
    b.line(x+s*18,10,x+s*18,61,gold)
    const y=36+23*s
    b.poly([[10,y],[42,y],[40,y-9*s],[x,36],[12,y-9*s]],'394059')
    b.path([[11,y],[13,y-8*s],[x,36],[39,y-8*s],[41,y]],sky,2)
    b.rect(4,y-3,45,6,ink);b.rect(6,y-3,41,3,ochre);b.rect(6,y-3,41,1,pale)
    b.oval(x+s*18,9,4,3,gold);b.oval(x+s*18,63,4,3,gold)
  }
  b.poly([[16,24+phase[f]],[36,24+phase[f]],[26,35]],gold)
  b.poly([[13,55],[x,47-phase[f]],[39,55]],gold)
  for(let j=0;j<4;j++)b.dot(x,35+j*3+f%3,pale)
  b.line(16,25,35,25,pale)
  b.path([[14,54],[26,47-phase[f]],[38,54]],pale)
  return b
}

function astronomer(f){
  const b=ground('192040','4a3268','c5edfa',35)
  b.oval(20,40,13,16,hair)
  b.poly([[0,72],[2,62],[24,40],[29,55],[47,68],[48,72]],blue)
  b.poly([[12,31],[26,28],[35,43],[30,44],[31,51],[20,55],[18,46],[12,44]],skin)
  b.path([[18,39],[25,38],[28,40]],hair,2)
  b.dot(25,40,f===4?skin:ink)
  b.poly([[15,40],[22,49],[32,46],[34,63],[29,58],[27,69],[17,53]],foam)
  b.poly([[10,33],[18,7],[24,12],[30,32]],blue)
  b.path([[4,34],[12,30],[25,30],[39,35],[23,33],[7,37]],ink,5)
  b.line(12,26,29,25,ochre,3)
  for(const [x,y] of [[17,21],[20,13],[25,23],[9,63]])b.dot(x,y,gold)
  const y=24+drift[f]*3
  b.line(27,39,47,y,ink,6);b.line(28,38,47,y,gold,3)
  b.line(38,30+drift[f],48,y,ochre,5)
  b.line(45,y-2,49,y+3,pale,3);b.line(43,y-1,46,y+4,hair)
  return b
}
function sunrise(f){
  const b=ground('6f4058','febf72','ffc782',19)
  for(let i=0;i<5;i++){
    let x=i*15-8
    b.poly([[x,24+i*3],[x+20,61],[x-24,61]],'55375b')
    b.poly([[x,24+i*3],[x+10,41+i*3],[x+2,37+i*3],[x-6,43+i*3]],sky)
  }
  b.poly([[0,38],[16,47],[27,44],[41,49],[54,41],[54,67],[0,71]],'322848')
  b.rect(0,51,54,22,blue)
  for(let i=0;i<8;i++){
    const x=22+drift[(f+i)%8]*3
    b.rect(x-i-2,52+2*i,4+2*i,1,i%3?ochre:pale)
  }
  for(const x of [2,8,45,51])for(let i=0;i<5;i++)b.poly([[x,29+i*6+x%5],[x-3-i,40+i*6],[x+4+i,40+i*6]],ink)
  return b
}
function ghost(f){
  const b=ground('292142','678d87'), y=27+drift[f]
  b.oval(25,y,18,24,blue);b.oval(25,y,16,22,'446675')
  b.poly([[6,70],[10,y],[31,y-13],[41,y],[43,51],[51,70],[27,63],[20,69]],'72b6b0')
  b.oval(24,y,13,15,'94ded5');b.oval(23,y+2,10,12,ink)
  b.path([[11,y+2],[18,y-12],[27,y-16],[40,y]],foam,2)
  for(let x of [18,26])b.rect(x,y+drift[f],2,3,pale)
  b.path([[19,y+13],[16,y+25],[10,64]],foam,2)
  b.path([[32,y+13],[37,y+25],[48,66]],'97e0da',2)
  b.line(29,55,47,51,gold,3)
  b.rect(36,41,5,13,white)
  b.oval(38,38,3,5,red)
  b.poly([[36,39],[39+drift[f]*2,29],[40,39],[37,41]],pale)
  return b
}
function wyrm(f){
  const b=ground('1a1527','985451','ffae65',34)
  for(let i=0;i<7;i++) b.poly([[5+i*4,24+i],[i*5,10+i*2],[17+i*3,35+i]],wine)
  b.poly([[0,69],[0,31],[19,19],[32,28],[34,36],[44,40],[42,49],[22,48],[17,58],[30,71]],ink)
  b.poly([[0,42],[4,30],[17,22],[27,26],[18,29],[15,34]],'98303f')
  b.poly([[8,31],[5,7],[22,30]],ochre); b.line(6,9,13,26,gold)
  b.poly([[16,32],[31,28],[22,36]],red)
  b.line(21,33,27,31,pale,2);b.dot(23,32,ink)
  b.path([[25,42],[29,45],[36,44],[41,46]],ochre)
  for(let x of [28,33,37])b.line(x,45,x,48,white)
  for(let j=0;j<7;j++){
    let k=(j+f)%8
    b.oval(42+k,42+2*k+drift[f],1+Math.round(k*.45),1+Math.round(k*.37),k%3?red:gold)
  }
  for(let i=0;i<5;i++) b.line(2,47+i*4,10,50+i*4,wine,2)
  return b
}
function tree(f){
  const b=ground('562951','df8249','ffcc74',29)
  b.poly([[0,65],[19,58],[27,59],[35,56],[53,63],[53,71],[0,71]],ink)
  b.path([[27,64],[19,46],[24,31],[23,15]],hair,6)
  const r=random(881)
  for(let i=0;i<16;i++){
    const x=3+r(49),y=8+r(27)
    b.path([[21,44],[x,33],[x,y]],ink,2)
    b.oval(x+drift[f],y,6,6,wine)
    b.oval(x+drift[f],y-3,6,3,r(3)?red:ochre)
  }
  for(let i=0;i<6;i++)b.oval(7+i*8+drift[(f+i)%8]*2,24+(i*11+4*f)%32,1,1,gold)
  return b
}
function fiddle(f){
  const b=ground('2d1f39','845057')
  b.oval(20,25,14,19,hair);b.rect(5,21,20,31,hair)
  b.poly([[0,71],[6,42],[34,41],[48,71]],wine)
  b.oval(23,27,10,13,skin);b.line(22,28,25,28,hair)
  b.poly([[7,27],[11,8],[25,7],[34,22],[22,20],[12,37]],ink)
  b.path([[4,52],[17,39],[21,47],[10,55]],red,4)
  b.oval(24,44,7,5,ochre);b.oval(31,41,6,4,'b97635')
  b.line(24,45,49,32,ink,3);b.line(22,44,49,31,gold)
  b.line(43,38,38,55,red,4);b.oval(43,37,2,4,skin)
  const y=drift[f]*5
  b.line(12+y,23+y,42+y,60+y,pale,2)
  b.oval(36+y,54+y,3,4,skin);b.line(34+y,56+y,23,70,'8c2943',6)
  return b
}

const paintings=[countess,raven,voyage,sentinel,familiar,lighthouse,
  stag,apothecary,bat,rose,owl,hourglass,astronomer,sunrise,ghost,wyrm,tree,fiddle]
const sheet=new Pixels(W*8,H*paintings.length)
for(const [row,paint] of paintings.entries())
  for(let f=0;f<8;f++) sheet.blit(frame(paint(f),row),W*f,H*row)
sheet.save('portraits')
