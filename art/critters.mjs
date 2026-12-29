// Twelve poses of the cellar mouse. Feet stay on the last row of each cell.
import { Pixels } from './pixels.mjs'
const { round, PI, sin } = Math
const sheet = new Pixels(384,64)
const dark = '111428', shade = '43364c', fur = '78637b', rim = 'b99b96'
const ear = 'b96f74', pink = 'c78b90'
function mouse(i, running) {
  const p = new Pixels(48,24)
  const t = i * PI / 4
  const bodyY = (running ? 16 : 15) - round(sin(t)*1.6)
  const headY = running ? 16-round(sin(t+0.9)*2) : [15,14,12,16][i]
  const x = running ? 33 : 31
  const y = bodyY
  const tail = [[1,21],[4,20],[8,21+round(sin(t))],[13,22],[16,y+2],[20,y+1]]
  p.path(tail,dark,3)
  p.path(tail,ear)
  for(const s of [-1,1]) {
    const paw = 24+s*6
    const toe = paw + (running ? round(5*sin(t*s-.5)) : 1)
    const v = running ? 22-round(3*Math.max(0, sin(t*s))) : 22
    p.line(paw,y+1,toe,v,dark,4)
    p.line(paw,y+1,toe,v,shade,2)
    p.rect(toe,v,4,1,pink)
  }
  p.oval(24,y,10,7,dark)
  p.oval(24,y,9,6,shade)
  p.oval(23,y-2,7,4,fur)
  p.line(19,y-5,24,y-6,rim)
  p.poly([[x-6,headY-3],[x+2,headY-6],[x+10,headY+1],[x+5,headY+4],[x-3,headY+4],[x-7,headY]],dark)
  p.poly([[x-6,headY-2],[x+2,headY-5],[x+9,headY+1],[x+3,headY+3],[x-5,headY+3]],fur)
  p.oval(x-3,headY-5,4,4,dark)
  p.oval(x-3,headY-5,3,3,rim)
  p.oval(x-3,headY-5,2,2,ear)
  p.line(x,headY-5,x+3,headY-5,rim)
  p.rect(x+2,headY-3,3,3,dark)
  if (running || i!==3) p.dot(x+3,headY-3,'ffe6bd')
  p.rect(x+9,headY,2,2,pink)
  p.line(x+5,headY+2,x+10,headY+4,rim)
  sheet.blit(p,i*48,running?0:24)
}
for (let i=0;i<8;i++) mouse(i,true)
for (let i=0;i<4;i++) mouse(i,false)
for (let [r,c] of [[19,dark],[17,'494765'],[14,'312e47'],[12,'0c0f23']]) {
  sheet.oval(225,50,r,r,c)
  sheet.rect(225-r,50,2*r+1,14,c)
}
for(let i=-2;i<=2;i++){
  const a=i*0.56
  const u=r=>225+Math.sin(a)*r, v=r=>50-Math.cos(a)*r
  sheet.line(u(13),v(13),u(19),v(19),dark,2)
}
sheet.rect(206,55,6,2,dark)
sheet.rect(238,55,6,2,dark)
sheet.save('burrow')
