// Jointed weapons of the royal court. Native pixels, origin (8,32).
// Row 0 unfurls as the vine hits. The other blades shimmer while held and
// rotate around the grip in-game. Only the feather and seed are centred.
import { Pixels, mix } from './pixels.mjs'

const ink='0e0b20', wine='551738', red='d52947', pink='ff7871', ivory='fff9da'
const violet='33264f', gold='ffd378', amber='db8545', copper='843c38'
const jade='43936c', leaf='84d695', green='1e4450', plum='723457'
const blue='7089dc', ice='c6ecff'
const { round, PI, cos, sin }=Math
const atlas=new Pixels(8*144, 64*8)
const diamond=(p,x,y,w,h,c)=>p.poly([[x,y-h],[x+w,y],[x,y+h],[x-w,y]],c)
const edge=(p,points,c,w=1)=>p.path(points,c,w)

function gem(p,x,y,r,c,l){
  diamond(p,x,y,r+3,r+5,ink)
  diamond(p,x,y,r+2,r+4,gold)
  diamond(p,x,y,r+1,r+3,copper)
  diamond(p,x,y,r,r+2,c)
  p.line(x-r+1,y,x,y-r,l,2)
  p.dot(x-1,y-2,ivory)
}

function briar(p,i){
  const u=i/7, n=round(14*u)
  let points=[]
  for(let j=0;j<=n;j++){
    const x=8+j*9
    points.push([x,round(10+24*(j/14)**.62+sin(j*1.17-u*3)*6)])
  }
  if(n>0){
    for(let [w,c,d] of [[11,ink,0],[8,green,0],[4,jade,-1],[1,leaf,-2]]) {
      edge(p,points.map(([x,y])=>[x,y+d]),c,w)
    }
  }
  for(let j=1;j<=n;j++){
    const [x,y]=points[j],s=(j%2?1:-1),h=s*(11+j%4)
    p.poly([[x-8,y],[x,y+h],[x+5,y]],ink)
    p.poly([[x-6,y],[x,y+h-3*s],[x+3,y]],green)
    p.line(x-2,y+s*3,x,y+h-s*2,j%3?leaf:pink,2)
  }
  const [x,y]=points[n]
  for(let k=0;k<5;k++){
    const a=PI*.4*k+u, xx=x+5*cos(a),yy=y+5*sin(a)
    p.oval(xx,yy,5,5,wine);p.oval(xx,yy,4,4,red);p.line(xx-2,yy-3,xx+1,yy-4,pink)
  }
  p.oval(x,y,5,5,wine)
  diamond(p,x,y,4,6,gold);diamond(p,x,y,2,4,red);p.dot(x-1,y-1,ivory)
}

function needle(p,i,high){
  const warm=high?blue:amber, light=high?ice:gold, shadow=high?violet:copper
  const head=[[8,25],[28,22],[38,27],[80,28],[93,21],[114,23],[134,32],[114,41],[93,43],[80,36],[38,37],[28,42],[8,39]]
  edge(p,[...head,head[0]],ink,5);p.poly(head,shadow)
  p.poly([[8,25],[28,22],[38,27],[80,28],[93,21],[114,23],[134,32],[8,32]],warm)
  edge(p,head.slice(0,7),light,2)
  edge(p,head.slice(6),warm,2)
  edge(p,[[8,32],[134,32]],ink,4)
  edge(p,[[10,31],[134,31]],light)
  for(let j=0;j<6;j++){
    const x=43+j*6
    p.line(x,28,x-1,30,(i+j)%7===0?ivory:shadow,2)
    p.dot(x,35,light)
  }
  for(let j of [24,94]){
    p.oval(j,32,12,12,ink);p.oval(j,32,10,10,warm);p.oval(j,32,8,8,shadow)
    for(let k=0;k<8;k++){
      const a=(k+i/8)*PI/4
      p.line(j+cos(a)*7,32+sin(a)*7,j+cos(a)*11,32+sin(a)*11,light,2)
    }
    gem(p,j,32,4,high?blue:red,ivory)
  }
  const x=29+i*13
  diamond(p,x,29,6,1,ivory);diamond(p,x,29,1,5,ivory)
  p.line(110,25,132,31,ivory)
}

function talons(p,i,flight){
  const arm=flight?25:76,step=sin(i*PI/4)*3
  for(let j=0;j<3;j++){
    const y=14+j*11+step
    const a=arm-j*5,b=a+(flight?28:57)-j*2
    const joint=[[20,10],[a-15,13+j*6],[a,y],[b-16,y-3]]
    for(let [w,c] of [[11,ink],[7,plum],[4,amber],[1,gold]])edge(p,joint,c,w)
    const claw=[[b-24,y-6],[b-7,y-3],[b,y+4],[b-1,y+14],[b-7,y+6],[b-24,y+3]]
    edge(p,[...claw,claw[0]],ink,4);p.poly(claw,blue)
    edge(p,claw.slice(0,4),ice,3);edge(p,claw.slice(0,3),ivory)
    for(let k=0;k<4;k++){
      const x=a-18-k*8
      p.poly([[x,y-9],[x+13,y-5],[x+5,y+5],[x-8,y+13]],violet)
      p.line(x-7,y+11,x+10,y-5,blue,2)
    }
  }
}

function sceptre(p,i){
  const a=i*PI/4
  // A forked spear of red glass growing out of the three-pronged sceptre.
  for(let s of [-1,1]){
    for(let k=0;k<3;k++){
      const width=15+k*4,tip=round(23+13*k+7*sin(a+k))
      p.poly([[103,32],[64,32+s*width],[tip,32+s*(width-5)],
        [62,32+s*9],[86,32]],k===0?pink:k===1?red:wine)
    }
    const rim=[[28,32],[61,32+s*9],[75,32+s*25],[105,32+s*10],[80,32+s*14],[76,32+s*6]]
    edge(p,rim,ink,5);p.poly(rim,copper);edge(p,rim,amber,3);edge(p,rim.slice(1,4),gold)
    p.line(74,32+s*23,101,32+s*11,ivory)
  }
  p.rect(5,27,87,11,ink);p.rect(6,29,86,7,copper)
  p.rect(7,29,86,3,amber);p.rect(7,29,86,1,gold)
  for(let j=0;j<9;j++)p.line(14+j*6,28,12+j*6,35,j%2?wine:gold,2)
  diamond(p,96,32,39,12,ink);diamond(p,98,32,36,9,red)
  p.poly([[63,32],[97,24],[134,32]],pink);p.line(82,32,134,32,gold,2)
  p.line(96,24,133,32,ivory)
  gem(p,77,32,9,red,pink);gem(p,100,32,4,wine,ivory)
  diamond(p,109+i*3,32,6,1,ivory);diamond(p,109+i*3,32,1,6,ivory)
}

function plume(p,i){
  let a=i*PI/4,dy=2*sin(a)
  for(let side of [-1,1]){
    const shaft=[[62,40],[70,32],[80,26+dy]]
    p.poly([shaft[0],[68,30+side*4],[74,28+side*5],shaft[2],shaft[1]],side<0?violet:blue)
    for(let k=0;k<4;k++){
      p.line(66+2*k,36-2*k,65+2*k,36-2*k+side*4,side<0?blue:ice)
    }
    edge(p,shaft,ice)
  }
}

function shoot(p,i){
  const u=i/7, v=52-round(28*u)
  for(let side of [-1,1]){
    const stalk=[[72,52],[72+9*side,46],[72+17*side,49-7*u],[72+24*side,38-8*u]]
    edge(p,stalk,ink,6);edge(p,stalk,green,4);edge(p,stalk,jade,2)
    p.poly([[72,v+10],[72+8*side,v+1],[72+12*side,v-14],[72+2*side,v-8]],green)
    p.line(72+12*side,v-14,72,v+10,leaf,2)
    p.poly([[72,51],[72+8*side,v+7],[72+23*side,v+1],[72+12*side,v+16]],jade)
    p.line(72+23*side,v+1,72,51,green,2)
  }
  p.oval(72,v,9,13,ink);p.oval(72,v,7,11,wine)
  p.poly([[66,v+2],[68,v-9],[72,v-14],[77,v-6],[71,v+7]],mix(red,pink,u))
  edge(p,[[68,v-6],[73,v-9],[76,v-4]],gold,2)
  p.path([[69,v+3],[79,v-5],[74,v+8],[65,v-2]],red,3)
}

for(let i=0;i<8;i++){
  const poses=[briar,(p,i)=>needle(p,i,false),(p,i)=>needle(p,i,true),
    (p,i)=>talons(p,i,false),(p,i)=>talons(p,i,true),sceptre,plume,shoot]
  poses.forEach((draw,row)=>{
    const p=new Pixels(144,64)
    draw(p,i)
    atlas.blit(p,144*i,64*row)
  })
}
atlas.save('court_arms')
