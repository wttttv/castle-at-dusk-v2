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
const keepers=new Pixels(8*144,3*144)
for(let realm=0;realm<3;realm++)for(let i=0;i<8;i++){
  const p=new Pixels(144,144)
  const t=i*PI/4, swing=round(sin(t)*4)
  const eye=(x,y,r,d,base)=>{
    p.oval(x,y,r+3,r+4,coal)
    p.oval(x,y,r+1,r+1,base[3])
    p.oval(x,y,r,r,base[5])
    p.oval(x,y,r-3,r-1,base[6])
    kite(p,x+swing*.5,y,3,r-1,coal)
    p.dot(x+1,y-3,white)
    p.rect(x-6,y-5,3,3,white)
  }
  if(realm===0) {
    // Looping roots and a many-layered rose with a single eye.
    for(let n=0;n<11;n++){
      const root=8+rng(1)+n*12
      const points=[[root,142],[root+10*sin(n+2),136],[root+13*sin(n),123],
        [72+24*cos(n+t),110],[72,83+swing]]
      p.path(points,coal,9);p.path(points,teal[3],6);p.path(points,teal[4],2)
      if(n%2) {
        const [x,y]=points[2]
        p.poly([[x,y],[x-11,y-20],[x+5,y-11]],teal[4])
        p.line(x,y,x-9,y-17,teal[5])
      }
    }
    const y=77+swing
    for(let j=0;j<7;j++){
      const a=j*PI*2/7+.05*sin(t)
      const v=(d,b=0)=>rad(72,y,d,a+b)
      p.poly([v(14,-.24),v(36,-.31),v(54),v(38,.33),v(16,.40)],coal)
      p.poly([v(20,-.26),v(36,-.24),v(52),v(38,.28),v(17,.2)],teal[3])
      p.path([v(17),v(36,-.1),v(50)],teal[5],2)
    }
    for(let n=0;n<2;n++)for(let j=0;j<8;j++){
      const a=j*PI/4+(n?0.33:0)+.07*sin(t)
      const d=(n?28:40)+3*sin(t+j)
      const v=(dist,b=0)=>rad(72,y,dist*d,a+b)
      p.poly([v(.2),v(.76,-.54),v(1,-.2),v(.93),v(1,.23),v(.77,.52)],ruby[1])
      p.poly([v(.32),v(.74,-.45),v(.94,-.21),v(.87),v(.95,.22),v(.71,.44)],ruby[3])
      p.path([v(.46),v(.71,-.34),v(.94,-.21),v(.87),v(.95,.22)],ruby[4],3)
      p.path([v(.9,-.24),v(.87),v(.93,.18)],ruby[5])
      p.line(...v(.41,-.09),...v(.70,-.06),ruby[1],2)
    }
    eye(72,y,12,i,ruby)
  } else if(realm===1) {
    const y=83+swing
    gear(p,72,y,51,24,i*PI/96,metal,true)
    for(const s of [-1,1]){
      const ax=72+s*49,ay=y+18+s*swing
      const arm=[[72+s*33,y-8],[ax,y+1],[ax+s*9,ay],[ax,ay+12]]
      p.path(arm,coal,16);p.path(arm,metal[3],11);p.path(arm,metal[5],3)
      gear(p,ax,y-1,16,12,-i*PI/48,metal)
      for(let j=-1;j<2;j++){
        const point=[ax+j*7,ay+11]
        p.line(...point,point[0]-s*4,ay+27,coal,6)
        p.line(...point,point[0]-s*4,ay+26,metal[4],3)
        p.line(...point,point[0]-s*4,ay+26,gold)
      }
    }
    p.oval(72,y,22,22,iron);p.oval(72,y,19,19,metal[4])
    p.oval(72,y,17,17,coal)
    eye(72,y,11,i,moon)
    p.path([[72,134],[72,126],[72,y+23]],metal[4],4)
    kite(p,72,y+41,9,13,metal[5]);kite(p,72,y+41,5,9,moon[5])
  } else {
    // Mantled raven with a skull mask and individually hinged pinions.
    const y=82+swing
    for(const s of [-1,1]){
      const bend=round(14*sin(t))
      const q=(x,v)=>[72+s*x,y+v]
      for(let j=0;j<9;j++){
        const root=q(16+j*1.6,-7-j*2)
        const tip=q(24+j*5.2,46-j*8+bend)
        const elbow=q(34+j*2,-24+bend)
        p.poly([root,q(11,28),tip,elbow],coal)
        p.poly([root,q(15,24),[tip[0]-s*3,tip[1]-3],elbow],moon[j%2?1:2])
        p.line(...q(20+j*3,-15+bend*.7),...tip,moon[3],2)
        p.line(...elbow,...q(35+j*2,-19+bend),moon[5])
      }
      p.path([q(6,0),q(26,-29+bend),q(50,-28+bend),q(66,-17+bend)],moon[1],10)
      p.path([q(6,-3),q(26,-32+bend),q(50,-32+bend),q(65,-21+bend)],moon[4],2)
      p.poly([q(4,4),q(25,41),q(8,33),q(9,53),q(0,29)],moon[1])
      for(let j=0;j<3;j++)p.line(...q(8+j*4,40),...q(5+j*4,52),amber,2)
    }
    p.oval(72,y+8,23,29,coal)
    p.oval(72,y,19,25,moon[2])
    for(let j=0;j<4;j++)p.path([[53+j*2,y+7+j*5],[72,y+17+j*5],[91-j*2,y+7+j*5]],moon[3],3)
    p.poly([[50,y-21],[72,y-34],[94,y-21],[86,y+1],[72,y+14],[58,y+1]],moon[5])
    p.poly([[72,y-33],[94,y-21],[86,y+1],[72,y+14]],moon[4])
    for(let s of [-1,1]){
      p.line(72+s*6,y-9,72+s*18,y-16,coal,8)
      p.line(72+s*7,y-9,72+s*14,y-13,red,3)
      p.dot(72+s*9,y-11,gold)
    }
    p.poly([[64,y-4],[72,y-12],[80,y-4],[72,y+15]],coal)
    p.poly([[66,y-4],[72,y-10],[78,y-4],[72,y+12]],bronze)
    p.line(72,y-9,72,y+10,amber,2)
  }
  const top=(realm===0?35:realm===1?32:48)+swing
  const crown=[[52,top-16],[65,top-9],[72,top-24],[79,top-9],[92,top-16],[87,top+2],[57,top+2]]
  p.poly(crown,wood);p.path(crown,coal,5);p.path(crown,amber,3);p.path(crown,gold)
  p.rect(56,top-4,33,5,bronze);p.rect(56,top-3,33,1,gold)
  kite(p,72,top-6,5,8,amber);kite(p,72,top-6,3,5,red);p.dot(71,top-7,white)
  keepers.blit(p,i*144,realm*144)
}
keepers.save('wardens')
