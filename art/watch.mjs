// The return. The vampire faces away from the viewer, so that the sun picks
// out only the left-hand contour of his armour. One pixel here is two game units.
import { Pixels, random } from './pixels.mjs'

const w=120, h=144, count=16
const {round, sin, cos, PI, max}=Math
const black='0b0a19', ink='161022', blue='28203a', pewter='493050', light='bd6967'
const gold='d28653', sun='ffd98c', glint='fff8c7'
const reds=['2e0d25','56132b','761630','a11b35','c9303c','fb6748']
const sheet=new Pixels(w*count,h)

function parapet(p){
  const rng=random(80341)
  // Two broken steps bring the forward foot and the sword into silhouette.
  p.poly([[0,134],[22,123],[34,112],[41,102],[58,101],[66,108],[120,109],[120,144],[0,144]],black)
  p.poly([[30,104],[34,101],[63,101],[68,102],[68,110],[63,108],[32,111]],ink)
  p.path([[30,104],[35,101],[66,101],[69,103]],gold)
  p.line(33,103,54,103,pewter)
  p.line(32,103,41,103,light)
  p.path([[30,105],[33,105],[32,108],[30,110],[32,113]],pewter)
  p.path([[21,116],[25,112],[66,108],[70,109],[87,109]],blue,3)
  p.path([[21,114],[26,112],[54,109],[58,109]],light)
  p.line(35,110,45,109,gold)
  p.path([[67,107],[88,107],[95,105],[100,107],[120,106]],pewter,2)
  p.line(73,107,79,107,light)
  for(let i=0;i<36;i++){
    const x=18+rng(100), y=max(110,125-(x-19)*.5)+rng(19)
    p.line(x,y,x+2+rng(9),y-1,[ink,ink,blue][rng(3)])
  }
  for(const [x,y,t] of [[22,113,6],[66,107,5],[92,107,10],[112,106,13],[99,116,7],[38,122,5]]){
    for(let i=0;i<6;i++)p.line(x+rng(5),y,x+rng(10)-4,y-rng(t),i%3?ink:blue)
    p.dot(x-1,y-t+2,light)
  }
}

function vampire(i){
  const a=2*PI*i/count, breath=round(.67*sin(a)), p=new Pixels(w,h)
  parapet(p)
  // The far leg disappears into the train. The near boot takes the first step.
  p.poly([[69,62],[78,60],[88,101],[94,105],[94,107],[78,107],[80,102],[77,91],[70,81]],black)
  p.path([[69,68],[75,82],[81,103],[78,105]],pewter)
  p.line(80,100,86,99,light)
  p.line(79,98,84,97,blue)
  p.poly([[68,56],[80,64],[75,78],[62,84],[58,97],[59,100],[39,100],[37,98],[47,94],[50,76]],black)
  p.poly([[67,63],[76,68],[59,81],[52,77]],blue)
  p.path([[65,62],[53,73],[50,77],[47,94],[37,98],[37,99]],light)
  p.path([[62,67],[53,75],[50,76],[50,82]],sun)
  p.path([[39,98],[45,96],[49,94],[49,91]],gold)
  p.poly([[53,81],[60,79],[53,94],[56,96],[52,96],[50,93]],blue)
  p.path([[50,78],[54,80],[61,78],[59,81],[54,83],[50,81]],pewter)
  p.line(51,78,56,80,gold)
  p.line(49,92,55,93,light)
  p.line(51,84,50,89,pewter)
  p.line(42,99,55,99,blue)
  // Blackened steel with an ember at each rivet.
  p.poly([[56,32],[77,30],[87,36],[79,62],[89,76],[71,70],[61,79],[59,59],[52,44]],black)
  p.poly([[59,41],[74,47],[63,61],[58,53]],blue)
  for(let j=0;j<4;j++){
    const y=49+3*j
    p.path([[56+j,y],[65,y+3],[72,y+1]],pewter)
    p.dot(58+j,y+1,light)
  }
  p.path([[59,61],[63,63],[73,62]],gold)
  p.rect(62,61,4,4,light)
  p.rect(63,62,2,2,sun)
  p.path([[62,66],[60,73],[67,74],[70,66]],reds[1],3)
  p.line(60,73,64,75,gold)
  // A low sword points back towards the start button.
  const gleam=1-Math.abs(8-i)/8
  p.poly([[41,69],[46,74],[5,98],[12,90]],black)
  p.poly([[41,70],[44,73],[6,97],[13,90]],pewter)
  p.path([[42,69],[20,85],[8,95]],light)
  p.line(42,69,21,84,sun)
  p.line(42,71,7,96,'c9a9a0')
  p.line(41-gleam*29,71+gleam*21,37-gleam*29,74+gleam*21,glint)
  p.path([[36,64],[38,69],[47,77],[51,77]],black,4)
  p.path([[36,64],[38,68],[48,77],[51,77]],gold,2)
  p.path([[36,64],[38,68],[43,72]],sun)
  p.line(41,72,56,62,black,4)
  p.line(42,72,55,63,gold)
  p.oval(56,62,2,2,gold)
  p.dot(55,61,sun)
  p.oval(42,72,2,2,reds[2])
  p.dot(41,71,glint)
  // Vambrace, sword hand and near pauldrons.
  const b=breath
  p.path([[59,37+b],[54,52],[47,66]],black,10)
  p.path([[58,38+b],[54,51],[49,62]],blue,6)
  p.path([[52,41+b],[49,54],[42,64],[43,68]],light)
  p.path([[50,48],[49,53],[51,53],[54,55],[59,54]],gold)
  p.path([[45,62],[51,54],[51,58],[49,63]],pewter,2)
  p.line(48,55,44,61,sun)
  p.path([[44,61],[48,64],[53,64]],gold,2)
  p.line(44,63,48,66,pewter,2)
  p.poly([[43,64],[49,67],[48,71],[44,71],[42,68]],blue)
  p.path([[43,64],[42,67],[44,70],[47,70]],light)
  p.line(44,66,47,67,pewter)
  p.line(44,68,47,69,pewter)
  p.dot(43,66,sun)
  p.dot(44,69,gold)
  p.poly([[50,40+b],[51,34+b],[59,30+b],[68,37+b],[65,43+b],[58,48+b],[50,45+b]],ink)
  p.path([[49,43+b],[52,34+b],[59,30+b],[66,33+b]],sun)
  p.path([[50,43+b],[58,46+b],[65,43+b]],gold,2)
  p.poly([[51,40+b],[54,35+b],[61,33+b],[65,36+b],[61,36+b],[56,41+b]],pewter)
  p.line(52,37+b,57,34+b,'f79965')
  p.oval(58,40+b,3,3,black)
  p.oval(58,40+b,2,2,reds[3])
  p.dot(57,39+b,sun)
  p.dot(57,40+b,reds[5])

  // Wind travels along the broad mantle, with shorter ripples at the hem.
  function point(t,v){
    const u=t*t, ripple=sin(5.3*t-a+1.9*v)+.28*sin(9*t-2*a+v*1.1)
    const x=65+v*4+(70-v*51+4*sin(PI*v*6)*v)*t+4*sin(PI*t)*(1-v)+v*u*(2.5*cos(a-v*5))
    const y=32+b+6*v+t*(11+v*50)-sin(t*PI)*5*(1-v)+t*(6+3*v)*ripple
    return [x,y]
  }
  const seam=(v,lo=0,hi=1)=>Array.from({length:38},(_,k)=>point(lo+(hi-lo)*k/37,v))
  const hem=(v,end)=>Array.from({length:24},(_,k)=>point(1,v+(end-v)*k/23))
  for(const [v,col] of [[1,0],[.94,1],[.75,2],[.54,1],[.39,3],[.22,2],[.14,3]]){
    p.poly([...seam(0),...hem(0,v),...seam(v,1,0)],reds[col])
  }
  function fold(x,v,dx,spread,col){
    const line=sign=>Array.from({length:32},(_,k)=>{
      const t=k/31
      return point(x+t*dx,v+sign*spread*sin(PI*t))
    })
    p.poly([...line(1),...line(-.45).reverse()],reds[col])
  }
  fold(.03,.24,.89,.06,4)
  fold(.36,.3,.62,.06,2)
  fold(.08,.52,.9,.09,2)
  fold(.20,.41,.76,.14,0)
  fold(.05,.70,.85,.11,1)
  fold(.02,.84,.83,.08,0)
  fold(.05,.10,.67,.06,4)
  p.path(seam(.014),reds[4])
  p.path(seam(.032,.15,.41),reds[5])
  p.path(hem(.26,.65),reds[3])
  p.path(hem(.70,.93),reds[2])
  p.path(seam(.96,.61),reds[2])
  p.path(seam(.99,.78),gold)

  // A high collar and long hair. The three-quarter profile is almost all shadow.
  p.poly([[57,36+b],[50,24+b],[68,30+b],[92,20+b],[80,34+b],[83,36+b],[64,39+b]],reds[0])
  p.path([[57,35+b],[50,24+b],[56,26+b],[63,30+b]],reds[5])
  p.poly([[59,33+b],[76,26+b],[90,22+b],[75,36+b],[65,38+b]],reds[3])
  p.path([[64,37+b],[77,27+b],[91,21+b]],reds[5])
  p.oval(65,19+b,10,11,black)
  p.poly([[55,15+b],[59,11+b],[65,18+b],[61,30+b],[56,28+b],[56,24+b],[53,22+b],[55,19+b]],pewter)
  p.path([[55,15+b],[55,19+b],[53,22+b],[55,22+b],[56,27+b],[59,28+b]],light)
  p.path([[55,15+b],[55,18+b],[53,21+b]],sun)
  p.poly([[55,15+b],[59,16+b],[61,22+b],[57,27+b],[55,23+b],[54,22+b],[55,19+b]],'b15c66')
  p.path([[55,16+b],[55,20+b],[54,21+b],[56,22+b],[58,21+b]],'ffc387')
  p.path([[55,18+b],[58,19+b],[59,18+b]],black)
  p.line(55,20+b,58,19+b,"ff2737")
  p.dot(55,20+b,glint)
  p.line(55,24+b,58,24+b,ink)
  p.dot(56,25+b,'ffddaf')
  p.line(56,27+b,59,26+b,'f59877')
  p.line(57,21+b,59,21+b,'eb8a72')
  const wave=round(sin(a+.6)*2)
  p.poly([[54,13+b],[58,9+b],[64,6+b],[74,9+b],[81,14+wave],[92,16+wave],
    [83,17+wave],[91,20+wave],[80,21+wave],[88,24+wave],[73,24+b],[64,32+b],
    [60,28+b],[64,18+b],[59,15+b],[58,21+b],[57,16+b],[54,16+b]],black)
  p.path([[54,13+b],[58,9+b],[64,6+b],[74,9+b],[81,14+wave],[92,16+wave]],pewter)
  p.path([[53,14+b],[55,12+b],[59,9+b],[63,7+b],[69,8+b]],gold)
  p.line(56,11+b,61,8+b,sun)
  p.path([[57,13+b],[64,10+b],[74,14+wave],[82,15+wave]],blue,2)
  p.path([[62,14+b],[70,19+b],[82,18+wave],[89,20+wave]],ink,2)
  p.path([[68,13+b],[74,17+b],[86,18+wave]],pewter)
  p.path([[72,20+b],[84,23+wave],[91,22+wave]],blue)
  p.path([[63,17+b],[66,22+b],[62,28+b]],blue)
  p.path([[63,20+b],[67,17+b],[65,21+b],[62,23+b]],'9c4a60')
  p.line(62,20+b,67,17+b,light)
  p.dot(62,20+b,sun)
  return p
}
for(let i=0;i<count;i++)sheet.blit(vampire(i),i*w,0)
sheet.save('overlook')
