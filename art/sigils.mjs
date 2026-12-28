import { Pixels, mix } from './pixels.mjs'
const { round, PI, sin, cos, abs, max, min }=Math
const black='100e23', iron='24233e', steel='484769', grey='8486a7', trim='b9c9de'
const wood='462539', bronze='9e5541', amber='ffac46', gold='ffe488', white='fff9da'
const violet='5b375f', plum='9a4564', red='ff3d49', jade='41eae2', frost='cbfffb'
function diamond(p,x,y,w,h,c) {
  p.poly([[x,y-h],[x+w,y],[x,y+h],[x-w,y]],c)
}
function gem(p,x,y,w,h,c,d) {
  diamond(p,x,y,w+2,h+2,black)
  diamond(p,x,y,w,h,c)
  p.poly([[x,y-h],[x,y+h],[x-w,y]],d)
  p.line(x-w,y,x,y-h,white)
  diamond(p,x,y,1,3,white)
}
// Each gargoyle locks its wings in the sunlight before turning into stone at rest.
const gargoyle=new Pixels(8*96,96*4)
for(let state=0;state<4;state++) for(let i=0;i<8;i++){
  const p=new Pixels(96,96)
  const fly=state===0,dive=state===1
  const lift=round(8*sin(i*PI/4))
  const stun=state===3
  const y=fly?67+round(lift/4):dive?69:stun?75+[0,-2,1,3,3,2,1,0][i]:75
  const eye=dive?amber:jade
  const wing=new Pixels(96,96)
  const joint=fly?y-25+lift:dive?y-28:stun?y-9+round(lift/3):y-6
  const tip=fly?y-16+lift*3:dive?y-32+i:stun?y+3+round(lift/2):y+7
  const reach=fly?44:dive?42-i:stun?31-round(lift/3):25
  const curve=[[45,y-1],[31,joint],[48-reach,tip]]
  wing.poly([...curve,[11+44-reach,tip+3],[17+44-reach,tip+12],[24+44-reach,tip+8],[32,tip+16],[42,y+10]],black)
  wing.poly([[44,y],[31,joint+2],[51-reach,tip],[17+44-reach,tip+10],[24+44-reach,tip+6],[32,tip+14],[42,y+9]],violet)
  for(const [x,z] of [[17+44-reach,tip+12],[25+44-reach,tip+9],[32,tip+13]]){
    wing.line(31,joint,x,z,iron,3)
    wing.line(32,joint,x+1,z,plum)
  }
  wing.path(curve,black,6);wing.path(curve,steel,4)
  wing.path(curve.map(([x,v])=>[x,v-2]),grey,2)
  wing.line(34,joint,31,joint-6,trim,2)
  wing.dot(30,joint-7,white)
  wing.oval(31,joint,3,3,iron);wing.oval(31,joint,2,2,grey)
  p.blit(wing,0,0);p.blit(wing,0,0,true)
  const legs=fly||dive?4:0
  for(const s of [-1,1]){
    const x=48+s*8
    p.line(x,y+7,x+s*4,y+11,black,7);p.line(x,y+7,x+s*4,y+11,steel,5)
    p.line(x+s*4,y+11,x+s*6,y+19-legs,black,6)
    p.line(x+s*4,y+11,x+s*6,y+19-legs,grey,3)
    for(let j=0;j<3;j++)p.line(x+s*6+j*2,y+17-legs,x+s*6+j*2+1,y+20-legs,trim)
    p.line(48,y-3,x+s*7,y+6,iron,8)
    p.line(x+s*3,y+1,x+s*8,y+7,steel,5)
    p.line(x+s*5,y+2,x+s*8,y+5,trim)
    p.oval(x+s*5,y-2,6,6,black)
    p.oval(x+s*5,y-2,5,5,steel)
    p.line(x+s*3,y-6,x+s*7,y-4,grey,2)
  }
  p.oval(48,y+3,10,12,black)
  p.oval(48,y+3,9,10,iron)
  p.path([[39,y+3],[48,y+11],[57,y+3]],grey,2)
  gem(p,48,y+6,3,5,fly?'2392a6':red,eye)
  p.oval(48,y-5,10,10,black)
  p.oval(48,y-6,9,9,steel)
  p.poly([[40,y-9],[48,y-15],[56,y-9],[51,y-8],[48,y-5]],grey)
  for(const s of [-1,1]){
    p.poly([[48+s*4,y-8],[48+s*13,y-22],[48+s*12,y-11],[48+s*8,y-5]],iron)
    p.line(48+s*5,y-9,48+s*13,y-21,trim,2)
    p.line(48+s*3,y-5,48+s*8,y-7,black,4)
    if(stun)p.line(48+s*3,y-5,48+s*7,y-4,grey)
    else if(state<2||i>2)p.line(48+s*3,y-5,48+s*7,y-6,eye,2)
    p.line(48+s*6,y,48+s*4,y+4,white,2)
  }
  p.line(48,y-9,48,y-2,trim,2)
  p.rect(45,y,7,3,inkColor(state));p.dot(47,y+1,white);p.dot(49,y+1,white)
  gargoyle.blit(p,i*96,state*96)
}
function inkColor(state){return state===1?red:black}
gargoyle.save('gargoyle')

// The spotlight and the active target rotate independently of the encounter.
const relics=new Pixels(6*64,64)
for(let kind=0;kind<6;kind++){
  const p=new Pixels(64,64)
  for(let i=0;i<8;i++){
    const a=PI*i*.25
    diamond(p,32+round(21*cos(a)),32+round(21*sin(a)),2,3,bronze)
  }
  if(kind===0 || kind===5){
    for(let s of [-1,1]){
      const arm=[[32,54],[32+s*18,41],[32+s*21,25],[32+s*12,15]]
      p.path(arm,black,6); p.path(arm,bronze,4);p.path(arm,amber,1)
      p.line(32+s*17,41,32+s*10,36,gold,2)
    }
    gem(p,32,31,11,20,kind?'a9234b':'df441c',kind?red:amber)
    p.line(32,9,32,5,white,2)
  } else if (kind===1) {
    p.oval(32,13,6,8,bronze)
    p.oval(32,13,3,4,iron)
    p.oval(32,49,6,6,bronze)
    p.oval(31,50,3,3,amber)
    for(let i=0;i<35;i++){
      const r=round(min(12,5+i*1.6)+max(0,i-18)*.42+max(0,i-30)*1.3)
      p.rect(32-r,14+i,2*r,1,black);p.rect(33-r,14+i,2*r-2,1,bronze)
      p.rect(34-r,14+i,r,1,amber);p.rect(36-r,14+i,2,1,gold)
      if([4,7,26,30].includes(i))p.rect(33-r,14+i,r*2-2,1,wood)
      if([5,27,32].includes(i))p.rect(33-r,14+i,r*2-2,1,gold)
    }
    gem(p,32,30,4,7,wood,red)
  } else if(kind===2){
    for(const [r,c] of [[22,black],[20,amber],[18,bronze],[16,iron],[14,'174060']])p.oval(32,32,r,r,c)
    for(let i=0;i<6;i++) {
      const a=i*PI/3
      p.line(32,32,32+23*cos(a),32+23*sin(a),bronze,4)
      p.line(32,32,32+23*cos(a),32+23*sin(a),gold)
    }
    gem(p,32,32,7,12,'208db4',jade)
  } else if(kind===3){
    for(const [w,h,c] of [[18,24,black],[16,22,amber],[14,20,bronze],[12,18,iron],[10,16,'4565bf']])p.oval(32,32,w,h,c)
    p.line(23,31,35,18,frost,2);p.line(25,41,41,24,jade,3);p.line(27,46,41,31,frost)
    gem(p,32,11,4,7,plum,red);gem(p,32,54,4,7,plum,red)
  } else {
    diamond(p,32,32,21,26,iron);diamond(p,32,32,19,24,'4a3e68')
    p.poly([[38,8],[19,35],[31,34],[26,55],[46,27],[34,29]],amber)
    p.path([[38,8],[19,35],[31,34],[26,55]],white,2)
  }
  relics.blit(p,64*kind,0)
}
relics.save('sigils')
