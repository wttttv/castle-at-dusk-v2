// Wall-mounted velvet, individual embroidered devices and a brass dais.
import { Pixels, mix } from './pixels.mjs'
const { round, PI, sin, cos } = Math
const ink = '100c23', gold = 'edb560', amber = 'b17446', umber = '593143'
const red = '84223e', wine = '531632', garnet = 'b83348'
const atlas = new Pixels(576, 640)
const rh = (p,x,y,w,h,c) => p.poly([[x,y-h],[x+w,y],[x,y+h],[x-w,y]],c)
function pearl(p,x,y,w) {
  rh(p,x,y,w+1,w+4,ink)
  rh(p,x,y,w,w+2,amber)
  rh(p,x,y,w-2,w,garnet)
  p.rect(x-1,y-w+2,2,3,'ffdf96')
}
function crown(p,x,y) {
  const shape = [[x-12,y+7],[x-17,y-11],[x-6,y-3],[x,y-15],[x+6,y-3],[x+17,y-11],[x+12,y+7]]
  p.path(shape,ink,6)
  p.poly(shape,umber)
  p.path(shape,gold,2)
  p.line(x-12,y+3,x+12,y+3,amber,2)
  p.line(x-12,y+7,x+12,y+7,gold,3)
  for(const s of [-1,1]) {
    rh(p,x+8*s,y,2,3,amber)
    rh(p,x+17*s,y-11,2,3,gold)
  }
  pearl(p,x,y,4)
}
function shield(p,x,y,c='54223f') {
  const rim=[[x,y+21],[x-10,y+12],[x-15,y+3],[x-17,y-12],[x,y-19],[x+17,y-12],[x+15,y+3],[x+10,y+12],[x,y+21]]
  p.path(rim,ink,5)
  p.poly(rim,c)
  p.path(rim,amber,2)
  p.path([[x-15,y-11],[x,y-17],[x+15,y-11]],gold)
  p.poly([[x,y+14],[x-3,y],[x-1,y-5],[x+3,y],[x,y+14]],gold)
  p.line(x,y-11,x,y+1,gold,3)
  p.line(x-8,y-5,x+8,y-5,gold,3)
  rh(p,x,y-11,3,3,gold)
  rh(p,x,y-5,2,2,garnet)
}
function rail(p,x,y,x2) {
  p.rect(x,y-5,x2-x,12,ink)
  p.rect(x+2,y-3,x2-x-4,7,umber)
  p.rect(x+1,y-3,x2-x-2,2,amber)
  for (let u of [x+9,x2-9]) {
    p.rect(u-7,y-12,14,24,ink)
    p.rect(u-5,y-10,10,20,'514151')
    p.rect(u-4,y-8,8,2,'96705b')
    p.oval(u,y,5,5,umber)
    p.oval(u,y-1,4,4,amber)
    p.rect(u-2,y-3,3,2,gold)
  }
}
function swag(p,x,y,w,d,body,bright) {
  // A scalloped valance suspended between two fixed rosettes.
  for(let i=0;i<w;i++){
    const t=i/w, u=x+i, curve=sin(PI*t), h=round(11+d*curve**0.68)
    p.rect(u,y,1,h+3,ink)
    p.rect(u,y,1,h,body)
    for(let k=0;k<4;k++){
      const v=y+round((k+1)*h/5)
      const band=round(1+(2+0.6*k)*curve)
      p.rect(u,v-band+1,1,band,mix(body,ink,.5))
      p.dot(u,v+1,mix(body,bright,.78))
    }
    p.rect(u,y+h-4,1,2,amber)
    if(i%3===0) p.dot(u,y+h-4,gold)
    if(i%9===4) {
      p.rect(u,y+h-2,1,5,amber); p.rect(u-1,y+h+3,3,3,gold)
    }
  }
  for(const u of [x,x+w]) {
    p.oval(u,y+5,9,9,ink)
    p.oval(u,y+5,7,7,amber)
    p.oval(u,y+5,5,5,wine)
    rh(p,u,y+5,3,5,gold)
  }
}
function canopy() {
  const p=new Pixels(300,310)
  for(let s of [-1,1]){
    const b=new Pixels(120,310)
    // Each heavy curtain gathers round the wall hook before spreading at the step.
    for(let j=12;j<299;j++){
      const a=j<185?j/185:(298-j)/113
      const u=round(3+8*a)
      const width=round(16+(j<185?62:42)*(1-a**1.3))
      b.rect(u-2,j,width+4,1,ink)
      for(let i=0;i<width;i++){
        const f=i/width, fold=sin(f*27+a*1.5)
        const color=fold<-.43?'3b1332':fold<.1?wine:fold<.78?red:'a22d45'
        b.dot(u+i,j, f<.1?wine:color)
      }
      b.rect(u+width-6,j,2,1,amber)
      if(j%9===0)b.dot(u+width-5,j,gold)
      if(j<186&&j%17===2)rh(b,u+width-9,j,2,3,'bd644b')
      if(j>257) b.dot(u+4,j,amber)
    }
    b.rect(3,292,59,9,ink)
    b.rect(5,293,56,4,amber)
    for(let i=0;i<7;i++) b.rect(6+i*8,297,3,4+i%3*3,amber)
    b.path([[3,178],[17,185],[33,180],[41,195],[38,216]],ink,6)
    b.path([[3,178],[17,185],[33,180],[41,195],[38,216]],amber,3)
    b.path([[9,174],[19,181],[31,177]],gold,2)
    pearl(b,21,184,8)
    b.poly([[37,209],[43,226],[30,226]],amber)
    b.line(37,210,35,224,gold,2)
    p.blit(b,s===1?180:0,0,s===1)
  }
  rail(p,0,15,300)
  for(let s of [-1,1])swag(p,s===1?150:17,19,133,44,wine,garnet)
  for(let u of [15,285]){
    pearl(p,u,20,7)
    p.line(u,31,u,53,amber,2)
    rh(p,u,55,4,7,gold)
  }
  rh(p,150,29,25,26,ink)
  rh(p,150,29,23,24,amber)
  rh(p,150,29,21,22,wine)
  crown(p,150,28)
  pearl(p,150,56,5)
  atlas.blit(p,0,0)
}
function valances() {
  const a=new Pixels(576,112)
  rail(a,0,17,576)
  for(let i=0;i<4;i++) swag(a,16+i*136,21,136,35,'401e3c','ae4c58')
  for(let j=0;j<5;j++) {
    const x=16+j*136
    a.line(x,24,x,65,ink,5);a.line(x,25,x,65,amber,2)
    if (j===2) shield(a,x,62)
    else {
      pearl(a,x,49,6)
      a.poly([[x,59],[x+5,78],[x-6,78]],amber)
      a.line(x,63,x-2,77,gold,2)
    }
  }
  atlas.blit(a,0,320)
  const b = new Pixels(560,112)
  rail(b,3,14,557)
  for(let i=0;i<3;i++) swag(b,16+i*176,18,176,32,red,'cd3855')
  for(let i=0;i<=3;i++){
    const x=16+i*176
    b.line(x,24,x,56,amber,3)
    pearl(b,x,43,6)
    b.path([[x-9,38],[x,62],[x+9,38]],amber,2)
    rh(b,x,64,3,5,gold)
  }
  crown(b,280,43)
  atlas.blit(b,0,432)
}
canopy()
valances()
shield(atlas,24,573,'332756')
crown(atlas,72,574)
for(let x of [120,168]) {
  const y=571
  if(x===120) {
    // Bell
    atlas.poly([[x-15,y+8],[x-10,y],[x-8,y-10],[x,y-15],[x+8,y-10],[x+10,y],[x+15,y+8]],amber)
    atlas.oval(x,y+11,4,4,gold)
    atlas.oval(x,y-15,4,4,gold)
    atlas.rect(x-15,y+5,31,3,gold)
    atlas.rect(x-9,y-4,19,3,gold)
    rh(atlas,x,y-1,4,7,wine)
  } else {
    // A waning moon above the chapel.
    atlas.oval(x,y,15,15,amber)
    atlas.oval(x+5,y-6,13,13,'372044')
    rh(atlas,x+5,y-6,3,7,gold)
  }
}
for(let s of [-1,1]){
  const t=(u,v)=>[216+s*u,571+v]
  const wing=[t(0,-2),t(17,-12),t(12,-2),t(16,6),t(9,3),t(7,8),t(0,6)]
  atlas.poly(wing,amber)
  atlas.path(wing.slice(0,4),gold,2)
  atlas.path([t(3,2),t(11,-4),t(9,1)],wine)
}
pearl(atlas,216,571,6)
atlas.save('regalia')
