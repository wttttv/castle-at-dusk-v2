// Court backdrops. All six structures touch the same stone course as the
// combatants. Their darker outlines sit behind the parry and damage layers.
import { Pixels, mix, random } from './pixels.mjs'
const { round, PI, cos, sin, sqrt, abs, max, min }=Math
const TAU=2*PI, ink='0b0a1c', dusk='171431', slate='302744', brass='704443', amber='b6704d', gold='efbd75'
const W=608,H=320,X=W/2, R=random(817)
const rad=(x,y,r,a)=>[x+r*cos(a),y+r*sin(a)]
const rh=(p,x,y,w,h,c)=>p.poly([[x,y-h],[x+w,y],[x,y+h],[x-w,y]],c)
const ray=(p,x,y,r,s,a,c,b=1)=>p.line(...rad(x,y,r,a),...rad(x,y,s,a),c,b)
function socket(p,x,y,w,h,c){
  p.rect(x-w-2,y-2,2*w+4,h+4,ink);p.rect(x-w,y,2*w,h,c)
  p.line(x-w,y,x+w,y,mix(c,gold,.4),2)
  p.rect(x-w+1,y+h-3,2*w-2,3,mix(c,ink,.5))
  for(let s of [-1,1])p.rect(x+s*(w-4)-1,y+2,3,3,amber)
}
function pillar(p,x,y,w,core,edge){
  p.rect(x-w,y,w*2,320-y,ink);p.rect(x-w+3,y,w*2-6,320-y,core)
  for(let s of [-1,1]){
    p.rect(x+s*(w-5),y,2,320-y,edge)
    p.rect(x+s*(w-10),y,4,320-y,ink)
  }
  for(let j=y+20;j<301;j+=43){
    p.line(x-w+3,j,x+w-4,j,ink,2);p.line(x-w+8,j+1,x+w-8,j+1,edge)
  }
  for(let [v,k] of [[y,3],[y+12,1],[289,2],[301,5],[312,8]])socket(p,x,v,w+k,7,core)
}
function pennant(p,x,y,w,h,body,hi,pattern){
  let base=y+h
  p.line(x-w-11,y,x+w+11,y,ink,7);p.line(x-w-10,y,x+w+10,y-1,amber,2)
  for(let s of [-1,1])rh(p,x+s*(w+9),y,4,7,gold)
  for(let n of [-1,0,1])p.rect(x+(w-6)*n-3,y-3,6,14,hi)
  p.poly([[x-w,y+6],[x+w,y+6],[x+w,base-22],[x,base],[x-w,base-22]],ink)
  p.poly([[x-w+2,y+7],[x+w-2,y+7],[x+w-2,base-23],[x,base-3],[x-w+2,base-23]],body)
  for(let s of [-1,1]){
    for(let i=0;i<3;i++){
      const u=x+s*(w-9-i*8)
      p.rect(u,y+8,4,h-36+i*5,mix(body,ink,.12+i*.1))
    }
    const hem=[[x+s*(w-5),y+9],[x+s*(w-5),base-24],[x,base-8]]
    p.path(hem,hi,2)
    for(let j=0;j<5;j++)p.dot(x+s*(w-10),y+17+11*j,amber)
  }
  const v=y+round(h*.45)
  if(pattern===0){
    p.poly([[x-12,v-8],[x,v-14],[x+12,v-8],[x+9,v+6],[x,v+15],[x-10,v+6]],hi)
    rh(p,x,v,9,10,body);p.line(x,v-9,x,v+9,gold);p.line(x-6,v-3,x+6,v-3,gold,2)
  }else if(pattern===1){
    for(let s of [-1,1])p.poly([[x,v],[x+s*6,v-5],[x+s*17,v-4],[x+s*10,v-1],[x+s*11,v+6],[x+s*4,v+4],[x,v+13]],hi)
    rh(p,x,v+2,4,9,gold)
  }else{
    rh(p,x,v,10,14,hi);rh(p,x,v,7,9,body);rh(p,x,v,3,6,gold)
  }
}
function rose(p,x,y,r){
  for(let j=0;j<7;j++){
    const a=TAU*j/7
    p.oval(...rad(x,y,r*.54,a),round(.5*r),round(.58*r),'541735')
    p.oval(...rad(x,y,r*.6,a),round(.4*r),round(.4*r),'a72c4c')
  }
  p.oval(x,y,r*.77,r*.77,'621736')
  let path=[]
  for(let j=0;j<17;j++)path.push(rad(x,y,(17-j)/17*r*.83,.69*j))
  p.path(path,'d94a61',2)
  p.path(path.slice(-6),'f88a76')
}
function garden(p){
  const fence=235
  for(let y of [fence+8,fence+22,fence+70]){
    p.rect(0,y,W,7,ink);p.rect(0,y+1,W,2,'57706b')
  }
  for(let x=6;x<W;x+=20){
    p.line(x,fence-8,x,320,ink,6);p.line(x-1,fence-8,x-1,320,'3c4956',2)
    rh(p,x,fence-5,6,12,ink);rh(p,x-1,fence-5,3,9,'466468')
    p.line(x,fence+25,x+20,fence+62,'172132',3)
    p.line(x+20,fence+25,x,fence+62,'172132',3)
  }
  for(let side of [-1,1]){
    const x=X+side*263
    pillar(p,x,154,22,'222035','48525b')
    socket(p,x,141,32,12,'323349')
    p.oval(x,129,20,20,ink);p.oval(x,128,16,16,'303348')
    rh(p,x,111,12,33,ink);rh(p,x,104,8,21,'434959')
  }
  // An espalier arches over the centre, with twisted woody stems.
  for(let n=0;n<3;n++){
    const r=175+16*n
    const path=[[X-r,320]]
    for(let k=0;k<=64;k++)path.push(rad(X,234,r,PI+k*PI/64))
    path.push([X+r,320]);p.path(path,ink,9);p.path(path,'354452',3)
    for(let i=0;i<=36;i++){
      const a=PI+i*PI/36
      if(n!==2)ray(p,X,234,r,r+16,a,ink,5)
      const [x,y]=rad(X,234,r+9*sin(i*.7+n),a)
      for(let j=0;j<9;j++){
        const u=x+R(26)-13,v=y+R(28)-14
        p.poly([[u-8,v+6],[u-3,v-7],[u+11,v-11],[u+7,v+1]],['162030','1b4144','286150'][R(3)])
        p.line(u-5,v+4,u+9,v-9,j%2?'346a5a':'235449')
      }
      if(R(4)===1)rose(p,x,y,5+R(7))
    }
  }
  for(let i=0;i<160;i++){
    const x=R(W),y=319-R(18)-round(52*(.5+.5*cos(x*.047))**3)
    p.poly([[x-15,320],[x-11,y+4],[x+7,y-14],[x+14,320]],['182638','173436','1a4244'][R(3)])
    const sprig=mix('183141','43846b',R(30)/30)
    p.line(x-4,y+12,x+6,y-9,sprig)
    p.line(x+3,y,x+8,y-2,sprig)
    p.line(x+1,y+4,x-4,y-3,sprig)
    if(R(5)===0)rose(p,x,y,5+R(5))
  }
}
function observatory(p){
  const y=170
  for(let s of [-1,1]){
    const x=X+s*230
    pillar(p,x,89,20,dusk,'514056')
    socket(p,x,86,32,7,brass)
    p.line(x,74,X+s*70,310,ink,23)
    p.line(x,74,X+s*70,310,brass,8)
    rh(p,x,70,19,45,ink);rh(p,x,70,14,37,brass);rh(p,x,70,11,30,dusk);rh(p,x,70,5,20,amber)
    pennant(p,x+s*35,128,24,138,'2c2046','996449',2)
  }
  for(let [r,c] of [[150,ink],[146,brass],[143,amber],[142,dusk],[138,brass],[136,'11122f'],[117,brass],[114,'151532'],[92,'4a3c58'],[91,dusk]])p.oval(X,y,r,r,c)
  for(let i=0;i<120;i++){
    const a=i*TAU/120
    ray(p,X,y,133,i%5?130:124,a,i%5?'66445a':gold,i%5?1:2)
    if(i%10===0){
      rh(p,...rad(X,y,108,a),6,9,brass)
      rh(p,...rad(X,y,108,a),3,6,gold)
    }
    if(i%15===0)ray(p,X,y,25,85,a,'433250',3)
  }
  for(let j=0;j<164;j++){
    const r=R(99),a=R(1024)*TAU/1024
    p.dot(...rad(X,y,r,a),j%3?'997563':'524663')
  }
  for(let i=0;i<2;i++){
    let orbit=[]
    for(let j=0;j<=96;j++){
      const a=j*TAU/96
      orbit.push([X+cos(a)*85,y+sin(a)*37+cos(a)*(i?49:-49)])
    }
    p.path(orbit,'926049',2)
  }
  for(let i=0;i<12;i++)ray(p,X,y,18,37+i%2*13,i*TAU/12,amber,3)
  p.oval(X,y,25,25,ink);p.oval(X,y,22,22,amber);p.oval(X,y,18,18,'a45d4c')
  rh(p,X,y,13,24,gold)
}
function eyrie(p){
  // Stone ravens look inwards from either side of the open skyline.
  for(let s of [-1,1]){
    const x=X+231*s,v=192
    const a=(u,y)=>[x+u*s,v+y]
    pillar(p,x,210,29,'22213a','4c3a55')
    for(let w of [0,1,2])socket(p,x,205+w*8,43-4*w,7,'413149')
    pennant(p,x,225,19,91,'2e2453','906577',1)
    p.poly([a(-17,5),a(-34,-35),a(-29,-67),a(-12,-79),a(16,-54),a(27,-9),a(32,12)],ink)
    for(let j=0;j<9;j++){
      const h=49+j*10
      const poly=[a(2,-40),a(29+j*3,-h),a(62-j*4,-h-18),a(31-j*2,-9),a(6,0)]
      p.poly(poly,ink)
      p.poly([a(5,-40),a(30+j*3,-h+1),a(56-j*4,-h-11),a(25-j*2,-18)],j%2?'373250':'2a2443')
      p.line(...a(16,-30),...a(55-j*4,-h-10),'544568',2)
    }
    p.poly([a(-4,-50),a(-19,-91),a(-40,-99),a(-55,-87),a(-77,-71),a(-53,-70),a(-43,-49),a(-19,-26)],ink)
    p.poly([a(-7,-57),a(-21,-88),a(-40,-95),a(-54,-83),a(-40,-56),a(-19,-32)],'393351')
    p.poly([a(-48,-81),a(-72,-73),a(-49,-73),a(-39,-78)],'866054')
    p.line(...a(-49,-88),...a(-31,-83),ink,6)
    p.line(...a(-45,-85),...a(-39,-84),'ce8361',2)
    for(let j=0;j<5;j++)p.path([a(-34+j*2,-37+j*7),a(-19,-24+j*6),a(4,-38+j*7)],'47425b',3)
    for(let j=0;j<3;j++)p.path([a(-17+j*13,-1),a(-19+j*13,12),a(-27+j*13,14)],'625061',6)
  }
}

function belfry(p){
  for(let s of [-1,1]){
    let x=X+s*211
    pillar(p,x,46,26,'3a2030','714042')
    for(let i=0;i<4;i++)socket(p,x,62+57*i,32,9,brass)
    p.line(x,155,X+s*92,38,ink,23);p.line(x,155,X+s*92,38,brass,15)
    p.line(x,150,X+s*92,33,amber,2)
    pennant(p,x+s*47,80,30,162,'521c2a','ba7042',2)
  }
  socket(p,X,23,282,29,'542a31')
  socket(p,X,16,288,10,'5b353b')
  for(let i=0;i<27;i++)rh(p,X-260+i*20,38,4,7,amber)
  for(let x of [X-114,X,X+114]){
    p.rect(x-4,51,9,103,ink)
    for(let j=52;j<150;j+=17){
      p.rect(x-6,j,14,13,brass);p.rect(x-3,j+2,8,7,ink)
      p.line(x-6,j+1,x+6,j+1,amber,2)
    }
  }
  for(let k of [0,2,1]){
    const x=X+(k-1)*114,y=k===1?116:150,r=k===1?106:57
    const a=(u,v)=>[x+round(u*r),y+round(v*r)]
    p.oval(x,y,r*.36,r*.29,ink)
    p.oval(x,y,r*.29,r*.22,amber)
    p.oval(x,y,r*.19,r*.15,dusk)
    const shape=[a(-1,1.42),a(-.78,1.18),a(-.63,.43),a(-.48,.21),a(0,.1),
      a(.48,.21),a(.63,.43),a(.78,1.18),a(1,1.42)]
    p.path(shape,ink,10);p.poly(shape,'663033')
    p.poly([a(-.56,.39),a(-.25,.25),a(-.39,1.37),a(-.85,1.37)],'9a5139')
    p.poly([a(.35,.25),a(.62,.44),a(.75,1.22),a(.32,1.33)],'401f2d')
    for(let [v,w] of [[.29,.49],[.43,.62],[1.08,.72],[1.19,.8],[1.4,.99]]){
      p.line(...a(-w,v),...a(w,v),ink,6)
      p.line(...a(-w,v-.02),...a(w,v-.02),amber,2)
    }
    for(let j=-2;j<=2;j++){
      rh(p,...a(j*.25,.74),11,23,brass)
      rh(p,...a(j*.25,.74),6,17,amber)
      rh(p,...a(j*.25,.74),4,13,'522838')
    }
    p.oval(...a(0,1.46),r,r*.14,ink)
    p.oval(...a(0,1.48),r*.84,r*.10,brass)
    p.oval(...a(0,1.51),r*.26,r*.23,ink)
    p.oval(...a(0,1.51),r*.22,r*.2,'7e4136')
  }
}
function library(p){
  const jade='539894',dark='183341',leaf='89c9be'
  for(let s of [-1,1]){
    let x=X+s*232
    pillar(p,x,70,21,dark,'355262')
    socket(p,x,61,30,10,brass)
    rh(p,x,44,16,31,ink);rh(p,x,44,11,26,brass);rh(p,x,44,7,19,jade)
    for(let r=0;r<3;r++) {
      const y=95+r*65
      p.rect(x-47,y,94,58,ink)
      for(let j=0;j<12;j++){
        const color=[dark,brass,'344265','235462','544465'][R(5)]
        let u=x-45+7*j, v=y+9+R(19)
        p.rect(u,v,6,y+58-v,color)
        for(let base of [v+3,v+7,y+52])p.rect(u+1,base,4,2,mix(color,gold,.4))
      }
      socket(p,x,y+58,55,7,'3f3040')
    }
  }
  for(let [r,c] of [[135,ink],[132,brass],[129,dark],[126,amber],[125,'192338'],[99,jade],[98,dark],[95,ink],[92,'142637']])p.oval(X,153,r,r,c)
  for(let j=0;j<28;j++){
    const a=j*TAU/28
    rh(p,...rad(X,153,113,a),j%7?3:6,j%7?5:10,j%7?jade:gold)
  }
  p.oval(X,124,61,61,'315a67');p.oval(X,124,56,56,jade);p.oval(X+20,107,52,52,'142637')
  for(let j=0;j<25;j++)rh(p,X+R(65),85+R(58),1,2,j%2?gold:jade)
  rh(p,X+14,112,7,18,leaf);rh(p,X+14,112,14,5,leaf)
  // Open illuminated folio on an oak lectern.
  pillar(p,X,232,57,dark,jade);socket(p,X,278,96,12,'383049')
  socket(p,X,293,119,13,'4d3546');socket(p,X,307,142,14,'3a2841')
  for(let s of [-1,1]){
    const a=(u,v)=>[X+s*u,v]
    const page=[a(0,207),a(37,189),a(138,171),a(158,224),a(31,248),a(0,264)]
    p.path(page,ink,14);p.path(page,amber,8)
    p.poly(page,'6f6556')
    for(let k=0;k<5;k++)p.path([a(0,261-k*2),a(32,245-k*2),a(155,221-k*2)],k%2?brass:gold)
    p.poly([a(0,206),a(43,182),a(132,163),a(145,212),a(37,231),a(0,249)],'ae9269')
    for(let j=0;j<6;j++){
      const y=207+j*5
      p.line(...a(32,y-9),...a(88+R(32),y-23),brass,2)
    }
    rh(p,...a(18,216),6,11,brass)
    rh(p,...a(18,216),4,8,dark)
  }
  rh(p,X,246,11,29,brass);rh(p,X,246,6,25,jade)
}
function ice(p){
  for(let n=0;n<3;n++)for(let j=-6;j<=6;j++){
    const x=X+44*j+R(17)-9
    const h=(n===0?122:n===1?58:19)+R(n===0?72:45)+round(103*abs(j)/6)*(n===0?1:.5)
    const stem=320-h
    const tip=x+R(50)-25
    const w=14+R(17)
    const color=n===0?'24336b':n===1?'28407e':'1e315d'
    const polygon=[[x-w,320],[x-w,stem+52],[tip,stem],[x+w,stem+39],[x+w,320]]
    p.poly(polygon,color);p.path(polygon,ink,3)
    p.poly([[x-w+2,319],[x-w+2,stem+53],[tip,stem+4],[x+2,stem+54]],mix(color,'5597bc',.5))
    p.poly([[x+2,stem+54],[tip,stem+4],[x+w-2,stem+40]],'4274a5')
    p.line(x+2,stem+54,tip,stem+3,'83c9e6',2)
    p.line(x-w+1,stem+52,tip,stem+2,'599acb',2)
    for(let k=0;k<3;k++)p.dot(x-w+3+R(w),stem+47+R(28),'95ccec')
  }
  // An engraved ice disc held between two frozen lances.
  for(let s of [-1,1]) {
    const x=X+s*139
    pillar(p,x,104,17,'162245','324369')
    rh(p,x,76,15,62,ink);rh(p,x,76,12,56,'496ca3');rh(p,x,76,7,51,'26285a')
    rh(p,x,76,3,33,'94d1f6');socket(p,x,109,30,8,'384d6e')
  }
  for(let [r,c] of [[114,ink],[110,'3f5682'],[105,'212952'],[97,'659bcd'],[95,'1a2550']])p.oval(X,142,r,r,c)
  for(let j=0;j<8;j++){
    const a=j*PI/4
    ray(p,X,142,12,86,a,'4d73a8',4)
    for(let s of [-1,1]){
      p.line(...rad(X,142,42,a),...rad(X,142,77,a+s*.29),'5478a7',3)
      p.line(...rad(X,142,64,a),...rad(X,142,85,a+s*.15),'709ec5',3)
    }
    rh(p,...rad(X,142,104,a),5,7,'8cbfe2')
  }
  rh(p,X,142,31,54,ink);rh(p,X,142,26,48,'4b80bd');rh(p,X,142,18,36,'1f2958')
  rh(p,X,142,8,25,'86cfea')
}
const atlas=new Pixels(W,H*6)
for(let [n,draw] of [garden,observatory,eyrie,belfry,library,ice].entries()){
  const p=new Pixels(W,H)
  draw(p)
  atlas.blit(p,0,H*n)
}
atlas.save('courts')
