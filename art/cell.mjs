// Floor-bound props for the cell block and the forge. Spare highlights for
// these background objects so they do not compete with the player's blade.
import { Pixels, random } from './pixels.mjs'
const ink='0e0e21', iron='272237', steel='50475a', edge='8e7880'
const dark='2f1e2c', wood='583444', brass='9d6047', copper='c08756'
const dice = random(8371)
const sheet = new Pixels(288, 104)
function rivet(b,x,y) {
  b.rect(x-1,y-1,3,3,ink)
  b.rect(x-1,y-1,2,2,brass)
  b.dot(x-1,y-1,copper)
}
function planks(b,x,y,w,h) {
  b.rect(x-1,y-1,w+2,h+2,ink)
  for(let i=0;i<w;i+=8){
    b.rect(x+i,y,7,h,dark)
    b.rect(x+i+1,y,5,h-2,wood)
    b.rect(x+i,y,1,h-3,'77414a')
    b.rect(x+i+dice(4)+1,y+dice(3),1,3+dice(h-6),dark)
  }
  for(const yy of [y+2,y+h-6]){
    b.rect(x-1,yy,w+2,5,ink)
    b.rect(x-1,yy,w+2,1,steel)
    b.rect(x,yy+1,w,2,iron)
    for(const xx of [x+3,x+w-4]) rivet(b,xx,yy+2)
  }
}
function chain(b,x,y,n) {
  for (let j=0;j<n;j++){
    const r=j%2?1:3
    b.oval(x,y,r+1,5,ink)
    b.oval(x,y,r,4,steel)
    if (r>1) b.oval(x,y,r-1,3,ink)
    b.line(x-r,y-2,x-r,y,edge)
    b.rect(x-1,y+2,3,4,iron)
    b.dot(x-1,y+3,brass)
    y+=7
  }
  b.oval(x,y+5,9,10,ink)
  b.oval(x,y+5,8,9,steel)
  b.oval(x,y+6,7,8,iron)
  b.oval(x,y+5,5,6,ink)
  b.oval(x,y+5,4,5,0)
  b.line(x-7,y+1,x-8,y+5,edge)
  b.rect(x-3,y+10,7,6,ink)
  rivet(b,x,y+13)
}
const irons = new Pixels(96,104)
planks(irons,16,7,64,16)
for(const [x,n] of [[27,8],[69,6]]) {
  irons.rect(x-6,9,12,16,ink)
  irons.rect(x-5,10,10,11,iron)
  irons.rect(x-5,10,10,1,steel)
  rivet(irons,x,13)
  chain(irons,x,20,n)
}
for (const x of [37,49,56,63,74,81]) {
  const w=dice(4)+2
  irons.oval(x,103-Math.ceil(w/2),w+1,Math.ceil(w/2),ink)
  irons.oval(x,102-Math.ceil(w/2),w,Math.floor(w/2),steel)
  irons.dot(x-1,101-Math.floor(w/2),edge)
}
sheet.blit(irons,0,0)
const rack=new Pixels(96,104)
for (let x of [19,69]) {
  planks(rack,x,43,8,59)
  rack.rect(x-4,99,16,5,ink)
  rack.rect(x-3,99,14,1,brass)
}
planks(rack,13,51,72,16)
for(let i=0;i<4;i++) {
  const y=6+i%3*8, x=42+i*12
  rack.line(x-11,98,x,y+13,ink,5)
  rack.line(x-11,98,x,y+13,wood,3)
  rack.line(x-12,96,x-1,y+13,brass)
  rack.poly([[x+2,y],[x+5,y+14],[x-1,y+22],[x-6,y+14]],ink)
  rack.poly([[x+2,y+2],[x+4,y+14],[x-1,y+20],[x-4,y+14]],steel)
  rack.poly([[x+2,y+2],[x,y+13],[x-1,y+18],[x-4,y+14]],edge)
  rack.rect(x-4,y+18,7,4,dark)
  rack.rect(x-4,y+18,7,1,copper)
  rack.rect(x-7,50,5,3,iron)
}
planks(rack,12,83,72,16)
for (const [r,c] of [[20,ink],[18,steel],[16,ink],[15,'502435'],[13,'642638']])
  rack.poly([[8+20-r,61],[28,58],[28+r,61],[28+r*.85,81],[28,82+r],[28-r*.85,81]],c)
rack.poly([[28,64],[37,75],[28,92],[19,75]],brass)
rack.poly([[28,68],[34,75],[28,87],[22,75]],dark)
rack.oval(28,76,5,5,ink)
rack.oval(28,75,4,4,steel)
rack.line(25,74,27,72,edge)
sheet.blit(rack,96,0)
const smith=new Pixels(96,104)
planks(smith,26,78,40,25)
smith.rect(22,99,48,5,ink)
smith.rect(24,99,44,2,steel)
const form=[[6,52],[84,52],[84,65],[69,65],[58,71],[58,74],[72,79],[20,79],[33,73],[33,66],[21,64]]
smith.poly(form,ink)
smith.poly([[10,55],[82,55],[82,63],[68,63],[55,69],[55,75],[61,77],[29,77],[36,73],[36,63],[22,62]],iron)
smith.line(9,53,82,53,edge)
smith.line(13,54,82,54,steel,2)
smith.path([[15,57],[25,61],[37,62],[37,74],[31,76]],steel)
smith.line(16,54,29,54,'c99266')
smith.line(65,39,39,52,ink,6)
smith.line(65,39,39,52,brass,3)
smith.poly([[52,32],[66,28],[76,46],[62,52]],ink)
smith.poly([[54,33],[65,30],[74,45],[63,49]],steel)
smith.line(54,34,65,30,edge)
smith.line(57,36,64,48,iron,4)
smith.line(68,37,71,44,'ad6449')
sheet.blit(smith,192,0)
sheet.save('cell')
