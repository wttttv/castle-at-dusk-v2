// Three wings of the crown. Native scale on the props, half resolution in the distance.
import { Pixels, mix, random } from './pixels.mjs'
const { round, PI, sin, cos, abs, max, min, sqrt } = Math
const rng=random(8901)
const coal='0f1024', iron='242139', blue='3a3b66', grey='747da6', trim='c8e3ed'
const wood='462539', bronze='9e5541', amber='fa9849', gold='ffe488', white='fff9da'
const violet='5b375f', plum='9a4564', red='ff3d49', jade='41eae2', frost='cbfffb'
const teal=['0d1226','132337','153844','1e5057','3b7c6d','82b874']
const petals=['5b2050','b03561','fa6271','ffc586']
const aster=['3a1c50','6c4280','a376cb','ffe0bb']
const metal=[coal,iron,'483043','824548','bd6d46',amber,gold]
const ruby=[coal,'581733','89254c','b43552','f24c4e','ff9473',white]
const moon=[coal,'1f2142','393764','5a6090','8699c9','a7ddf0',white]
const rad=(x,y,r,a)=>[x+cos(a)*r,y+sin(a)*r]
const kite=(p,x,y,w,h,c)=>p.poly([[x,y-h],[x+w,y],[x,y+h],[x-w,y]],c)
function flower(p,x,y,pal,scale=1){
  for(let n=0;n<6;n++) {
    const a=PI*n/3
    const tip=rad(x,y,scale*6,a)
    p.poly([rad(x,y,scale,a),rad(x,y,scale*3,a-.65),tip,rad(x,y,scale*4,a+.68)],pal[n%2])
    p.line(x,y,...tip,pal[2],scale)
  }
  kite(p,x,y,2*scale,3*scale,pal[3])
  p.dot(x,y,white)
}
function vine(p,x,y,dy,shade=0) {
  const phase=rng(5),dir=rng(2)?-1:1
  let a=x
  for(let j=0;j<dy;j++){
    const t=j*.09+phase
    const u=x+round(4*sin(t)+8*sin(t*.4))*dir
    p.rect(u,y+j,2,2,teal[3-shade])
    if(j%8===0){
      const s=j%16?-1:1
      const w=4+rng(8),h=5+rng(7)
      p.poly([[u,y+j],[u+w*s,y+j+h],[u+s*5,y+j]],teal[4-shade])
      p.line(u,y+j,u+s*round(w*.8),y+j+h-2,teal[2-shade])
    }
    if(!shade&&j%29===24)flower(p,u,y+j,rng(3)?petals:aster)
    a=u
  }
  if(!shade)flower(p,a,y+dy,petals)
}
const bower=new Pixels(288,272)
for(let i=0;i<80;i++){
  const x=rng(288),y=rng(35),w=4+rng(22)
  bower.oval(x,y,w,round(w*.8),teal[rng(3)])
}
for(let i=0;i<21;i++){
  const x=rng(288),dy=32+round((.14+(abs(x-144)/144)**2)*(30+rng(136)))
  vine(bower,x,rng(20),dy,1)
}
for(let i=0;i<13;i++){
  const x=15+rng(258)
  vine(bower,x,rng(15),17+round((.11+(abs(x-144)/144)**2)*(38+rng(164))))
}
for(let i=0;i<560;i++){
  const x=rng(288),y=rng(32)
  bower.oval(x,y,3+rng(4),2+rng(3),teal[1+rng(4)])
  if(!rng(19))flower(bower,x,y,petals)
}
bower.save('bower')
const border=new Pixels(256,36)
for(let i=0;i<95;i++){
  const x=rng(256),y=27+rng(10)
  border.oval(x,y,5+rng(6),2+rng(5),teal[1+rng(3)])
  const dx=rng(19)-9,dy=rng(19)
  border.poly([[x,y],[x+dx,y-dy-5],[x+dx+2,y-dy+7]],teal[3+rng(3)])
  if(!rng(5))flower(border,x+dx,y-dy,petals)
}
border.save('roses')
const woods=new Pixels(512,230)
for(let y=0;y<230;y++){
  const sky=mix('16213b','80c4b0',round(y/4)*4/134)
  woods.rect(0,y,512,1,mix(sky,'172639',max(0,(y-125)/82)))
}
for(let i=0;i<175;i++) woods.rect(rng(512),rng(89),rng(5)+1,1,'92dabb')
for(let d=0;d<3;d++){
  const shade=['456775','2a495f','18314b'][d]
  for(let n=0;n<28;n++){
    const x=rng(512),y=42+d*36+rng(40)
    for(let i=0;i<130;i++){
      const r=round(i*.21*(i%13<3?.69:1)+rng(2))
      woods.rect(x-r,y+i,2*r+1,1,shade)
    }
    woods.rect(x-1,y,3,200,shade)
  }
}
for(let x=0;x<512;x+=8) {
  const y=178+rng(24)
  woods.oval(x,y,12+rng(17),15,teal[2])
  woods.oval(x,217,27,19,teal[1])
}
woods.save('winter')
function gear(p,x,y,r,n,a,pal,clock=false) {
  const point=(d,t)=>rad(x,y,d*r,t)
  const ring=(d,w,c)=>{
    let prev=point(d,0)
    for(let i=1;i<=128;i++){
      const q=point(d,PI*i/64)
      p.line(...prev,...q,c,w)
      prev=q
    }
  }
  for(let i=0;i<n;i++){
    const t=a+i*2*PI/n,k=PI/n
    p.poly([point(.8,t-k*.7),point(.99,t-k*.42),point(.99,t+k*.42),
      point(.8,t+k*.7)],pal[1])
    p.poly([point(.8,t-k*.54),point(.96,t-k*.31),point(.96,t+k*.31),point(.8,t+k*.6)],pal[3])
    p.line(...point(.95,t-k*.37),...point(.95,t+k*.3),pal[5])
    if(i%(n%6===0?3:2)===0) {
      p.line(...point(.22,t),...point(.73,t),pal[1],max(3,round(r*.14)))
      p.line(...point(.22,t),...point(.77,t),pal[3],max(2,round(r*.08)))
      p.line(...point(.28,t+.03),...point(.66,t+.03),pal[5])
    }
  }
  for(const [d,w,v] of [[.79,.21,1],[.79,.13,3],[.85,.024,5],[.70,.022,4],[.26,.11,1],[.24,.07,4],[.22,.02,6]])
    ring(d,max(1,round(w*r)),pal[v])
  if(clock){
    for(let i=0;i<60;i++){
      const t=PI*i/30
      p.line(...point(.67,t),...point(i%5?.63:.54,t),i%5?pal[4]:pal[6],i%5?1:3)
    }
    ring(.52,1,pal[3])
    for(const dir of [-1,1]) {
      const t=a*.32+dir*1.12-PI/2
      p.line(x,y,...point(.61,t),pal[1],4)
      p.line(x,y,...point(.6,t),pal[5],2)
      kite(p,...point(.42,t),3,5,pal[6])
    }
  }
  p.oval(x,y,round(r*.16),round(r*.16),pal[1])
  kite(p,x,y,round(r*.073),round(r*.14),pal[6])
}
const brass=new Pixels(192,192)
gear(brass,96,96,96,24,0,metal,true)
brass.save('astrolabe')
const cogs=new Pixels(512,64)
for(let i=0;i<8;i++)gear(cogs,32+i*64,32,31,12,i*PI/48,metal)
cogs.save('cogs')
const plume=new Pixels(192,32)
for(let i=0;i<6;i++) {
  const a=i/6*PI*2
  const p=new Pixels(32,32)
  const tip=rad(16,16,12,a)
  const root=rad(16,16,-11,a)
  p.poly([tip,rad(16,16,4,a-PI/2),root,rad(16,16,4,a+PI/2)],'7fcbe0')
  p.line(...root,...tip,white,2)
  p.line(16,16,...rad(16,16,6,a-1),frost)
  plume.blit(p,i*32,0)
}
plume.save('feathers')

// Three fragments of a broken crown — thorn, brass and feather.
// Row groups match REST, AIM, RELEASE and MIGRATE in CrownGuardian.
// Each cel is drawn from joints and separate petals, gears and wing bones.
const keepers=new Pixels(8*144,13*144)
for(let pose=0;pose<5;pose++)for(let realm=0;realm<3;realm++)for(let i=0;i<8;i++){
  // The queen alone has a fifth, travelling side-on pose.
  if(pose===4 && realm!==2)continue
  const p=new Pixels(144,144)
  const t=i*PI/4, u=i/7, bend=sin(u*PI)
  const ready=pose===1?u*u*(3-2*u):0
  const bloom=pose===2?[.55,1,.95,.8,.67,.4,.19,0][i]:0
  const travel=pose===3?bend:0
  const blink=pose===3?round(8*travel):0
  const swing=round(sin(t)*(pose===0?4:2))
  const eye=(x,y,r,pal)=>{
    const h=max(3,r-blink), itch=pose===1?0:swing
    const light=pose===1||pose===2
    p.oval(x,y,r+3,h+4,coal)
    p.oval(x,y,r+1,h+1,pal[3])
    p.oval(x,y,r,h,light?gold:pal[5])
    p.oval(x,y,r-3,h-1,light?pal[5]:pal[6])
    kite(p,x+itch*.5,y,light?2:3,h-1,coal)
    p.dot(x+1,y-3,white)
    p.rect(x-6,y-Math.min(5,h-1),3,3,white)
  }
  let top
  if(realm===0) {
    // Fold to a bud before the roots strike, then burrow under the tiles.
    const sink=round(124*travel*travel)
    const y=77+swing+round(17*ready-6*bloom)+sink
    for(let n=0;n<11;n++){
      const root=8+n*12
      const points=[[root,142],[root+10*sin(n+2),136],[root+13*sin(n),123],
        [72+24*cos(n+t),min(140,y+33)],[72,y+6]]
      p.path(points,coal,9);p.path(points,teal[3],6);p.path(points,teal[4],2)
      if(n%2) {
        const [x,v]=points[2]
        p.poly([[x,v],[x-11,v-20],[x+5,v-11]],teal[4])
        p.line(x,v,x-9,v-17,teal[5])
      }
    }
    for(const s of [-1,1]){
      const arm=[[72+s*25,138],[72+s*53,122],[72+s*62,103-35*ready],
        [72+s*(50+10*bloom),88-41*ready+12*travel]]
      p.path(arm,coal,8);p.path(arm,teal[3],5);p.path(arm,teal[5],1)
      const [x,v]=arm[3]
      p.poly([[x-s*4,v+5],[x+s*3,v+4],[x-s*9,v-14-20*ready]],teal[4])
      p.line(x+s,v+2,x-s*8,v-13-20*ready,ready>.55?gold:teal[5])
    }
    for(let j=0;j<7;j++){
      const a=j*PI*2/7+.05*sin(t)+.25*ready
      const v=(d,b=0)=>rad(72,y,d*(1+.17*bloom-.16*ready),a+b)
      p.poly([v(14,-.24),v(36,-.31),v(54),v(38,.33),v(16,.40)],coal)
      p.poly([v(20,-.26),v(36,-.24),v(52),v(38,.28),v(17,.2)],teal[3])
      p.path([v(17),v(36,-.1),v(50)],teal[5],2)
    }
    for(let n=0;n<2;n++)for(let j=0;j<8;j++){
      const a=j*PI/4+(n?0.33:0)+.07*sin(t)+(n?-.36:.24)*ready
      const d=(n?28:40)+3*sin(t+j)+10*bloom-9*ready
      const v=(dist,b=0)=>rad(72,y,dist*d,a+b)
      p.poly([v(.2),v(.76,-.54),v(1,-.2),v(.93),v(1,.23),v(.77,.52)],ruby[1])
      p.poly([v(.32),v(.74,-.45),v(.94,-.21),v(.87),v(.95,.22),v(.71,.44)],ruby[3])
      p.path([v(.46),v(.71,-.34),v(.94,-.21),v(.87),v(.95,.22)],ruby[4],3)
      p.path([v(.9,-.24),v(.87),v(.93,.18)],bloom>.5?gold:ruby[5])
      p.line(...v(.41,-.09),...v(.70,-.06),ruby[1],2)
    }
    // A whirl of anthers frames the restless eye; leaves keep the root
    // clusters tied to the ground during the budding animation.
    for(let n=0;n<11;n++){
      const a=n*PI*2/11+sin(t)*.12, tip=rad(72,y,17+2*(n%2)+5*bloom,a)
      p.line(...rad(72,y,11,a-.29),...tip,wood,3)
      p.line(...rad(72,y,12,a-.29),...tip,amber)
      kite(p,...tip,1,2,gold)
    }
    for(let s of [-1,1])for(let n=0;n<3;n++){
      let x=72+s*(29+12*n),v=130-5*n+round(2*sin(t+n))
      p.poly([[x-s*12,v+12],[x-s*12,v],[x+s*4,v-8],[x,v+6]],teal[1])
      p.poly([[x-s*10,v+9],[x-s*9,v],[x+s*2,v-5],[x-s*2,v+5]],teal[4])
      p.line(x-s*11,v+11,x+s*2,v-5,teal[5])
      if(n===1)flower(p,x-s*4,v+5,petals,.9)
    }
    eye(72,y,12,ruby)
    top=max(28,min(130,y-42+round(8*ready-5*bloom)))
  } else if(realm===1) {
    // Wind the clock with articulated hands. The inner and outer gears counter-rotate.
    const y=83+swing-round(7*ready)
    const spin=i*PI/96+.48*ready+1.6*travel
    gear(p,72,y,51,24,spin,metal,true)
    // Enamel hour cartouches and a small turning zodiac dial.
    for(let n=0;n<12;n++){
      const a=n*PI/6,b=rad(72,y,40,a),q=rad(72,y,30,a)
      p.line(...b,...q,moon[1],6)
      p.line(...b,...q,n%3?amber:'84cffd',n%3?2:3)
      p.dot(...q,white)
      if(n%3===0)kite(p,...b,3,4,gold)
      kite(p,...rad(72,y,25,a+.21*sin(t)),1,2,n%2?white:moon[4])
    }
    for(const s of [-1,1]){
      const lift=pose===2?.62+.30*sin(t*s):ready+.32*travel
      const x=72+s*47,v=y-1
      const a=(1.61-lift*2.85)
      const ax=x+round(16*s*cos(a)),ay=v+round(24*sin(a))
      const palm=[ax-round(14*s*sin(lift*PI)),ay+round(8-16*lift)]
      const arm=[[72+s*33,y-8],[x,v],[ax,ay],palm]
      p.path(arm,coal,15);p.path(arm,metal[3],11);p.path(arm,metal[5],3)
      gear(p,x,v,16,12,-2*spin,metal)
      p.oval(ax,ay,6,6,coal);p.oval(ax,ay,4,4,metal[4]);p.oval(ax,ay,2,2,gold)
      for(let j=-1;j<2;j++){
        const finger=a+0.38+j*.43
        const local=(r,angle)=>[palm[0]+s*r*cos(angle),palm[1]+r*sin(angle)]
        const claw=[palm,local(10,finger),local(17,finger+.19)]
        p.path(claw,coal,6);p.path(claw,metal[4],4);p.path(claw,lift>.7?white:gold,2)
      }
    }
    p.oval(72,y,22,22,iron);p.oval(72,y,19,19,metal[4])
    p.oval(72,y,17,17,coal)
    eye(72,y,11,moon)
    const pendulum=rad(72,y,41,PI/2+sin(t)*.24)
    p.line(72,y+21,...pendulum,metal[4],4)
    kite(p,...pendulum,9,13,metal[5]);kite(p,...pendulum,5,9,moon[5])
    top=max(28,32+swing-round(5*ready))
  } else {
    // Broad flight, a high brace, folded wings on the dive, flared landing.
    const dive=pose===2?[0,.25,.58,.9,1,1,.4,0][i]:0
    const skimming=pose===4
    const spread=pose===3?sin(2*t):sin(t)
    const y=skimming?69+round(4*cos(t)):82+swing+round(10*dive-4*ready)
    const fold=skimming?.96+.025*spread:1-.59*dive
    const bow=round((skimming?23:14)*spread-21*ready-18*dive)
    // Layered tail and light catching the trailing edges of the primaries.
    for(let n=-2;n<=2;n++){
      const foot=round(72+n*9+4*sin(t)),f=min(142,y+56-abs(n)*7+round(2*cos(t+n)))
      p.poly([[70+n*5,y+15],[foot-7,f-11],[foot,f],[foot+6,f-16],[77+n*5,y+14]],coal)
      p.poly([[71+n*5,y+19],[foot-4,f-10],[foot,f-3],[foot+4,f-16]],moon[2])
      p.line(74+n*5,y+28,foot,f-6,moon[4])
      kite(p,foot,f-8,2,4,n?moon[3]:amber)
    }
    for(const s of [-1,1]){
      const q=(x,v)=>[72+s*x,y+v]
      const wing=(x,v)=>q(x*fold,v)
      for(let j=8;j>=0;j--){
        const root=wing(16+j*1.6,-7-j*2)
        const tip=wing(24+j*5.2,42-j*8+bow-dive*(37-j*2))
        const elbow=wing(34+j*2,-24+bow)
        const barb=wing(24+j*4.5,36-j*7+bow-dive*(34-j*2))
        p.poly([root,wing(11,28),tip,elbow],coal)
        p.poly([root,wing(15,24),[tip[0]-s*3,tip[1]-3],elbow],moon[j%2?1:2])
        p.line(...barb,...tip,moon[3],2)
        p.line(...elbow,...barb,moon[3],2)
        p.line(...barb,tip[0]-s,tip[1]-1,j%3===0?moon[5]:moon[4])
        if(j%3===0)kite(p,barb[0],barb[1]-3,2,4,amber)
        p.line(...elbow,...wing(35+j*2,-19+bow),moon[5])
        p.path([wing(23+j*2,-12+bow),barb,[tip[0]-s*2,tip[1]-3]],moon[3])
      }
      p.path([q(6,0),wing(26,-29+bow),wing(50,-28+bow),wing(66,-17+bow)],moon[1],10)
      p.path([q(6,-3),wing(26,-32+bow),wing(50,-32+bow),wing(65,-21+bow)],moon[4],2)
      for(let j=0;j<5;j++)p.line(...wing(29+j*5,-28+bow),...wing(27+j*6,-20+bow),moon[3],2)
      for(let j=0;j<5;j++){
        const w=30+j*5
        p.path([wing(w,-25+bow),wing(w+4,-13+bow),wing(w+8,-21+bow)],moon[1],5)
        p.path([wing(w,-24+bow),wing(w+4,-13+bow),wing(w+8,-21+bow)],j===0?amber:moon[4],2)
      }
      p.poly([q(4,4),q(25,41),q(8,33),q(9,53),q(0,29)],moon[1])
      if(skimming)continue
      for(let j=0;j<3;j++){
        const x=8+j*4+10*dive,v=41-9*ready
        const talon=[q(8+j*3,30),q(x,v),q(x-3,v+9),q(x-6,v+11)]
        p.path(talon,coal,5);p.path(talon,amber,2);p.dot(...talon[3],gold)
      }
    }
    p.oval(72,y+8,23,29,coal)
    p.oval(72,y,19,25,moon[2])
    for(let j=0;j<4;j++)p.path([[53+j*2,y+7+j*5],[72,y+17+j*5],[91-j*2,y+7+j*5]],moon[3],3)
    for(let s of [-1,1]){
      p.path([[72+s*25,y+1],[72+s*16,y+14],[72,y+21]],coal,5)
      p.path([[72+s*25,y+1],[72+s*16,y+14],[72,y+21]],gold,2)
      kite(p,72+s*16,y+14,3,4,amber)
    }
    kite(p,72,y+23,7,10,coal);kite(p,72,y+23,6,9,amber)
    kite(p,72,y+23,4,7,'72244d');kite(p,72,y+22,3,4,red);p.dot(71,y+20,white)
    const m=y+round(7*dive)
    p.poly([[50,m-21],[72,m-34],[94,m-21],[86,m+1],[72,m+14],[58,m+1]],moon[5])
    p.poly([[72,m-33],[94,m-21],[86,m+1],[72,m+14]],moon[4])
    for(let s of [-1,1]){
      const brow=[[72,m-14],[72+s*9,m-26],[72+s*23,m-27],[72+s*18,m-15],[72+s*4,m-8]]
      p.poly(brow,moon[2])
      p.path([[72+s*4,m-11],[72+s*12,m-19],[72+s*23,m-21],[72+s*29,m-31]],coal,5)
      p.path([[72+s*4,m-11],[72+s*12,m-19],[72+s*23,m-21],[72+s*29,m-31]],moon[5],2)
      for(let k=0;k<3;k++){
        p.line(72+s*(9+k*3),m+1-k*3,72+s*(12+k*4),m+10-3*k,moon[1],3)
        p.line(72+s*(9+k*3),m+1-k*3,72+s*(12+k*4),m+9-3*k,moon[4])
      }
      p.line(72+s*6,m-9,72+s*18,m-16,coal,8)
      p.line(72+s*7,m-9,72+s*14,m-13,red,3+round(2*ready))
      p.dot(72+s*9,m-11,gold)
    }
    p.poly([[64,m-4],[72,m-12],[80,m-4],[72,m+15]],coal)
    p.poly([[66,m-4],[72,m-10],[78,m-4],[72,m+12]],bronze)
    p.line(72,m-9,72,m+10,amber,2)
    kite(p,72,m-21,4,6,coal);kite(p,72,m-21,3,5,gold)
    top=m-32
  }
  const crown=[[52,top-16],[65,top-9],[72,top-24],[79,top-9],[92,top-16],[87,top+2],[57,top+2]]
  p.poly(crown,wood);p.path(crown,coal,5);p.path(crown,amber,3);p.path(crown,gold)
  p.rect(56,top-4,33,5,bronze);p.rect(56,top-3,33,1,gold)
  kite(p,72,top-6,5,8,amber);kite(p,72,top-6,3,5,red);p.dot(71,top-7,white)
  if(realm===0) {
    for(let s of [-1,1])flower(p,72+15*s,top-5,petals,.8)
  } else if(realm===1) {
    for(let s of [-1,1]){
      kite(p,72+s*10,top-7,4,6,metal[3])
      kite(p,72+s*10,top-7,2,4,'a3efff')
    }
    kite(p,72,top-16,2,4,white)
  } else {
    for(let s of [-1,1]){
      const fan=[[72+s*12,top-3],[72+s*23,top-18],[72+s*33,top-19],[72+s*22,top-5]]
      p.poly(fan,coal)
      p.path([fan[0],fan[1],fan[2]],gold,2)
      p.line(72+s*16,top-4,72+s*29,top-16,moon[4],3)
      kite(p,72+s*17,top-4,3,5,moon[5])
    }
  }
  keepers.blit(p,i*144,(pose===4?12:realm+pose*3)*144)
}
keepers.save('wardens')
