// The lord of the castle. A separate set of poses keeps his armour, long coat
// and rapier distinct from the silhouettes of the soldiers. The origin is at
// the soles, the sword is in the near hand and he looks to the right.
import { Pixels, random } from './pixels.mjs'

const W=144, H=96
const {round, floor, sin, cos, min, max, abs, PI} = Math
const ink='0e0a1a', aubergine='211328', deep='150f24'
const steel=['151329','272239','463954','71617c','ab9bae','dfd4d4']
const gold=['432030','864437','ce7340','ffbd64','fff4b1']
const red=['340e28','600e2c','941139','c9123b','f12642','ff7156']
const pale='fff1de', ruby='ff224c'
const poses=['idle','run','cut','leap','hurt','defeat','crouch','dash',
  'drink','rise','crown','reign','land','airCut','airRise','stepCut','stepRise','salute','lower',
  'counter','airCounter']
// Foot and knee (x,y). Half a cycle on each side, with a 10 px ground stride.
const run=[
  [15,0,13,-12],[5,0,10,-10],[-5,0,5,-11],[-15,-1,-3,-12],
  [-19,-8,-7,-13],[-12,-14,0,-13],[-4,-13,10,-17],[9,-7,15,-18]
]
const up=[
  [-19,-2,-5,-10],[-19,-5,-6,-12],[-16,-6,-5,-12],[-14,-9,-3,-12],
  [-12,-11,-1,-13],[-10,-10,1,-14],[-9,-8,0,-12],[-8,-5,-2,-11]
]
const leading=[
  [0,-5,9,-14],[4,-9,12,-18],[8,-10,14,-20],[10,-9,14,-19],
  [13,-7,14,-18],[15,-4,12,-16],[13,-2,10,-14],[11,-1,9,-12]
]
// Blade angle and hand tracks. The bright edge traverses the hit box at columns 3–5.
const cut=[[10,-32,-.81],[-12,-48,-2.43],[16,-39,-1.28],[22,-26,-.04],
  [21,-20,.23],[17,-18,.37],[12,-20,.49],[7,-24,.66]]
const rise=[[5,-23,.63],[-7,-18,2.88],[7,-17,.35],[21,-21,.02],
  [23,-24,-.24],[21,-28,-.48],[15,-30,-.85],[8,-27,.16]]
// Catch the incoming blade high, drive it outwards and return a straight thrust.
// The front knee travels over the planted foot. The back heel bears the recoil.
const counter=[[17,-23,-1.34],[15,-24,-1.45],[14,-30,-1.02],[19,-27,-.16],
  [22,-26,0],[19,-25,.02],[15,-24,.24],[8,-24,.54]]
const breath=[0,0,-1,-1,-1,0,1,1]
const lerp=(a,b,t)=>a+(b-a)*t
const clamp=(a,b,x)=>min(b,max(a,x))
const approach=(a,b,t)=>a.map((x,i)=>lerp(x,b[i],t))

function pose(state,n){
  const phase=n*PI/4, t=n/7, b=breath[n]
  let waist=[0,-25], shoulder=[0,-43+b], foot=[9,0,9,-13], back=[-11,0,-6,-12]
  let weapon=[5,-24+b,.66-.021*b], free=[12,-23+b], tilt=0
  let wind=.08, height=0, bend=0, sweep=0
  if(state==='run'){
    const a=sin(phase), bounce=[0,2,1,-1][n%4]
    waist=[-2,-23+bounce]; shoulder=[7,-38+bounce]
    foot=run[n]; back=run[(n+4)%8]
    weapon=[6-7*a,-24+bounce-3*a,.34+.14*a]
    free=[11+9*a,-26+bounce-6*a]
    wind=1; tilt=2
  }
  if(state==='leap'){
    const f=sin(PI*t)
    waist=[-2,-23-round(2*f)]; shoulder=[6-round(t*6),-39-3*f]
    back=up[n].slice();back[0]-=4;foot=leading[n]
    weapon=[7+4*f,-25-4*f,.37-.41*f-.18*t]
    free=[16-3*t,-39+13*t]
    wind=.81-.38*t; height=12*t-6; tilt=1
  }
  if(state==='crouch'){
    // Keep head and sword below a horizontal fireball.
    const a=sin(phase), shift=round(5*a)
    waist=[-5,-10]; shoulder=[7,-19+b]; bend=1
    foot=[12+shift,0,10+shift,-11]; back=[-15-shift,0,-3-shift,-4]
    weapon=[8+2*a,-8+b,.045];free=[16,-6+b]
    wind=.45; tilt=3; height=1
  }
  if(state==='dash'){
    const dive=sin(t*PI)
    waist=[-5,-18-2*dive]; shoulder=[9,-28-4*dive]
    foot=[5+4*t,-2-dive*3,11,-12]; back=[-29+3*t,-2-dive*5,-17,-10]
    weapon=[15+6*dive,-18-dive*6,-.07];free=[-7,-23]
    wind=.8+.42*dive; tilt=3; height=3
  }
  if(['cut','rise','airCut','airRise','stepCut','stepRise'].includes(state)){
    const upward=state.toLowerCase().endsWith('rise')
    const lean=[0,-4,1,10,12,10,6,2][n], push=[0,1,2,4,5,4,2,0][n]
    waist=[lean*.37,-24+push]; shoulder=[lean,-42+push*2]
    foot=[9+push*1.6,0,10+push,-11]; back=[-9-push,0,-4-push*.62,-11]
    weapon=(upward?rise:cut)[n];free=[10-3*push,-31+2*push]
    wind=.12+push*.18; height=push*.68; tilt=push*.4
    if(n>=2 && n<=5)sweep=upward?-1:1
    if(state.startsWith('air')){
      foot=leading[n];back=up[n]; wind=max(.74,wind); height+=2
    } else if(state.startsWith('step')){
      const f=[0,1,1,2,3,3,4,5][n]
      foot=run[f];back=run[(f+4)%8];wind=max(.72,wind)
    }
  }
  if(state==='counter'||state==='airCounter'){
    const lean=[0,-4,2,9,13,11,5,1][n], push=[1,3,2,4,5,4,2,1][n]
    waist=[lean*.38,-24+push]; shoulder=[lean,-42+push*1.6]
    weapon=counter[n]; free=[13-4*push,-31+2*push]
    wind=.26+push*.14; height=push*.68; tilt=lean*.16
    foot=[12+push,0,9+push*1.9,-12]; back=[-12,0,-6+lean*.17,-11]
    if(state==='airCounter'){
      foot=leading[n]; back=up[n]; height+=4; wind=max(.82,wind)
    }
  }
  if(state==='land'){
    const dip=[3,6,5,2,2,4,3,1][n]
    waist=[-2,-24+dip];shoulder=[1+dip,-42+dip*2]
    foot=[11,0,10+dip*.65,-11];back=[-12,0,-4,-10+dip]
    weapon=[6+dip,-23+dip,.58-dip*.066];free=[10+dip,-25+dip]
    wind=.35+.05*dip; height=9-3*(n%4)
    if(n>=4) { foot=run[n];back=run[(n+4)%8];wind=.85 }
  }
  if(state==='drink'){
    const s=[.25,.78,1,1,.87,.61,.3,0][n]
    waist=[2*s,-23]; shoulder=[9*s,-41+s*4]
    foot=[9+3*s,0,10,-10];back=[-9-s,0,-5,-10]
    weapon=[-7*s,-21+s,2.72];free=[13+13*s,-26-11*s]
    wind=.12+s*.41; tilt=2*s
  }
  if(state==='hurt' || state==='defeat'){
    const hit=state==='hurt'?1-t:min(1,n/2)
    waist=[-2*hit,-24+3*hit]; shoulder=[-9*hit,-42+3*hit]
    weapon=[4-5*hit,-24+5*hit,.64-.49*hit];free=[10+4*hit,-22-13*hit]
    foot=[10+hit*2,0,9,-12];back=[-10,0,-5,-11]
    wind=.1+hit*.33; tilt=-2*hit
    if(state==='defeat' && n>=2){
      const f=min(1,(n-2)/4)
      waist=[-3,-19+10*f]; shoulder=[-6+17*f,-36+24*f]
      foot=[14,0,10,-12+6*f];back=[-15,0,-5,-5]
      weapon=[6+5*f,-15+12*f,.34*(1-f)];free=[14,-7+4*f]
      tilt=f*3; wind=.35; bend=f
    }
  }
  if(state==='salute'||state==='lower'){
    const k=state==='salute'?n:n+8
    const lift=[0,.07,.19,.41,.69,.88,1,1,1,1,.97,.91,.7,.42,.18,.04][k]
    weapon=[5+lift*9+4*sin(PI*lift),-24-lift*9,.66-2.09*lift]
    shoulder=[-lift,-43-lift]
    free=[12-5*lift,-23-7*lift]
    tilt=lift*.72
    wind=.08+sin(PI*k/15)*.15
  }
  if(state==='crown'||state==='reign'){
    let u=state==='reign'?1:(1-cos(t*PI))/2
    shoulder=[-2*u,-42-u+(state==='reign'?b:0)]
    foot=[10,0,9,-12]; back=[-10,0,-6,-11]
    weapon=[6+10*u+6*sin(PI*u),-24-21*u,.66-u*2]
    free=[11,-25]; wind=.18+.24*u
  }
  return {waist,shoulder,foot,back,weapon,free,wind,height,tilt,bend,sweep}
}

// Each cluster is placed by hand. The bright eye is bounded by the brow and
// cheek shadow, so it remains one crisp mark in both daylight and moonlight.
const head=[
  '.....iiiiiiii....',
  '...iidggglgdii...',
  '..idglsdsssggii..',
  '.idgdssdddsddgii.',
  'idgdddiiddiidddi.',
  'iddisiiiiddiipfi.',
  'iiisiiiiddiippfi.',
  'iiddddddiiiiippi.',
  'iiisdfddipdiirwi.',
  '.iidspfdicpmffpfi',
  '..iidspdsmppffpfi',
  '..idddimcmppffpi.',
  '.iddiiiccmpfcidi.',
  'iddii.idcmpmwpi..',
  'iii...idiccpppi..',
  '......ii..idii...'
]
const inks={i:ink,d:'251a31',s:'3d2c49',g:'635072',l:'a297ac',
  p:'e5a89e',m:'b66877',c:'893949',f:pale,w:'fffbda',r:'ff142c'}
function paint(state,n){
  const f=new Pixels(W,H), pen=new Pixels(W,H), wave=n*PI/4
  const p=pose(state,n)
  const [bx,by]=p.waist.map(round),[sx,sy]=p.shoulder.map(round)
  const [u,v,a]=p.weapon,[ox,oy]=p.free
  const point=([x,y])=>[x+W/2,y+H-1]
  function dot(x,y,c){f.dot(...point([x,y]),c)}
  function rect(x,y,w,h,c){f.rect(...point([x,y]),w,h,c)}
  function oval(x,y,rx,ry,c){f.oval(...point([x,y]),rx,ry,c)}
  function line(x,y,x1,y1,c,r=1){f.line(...point([x,y]),...point([x1,y1]),c,r)}
  function poly(ps,c){f.poly(ps.map(point),c)}
  function path(ps,c,r=1){f.path(ps.map(point),c,r)}
  function stitch(pattern,x,y,palette){
    pattern.forEach((row,j)=>[...row].forEach((key,i)=>{
      if(key!=='.')dot(i+x,j+y,palette[key])
    }))
  }

  // The mantle is held at the shoulders. Its upper edge catches the wind
  // first and the uneven, scalloped hem follows it down and back.
  const wind=p.wind, low=clamp(.24,1,(-sy-12)/25)
  const span=min(62,34+wind*21)
  const hem=[
    [0,0,0],[.12,8,-4],[.23,6,6],[.39,13,3],[.58,13,13],
    [.76,22,9],[.91,22,16],[1,30,10]
  ]
  function train(t,v){
    let j=0
    while(j<hem.length-2 && v>hem[j+1][0])j++
    const h=approach(hem[j],hem[j+1],(v-hem[j][0])/(hem[j+1][0]-hem[j][0]))
    const outer=1-v
    const stretch=clamp(0,1.12,wind)
    const ripple=sin(t*5.2-wave+v*1.6)+.36*sin(t*8-wave*2)
    const lift=round(wind*(26-3*v)+p.height)
    const dx=span-h[1]+v*wind*6
    const endY=min(-2,sy+(25+h[2]-lift)*low+2*ripple*low)
    const x=lerp(sx-8+5*v,sx-dx,t)-sin(PI*t)*(4+3*v)+outer*sin(wave)*1.8*t
    const y=lerp(sy-2+14*v,endY,t)-sin(t*PI)*(2+3*wind)+
      sin(PI*t)*(ripple*(.75+2*stretch)-1.5*outer)*low
    return [x,min(-1,y)]
  }
  const seam=(v,end=1,begin=0)=>Array.from({length:28},(_,i)=>train(lerp(begin,end,i/27),v))
  const fold=(start,end,color)=>{
    poly([...seam(start), ...Array.from({length:15},(_,i)=>train(1,lerp(start,end,(i+1)/16))), ...seam(end).reverse()],color)
  }
  fold(0,1,red[1])
  fold(0,.82,red[2])
  fold(0,.41,red[3])
  // Taper the folds into each other instead of dividing the fabric into strips.
  function pleat(x,v,dx,spread,color){
    const points=[]
    for(let i=0;i<36;i++){
      const u=i/35
      points.push(train(x+dx*u,v+spread*sin(PI*u)))
    }
    for(let i=35;i>=0;i--){
      const u=i/35
      points.push(train(x+dx*u,v-spread*.38*sin(PI*u)))
    }
    poly(points,color)
  }
  pleat(.08,.27,.87,.09,red[2])
  pleat(.29,.25,.64,.061,red[1])
  pleat(.05,.46,.91,.14,red[3])
  pleat(.21,.6,.77,.081,red[0])
  pleat(.08,.79,.69,.113,red[1])
  pleat(.25,.13,.69,.053,red[4])
  pleat(.07,.41,.44,.031,red[4])
  path(seam(.015),red[1])
  path(seam(.045,.94,.46),red[4])
  path(seam(.064,.48,.22),red[5])
  for(let j=1;j<hem.length;j++){
    const [v]=hem[j], [prev]=hem[j-1]
    path([train(1,prev),train(1,v)],j%2?red[4]:red[0])
  }
  // A dark underside between the ripple and the knees, edged with brass.
  poly([[sx-8,sy+5],[bx+7,by-1],[bx+12,by+10],[bx+3,min(-2,by+17)],
    [bx-10,min(-2,by+19)],[bx-19,min(-4,by+15)]],red[0])
  path([[bx-18,min(-4,by+14)],[bx-10,min(-2,by+17)],[bx+7,min(-4,by+12)]],red[2],2)
  path([[bx-16,min(-5,by+14)],[bx-11,min(-3,by+15)],[bx-7,min(-4,by+13)]],gold[2])
  line(bx-4,by-3,bx-14,min(-4,by+12),red[2],3)

  function leg([ax,ay,kx,ky],front){
    const c=front?steel:[ink,deep,'372844','5c4767','8d778e','ceacb6']
    const hip=bx+(front?2:-4)
    line(hip,by,kx,ky,ink,9)
    line(hip,by,kx,ky,c[1],7)
    line(hip+1,by,kx+1,ky,c[2],4)
    line(hip+2,by+2,kx+2,ky,c[3],2)
    line(kx,ky,ax,ay-3,ink,7)
    line(kx,ky,ax,ay-3,c[2],5)
    line(kx-1,ky,ax-1,ay-4,c[1],3)
    line(kx-2,ky+1,ax-2,ay-4,c[3])
    line(kx+1,ky+1,ax+1,ay-4,c[4])
    line(kx+2,ky+1,ax+2,ay-6,c[3])
    const trim=front?gold[2]:gold[1]
    // Faceted kneecap and greave.
    poly([[kx-4,ky-2],[kx+1,ky-4],[kx+4,ky-1],[kx+2,ky+2],[kx-2,ky+2]],c[0])
    path([[kx-3,ky-2],[kx+1,ky-3],[kx+3,ky-1],[kx+1,ky+1]],c[3],2)
    line(kx+1,ky-3,kx+3,ky-2,c[5])
    line(kx-2,ky+1,kx+1,ky+2,trim)
    dot(kx+2,ky,c[4])
    const toe=ay<-3?min(-ay-1,4):0
    poly([[ax-3,ay-5],[ax+2,ay-5],[ax+4,ay-3],[ax+8,ay-2+toe],[ax+8,ay+toe],
      [ax+3,ay+toe],[ax,ay-1],[ax-2,ay]],ink)
    path([[ax-2,ay-4],[ax+2,ay-4],[ax+4,ay-2],[ax+7,ay-1+toe]],c[2],2)
    line(ax+4,ay-3,ax+7,ay-2+toe,c[4])
    rect(ax-3,ay-5,6,1,trim)
    dot(ax-2,ay-5,front?gold[4]:gold[2])
    line(ax-2,ay-2,ax+1,ay-2,c[1])
    dot(ax+2,ay-1,c[3])
  }
  function arm(x,y,ex,ey,hx,hy,front){
    const c=front?steel:[ink,'1b1326','37223f','5a3b55','896174','dba88e']
    line(x,y,ex,ey,ink,8)
    line(x,y,ex,ey,c[2],6)
    line(x+1,y,ex+1,ey-1,c[3],3)
    line(x-1,y,ex-1,ey,c[1],3)
    line(ex,ey,hx,hy,ink,7)
    line(ex,ey,hx,hy,c[1],5)
    line(ex,ey-1,hx,hy-1,c[3],3)
    line(ex+1,ey-2,hx,hy-2,c[4])
    line(ex-2,ey-2,ex+1,ey+1,c[0],2)
    dot(ex-2,ey-1,front?gold[3]:gold[1])
    const ax=round(lerp(ex,hx,.72)), ay=round(lerp(ey,hy,.72))
    line(ax-2,ay-1,ax+1,ay+2,gold[1],3)
    line(ax-1,ay-2,ax+2,ay+1,front?gold[3]:gold[2])
    dot(ax-1,ay-2,gold[4])
    oval(hx,hy,3,3,ink);oval(hx,hy,2,2,c[2]);rect(hx,hy-2,2,2,c[4])
    dot(hx-1,hy,c[3]);dot(hx+2,hy,c[5])
  }
  leg(p.back,false)
  arm(sx+5,sy+3,(sx+ox)/2+5,(sy+oy)/2+4,ox,oy,false)
  leg(p.foot,true)
  // A split black surcoat over the cuirass.
  const skirt=min(11,-by-3)
  poly([[bx-7,by-6],[bx+6,by-5],[bx+10,by+skirt-5],[bx+6,by+skirt-7],
    [bx+1,by+3],[bx-9,by+skirt],[bx-15,by+skirt-4]],steel[0])
  poly([[bx-7,by-1],[bx,by],[bx-9,by+skirt-1],[bx-14,by+skirt-4]],red[2])
  path([[bx-8,by+2],[bx-13,by+skirt-4],[bx-10,by+skirt-3],[bx,by]],gold[2])
  line(bx-9,by+3,bx-12,by+skirt-5,red[4],2)
  line(bx+4,by-1,bx+9,by+skirt-6,gold[2])
  // Blackened steel, lit from above and right.
  poly([[sx-9,sy],[sx+6,sy-2],[sx+10,sy+4],[bx+6,by],[bx+2,by+2],[bx-8,by]],ink)
  poly([[sx-7,sy+2],[sx+6,sy],[sx+8,sy+5],[bx+6,by-2],[bx-7,by-1]],steel[1])
  poly([[sx-6,sy+1],[sx+7,sy],[sx+7,sy+7],[bx+2,by-5],[sx-4,sy+7]],steel[2])
  path([[sx-4,sy+5],[sx+3,sy+9],[sx+8,sy+5]],steel[0],3)
  path([[sx-4,sy+4],[sx+3,sy+8],[sx+8,sy+4]],steel[4])
  path([[sx-3,sy+2],[sx+3,sy+5],[sx+7,sy+2]],gold[3])
  for(let j=0;j<3;j++){
    const x=lerp(sx,bx,.54+j*.11)
    const y=by-7+j*2
    path([[x-4,y],[x+2,y+2],[x+5,y]],steel[0],2)
    path([[x-1,y],[x+2,y+1],[x+4,y]],steel[3])
  }
  line(bx-7,by-2,bx+6,by-3,aubergine,4)
  line(bx-7,by-3,bx+6,by-4,gold[2])
  for(let j=-5;j<6;j+=3)dot(bx+j,by-2,gold[3])
  rect(bx,by-4,5,4,gold[1]);rect(bx+1,by-4,3,4,gold[3])
  rect(bx+2,by-3,2,2,red[2]);dot(bx+2,by-3,red[5]);dot(bx+1,by-4,gold[4])

  // Popped collar, two loose locks, one bright eye, and a ruby clasp.
  const X=round(sx+3+p.tilt*1.48), Y=round(sy-9+p.bend*4+max(0,p.tilt*.45))
  const flutter=sin(wave)*2
  poly([[sx-8,sy+9],[sx-20,sy-10],[sx-10,sy-9],[sx+1,sy-3],[sx+12,sy-7],[sx+7,sy+3],[sx+2,sy+7]],red[0])
  poly([[sx-6,sy+4],[sx-19,sy-9],[sx-4,sy-6],[sx+2,sy+2],[sx+11,sy-6],[sx+6,sy+5]],red[3])
  path([[sx-7,sy+1],[sx-14,sy-8],[sx-5,sy-5]],red[4],2)
  path([[sx-20,sy-10],[sx-12,sy-9],[sx-6,sy-7]],red[5])
  line(sx+11,sy-6,sx+8,sy,red[5])
  const hX=X-20-wind*6, hY=Y+5+flutter-wind*7
  poly([[X-3,Y-7],[X-9,Y-4],[X-14,Y-1],[hX+2,hY-4],[hX+6,hY],
    [hX-1,hY+3],[hX+8,hY+3],[hX+3,hY+7],[X-7,Y+7],[X-2,Y+4]],ink)
  path([[X-8,Y-3],[X-13,Y+1],[hX+3,hY-2],[hX+7,hY+1],[hX+1,hY+2]],'37253e',2)
  path([[X-7,Y+2],[X-12,Y+5],[hX+9,hY+3],[hX+6,hY+5]],'573d60')
  path([[X-8,Y-4],[X-12,Y-1],[hX+4,hY-3]],'7a617f')
  stitch(head,X-9,Y-8,inks)
  rect(X+3,Y,4,1,'b1092a');dot(X+4,Y,ruby);dot(X+5,Y,'ff9466')
  dot(X+5,Y+5,pale);dot(X+4,Y+5,'f7e3db');dot(X+4,Y+4,ink);dot(X+3,Y+5,'fffefe')
  if((state==='hurt'&&n<3) || (state==='defeat'&&n>=1)){
    rect(X+3,Y,4,1,ink)
  }
  if(state==='drink'){
    line(X+4,Y,X+6,Y-1,ruby)
    dot(X+5,Y,'fff9ae')
    for(let i=0;i<5;i++){
      const angle=i*PI*.4+wave
      line(ox+cos(angle)*5,oy+sin(angle)*5,ox+cos(angle)*7,oy+sin(angle)*7,red[4])
    }
    oval(ox,oy,4,4,red[3]);oval(ox,oy,2,3,red[4]);dot(ox+1,oy-1,pale)
  }
  poly([[sx-15,sy-5],[sx-10,sy-5],[sx-6,sy-2],[sx+1,sy+1],[sx-4,sy+4],[sx-12,sy]],red[2])
  path([[sx-19,sy-9],[sx-13,sy-5],[sx-7,sy-4],[sx,sy]],red[4],2)
  path([[sx-17,sy-8],[sx-12,sy-6],[sx-8,sy-5]],red[5])
  // The main elbow bends through the wind-up. Its pauldron is deliberately
  // broad, darker than the blade and inlaid with a small gold bat motif.
  const extended=abs(u-sx)>13
  const elbowX=lerp(sx-6,u,.45)-(extended?1:4)
  const elbowY=lerp(sy+3,v,.47)+(v<sy?4:5)
  arm(sx-6,sy+3,elbowX,elbowY,u,v,true)
  const px=sx-7,py=sy+3
  oval(px,py,8,7,ink)
  oval(px,py-1,7,5,steel[2])
  poly([[px-7,py+1],[px-1,py-3],[px+6,py-1],[px+3,py+6],[px-4,py+4]],steel[1])
  path([[px-7,py],[px-5,py-4],[px,py-6],[px+5,py-4],[px+7,py-1]],gold[2])
  path([[px-4,py-4],[px,py-5],[px+4,py-4]],steel[4])
  line(px-4,py-4,px-2,py-5,steel[5])
  path([[px-7,py+2],[px-2,py+5],[px+2,py+5],[px+6,py+2]],gold[1],2)
  path([[px-7,py+1],[px-2,py+4],[px+2,py+4],[px+6,py+1]],gold[3])
  for(const s of [-1,1]){
    line(px,py+1,px+5*s,py-2,gold[2])
    line(px+2*s,py,px+4*s,py,gold[1])
    dot(px+4*s,py-2,gold[4])
  }
  rect(px-1,py-1,3,3,red[2]);dot(px,py,ruby);dot(px,py-1,'ffab95')
  // High collar folds overlap the chest and the near shoulder.
  path([[sx-1,sy-1],[sx+2,sy+1],[sx+7,sy+1],[sx+10,sy-3]],red[1],3)
  path([[sx,sy-1],[sx+3,sy+1],[sx+7,sy],[sx+10,sy-4]],red[4])
  poly([[sx+3,sy],[sx+6,sy+3],[sx+3,sy+6],[sx+1,sy+3]],gold[2])
  line(sx+3,sy,sx+5,sy+2,gold[4])
  rect(sx+3,sy+2,2,3,red[3]);dot(sx+3,sy+2,'ffce9d')
  // A tapered silver blade, fluted guard and a pommel matching the clasp.
  const at=(d,h=0)=>[u+cos(a)*d-sin(a)*h,v+sin(a)*d+cos(a)*h]
  const len=35
  line(...at(-7),...at(6),ink,4)
  line(...at(-6),...at(6),gold[1],2)
  line(...at(-5,-1),...at(3,-1),gold[3])
  oval(...at(-7),2,2,gold[2]);dot(...at(-7,-1),gold[4]);dot(...at(-7),red[4])
  // Sword fist
  oval(u,v,3,3,steel[0]);rect(u-2,v-2,4,4,steel[2])
  line(...at(-1,-2),...at(1,-2),steel[4]);dot(...at(1,-2),steel[5])
  line(...at(-1,1),...at(1,1),steel[3])
  poly([at(4,-2),at(10,-2),at(31,-1),at(len),at(31,1),at(10,2),at(4,2)],'bac1df')
  line(...at(5,1),...at(30,1),'6e638d')
  line(...at(5),...at(18),steel[2])
  line(...at(5,-1),...at(len-3,-1),'fffdf0')
  line(...at(28),...at(len),'ffffee')
  for(const d of [-1,1]){
    path([at(7),at(4,d*4),at(5,d*6),at(8,d*7)],ink,3)
    path([at(7),at(4,d*4),at(5,d*6),at(8,d*7)],gold[2],2)
    path([at(6),at(4,d*4),at(5,d*6)],gold[4])
    dot(...at(8,d*7),gold[3])
  }
  oval(...at(5),2,2,gold[3]);dot(...at(5),red[3]);dot(...at(5,-1),pale)
  if((state==='counter'||state==='airCounter') && n<7){
    const [x,y]=at([14,18,24,28,34,32,28][n])
    const r=[3,6,5,3,5,3,1][n]
    line(...at(8,1),...at(31,1),'2baac6')
    line(...at(11,-1),...at(34,-1),'bcffff',2)
    line(...at(9),...at(len),'ffffff')
    poly([[x-r,y],[x,y-r-2],[x+r,y],[x,y+r+2]],'50e5fd')
    poly([[x-r+1,y],[x,y-r],[x+r-1,y],[x,y+r]],'eaffff')
    line(x-1-r,y,x+r+1,y,'ffffff')
    line(x,y-r-3,x,y+r+3,'ffffff')
    // Reflected light across the shoulder and the collar.
    line(px+5,py-4,px+7,py-1,'91e6f4')
    line(sx+7,sy,sx+10,sy-4,'c9f9ff')
  }
  if((state==='salute'&&n>=6)||(state==='lower'&&n<3)){
    const k=state==='salute'?n-6:n+2
    const [x,y]=at(10+k*6)
    const r=[1,3,4,3,1][k]
    line(x-r,y,x+r,y,'ffffee')
    line(x,y-r-1,x,y+r+1,'fffccf')
    dot(x+1,y-1,'a2f9fd')
  }
  if(state==='reign'||(state==='crown'&&n>=2)){
    const x=X-2,y=round(Y-7-(state==='crown'?(7-n)*2:0))
    poly([[x-7,y],[x-10,y-9],[x-5,y-5],[x,y-11],[x+5,y-5],[x+9,y-9],[x+6,y]],gold[1])
    path([[x-7,y-1],[x-9,y-8],[x-4,y-4],[x,y-10],[x+5,y-4],[x+9,y-8],[x+6,y]],gold[3])
    line(x-7,y,x+6,y,gold[4]);rect(x-7,y-3,14,2,gold[2])
    for(const [d,c] of [[-5,'fa3e77'],[0,'ffbc44'],[5,'71ffff']]){
      oval(x+d,y-3,1,d===0?2:1,c)
      dot(x+d,y-4,'fffeff')
    }
    if(state==='reign'&&n<3){
      const size=[1,3,1][n]
      line(x-size,y-11,x+size,y-11,pale)
      line(x,y-11-size,x,y-11+size,pale)
    }
  }

  // Wrap the entire silhouette in a single-pixel line, preserving highlights.
  for(let y=1;y<H;y++)for(let x=1;x<W-1;x++){
    if(f.at(x,y)){
      pen.dot(x-1,y,ink);pen.dot(x+1,y,ink);pen.dot(x,y-1,ink);pen.dot(x,y+1,ink)
    }
  }
  pen.blit(f,0,0)
  if(p.sweep){
    const from=(p.sweep>0?[1.18,1.58,.76,.33]:[.122,.62,.94,.73])[n-2]
    const alpha=n===2?.66:n===3?1:n===4?.89:.39
    for(let k=0;k<=128;k++){
      const phase=k/128
      const angle=a-p.sweep*from*(1-phase)
      const reach=len-6*(1-phase)**2
      const end=(r)=>point([u+cos(angle)*r,v+sin(angle)*r])
      for(const [offset,width,c,opacity] of [[4,5,'cf1652',.34],[1,3,'ff3052',.73],[0,1,'ffada3',.9],[-1,0,'fffdeb',1]]){
        const shade=parseInt(c,16)*256+round(255*opacity*phase*alpha)
        pen.line(...end(reach-offset),...end(reach-offset-width*phase),shade)
      }
    }
  }
  if((state==='counter'||state==='airCounter') && n>=2 && n<=5){
    // Unlike the red swinging edge, this streak points along the returning blade.
    for(const side of [-1,1]){
      const tail=[8,17,28,16][n-2]
      pen.line(...point(at(34-tail,7*side)),...point(at(35,2*side)),0x38caf9ac,2)
      pen.line(...point(at(34-tail*.62,5*side)),...point(at(35,2*side)),0xc4fdffde)
      pen.line(...point(at(36,side)),...point(at(38,0)),'dfffff')
    }
  }
  if(state==='defeat'&&n>=4){
    const ash=new Pixels(W,H), rnd=random(99)
    for(let y=0;y<H;y++)for(let x=0;x<W;x++){
      const c=pen.at(x,y)
      if(!c)continue
      const age=(H-y+rnd(13))-(7-n)*13
      if(age<=0)ash.dot(x,y,c)
      else if(age<28&&rnd(4)===1)
        ash.dot(x+rnd(age)-age*.6,y-rnd(age*2),rnd(4)?red[4]:gold[3])
    }
    return ash
  }
  return pen
}

const sheet=new Pixels(W*8,H*poses.length)
poses.forEach((state,row)=>{
  for(let n=0;n<8;n++){
    const cell=paint(state,n)
    sheet.blit(cell,W*n,H*row)
  }
})
sheet.save('vampire')

// Eight wing positions. A few silhouettes peel away from the travelling cloak.
const bats=new Pixels(8*26,20)
for(let i=0;i<8;i++){
  const x=i*26+13, y=10
  const spread=[10,11,12,10,7,9,10,9][i]
  const tip=[-8,-4,0,4,8,5,0,-6][i]
  const elbow=[-5,-4,-1,1,3,2,-2,-5][i]
  for(const s of [-1,1]){
    const root=[x+s,y], joint=[x+5*s,y+elbow]
    const end=[x+spread*s,y+tip]
    bats.poly([root,joint,end,[x+(spread-2)*s,y+tip+2],[x+5*s,y+elbow+3],
      [x+4*s,y+elbow+5],[x+2*s,y+2],[x,y+3]],ink)
    bats.path([root,joint,end],red[3])
    bats.line(...joint,x+6*s,y+elbow+2,red[1])
    bats.dot(...joint,red[5])
    bats.line(x+s,y-2,x+2*s,y-4,ink,2)
  }
  bats.oval(x,y,2,3,ink)
  bats.dot(x+1,y-1,'ff8168')
  bats.dot(x-1,y-1,ruby)
}
bats.save('nightflight')


// Moonlit wings for the much shorter double dash. Pick out the leading
// edges and the two ears even on frames with both wings folded down.
const host=new Pixels(8*32,24)
for(let i=0;i<8;i++){
  const x=i*32+16,y=12
  const spread=[12,14,15,12,8,10,14,13][i]
  const tip=[-10,-6,0,6,10,6,-1,-8][i]
  const elbow=[-6,-5,-2,1,4,2,-3,-5][i]
  for(const s of [-1,1]){
    const a=[x+2*s,y-1],b=[x+7*s,y+elbow],c=[x+spread*s,y+tip]
    const claw=[x+6*s,y+elbow+5]
    host.poly([a,b,c,[x+(spread-3)*s,y+tip+2],[x+7*s,y+elbow+2],claw,
      [x+3*s,y+2],[x+2*s,y+4]],'0d0a21')
    host.path([a,b,c],'4f5ea2',2)
    host.path([a,[b[0],b[1]-1],c],'7fe5ff')
    host.line(...b,...claw,'304173')
    host.dot(b[0],b[1]-1,'e1fff6')
    host.line(x+s,y-1,x+3*s,y-5,ink,2)
    host.dot(x+3*s,y-5,'7fe5ff')
  }
  host.oval(x,y,3,4,ink)
  host.line(x-1,y-3,x+1,y-3,'797fb7')
  for(const s of [-1,1]) host.dot(x+s*2,y-1,'ffaf66')
}
host.save('wingflight')
