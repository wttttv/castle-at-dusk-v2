// The same gilt edges and garnets as the keep. Panels are drawn at native
// resolution and stretched only in their centres by Godot's nine-slice boxes.
import { Pixels, mix } from './pixels.mjs'

const ink = '0b0918', indigo = '171429', dark = '341932', bronze = '714335'
const gold = 'dea15f', amber = 'b86c3b', honey = 'ffda8b', white = 'fff1cd'
const red = 'dc2148', berry = '761337', pink = 'ff7985'
const { round, max, abs, sin, cos, PI } = Math

function bevel(p,n,cut,c) {
  for (let y=n; y<p.h-n; y++) {
    const inset = n+max(0,cut-Math.min(y-n,p.h-1-y-n))
    p.rect(inset,y,p.w-2*inset,1,c)
  }
}
function diamond(p,x,y,w,h,c) {
  p.poly([[x,y-h],[x+w,y],[x,y+h],[x-w,y]],c)
}
function ruby(p,x,y,r) {
  diamond(p,x,y,r,r+2,ink)
  diamond(p,x,y,r-1,r+1,gold)
  diamond(p,x,y,r-2,r,berry)
  diamond(p,x,y-1,r-3,r-2,red)
  p.line(x-r+4,y-1,x,y-r+2,pink)
  p.line(x,y+1,x,y+r-2,'930d38')
  p.dot(x-1,y-2,white)
}

const panel = new Pixels(72,72)
bevel(panel,0,9,'070414e8')
bevel(panel,1,9,bronze)
bevel(panel,2,9,'cf8a50')
bevel(panel,3,8,'2a1e31')
bevel(panel,5,7,'573749')
bevel(panel,6,6,'10101ffb')
panel.rect(14,3,44,1,'684536')
for (const a of [-1,1]) for (const b of [-1,1]) {
  const pos=(x,y)=>[a<0?71-x:x,b<0?71-y:y]
  const line=(points,c,thick)=>panel.path(points.map(([x,y])=>pos(x,y)),c,thick)
  line([[4,17],[4,9],[9,4],[17,4]],dark,3)
  line([[1,17],[1,10],[10,1],[17,1]],honey)
  line([[5,20],[5,11],[11,5],[20,5]],gold)
  line([[7,16],[7,12],[12,7],[16,7]],bronze)
  diamond(panel,...pos(8,8),4,4,ink)
  diamond(panel,...pos(8,8),3,3,gold)
  diamond(panel,...pos(8,8),2,2,berry)
  panel.dot(...pos(8,7),pink)
  panel.dot(...pos(6,16),honey)
  panel.dot(...pos(16,6),honey)
}
panel.save('panel')

for (const kind of ['crimson','slate','focus','slot']) {
  const button = new Pixels(44,36)
  const focused = kind==='focus', active = kind==='crimson', slot = kind==='slot'
  const base = active?'82203e':slot?'171528eb':'2a2439'
  const lower = active?'43152d':slot?'0e0e1bee':'181629'
  const cut = slot?5:6
  bevel(button,0,cut,focused?honey:ink)
  bevel(button,1,cut,focused?white:slot?'93634f':'ad7456')
  bevel(button,2,cut-1,focused?'c67647':active?'4b1630':ink)
  bevel(button,3,cut-1,base)
  for(let i=0;i<8;i++) {
    const y = button.h-4-i
    const cap = 3+max(0,cut-1-i)
    button.rect(cap,y,button.w-cap*2,1,mix(lower,base,i/8))
  }
  button.rect(9,3,26,1,active?'d85866':slot?'413047':'524057')
  button.rect(9,button.h-2,26,1,active?gold:bronze)
  if (focused) bevel(button,2,cut-1,0)
  for(const x of [6,37]) for(const y of [6,29]){
    diamond(button,x,y,focused?2:1,focused?2:1,focused?gold:bronze)
    button.dot(x,y,focused?white:slot?gold:honey)
  }
  button.save('ui_'+kind)
}

const sword = new Pixels(24,24)
sword.path([[3,20],[11,12]],ink,5)
sword.path([[3,20],[11,12]],bronze,3)
sword.path([[3,20],[11,12]],honey)
sword.poly([[7,14],[18,2],[23,0],[22,6],[10,17]],'5b628c')
sword.poly([[7,14],[18,2],[23,0],[21,4],[9,16]],'b1d3eb')
sword.path([[7,14],[18,2],[23,0],[9,14]],'fff7eb')
sword.path([[9,15],[22,2]],'e1fcff')
sword.path([[5,10],[5,13],[11,19],[14,19]],ink,4)
sword.path([[5,10],[5,13],[11,19],[14,19]],amber,3)
sword.path([[4,10],[5,12],[12,18],[14,18]],honey)
diamond(sword,8,15,3,3,honey)
diamond(sword,8,15,2,2,red)
sword.dot(8,14,white)
diamond(sword,2,21,2,2,gold)
sword.dot(1,21,white)
sword.save('ui_sword')

// A crossed guard, and a mail hauberk carrying the house garnet.
const guard = new Pixels(24,24)
for(const reverse of [0,1]){
  const stroke=(points,c,n=1)=>guard.path(points.map(([x,y])=>[reverse?23-x:x,y]),c,n)
  stroke([[3,20],[9,14],[18,5],[21,2]],ink,5)
  stroke([[3,20],[9,14]],gold,3)
  stroke([[9,14],[19,4],[21,2]],'6487bc',3)
  stroke([[8,14],[21,1]],'dcffff')
  stroke([[4,12],[11,19]],amber,3)
  stroke([[4,11],[12,19]],honey)
  diamond(guard,reverse?20:3,20,2,2,honey)
}
diamond(guard,12,10,5,5,'40c8ed')
diamond(guard,12,10,3,3,'eaffff')
guard.path([[12,2],[12,13]],'faffff')
guard.save('ui_parry')

const mail = new Pixels(24,24)
mail.poly([[1,5],[7,2],[12,5],[17,2],[23,5],[21,12],[18,11],[19,21],[12,23],[5,21],[6,11],[2,12]],bronze)
for(const f of [x=>x,x=>23-x]){
  mail.poly([[f(2),6],[f(7),3],[f(11),7],[f(11),20],[f(6),19],[f(7),10],[f(2),11]],'7581aa')
  mail.path([[f(1),5],[f(7),2],[f(11),5]],honey,2)
  mail.path([[f(3),7],[f(7),5],[f(11),8]],'d7eaff',2)
  mail.path([[f(3),10],[f(7),9],[f(8),11],[f(11),13]],'3e3a65',2)
  for(const y of [15,18,21]) mail.path([[f(6),y-2],[f(11),y]],y==21?gold:'36395c',2)
}
diamond(mail,11,10,4,5,gold)
diamond(mail,11,10,3,4,berry)
diamond(mail,11,9,2,2,pink)
mail.dot(10,8,white)
mail.save('ui_armor')

const drop = new Pixels(24,24)
function blood(p,x,y){
  p.poly([[x,y-11],[x+2,y-5],[x+7,y+2],[x+7,y+7],[x+4,y+10],[x,y+11],
    [x-5,y+10],[x-8,y+7],[x-8,y+2],[x-3,y-5]],'7c1538')
  p.poly([[x,y-11],[x+1,y-4],[x+5,y+2],[x+4,y+7],[x-1,y+9],
    [x-5,y+8],[x-7,y+6],[x-7,y+2],[x-3,y-5]],'c31d43')
  p.poly([[x,y-8],[x+1,y-2],[x+3,y+1],[x-1,y+5],[x-4,y+8],[x-6,y+6],[x-6,y+2]],'f93854')
  p.path([[x-6,y+5],[x-6,y+2],[x-1,y-6]],pink,2)
  p.path([[x-5,y+4],[x-5,y+2],[x-3,y]],'ffe3ce',2)
  p.dot(x-3,y+7,pink);p.line(x-2,y+9,x+2,y+8,'fb5364')
}
blood(drop,12,11)
drop.save('ui_drop')

const dash = new Pixels(24,24)
for(const j of [9,0]) {
  dash.poly([[3+j,2],[13+j,10],[14+j,12],[4+j,22],[6+j,15],[j,15],[4+j,12],[j,9],[6+j,9]],berry)
  dash.path([[3+j,2],[13+j,11],[5+j,20]],red,3)
  dash.path([[3+j,2],[12+j,11],[4+j,20]],pink)
  dash.path([[7+j,8],[10+j,11],[7+j,14]],white,2)
  dash.line(j,11,8+j,11,red,2)
}
dash.save('ui_dash')

// Branch emblems keep the double motion of the original dash arrow.
const fang = new Pixels(24,24)
for(const j of [7,0]){
  fang.poly([[j+1,3],[j+14,6],[j+10,13],[j+7,17],[j,22],[j+5,12],[j+5,8]],berry)
  fang.poly([[j+2,4],[j+13,6],[j+9,13],[j+1,21],[j+6,10]],red)
  fang.poly([[j+6,7],[j+11,7],[j+8,13],[j+2,20],[j+6,11]],pink)
  fang.path([[j+6,8],[j+10,7],[j+5,16]],white)
  fang.line(j+4,4,j+10,5,honey)
}
diamond(fang,18,17,3,4,red)
diamond(fang,18,17,1,2,white)
fang.save('ui_fang')

const wing = new Pixels(24,24)
for(const [x,y] of [[4,11],[1,8],[0,4]]) {
  wing.poly([[x,y],[x+10,y+3],[x+16,y+8],[x+13,y+11],[x+7,y+6],[x+1,y+4]],'38416b')
  wing.path([[x,y],[x+9,y+3],[x+14,y+8]],'3b9ed5',3)
  wing.path([[x,y-1],[x+9,y+2],[x+14,y+7]],'affbfa')
  wing.line(x+3,y,x+7,y+1,'ffffff')
}
wing.path([[2,4],[12,3],[21,10],[14,20]],'3e5995',3)
wing.path([[2,4],[12,3],[21,10],[14,20]],'c2faff')
ruby(wing,18,13,4)
wing.save('ui_wing')

const settings = new Pixels(24,24)
for(let i=0;i<8;i++){
  const a=i*PI/4
  settings.line(11.5+cos(a)*6,11.5+sin(a)*6,11.5+cos(a)*9,11.5+sin(a)*9,gold,5)
}
settings.oval(12,12,9,9,amber)
settings.oval(12,11,8,8,honey)
settings.oval(12,12,5,5,bronze)
settings.oval(12,12,4,4,ink)
settings.oval(12,12,2,2,'e23a50')
settings.dot(11,11,white)
settings.save('ui_gear')

const day = new Pixels(72,24)
for(let i=0;i<12;i++){
  const a=i*PI/6
  day.line(12+cos(a)*7,12+sin(a)*7,12+cos(a)*10,12+sin(a)*10,gold,2)
}
day.oval(12,12,6,6,gold)
day.oval(12,11,5,5,honey)
day.oval(11,10,3,3,white)
day.oval(36,12,7,7,'ff8468')
day.oval(36,11,6,5,honey)
day.rect(25,13,22,10,0)
day.rect(25,13,22,1,honey)
day.rect(29,16,14,1,'eb8062')
day.rect(32,19,8,1,'ce5161')
day.oval(59,12,9,9,'94adff')
day.oval(59,11,9,8,'dceaff')
day.oval(63,8,9,9,0)
diamond(day,65,6,2,4,white)
diamond(day,59,10,1,2,honey)
day.save('ui_clock')

// A tiny winged blood gem on the left of the life bars.
const crest = new Pixels(40,40)
for (const s of [1,-1]) {
  const points=[[14,14],[9,9],[1,7],[0,10],[4,19],[7,17],[13,26],[14,31],[20,33]]
  const wing=points.map(([x,y])=>[20+(x-20)*s,y])
  crest.poly(wing,'481632')
  crest.path(wing,ink,3)
  crest.path(wing.slice(0,6),gold)
  crest.path([[17,24],[12,13],[3,10]].map(([x,y])=>[20+(x-20)*s,y]),red,2)
}
diamond(crest,20,20,13,19,ink)
diamond(crest,20,20,11,17,amber)
diamond(crest,20,19,10,16,honey)
diamond(crest,20,20,9,15,indigo)
blood(crest,20,20)
crest.save('ui_crest')

// Forged from the three relics, drawn with separate stone settings.
const diadem = new Pixels(144,64)
for(const side of [1,-1]) {
  const points=a=>a.map(([x,y])=>[72+side*x,y])
  const stair=[[0,5],[13,29],[27,14],[32,31],[50,19],[40,49],[0,56]]
  diadem.poly(points(stair),bronze)
  diadem.path(points(stair),ink,5)
  diadem.path(points(stair),gold,3)
  diadem.path(points(stair),honey)
  diadem.poly(points([[1,12],[1,49],[37,44],[45,26],[30,35],[26,22],[12,33]]),'4a202f')
  for(let j=0;j<3;j++){
    const blade=[[37,39+j*4],[67-j*5,25+j*9],[60-j*6,34+j*9],[37,45+j*3]]
    diadem.poly(points(blade),bronze)
    diadem.path(points(blade),gold)
    diadem.line(72+side*40,40+j*4,72+side*(64-j*5),27+j*9,honey)
  }
  diadem.path(points([[0,46],[37,40],[47,26]]),gold,3)
  diadem.path(points([[0,53],[39,46],[47,26]]),white)
  for(const [x,y] of [[27,14],[50,19]]){
    diamond(diadem,72+side*x,y,4,5,bronze)
    diamond(diadem,72+side*x,y-1,3,4,honey)
    diadem.dot(72+side*x,y-3,white)
  }
  const x = 72+23*side
  diamond(diadem,x,37,8,10,ink)
  diamond(diadem,x,37,6,8,gold)
  diamond(diadem,x,37,5,7,side>0?'316198':'944775')
  diamond(diadem,x,36,3,5,side>0?'97f7ee':'ffa0c4')
  diadem.dot(x-1,34,white)
}
diadem.path([[72,9],[72,53]],bronze,3)
ruby(diadem,72,37,11)
diamond(diadem,72,7,4,6,honey)
diamond(diadem,72,6,2,4,white)
diadem.save('ui_crown')

// Pause is a sprite so the glyph cannot be lost in a browser's fallback font.
const pause = new Pixels(18,18)
for (const x of [3,11]) {
  pause.rect(x-1,2,6,15,bronze)
  pause.rect(x,2,4,13,gold)
  pause.rect(x,2,2,12,white)
  pause.rect(x+1,2,3,2,honey)
}
pause.save('ui_pause')

const icon = new Pixels(128,128)
bevel(icon,0,22,ink)
bevel(icon,4,19,amber)
bevel(icon,6,18,indigo)
for(let y=0;y<40;y++)for(let x=0;x<40;x++){
  const c=crest.at(x,y)
  if(c&255)icon.rect(x*3+4,y*3+4,3,3,c)
}
icon.save('castle_mark')

// A ruby chalice rests on a small stepped plinth. The last cel is spent.
const flask = new Pixels(9*40,52)
for(let i=0;i<9;i++){
  const p=new Pixels(40,52)
  const full=i<8
  const rim=full?honey:'917778', brass=full?gold:'705262'
  for(const [w,y,h] of [[15,46,5],[12,42,4],[8,40,2],[5,30,10]]) {
    p.rect(20-w,y,w*2+1,h,ink)
    p.rect(21-w,y+1,w*2-1,h-1,bronze)
    p.rect(21-w,y+1,w*2-1,1,brass)
    p.rect(21-w,y+1,2,1,rim)
  }
  p.rect(18,31,2,10,brass)
  p.rect(16,35,9,2,brass)
  for(const s of [-1,1]){
    const handle=[[20+9*s,20],[20+16*s,18],[20+15*s,24],[20+7*s,30]]
    p.path(handle,ink,5)
    p.path(handle,brass,2)
    p.dot(20+15*s,19,rim)
  }
  p.poly([[7,17],[33,17],[29,27],[20,33],[11,27]],ink)
  p.poly([[9,18],[31,18],[28,26],[20,31],[12,26]],brass)
  p.poly([[11,20],[29,20],[27,25],[20,30],[13,25]],full?berry:dark)
  p.oval(20,18,13,3,ink)
  p.oval(20,18,12,2,rim)
  p.oval(20,18,10,1,full?red:dark)
  if(full) {
    ruby(p,20,25,5)
    const v=8+round(2*sin(i*PI/4))
    p.poly([[20,v-7],[24,v],[23,v+3],[20,v+5],[17,v+3],[16,v]],berry)
    p.poly([[20,v-5],[23,v],[22,v+2],[19,v+3],[17,v]],red)
    p.line(18,v,20,v-3,white)
    p.dot(21,v+3,pink)
    p.line(12+i*2,18,14+i*2,18,white)
    const sx=i<4?6:34,sy=10+(i*3%5)
    const r=[1,3,2,0][i%4]
    p.line(sx-r,sy,sx+r,sy,rim)
    p.line(sx,sy-r,sx,sy+r,white)
  } else diamond(p,20,25,3,4,bronze)
  flask.blit(p,i*40,0)
}
flask.save('chalice')
