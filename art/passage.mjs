// Swinging counterweight, water wheel and edge profiles of the optional walks.
// The rotation is in the spokes; the base, mounting plate and bearings stay put.
import { Pixels, mix } from './pixels.mjs'

const ink='0c0c21', wine='402337', brass='95503a', amber='dc8540', gold='ffd378'
const ice='9df9ff', pale='fff1bb', blue='325380', teal='3fb1ce'
const { round, PI, cos, sin }=Math
const gear=(p,x,y,angle,d,c)=>{
  for(let k=0;k<12;k++){
    const a=angle+k*PI/6
    p.line(x+d*cos(a),y+d*sin(a),x+(d+4)*cos(a),y+(d+4)*sin(a),ink,7)
    p.line(x+d*cos(a),y+d*sin(a),x+(d+3)*cos(a),y+(d+3)*sin(a),c,4)
  }
}
function wheel(water,i){
  const c=[ink,wine,brass,amber,gold,pale]
  if(water)c.splice(1,5,'202143',blue,teal,ice,'edffff')
  const p=new Pixels(68,96)
  const angle=i*PI/24
  if(water){
    p.rect(26,41,16,54,ink)
    p.rect(29,43,10,49,c[2]);p.rect(29,43,2,49,c[4])
    for(let n=0;n<3;n++){
      p.rect(22-3*n,81+5*n,24+6*n,6,ink)
      p.rect(24-3*n,82+5*n,20+6*n,3,c[2])
      p.rect(24-3*n,82+5*n,20+6*n,1,c[4])
    }
  }else{
    for(let x of [19,49]){
      p.line(x,3,x,29,ink,8);p.line(x,4,x,29,c[2],4);p.line(x-1,4,x-1,29,c[4])
      p.rect(x-7,1,14,10,ink);p.rect(x-5,3,10,6,c[2])
      p.line(x-5,3,x+4,3,c[4]);p.oval(x,6,2,2,c[4])
    }
    p.rect(6,15,56,10,ink);p.rect(8,17,52,5,c[2]);p.rect(8,17,52,2,c[3])
    p.poly([[19,53],[48,53],[55,76],[34,89],[13,76]],ink)
    p.poly([[21,55],[46,55],[51,75],[34,85],[17,75]],c[2])
    p.path([[16,73],[34,83],[52,73]],c[4],2)
  }
  gear(p,34,44,angle,24,c[2])
  for(let [r,j] of [[26,0],[24,4],[22,3],[20,1],[18,0],[17,1]])p.oval(34,44,r,r,c[j])
  for(let k=0;k<6;k++){
    const a=angle+k*PI/3, x=34+round(21*cos(a)), y=44+round(21*sin(a))
    p.line(34,44,x,y,c[2],4)
    p.line(34,44,x,y-1,c[4])
    p.oval(x,y,3,3,c[1]);p.oval(x,y,2,2,c[4]);p.dot(x-1,y-1,c[5])
  }
  for(let [r,j] of [[13,0],[11,2],[9,1]])p.oval(34,44,r,r,c[j])
  // Sword seal in the hub. An exposed blue channel replaces it after impact.
  p.path([[26,52],[41,37],[38,43]],c[4],3)
  p.line(31,47,41,37,c[5],2);p.line(27,44,34,51,c[3],2)
  p.dot(26,52,c[5])
  if(!water)p.line(21,10,46,10,c[4])
  return p
}
const devices=new Pixels(68*8,96*2)
for(let i=0;i<8;i++){
  devices.blit(wheel(false,i),68*i,0)
  devices.blit(wheel(true,i),68*i,96)
}
devices.save('winches')
const profiles=new Pixels(96,4*18)
const palettes=[
  ['301b2d','6c3634','ac5c38','fb9848','ffdc83'],
  ['1a1736','403353','745264','c68759','ffdc8a'],
  ['161b37','2b3c5a','485d83','799dc2','b9e8ef'],
  ['201728','653339','ac583c','e69252','ffe093']]
for(let i=0;i<4;i++){
  const y=18*i,p=profiles,c=palettes[i]
  p.rect(0,y,96,18,ink);p.rect(0,y+1,96,3,c[3]);p.rect(0,y+4,96,10,c[0])
  for(let j=0;j<4;j++){
    const x=j*24
    p.rect(x+1,y+1,22,1,c[4]);p.rect(x+1,y+2,2,2,c[2])
    p.rect(x+1,y+4,23,1,c[1]);p.rect(x+2,y+12,21,2,c[1])
    if(i===2){
      p.rect(x,y+5,23,7,c[2]);p.line(x+3,y+9,x+13,y+9,c[1]);p.rect(x+18,y+6,3,1,c[3])
    }else{
      p.path([[x+2,y+6],[x+12,y+12],[x+21,y+6]],c[1],3)
      p.path([[x+2,y+5],[x+12,y+11],[x+21,y+5]],c[2])
    }
    p.rect(x+11,y+7,3,4,c[0]);p.rect(x+11,y+7,2,2,c[4])
    p.rect(x+1,y+14,23,2,mix(c[1],c[2],.42))
  }
}
profiles.save('walk_edges')
