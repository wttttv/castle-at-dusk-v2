// Three guardians of the high route. 8 cels each for breathing, preparing,
// releasing and relocating. Hinges and weapon grips move with the torso.
import { Pixels, mix, random } from './pixels.mjs'
const { round, sin, cos, PI, max, abs } = Math
const ink='0c0b21', dark='18132d', wine='561632', silk='9e2142'
const gilt=['452037','7e3936','c96a36','ffb64b','ffed9f']
const frost=['222344','374485','5173ab','8edef6','deffff']
const jade=['122743','195574','20938b','3eddd0','e0ffe8']
const violet=['1a1239','3b2253','64457c','a67ba6','e8cdb5']
const glint='fff8cc'
function jewel(p,x,y,a,b,c) {
  p.poly([[x,y-b],[x+a,y],[x,y+b],[x-a,y]],c)
}
function plate(p, points, c, edge) {
  const shape=[...points,points[0]]
  p.path(shape,ink,6)
  p.poly(points,c)
  p.path(shape,edge,2)
}
function joint(p,x,y,r,pal) {
  for(const [d,c] of [[2,ink],[0,pal[3]],[-2,pal[1]],[-4,pal[2]]])
    p.oval(x,y,r+d,r+d,c)
  p.rect(x-3,y-3,3,2,pal[4])
}
function crown(p,x,y,c,g) {
  const tips=[[x-20,y-12],[x-8,y-5],[x,y-20],[x+8,y-5],[x+20,y-12],
    [x+15,y+4],[x-15,y+4]]
  plate(p,tips,c[1],c[3])
  p.path(tips.slice(0,5),c[4])
  p.rect(x-16,y,33,4,c[2])
  p.rect(x-16,y+1,33,1,c[4])
  jewel(p,x,y,6,9,ink)
  jewel(p,x,y,4,6,g[3])
  p.rect(x-1,y-3,2,3,glint)
}
function bell(p,y,s,r,a,flight) {
  const x=72+round(3*s)
  for(const side of [-1,1]) {
    const foot=x+side*(20+5*flight)
    const knee=y+45-6*flight, end=139-round(9*flight)
    p.path([[x+side*15,y+24],[foot,knee],[foot,end]],ink,17)
    p.line(foot,knee,foot,end,gilt[1],12)
    p.line(foot-3,knee,foot-3,end,gilt[2],4)
    joint(p,foot,knee,10,gilt)
    plate(p,[[foot-10,end],[foot-7,end-10],[foot+6,end-10],[foot+11,end]],gilt[1],gilt[2])
    const shoulder=[x+side*30,y-5]
    const elbow=[x+side*51,y+12-14*r]
    const handle=[x+side*(44+5*a),y+23-44*r+19*a]
    p.path([shoulder,elbow,handle],ink,14)
    p.path([shoulder,elbow,handle],gilt[1],8)
    for (let k=1;k<5;k++) {
      const t=k/5
      joint(p,shoulder[0]*(1-t)+elbow[0]*t,shoulder[1]*(1-t)+elbow[1]*t,5,gilt)
    }
    joint(p,...elbow,8,gilt)
    const [u,v]=handle
    p.line(u,v+12,u,v-31,ink,7)
    p.line(u,v+12,u,v-31,gilt[2],3)
    p.rect(u-14,v-33,29,20,ink)
    p.rect(u-11,v-30,23,14,gilt[2])
    p.rect(u-10,v-30,22,3,gilt[4])
    for(const i of [-8,7]) p.rect(u+i,v-32,3,18,gilt[1])
    jewel(p,u,v-23,5,6,gilt[0])
    jewel(p,u,v-23,3,4,a>.35?glint:'ff4d29')
    joint(p,u,v,8,gilt)
  }
  p.oval(x,y-12,31,34,ink)
  p.oval(x,y-12,28,31,gilt[1])
  p.oval(x-5,y-14,22,28,gilt[2])
  p.oval(x-12,y-19,10,19,gilt[3])
  plate(p,[[x-26,y-11],[x+26,y-11],[x+30,y+14],[x+38,y+24],
      [x+37,y+30],[x-37,y+30],[x-38,y+24],[x-29,y+14]],gilt[1],gilt[2])
  p.poly([[x-25,y-11],[x+4,y-11],[x+14,y+23],[x-34,y+23]],gilt[2])
  p.poly([[x-21,y-11],[x-14,y-11],[x-18,y+23],[x-28,y+23]],gilt[3])
  for(const v of [-17,16,24]) {
    const d=v>20?38:v>0?32:28
    p.rect(x-d,y+v,d*2,5,gilt[0])
    p.rect(x-d,y+v,d*2,2,gilt[4])
    for(let i=-d+6;i<d;i+=8) p.dot(x+i,y+v+3,gilt[3])
  }
  p.poly([[x-22,y-8],[x,y-2],[x+22,y-8],[x+18,y+3],[x,y+9],[x-18,y+3]],ink)
  for (const dir of [-1,1]) {
    p.line(x+dir*6,y+3,x+dir*17,y-2,'ff5032',5)
    p.line(x+dir*8,y+2,x+dir*16,y-2,r>.65?glint:gilt[3],2)
  }
  joint(p,x,y+34,8,gilt)
  crown(p,x,y-40,gilt,[0,0,0,'fa2647'])
}
function tome(p,x,y,open,tilt) {
  for(const d of [-1,1]) {
    const q=(u,v)=>[x+d*u,y+v+u*d*tilt]
    const w=10+open*10
    plate(p,[q(0,0),q(w,-5),q(w,13),q(0,19)],wine,gilt[2])
    p.poly([q(1,-1),q(w-1,-6),q(w-1,8),q(1,14)],'edc78d')
    for(let i=2;i<=10;i+=3) p.line(...q(4,i), ...q(w-3,i-4),gilt[1])
    p.line(...q(0,0),...q(w-1,-5),glint)
  }
}
function scribe(p,y,s,r,a,flight,t) {
  const x=72
  // The pages orbit behind the elbows, the cover stays between the hands.
  for(let n=0;n<9;n++){
    const u=n*PI*2/9+t*.25
    const px=x+55*cos(u),py=y-2+44*sin(u)
    const q=(a,b)=>[px+a*cos(u)-b*sin(u),py+a*sin(u)+b*cos(u)]
    p.poly([q(-7,-5),q(6,-5),q(8,5),q(-8,5)],n%2?jade[3]:gilt[4])
    for(let k=-2;k<5;k+=3) p.line(...q(k,-3),...q(k,3),jade[1])
  }
  for(const d of [-1,1]) {
    const q=(u,v)=>[x+d*u,y+v]
    const tail=66+3*s-20*flight
    plate(p,[q(0,-13),q(27,0),q(25,27),q(39+4*s,tail),q(17,tail-9),q(12,tail),q(0,tail-6)],
      violet[1],violet[2])
    p.poly([q(5,1),q(18,16),q(26,tail-13),q(14,tail-18),q(2,tail-6)],jade[1])
    p.path([q(9,8),q(8,30),q(17,tail-9)],jade[3],3)
    for(let i=0;i<4;i++) jewel(p,...q(13+2*i,32+i*5-9*flight),2,3,gilt[3])
    const hand=q(38+10*a,14-r*27-14*a)
    plate(p,[q(8,-6),q(32,-12),hand,q(46,27),q(32,23),q(29,34),q(17,18)],jade[0],jade[2])
    p.path([q(31,-8),q(30,7),q(40,20)],gilt[3],2)
    jewel(p,...hand,8,11,jade[2])
    jewel(p,...hand,4,7,jade[4])
  }
  plate(p,[[x-28,y-7],[x-17,y-36],[x,y-50],[x+17,y-36],[x+28,y-7],[x,y+10]],jade[1],jade[3])
  p.poly([[x-20,y-9],[x-12,y-28],[x,y-34],[x+12,y-28],[x+20,y-9],[x,y+4]],ink)
  for(const d of [-1,1]) {
    jewel(p,x+d*8,y-14,5,3,r>.5?glint:jade[3])
    for(let i=0;i<3;i++) p.rect(x+d*(14+i*4),y-6-i*5,2,6,gilt[2])
  }
  crown(p,x,y-38,gilt,jade)
  tome(p,x+2*s,y+13-r*12-6*a,.7+.3*a,s*.08)
  if (r+a>.3) jewel(p,x,y+4-10*r,4,7,glint)
}
function marshal(p,y,s,r,a,flight) {
  const x=72+round(5*a-3*r)
  for(const d of [-1,1]) {
    const q=(u,v)=>[x+d*u,y+v]
    const k=18+7*a
    const foot=140-10*flight
    p.path([q(14,24),q(k,46),[x+d*k,foot-3]],ink,19)
    p.path([q(14,24),q(k,46),[x+d*k,foot-4]],frost[1],13)
    p.line(...q(k-5,41),x+d*(k-5),foot-4,frost[3],3)
    jewel(p,...q(k,45),10,13,ink)
    jewel(p,...q(k,45),7,10,frost[2])
    plate(p,[[x+d*(k-8),foot],[x+d*(k-6),foot-9],[x+d*(k+5),foot-9],[x+d*(k+13),foot]],frost[1],frost[2])
    // Ice vanes open when he braces to charge.
    for(let j=0;j<4;j++) {
      const tip=q(36+j*7+3*s,-43+j*14-9*r+25*a)
      const base=q(11,14+j*6)
      const bend=q(36+j*2,1+j*9)
      plate(p,[base,tip,bend,q(40+j*3,40+j*5)],frost[1],frost[2])
      p.line(...tip,...bend,frost[3],2)
    }
    const arm=q(36+6*a,21-13*r)
    p.line(...q(21,-2),...arm,ink,18)
    p.line(...q(21,-2),...arm,frost[1],12)
    joint(p,...arm,9,frost)
    plate(p,[q(12,-5),q(27,-14),q(43,-5),q(45,5),q(21,9)],frost[1],frost[3])
    p.path([q(16,-1),q(33,-4),q(40,1)],frost[2],4)
  }
  plate(p,[[x-23,y-5],[x+23,y-5],[x+16,y+33],[x,y+43],[x-16,y+33]],frost[1],frost[2])
  for(let i=0;i<4;i++) p.path([[x-17,y+i*7],[x,y+11+i*7],[x+17,y+i*7]],frost[i===2?3:2],3)
  jewel(p,x,y+11,8,14,ink)
  jewel(p,x,y+11,5,11,jade[3])
  jewel(p,x,y+11,2,8,glint)
  plate(p,[[x-17,y-33],[x,y-42],[x+17,y-33],[x+14,y-9],[x,y+4],[x-14,y-9]],frost[1],frost[3])
  p.poly([[x-17,y-33],[x,y-40],[x,y+2],[x-13,y-9]],frost[2])
  p.path([[x-15,y-24],[x,y-18],[x+15,y-24]],ink,8)
  p.path([[x-13,y-23],[x,y-18],[x+13,y-23]],jade[3],3)
  p.line(x,y-34,x,y-6,frost[4],2)
  crown(p,x,y-36,frost,gilt)
  const hand=[x+36+6*a,y+21-13*r]
  const u=-1.42+1.52*a+.68*r
  const q=(len,b)=>[hand[0]+len*cos(u)-b*sin(u),hand[1]+len*sin(u)+b*cos(u)]
  p.line(...q(-39,0),...q(14,0),ink,8)
  p.line(...q(-39,0),...q(14,0),gilt[2],4)
  const len=63-42*a-29*r
  plate(p,[q(8,0),q(17,-8),q(len,0),q(17,8)],frost[2],frost[3])
  p.line(...q(10,0),...q(len,0),frost[4],2)
  joint(p,...hand,8,frost)
}

const sheet=new Pixels(144*8,144*12)
for(let state=0;state<4;state++) for(let f=0;f<8;f++) {
  const u=f/7, t=PI*f/4, swing=sin(t), lift=state===3?sin(PI*u):0
  const ready=state===1?u*u*(3-2*u):0
  const strike=state===2?[.6,1,1,.96,.78,.45,.17,0][f]:0
  for(const [j,paint] of [bell,scribe,marshal].entries()){
    const p=new Pixels(144,144)
    const y=round(72+3*swing-4*ready+4*strike-5*lift)
    paint(p,y,swing,ready,strike,lift,t)
    sheet.blit(p,f*144,144*(state*3+j))
  }
}
sheet.save('tower_wardens')

// Continuous masonry. Each wall repeats in both axes as the hero climbs.
const rng=random(12998)
const side=288, tall=320
function courses(hue) {
  const b=new Pixels(side,tall)
  b.rect(0,0,side,tall,hue[0])
  for(let y=0;y<tall;y+=16) for(let x=-(y%32?22:0);x<side;x+=48) {
    b.rect(x,y,47,15,mix(hue[0],hue[1],.35+rng(42)/100))
    b.rect(x+1,y+1,44,1,hue[1])
    b.rect(x+4+rng(23),y+3+rng(10),1+rng(17),1,hue[0])
  }
  return b
}
function column(b,x,hue,w=22) {
  b.rect(x-w/2-2,0,w+4,tall,hue[0])
  for(let i=0;i<w;i++) b.rect(x-w/2+i,0,1,tall,mix(hue[1],hue[2],.5+.4*cos(PI*(i-w*.25)/w)))
  for(let y=11;y<tall;y+=80) {
    b.rect(x-w/2-3,y-2,w+6,10,hue[0])
    b.rect(x-w/2-3,y-1,w+6,5,hue[2])
    b.rect(x-w/2-3,y-1,w+6,1,hue[3])
    for(let i=-1;i<=1;i++) b.rect(x+i*w*.33,y+1,2,2,hue[1])
  }
}
{
  const c=['180f22','2b192c','4a2d37','844539','b96043']
  const b=courses(c)
  for(const x of [25,53,235,263]) column(b,x,c)
  // Brass throat and fan teeth of the great resonator.
  for(const y of [76,236]) {
    const x=144
    b.oval(x,y,69,69,c[0])
    b.oval(x,y,66,66,c[2])
    b.oval(x,y,58,58,c[0])
    for (let i=0;i<32;i++) {
      const t=i*PI/16, xy=r=>[x+cos(t)*r,y+sin(t)*r]
      b.line(...xy(33),...xy(53),i%2?c[2]:c[3],4)
      b.rect(...xy(61),2,2,c[3])
    }
    b.oval(x,y,40,40,c[3])
    b.oval(x,y,37,37,c[0])
    for(let i=-3;i<=3;i++) {
      const h=32-abs(i)*4
      b.rect(x+i*8-2,y-h,5,h*2,c[3])
      b.rect(x+i*8-2,y-h,1,h*2,c[4])
      b.rect(x+i*8-2,y,4,h,c[2])
    }
    for (const s of [-1,1]) {
      const pick=n=>[x+n*61*s,y+56*n]
      b.line(...pick(.18),...pick(1.05),c[0],14)
      b.line(...pick(.18),...pick(1.05),c[2],9)
      b.line(...pick(.18),...pick(1.05),c[3],1)
    }
    b.oval(x,y,19,19,c[1])
    jewel(b,x,y,12,16,c[3])
    jewel(b,x,y,9,13,c[2])
    jewel(b,x,y,4,8,c[4])
  }
  for(const y of [149,309]) {
    b.rect(0,y,side,11,c[0])
    b.rect(0,y,side,3,c[2])
    for(let x=2;x<side;x+=18) b.rect(x,y+3,3,3,c[3])
  }
  b.save('resonator')
}
{
  const c=['0d1226','1b2037','2c3548','535064','846452']
  const b=courses(c)
  const dyes=['4e273a','32415a','52363c','203844','2c5455','363357','42254a']
  for(let i=0;i<8;i++) {
    const y=40*i
    for(let x=0;x<side;x+=144) {
      b.rect(x+12,y+2,120,36,c[0])
      for(let u=x+15;u<x+127;) {
        const color=dyes[rng(dyes.length)], h=16+rng(16), w=4+rng(7)
        b.rect(u,y+35-h,w,h,color)
        b.rect(u,y+35-h,1,h,mix(color,gilt[3],.24))
        for(const v of [3,h-4]) b.rect(u,y+35-h+v,w,1,rng(3)?c[4]:c[2])
        if(w>6) b.rect(u+2,y+42-h,w-4,5,c[1])
        u+=w+1
      }
    }
    b.rect(0,y+35,side,5,c[1])
    b.rect(0,y+35,side,2,c[3])
    b.rect(0,y+39,side,1,c[0])
  }
  for(const x of [11,144,277]) column(b,x,c,16)
  for (const [x,y] of [[74,75],[214,233]]) {
    b.oval(x,y,42,42,c[0])
    b.oval(x,y,40,40,c[4])
    b.oval(x,y,38,38,c[1])
    b.oval(x,y,31,31,'245162')
    b.oval(x,y,22,22,'64838a')
    b.oval(x+7,y-5,20,20,'245162')
    for(let i=0;i<12;i++)
      jewel(b,x+35*cos(i*PI/6),y+35*sin(i*PI/6),1,2,c[4])
    jewel(b,x+9,y-8,3,6,'ad8763')
  }
  b.save('bookstacks')
}
{
  const c=['0e132b','1a2442','283766','425987','6d95b7']
  const b=courses(c)
  for(let x=0;x<side;x+=48) {
    const j=rng(60)
    b.poly([[x,0],[x+47,0],[x+47,127-j],[x+16,164+j],[x,117-j]],c[2])
    b.poly([[x,0],[x+16,0],[x+16,164+j],[x,117-j]],c[1])
    b.path([[x+16,0],[x+16,163+j],[x+47,127-j]],c[3],2)
    b.poly([[x,319],[x,245-j],[x+16,187-j],[x+47,256-j],[x+47,319]],c[2])
    b.poly([[x,319],[x,245-j],[x+16,187-j],[x+16,319]],c[1])
    b.line(x+16,187-j,x+16,319,c[3],2)
    b.line(x,245-j,x+16,187-j,c[4])
  }
  for (const x of [44,244]) {
    b.rect(x-20,0,40,tall,c[0])
    column(b,x,c,32)
  }
  const x=144, y=156
  b.oval(x,y,62,69,c[1])
  b.oval(x,y,60,67,c[3])
  b.oval(x,y,57,64,c[0])
  b.oval(x,y,54,61,c[1])
  for(let i=0;i<6;i++) {
    const arm=(r,d=0)=>[x+r*cos(PI*i/3+PI/6+d),y+r*sin(PI*i/3+PI/6+d)]
    b.line(x,y,...arm(53),c[3],4)
    for(const dir of [-1,1]) {
      b.line(...arm(32),...arm(44,dir*.31),c[3],3)
      b.line(...arm(11),...arm(24,dir*.49),c[4],2)
    }
  }
  jewel(b,x,y,11,23,c[2])
  jewel(b,x,y,5,14,c[4])
  b.save('hoarfrost')
}
