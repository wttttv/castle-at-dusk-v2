// Stone thresholds, the reliefs on their keystones and the matching waymarks.
// The portcullis is clipped to the arch. The landscape behind it is fixed.
import { Pixels, mix, random } from './pixels.mjs'

const ink='0c0b1d', iron='28253e', brass='a16a38', glint='ffdc8a'
const colors=['fd6177','ffc569','9db4fd','ff9744','6fffdc','85e5ff']
const base=['441635','65312a','2b245b','692b28','1f4659','213964']
const far=['e74765','ffa04a','cc80ae','fb8247','1bb6a5','5989ee']
const {sin,cos,PI,round}=Math

function emblem(id){
  const b=new Pixels(32,32), hi=colors[id], d=base[id]
  const rim=mix(hi,'fff8cb',.6), mid=mix(d,hi,.57)
  b.oval(16,16,15,15,ink)
  b.oval(16,16,14,14,brass)
  b.oval(16,16,13,13,ink)
  b.oval(16,16,12,12,mix(ink,d,.5))
  if(id===0){
    for(let i=0;i<5;i++){
      const a=i*PI*.4-PI*.5, x=round(16+6*cos(a)), y=round(16+6*sin(a))
      b.oval(x,y,5,5,d);b.oval(x,y-1,4,4,mid);b.line(x-2,y-3,x+1,y-4,hi)
    }
    b.oval(16,16,6,6,d)
    b.path([[12,15],[15,11],[20,12],[21,17],[16,21],[13,17],[16,14],[18,16]],hi,2)
    b.dot(16,15,rim)
  }else if(id===1){
    b.oval(16,16,10,10,mid);b.oval(16,16,9,9,d)
    for(let i=0;i<12;i++){
      let a=i*PI/6
      b.line(16+cos(a)*7,16+sin(a)*7,16+cos(a)*9,16+sin(a)*9,hi)
    }
    b.path([[11,13],[16,16],[19,9]],rim,2);b.oval(16,16,1,1,'fff4d0')
  }else if(id===2){
    b.poly([[5,12],[12,14],[14,9],[18,8],[21,11],[26,12],[20,13],[18,19],[23,21],[17,22],[10,26],[12,20]],hi)
    b.poly([[5,12],[15,15],[20,20],[13,19]],mid)
    b.dot(18,10,ink);b.line(7,12,11,13,rim)
  }else if(id===3){
    b.oval(16,9,3,3,brass);b.oval(16,15,6,6,hi)
    b.poly([[10,14],[21,14],[23,19],[25,21],[7,21],[9,19]],hi)
    b.line(11,17,21,17,d);b.line(8,21,24,21,rim);b.oval(16,23,2,1,mid)
    b.path([[12,15],[12,13],[14,11]],rim,2);b.line(19,12,20,16,mid,2)
  }else if(id===4){
    for(let side of [-1,1]){
      const x=16+side*10
      b.poly([[16,14],[x,10],[x,21],[16,24]],mid)
      b.poly([[16,13],[x-side,10],[x-side,19],[16,22]],rim)
      for(let y of [14,17,20])b.line(16+side*3,y,16+side*7,y-1,d)
    }
    b.line(16,13,16,23,d);b.oval(16,8,3,3,hi);b.oval(17,7,2,2,d)
  }else{
    for(let i=0;i<6;i++){
      const a=i*PI/3-PI/2
      b.line(16,16,16+11*cos(a),16+11*sin(a),hi,2)
      for (let k of [-1,1]) b.line(16+cos(a)*6,16+sin(a)*6,16+cos(a)*8+k*3*sin(a),16+sin(a)*8-k*3*cos(a),mid)
    }
    b.oval(16,16,3,3,rim)
  }
  return b
}

function vista(id){
  const b=new Pixels(64,100), r=random(100+id), hi=colors[id]
  for(let y=0;y<100;y++) b.rect(0,y,64,1,mix(base[id],far[id],1-Math.abs(62-y)/58))
  for(let j=0;j<20;j++) b.dot(r(64),r(54),glint)
  b.oval(39,44,14,14,mix(far[id],hi,.6));b.oval(39,44,11,11,mix(hi,'fffdd7',.54))
  if(id===4) b.oval(44,40,9,9,mix(base[id],far[id],.6))
  for(let row=0; row<3;row++){
    const c=mix(base[id],ink,(row+1)*.27)
    for(let x=-5;x<70;x+=8+r(8)){
      const y=55+row*11+r(12)-Math.abs(32-x)*.24
      if(id===5){
        b.poly([[x-22,97],[x,y-16],[x+21,97]],c)
        b.poly([[x-8,y+1],[x,y-16],[x+5,y-6],[x,y-9],[x-3,y-3]],mix(hi,c,.43))
      }else if(id===0){
        b.rect(x-1,y-5,3,36,c)
        for(let i=0;i<4;i++) b.oval(x-5+r(10),y-13+r(30),5+r(5),6+r(5),c)
        b.oval(x,y-10,2,2,hi)
      }else{
        b.rect(x-4,y,9,100-y,c)
        b.poly([[x-6,y],[x,y-12-r(11)],[x+6,y]],c)
        b.line(x,y-17,x,y-24,c)
        b.rect(x-1,y+4,2,4,hi)
      }
    }
  }
  if(id===1){
    b.oval(33,50,21,21,brass);b.oval(33,50,19,19,glint);b.oval(33,50,18,18,base[id])
    for(let i=0;i<12;i++){
      const a=i*PI/6
      b.line(33+13*cos(a),50+13*sin(a),33+16*cos(a),50+16*sin(a),glint,2)
    }
    b.path([[23,44],[33,50],[41,38]],colors[id],2);b.oval(33,50,2,2,glint)
  }else if(id===2){
    for(let [x,y] of [[36,41],[15,35],[25,51],[49,47]]) b.path([[x-6,y-2],[x-3,y-2],[x,y+1],[x+2,y-2],[x+6,y-4]],ink,2)
  }else if(id===3){
    b.line(32,0,32,28,ink,3)
    b.oval(32,30,4,5,brass);b.oval(32,41,11,12,ink)
    b.poly([[20,42],[44,42],[45,51],[49,55],[16,55],[20,51]],ink)
    b.path([[17,52],[46,52],[41,50],[21,50]],brass)
    b.path([[28,32],[24,35],[22,44]],brass,2);b.oval(32,57,3,2,ink)
  }else if(id===4){
    for(let x of [0,50])for(let y of [26,45,64,83]){
      b.rect(x,y,14,18,ink)
      for(let i=0;i<4;i++){const h=10+r(7);b.rect(x+i*4,y+18-h,3,h,mix(iron,hi,(r(3)+1)/12));b.dot(x+i*4+1,y+15,brass)}
      b.rect(x,y+18,14,1,brass)
    }
    for(let [x,y] of [[23,60],[41,53],[29,34]])b.poly([[x-5,y],[x,y-2],[x+2,y+2],[x-3,y+4]],'ffe3af')
  }
  for(let y=0;y<8;y++)b.rect(25-2*y,76+y*3,14+4*y,3,mix(base[id],hi,y%2?.24:.42))
  return b
}

function arch(id,t){
  const b=new Pixels(112,148),v=vista(id),hi=colors[id],deep=base[id]
  const stone=mix(iron,hi,.18), edge=mix(iron,hi,.4)
  const apex=x=>28+round(Math.pow(Math.abs(x-56)/31,1.58)*37)
  for(let x=14;x<=98;x++){
    const d=Math.abs(x-56)
    const col=d>38?ink:d>=36?edge:d>=34?stone:d>=32?brass:ink
    b.rect(x,apex(x)-17,1,163-apex(x),col)
    b.rect(x,apex(x)-17,1,2,ink);b.rect(x,apex(x)-15,1,2,edge)
    b.rect(x,apex(x)-11,1,6,stone)
    b.rect(x,apex(x)-5,1,1,brass)
  }
  for(let x=26;x<=86;x++){
    for(let y=apex(x);y<143;y++){
      const h=y-43+round(t*13.5), w=(x-26)%10
      let col=v.at(x-24,y-43)
      if(y<43)col=deep
      if(h<96&&(w<3||h%24<4))col=w===2?edge:h%24===1?stone:ink
      if(h>=94&&h<100&&Math.abs(w-1)<(100-h)/2)col=brass
      if(h===91&&w===1)col=glint
      b.dot(x,y,mix(ink,col,.46+t*.067))
    }
  }
  for(let s of [-1,1]){
    let x=56+s*39
    for(let k=0;k<8;k++){
      const y=65+k*10
      b.rect(x-7,y,15,10,ink);b.rect(x-6,y+1,13,9,stone)
      b.rect(x-6,y+1,12,1,edge);b.rect(x+3,y+3,4,7,iron)
    }
    for(let u of [34,41]){
      let a=56+s*u
      b.line(a,64,a,136,ink,4);b.line(a,64,a,136,stone,2)
      b.line(a-1,64,a-1,136,edge)
    }
    for(let y of [61,132,140]){
      b.rect(x-10,y,21,8,ink);b.rect(x-9,y+1,19,5,stone)
      b.rect(x-9,y+1,18,1,y===61?glint:edge)
      b.rect(x-7,y+5,16,1,brass)
    }
    b.poly([[x-7,59],[x,28],[x+7,59]],ink)
    b.poly([[x-4,57],[x,32],[x,57]],edge)
    b.poly([[x-3,56],[x,44],[x+3,56]],deep)
    b.line(x,46,x,53,hi)
    b.rect(x-2,27,5,4,ink);b.rect(x-1,27,3,2,glint)
    for(let i of [18,25,31]){
      let a=56+s*i,y=apex(a)
      b.line(a,y-5,a+s*5,y-11,ink,2);b.line(a-s,y-6,a+s*4,y-12,edge)
    }
    for(let j of [74,116]){
      b.poly([[x-4,j],[x,j-6],[x+4,j],[x,j+7]],ink)
      b.poly([[x-2,j],[x,j-4],[x+2,j],[x,j+4]],hi)
    }
  }
  b.rect(4,143,104,5,ink);b.rect(5,144,102,2,stone);b.rect(17,143,78,1,hi)
  b.blit(emblem(id),40,1)
  return b
}
// The captain and the Regent have no fork, but their crests bookend
// the same set of medals on the combat HUD.
function royal(id) {
  const b=new Pixels(32,32)
  for(const [r,c] of [[15,ink],[14,brass],[13,ink],[12,'441735']])b.oval(16,16,r,r,c)
  if(id===6){
    const shield=[[7,10],[16,7],[25,10],[23,19],[16,26],[9,19],[7,10]]
    b.poly(shield,'71253e');b.path(shield,glint,2)
    b.poly([[16,9],[22,11],[21,18],[16,23]],'c44149')
    b.path([[10,13],[16,16],[22,13]],'fff5bb',2)
    b.line(16,10,16,21,'ffc674',2)
  }else{
    const spikes=[[6,12],[12,16],[11,10],[15,13],[16,6],[18,13],[22,10],[21,16],[26,12],[23,21],[9,21],[6,12]]
    b.poly(spikes,'dd543f');b.path(spikes,glint)
    b.rect(9,19,15,3,'ee9e56');b.line(9,21,23,21,glint)
    b.poly([[16,15],[19,19],[16,23],[13,19]],'ff4647');b.dot(15,18,'fff5ca')
  }
  return b
}
const thresholds=new Pixels(112*9,148*6), seals=new Pixels(32*8,32)
for(let id of [6,7])seals.blit(royal(id),32*id,0)
for(let id=0;id<6;id++){
  seals.blit(emblem(id),32*id,0)
  for(let t=0;t<=8;t++)thresholds.blit(arch(id,t),112*t,148*id)
}
thresholds.save('thresholds');seals.save('waymarks')
