// Character sheets, 128 × 80 per pose. Coordinates below are relative to the soles.
// The back foot, weapon hand and cape tip have their own tracks, including during recoil.
import { Pixels, random } from './pixels.mjs'
const { round, max, min, abs, sin, cos, PI, floor } = Math
const ink = '100c20', edge='473353'
const bronze='935042', gold='ed9a50', light='ffe3a2', white='fff9da'
const silver=['24203b','3f3657','736789','beb6cc','fff4ea']
const jade=['111a32','19334c','215365','41848a','7ad0be']
const lapis=['170f34','362151','603880','a65db0','ffa4bd']
const steel=['14162f','2b2c4a','54587b','868db0','c9d5ed']
const leather=['241327','492539','814137','bc6e45','edb177']
const ivory=['261e3e','4d3e61','84768d','c4b8b2','fff5cc']
const saffron=['371630','772538','b34a37','e68238','ffe087']
const specs={
  captain: {coat:saffron, armor:ivory, cloak:saffron, hip:25, torso:21, size:10, trail:37, hue:'ffc051'},
  knight: {coat:leather, armor:steel, cloak:jade, hip:24, torso:20, size:9, trail:30, hue:'ffa750'},
  hunter: {coat:ivory, armor:leather, cloak:['241328','502032','8d2537','d94834','ff9559'], hip:21, torso:16, size:6, trail:25, hue:'ffc161'},
  huntress: {coat:jade, armor:leather, cloak:jade, hip:20, torso:15, size:5, trail:25, hue:'ffcd6a'},
  magus: {coat:lapis, armor:lapis, cloak:lapis, hip:19, torso:16, size:6, trail:25, hue:'8af7ff'}
}
const idle=[0,0,-1,-1,-1,0,0,1]
// x/y of the foot and knee in a clockwise run cycle, starting at heel strike.
const stride=[
 [13,0,10,-10],[3,0,8,-9],[-8,0,2,-11],[-16,-3,-5,-11],
 [-13,-9,-3,-13],[-5,-12,6,-14],[4,-9,12,-16],[14,-5,13,-13]
]
function pose(kind,act,n) {
  const {hip,torso}=specs[kind]
  const heavy=kind==='knight'||kind==='captain', spear=kind==='huntress', robe=kind==='magus', hunter=kind==='hunter'
  const reach=heavy?16:spear?14:12
  const bounce=idle[n]
  let bx=0, by=-hip, sx=1, sy=by-torso+bounce, wind=0
  let fore=[7,0,7,-10],rear=[-8,0,-3,-10]
  let hand=[5,sy+16], off=[10,sy+11], angle=0.66
  let bend=0, sweep=0
  if(heavy){
    fore=[10,0,9,-11]; rear=[-10,0,-4,-12]
    hand=[10,sy+16]; off=[13,sy+10]; angle=0.76
  }
  if(spear){ hand=[-6,sy+10]; off=[12,sy+9]; angle=-0.08 }
  if(robe){ hand=[13,sy+7];off=[12,sy+13] }
  if(act==='run'){
    const a=sin(n*PI/4)
    bx=-2; by+=([0,2,1,-1])[n%4]
    sx=heavy?3:6; sy=by-torso+3
    wind=1
    fore=stride[n];rear=stride[(n+4)%8]
    if(heavy){
      hand=[11-3*a,sy+13+bounce]; off=[13,sy+10]; angle=0.57+0.08*a
    } else if(spear){
      hand=[-6,sy+11+a]; off=[12,sy+10+a];angle=-0.1
    } else {
      hand=[-5+4*a,sy+12+3*a]; off=[10-7*a,sy+11+5*a]; angle=2.86+0.15*a
    }
  }
  if(act==='jump' || act==='slam'){
    wind=1.1
    by+=n<4?0:-2; sx=4; sy=by-torso+2
    fore=[7,-6-bounce,11,-16]
    rear=[-10,-2,-3,-10]
    hand=[5,sy+13]; off=[11,sy+9];angle=-0.16+(n*0.058)
    if(n>=4) { fore=[10,-1,9,-12]; rear=[-10,-7,0,-14]; sx=2 }
    if(act==='slam'){
      sy+=3
      angle=[-.78,-.31,.45,.73,.92,.93,.95,.95][n]
      hand=[reach-4,sy+9];off=[10,sy+7]
      if(n===6 || n===7){
        by=-15; sx=5;sy=by-torso+6
        fore=[13,0,12,-11];rear=[-12,0,-5,-4]
        hand=[10,-16]; angle=.54
      }
    }
  }
  if(act==='kneel'){
    bx=-3; by=-13; sx=3; sy=-26+bounce; wind=.52; bend=1
    rear=[-13,0,-3,-4]; fore=[10,0,9,-10]
    hand=[-8,sy+9];off=[8,sy+12];angle=.16
  }
  if(act==='attack'){
    const contact=heavy?4:3
    const lean=heavy?[-2,-4,-3,2,9,10,7,3]:[-2,-4,1,9,10,8,6,2]
    bx=round(lean[n]*.44);by+=n>=contact?4:2;sx=lean[n]; sy=by-torso+abs(sx)*.43
    wind=n<contact?.4:1.04
    fore=[n<contact?7:13,0,9+bx,-9];rear=[-11,0,-6+bx,-10]
    off=[sx+7,sy+12]
    if (spear) {
      const t=[-4,-6,0,14,12,8,3,0][n]
      hand=[-6+t,sy+10]; off=[9+t,sy+9]; angle=[-.2,-.12,-.09,0,0,.03,.01,-.05][n]
    } else if (robe) {
      sx=2;sy=-torso-hip+bounce
      hand=[13,sy+7];off=[n<3?10:21,sy+4]
    } else {
      const path=[[3,5,-1.06],[-7,-1,-2.36],[-6,-2,-2.45],[8,-1,-1.23],
        [20,10,-.04],[18,16,.22],[14,17,.4],[10,17,.66]]
      const [x,y,a]=path[n]; hand=[x,sy+y]; angle=a
      if(n>=contact-1 && n<=contact+1) sweep=1
      if(heavy) off=[hand[0]-4,hand[1]+3]
    }
  }
  if(act==='stun'){
    // Recoil at the hilt, buckle at the knees, then regain balance.
    const sink=[0,3,7,9,10,9,6,2][n]
    bx=[-3,-4,-4,-3,-2,-2,-1,0][n]
    by+=sink
    sx=[-8,-4,1,6,8,7,5,2][n]; sy=by-torso+round(sink*.35)
    bend=n>=2 && n<7?1:0; wind=[1,.72,.54,.42,.3,.2,.1,.1][n]
    fore=[10,0,9+round(sink*.48),-10+round(sink*.25)]
    rear=[-12,0,-6,-10+round(.6*sink)]
    if(spear) {
      hand=[sx-6,sy+10];off=[sx+10,sy+13];angle=[-.4,-.17,.08,.2,.26,.23,.22,.11][n]
    } else if(heavy){
      hand=[sx+6,sy+14];off=[sx+1,sy+10];angle=[-.14,.13,.33,.41,.38,.42,.52,.67][n]
    } else {
      hand=[sx+10,sy+9];off=[sx+9,sy+15];angle=.7
    }
  }
  if(act==='hurt' || act==='death'){
    const a=act==='death'?min(1,n/3):1-n/7
    by+=round(a*4); sx=-6*a; sy=by-torso+2
    hand=[-5,sy+12];angle=.29;off=[sx+10,sy+7]
    if(act==='death'&&n>=2){
      by=-10;sy=by-torso+4+n;sx=6;hand=[5,-8];angle=.13
      fore=[9,0,10,-7];rear=[-14,0,-4,-4];bend=1
    }
  }
  if(hunter){
    // The trigger hand stays under the animated bow, including the snap of the stock.
    if(act==='aim'){
      const j=[0,1,1,2,2,-3,-1,0][n]
      sx=j; sy=-37+(n<2?2-n:0)
      fore=[11,0,9,-9];rear=[-11,0,-6,-10]
      hand=[[4,-26],[4,-29],[5,-31],[6,-33],[6,-33],[1,-33],[2,-31],[4,-26]][n]
      off=[hand[0]+10,hand[1]+[5,3,2,2,2,1,2,4][n]]
      wind=n===5?.9:.2
    } else if(act==='attack'){
      const [x,y,a]=[[2,6,-1.23],[-5,0,-2.36],[5,1,-1.14],[20,8,-.06],
        [18,13,.46],[12,14,.57],[10,14,.38],[8,14,.43]][n]
      hand=[x,sy+y];angle=a
      off=[sx+6,sy+11];sweep=n>=2&&n<=4
    } else if(act==='idle'||act==='run'){
      hand=[sx+6,sy+13+bounce]; off=[sx+11,sy+11]
      angle=(act==='idle'?.49:.33)+bounce*.055
    } else {
      angle=min(.42,angle)
      if(act==='death'&&n>=2)angle=.05
      if(act==='stun')angle=.11
    }
  }
  return {bx,by,sx,sy,fore,rear,hand,off,angle,wind,bend,sweep}
}

function paint(kind,act,n){
  const art=new Pixels(128,80)
  const {coat,armor,cloak,trail,size:w,hue}=specs[kind]
  const captain=kind==='captain', heavy=kind==='knight'||captain, spear=kind==='huntress', robe=kind==='magus', hunter=kind==='hunter'
  const {bx,by,sx,sy,fore,rear,hand,off,angle,wind,bend,sweep}=pose(kind,act,n)
  const dot=(x,y,c)=>art.dot(64+x,79+y,c)
  const rect=(x,y,w,h,c)=>art.rect(64+x,79+y,w,h,c)
  const oval=(x,y,w,h,c)=>art.oval(64+x,79+y,w,h,c)
  const line=(x,y,u,v,c,r=1)=>art.line(64+x,79+y,64+u,79+v,c,r)
  const poly=(ps,c)=>art.poly(ps.map(([x,y])=>[x+64,y+79]),c)
  const path=(ps,c,r=1)=>art.path(ps.map(([x,y])=>[x+64,y+79]),c,r)
  const wave=n*PI/4
  // Fluted cloak. Each fold lags the shoulder a little more towards the hem.
  const length=trail+wind*10+(spear?-3:0)
  const drop=max(6,min(-sy-4,(spear?18:34)-wind*16))
  const hem=(u,j)=>[sx-3-u*length-(j%2?-1:0),sy+1+drop*(j/4)*u+
      (j/4)*9*(1-u)+sin(u*6-wave+j*.64)*u*(3.4+wind)+u*5]
  for(let j=3;j>=0;j--){
    const tail=[]
    for(let i=0;i<16;i++) tail.push(hem(i/15*(1-j*.07),j))
    const under=[]
    for(let i=15;i>=0;i--) under.push(hem(i/15*(1-j*.07),j+1))
    poly([...tail,...under],j%2===0?cloak[2]:cloak[1])
    path(tail,j===0?cloak[4]:cloak[3])
    path(under,cloak[0])
    path(tail.slice(8,15),j===0?cloak[3]:cloak[2])
    if(j===3)path(under.slice(0,8),bronze)
  }
  if(!spear) {
    const dy = min(-4, sy + drop + 2)
    poly([[sx-5,sy],[bx+1,by-1],[bx-8,dy],[bx-15,dy-3],[sx-12,sy+7]],cloak[1])
    path([[bx-14,dy-4],[bx-10,dy-2],[bx-8,dy-4]],cloak[3])
    line(sx-8,sy+6,bx-11,dy-5,cloak[2])
  }
  // Brass limbs and a silver stirrup on the slung crossbow.
  if(hunter && act!=='aim'){
    const x=sx-11, y=sy-4
    line(x-4,y-8,bx-4,by+9,ink,6)
    line(x-4,y-8,bx-4,by+9,leather[2],4)
    line(x-5,y-7,bx-5,by+9,gold)
    const bow=[[x-11,y+9],[x-8,y+3],[x-4,y],[x+5,y-2],[x+9,y]]
    path([bow[0],[bx-6,by+4],bow[4]],ivory[2])
    path(bow,ink,5);path(bow,bronze,3);path(bow,light)
    path([[x-6,y-6],[x-7,y-10],[x-3,y-11],[x-2,y-7]],silver[3],2)
    oval(x-2,y,3,3,ink); oval(x-2,y,2,2,gold);dot(x-2,y,ink)
  }
  // Jointed limbs are outlined before placing metal highlights.
  function leg([x,y,kx,ky],behind){
    const c=behind?[ink,'1b182c','33253f',edge,bronze]:spear?leather:armor
    const hip=bx+(behind?-3:2)
    const s=heavy?7:5
    line(hip,by,kx,ky,ink,s+2); line(kx,ky,x,y-3,ink,s+1)
    line(hip,by,kx,ky,c[1],s);line(kx,ky,x,y-3,c[0],s-1)
    line(kx+1,ky+1,x+1,y-4,c[2],2)
    line(kx+2,ky+2,x+2,y-5,c[3])
    oval(kx,ky,heavy?4:3,2,ink)
    rect(kx-2,ky-2,5,3,c[2])
    rect(kx-1,ky-2,4,1,c[3]);dot(kx+2,ky-2,c[4])
    rect(x-2,y-3,5,3,c[1])
    rect(x-2,y-1,9,2,ink)
    rect(x,y-2,5,2,c[2]);rect(x+3,y-2,2,1,c[3])
    rect(x-2,y-4,5,1,behind?edge:bronze)
  }
  leg(rear,true)
  const arm=(start,end,near)=>{
    const [x,y]=start,[u,v]=end
    const k=x+(u-x)*.44+(near?-3:1),j=y+(v-y)*.57+3
    const tones=near?armor:[ink,'291d36',edge,bronze,gold]
    const b=heavy?6:4
    line(x,y,k,j,ink,b+2);line(k,j,u,v,ink,b+2)
    line(x,y,k,j,tones[1],b);line(k,j,u,v,tones[2],b)
    line(k-1,j-1,u,v-1,tones[3])
    rect(k-2,j-1,5,2,near?bronze:edge)
    dot(k+1,j-1,near?gold:bronze)
    oval(u,v,3,3,ink);oval(u,v,2,2,tones[1]);rect(u,v-2,2,2,tones[3])
  }
  arm([sx+w-3,sy+3],off,false)
  leg(fore,false)
  if(robe){
    poly([[sx-5,sy+7],[sx+6,sy+6],[bx+13,-3],[bx-16,-2],[bx-10,-14]],ink)
    poly([[sx-4,sy+8],[sx+5,sy+8],[bx+11,-4],[bx-13,-3],[bx-8,-12]],coat[2])
    for(let i=0;i<4;i++) line(bx-4+i*2,by,bx-11+i*6,-4,coat[1],2)
    line(bx-11,-5,bx+10,-6,gold)
    line(bx+1,by,bx+5,-6,coat[4])
  }
  poly([[sx-w,sy],[sx+w,sy],[bx+w-1,by-2],[bx+w+2,by+5],[bx-2,by+2],[bx-w-3,by+6]],ink)
  poly([[sx-w+1,sy+1],[sx+w-1,sy+1],[bx+w-2,by],[bx-w,by]],armor[1])
  poly([[sx-1,sy+3],[sx+w-2,sy+1],[bx+4,by-3],[bx,by-2]],armor[2])
  path([[sx-3,sy+5],[sx+2,sy+7],[sx+w-1,sy+3]],armor[3])
  path([[sx-3,sy+7],[sx+2,sy+9],[sx+w-1,sy+6]],armor[0])
  for(let i=0;i<3;i++) line(bx-3,by-4-i*2,bx+4,by-5-i*2,armor[1])
  line(bx-w+1,by-1,bx+w-1,by-2,bronze,3)
  line(bx-w+1,by-2,bx+w-1,by-3,gold)
  rect(bx,by-3,4,4,ink); rect(bx+1,by-3,3,3,gold);dot(bx+2,by-2,light)
  poly([[bx-w,by],[bx-2,by+1],[bx-w-5,by+11]],coat[2])
  line(bx-w,by,bx-w-5,by+10,coat[3])
  // Gorget and faces. A separate silhouette and dominant colour for each role.
  const X=sx+2+2*bend,Y=sy-7+2*bend
  if(heavy){
    const a=sin(wave)
    poly([[X,Y-7],[X-7,Y-14],[X-15,Y-14+a],[X-25,Y-7+a*2],[X-18,Y-8+a],[X-24,Y-4],[X-7,Y-10],[X,Y-3]],cloak[2])
    path([[X,Y-8],[X-7,Y-14],[X-15,Y-14+a],[X-23,Y-8+a*2]],cloak[4])
    oval(X,Y,9,10,ink)
    oval(X,Y,8,9,steel[2])
    oval(X-2,Y-2,6,6,steel[1])
    path([[X-7,Y-3],[X-4,Y-7],[X+2,Y-8],[X+5,Y-6]],steel[4])
    poly([[X-5,Y-2],[X+9,Y-2],[X+7,Y+5],[X+3,Y+9],[X-5,Y+5]],ink)
    line(X-6,Y-3,X+10,Y-3,gold,2)
    rect(X+1,Y,7,1,'ff682e')
    rect(X+5,Y,3,1,white)
    poly([[X-3,Y],[X+5,Y+2],[X+7,Y+2],[X+4,Y+8],[X-2,Y+5]],steel[2])
    line(X+6,Y+3,X+4,Y+7,steel[4])
    for(let i=0;i<3;i++)rect(X-1+2*i,Y+2,1,3,ink)
    poly([[X-5,Y-1],[X-13,Y-12],[X-11,Y-4],[X-5,Y+4]],bronze)
    line(X-13,Y-12,X-5,Y-2,gold,2)
    line(X-12,Y-11,X-7,Y-5,light)
    rect(X-2,Y-11,4,7,gold);line(X,Y-10,X+4,Y-3,light)
    if(captain){
      // A twin crest and a visor of chased gold identify the captain among patrols.
      poly([[X-3,Y-8],[X-10,Y-18],[X-4,Y-22],[X-15,Y-19],[X-25,Y-12+a],[X-11,Y-13]],saffron[2])
      path([[X-4,Y-21],[X-14,Y-18],[X-25,Y-12+a]],saffron[4],2)
      path([[X-4,Y-4],[X-6,Y-14],[X+1,Y-8],[X+6,Y-15],[X+8,Y-6]],gold,2)
      line(X-8,Y-5,X+10,Y-5,light,2)
      poly([[X-1,Y+2],[X+4,Y+3],[X+9,Y+1],[X+4,Y+9]],bronze)
      path([[X-1,Y+2],[X+4,Y+3],[X+9,Y+1]],light)
      line(X+4,Y+3,X+4,Y+9,gold)
      rect(X+2,Y,5,1,'92fcff')
    }
  }
  if(spear||robe){
    const a=robe?lapis:jade
    oval(X-2,Y,8,8,ink)
    poly([[X-9,Y-1],[X-6,Y-7],[X,Y-9],[X+6,Y-5],[X+7,Y-2],[X+1,Y+5],[X-7,Y+7]],a[2])
    path([[X-7,Y-5],[X-1,Y-9],[X+4,Y-6],[X+7,Y-2]],a[4])
    oval(X+1,Y,5,6,ink)
    rect(X+2,Y,4,1,robe?'90fcff':light)
    dot(X-1,Y,'ffaf66')
    line(X-2,Y-3,X+2,Y-6,a[3])
    line(X+2,Y-6,X+7,Y-3,gold)
    if(spear) {
      poly([[X-7,Y+2],[X+5,Y+3],[X+4,Y+6],[X-1,Y+9],[X-10,Y+4]],leather[2])
      line(X-6,Y+1,X+4,Y+3,gold)
      path([[X-6,Y-3],[X-12,Y+2],[X-17,Y+1],[X-23,Y+4+sin(wave)*2]],leather[2],3)
      for(let j=0;j<6;j++)dot(X-7-3*j,Y+1+j*.35,leather[4])
    } else {
      poly([[X-14,Y-5],[X-6,Y-8],[X-1,Y-19],[X-11,Y-21],[X-3,Y-24],[X+1,Y-22],[X+7,Y-9],[X+12,Y-5]],lapis[2])
      line(X-13,Y-5,X+12,Y-5,ink,3);line(X-14,Y-6,X+11,Y-6,gold)
      line(X+2,Y-20,X+6,Y-10,lapis[4]);line(X-4,Y-10,X+6,Y-11,bronze,2)
      dot(X+3,Y-11,light);dot(X+4,Y-11,white)
      line(X-8,Y+3,X+3,Y+9,lapis[3],3)
    }
  }
  if(hunter){
    const brim='283049', feather=sin(wave)*2
    // A broad, brass-bound hat, a single lens and a split scarf.
    oval(X,Y+1,7,8,ink)
    poly([[X-5,Y+2],[X+8,Y+3],[X+6,Y+7],[X+1,Y+11],[X-9,Y+6]],cloak[2])
    path([[X-6,Y+3],[X+1,Y+6],[X+7,Y+3]],cloak[4])
    line(X-4,Y+6,X+2,Y+8,cloak[3],2)
    rect(X+2,Y,5,2,'ff562d');rect(X+4,Y,3,1,white)
    line(X-1,Y-1,X,Y+3,gold);dot(X+8,Y+2,ivory[4])
    poly([[X-14,Y-3],[X-8,Y-6],[X-6,Y-14],[X+4,Y-13],[X+8,Y-6],[X+16,Y-3],
      [X+15,Y-1],[X-14,Y]],ink)
    poly([[X-7,Y-6],[X-5,Y-13],[X+3,Y-12],[X+7,Y-6]],brim)
    path([[X-6,Y-11],[X-5,Y-13],[X+3,Y-12],[X+6,Y-7]],steel[3])
    line(X-7,Y-6,X+7,Y-6,bronze,3);line(X-7,Y-7,X+6,Y-7,gold)
    poly([[X-16,Y-7],[X-8,Y-4],[X+7,Y-5],[X+15,Y-3],[X+5,Y-2],[X-10,Y-2]],brim)
    path([[X-16,Y-7],[X-10,Y-3],[X+9,Y-4],[X+15,Y-3]],ivory[3])
    poly([[X-7,Y-6],[X-13,Y-12],[X-18,Y-12+feather],[X-15,Y-16+feather],[X-10,Y-14]],cloak[3])
    line(X-7,Y-6,X-15,Y-15+feather,cloak[4])
    line(X-3,Y-9,X-3,Y-3,gold,2);line(X-5,Y-7,X-1,Y-7,light)
    dot(X-3,Y-7,white)
    path([[X-4,Y+6],[X-15,Y+6],[X-21,Y+9+feather],[X-29,Y+5+feather]],cloak[3],3)
    line(X-19,Y+8+feather,X-28,Y+4+feather,cloak[4])
  }
  // Clasp and pauldron sit over the arm. Weapons draw in front of the gauntlet.
  arm([sx-w+1,sy+3],hand,true)
  const px=sx-w,py=sy+2, r=heavy?8:5
  oval(px,py,r+1,r,ink)
  oval(px,py,r,r-1,armor[1])
  oval(px-1,py-2,r-2,2,armor[2])
  path([[px-r,py],[px-r+2,py-3],[px,py-r+1],[px+r-1,py-2]],armor[3])
  rect(px-r+2,py-3,3,1,armor[4])
  path([[px-r,py+1],[px,py+r-2],[px+r,py]],heavy?gold:bronze,heavy?2:1)
  if(heavy) {
    line(px-r,py-1,px-r-3,py-10,gold,3)
    line(px-r-4,py-10,px-r,py-4,light)
    rect(px-1,py-1,3,3,gold)
  }
  rect(sx+1,sy+2,4,4,bronze);rect(sx+2,sy+2,2,3,light)
  dot(sx+3,sy+3,hue)
  const [u,v]=hand
  const at=(d,h=0)=>[u+cos(angle)*d-sin(angle)*h,v+sin(angle)*d+cos(angle)*h]
  if(heavy){
    const len=38
    const width=3
    if(sweep) {
      const t=n-4
      for(const [amount,offset,color] of [[1.34,-5,'ff841837'],[1.18,-2,'ff9735ab'],[1.01,0,'fff6d8ec'],[.71,2,'ffd38695']]){
        const curve=[]
        for(let i=0;i<22;i++){
          const a=angle-sweep*amount*(1-i/21)
          const d=len+offset*(.22+i/24)-i*.027
          curve.push([u+cos(a)*d,v+sin(a)*d])
        }
        for(let k=1;k<curve.length;k++) {
          const fade=t===1?.44:t===-1?.68:1
          const c=(parseInt(color.slice(0,6),16)*256)+round(parseInt(color.slice(6),16)*k/21*fade)
          path(curve.slice(k-1,k+1),c,offset<0?1+floor(3*k/22):1)
        }
      }
    }
    line(...at(-6),...at(len-3),ink,2*width+1)
    poly([at(4,-width),at(len-6,-width+1),at(len),at(len-5,width-1),at(4,width)],gold)
    line(...at(5,1),...at(len-5,1),bronze)
    line(...at(5,-width+1),...at(len),white)
    line(...at(3,-width-3),...at(3,width+3),bronze,3)
    line(...at(3,-width-3),...at(3,width+3),light)
    oval(...at(-6),2,2,bronze);dot(...at(-6),light);dot(...at(3),hue)
    if(captain){
      for(const s of [-1,1]){
        poly([at(21),at(24,s*6),at(32,s*9),at(38,s*8),at(33,s*2)],ink)
        poly([at(23),at(25,s*5),at(32,s*8),at(36,s*7),at(32,s*2)],ivory[2])
        path([at(25,s*5),at(32,s*8),at(36,s*7)],white)
      }
      line(...at(22),...at(32),gold,2)
      dot(...at(28),'aaffe1')
    }
  } else if(spear){
    const end=40
    line(...at(-18),...at(end-5),ink,4)
    line(...at(-18),...at(end-5),bronze,2)
    line(...at(-17,-1),...at(end-7,-1),gold)
    poly([at(end-14),at(end-11,-4),at(end),at(end-11,4)],ink)
    poly([at(end-14),at(end-10,-3),at(end),at(end-10,3)],silver[2])
    poly([at(end-14),at(end-10,-3),at(end)],white)
    line(...at(end-15,-2),...at(end-15,2),gold,2)
    rect(off[0]-2,off[1]-1,5,4,ink);rect(off[0]-1,off[1]-1,3,3,leather[3])
    if(act==='attack'&&n===3) for(let j=0;j<3;j++)
      line(19,v-4+j*4,50-j*4,v-4+j*4,'fff2af98')
  } else if(hunter){
    if(act!=='aim'){
      const len=act==='attack'||act==='slam'?34:27
      if(sweep) for(let j=0;j<3;j++){
        const arc=[]
        for(let i=0;i<17;i++){
          const a=angle-(1-i/16)*(1.55-j*.18)
          arc.push([u+cos(a)*(len-j*3),v+sin(a)*(len-j*3)])
        }
        path(arc,['ffffe4da','ffb554aa','e84b253c'][j],j+1)
      }
      line(...at(-4),...at(len-3),ink,5)
      poly([at(4,-2),at(len-8,-2),at(len,-4),at(len-3,1),at(len-10,3),at(4,2)],silver[2])
      path([at(4,2),at(len-9,2),at(len-3,0),at(len,-4)],white,2)
      line(...at(6,-2),...at(len-7,-2),silver[4])
      line(...at(3,-5),...at(3,5),bronze,3)
      line(...at(3,-5),...at(3,5),light)
      oval(...at(-4),2,2,gold);dot(...at(-4),white)
    }
  } else {
    const raised=act==='attack'&&n>=1&&n<=4
    const tx=raised?8:13, ty=raised?-52:-46
    line(tx,ty+4,15,-1,ink,4);line(tx,ty+4,15,-1,bronze,2)
    line(tx-1,ty+6,14,-3,gold)
    oval(tx,ty,5,6,ink)
    for(const dir of [-1,1])path([[tx,ty+9],[tx+dir*6,ty+2],[tx+dir*5,ty-6]],gold,2)
    poly([[tx,ty-6],[tx+3,ty],[tx,ty+6],[tx-3,ty]],'2fa4bd')
    line(tx,ty-4,tx,ty+3,'baffff')
  }
  return art
}

// Columns follow the same eight-beat clock. Rows 0–5 are common to all actors.
for(const kind of Object.keys(specs)){
  const rows=['idle','run','attack','jump','hurt','death']
  if(kind!=='magus') rows.push('slam','kneel')
  if(kind==='hunter') rows.push('aim')
  rows.push('stun')
  const sheet=new Pixels(8*128,80*rows.length)
  rows.forEach((act,row)=>{
    for(let i=0;i<8;i++){
      const frame=paint(kind,act,i)
      if(act==='death' && i>=3){
        const rng=random(90), ash=new Pixels(128,80)
        for(let y=0;y<frame.h;y++) for(let x=0;x<frame.w;x++){
          const c=frame.at(x,y)
          if(!c)continue
          const a=75-y+rng(20)
          if(a<(7-i)*11)ash.dot(x,y,c)
          else if(a<(8-i)*13 && !rng(3))ash.dot(x+rng(7)-3,y-rng(9)*(i-2),rng(3)?specs[kind].hue:c)
        }
        sheet.blit(ash,i*128,row*80)
      } else sheet.blit(frame,i*128,row*80)
    }
  })
  sheet.save(kind)
}

// The captain loses the buckler temporarily while recovering from a parry.
const shield=new Pixels(32,44)
for(let i=0;i<4;i++){
  const w=15-2*i,h=21-2*i
  shield.poly([[16,22-h],[16+w,22-h*.7],[16+w-1,24],[16+w*.61,22+h*.65],[16,22+h],
    [16-w*.61,22+h*.65],[16-w+1,24],[16-w,22-h*.7]],[ink,gold,ivory[1],saffron[1]][i])
}
for(const s of [-1,1]){
  shield.path([[16,35],[16+7*s,16],[16+s,23],[16,8]],light,2)
  shield.line(16,25,16+6*s,24,gold)
}
shield.oval(16,21,4,4,bronze);shield.oval(16,20,3,3,ink)
shield.oval(16,20,2,2,'77faff');shield.dot(15,19,white)
shield.save('buckler')

// A separate bow pivots about the trigger to match uphill and downhill shots.
const bows=new Pixels(8*48,40)
for(let n=0;n<8;n++){
  const bow=new Pixels(48,40)
  const string=[13,10,7,5,5,21,16,14][n]
  bow.poly([[4,17],[34,17],[34,22],[19,22],[17,26],[14,26],[14,22],[4,24]],ink)
  bow.path([[6,21],[14,19],[32,19]],leather[2],4)
  bow.line(6,19,32,18,gold)
  bow.line(4,17,4,23,light,2)
  bow.line(17,21,21,21,gold);bow.dot(17,22,light)
  for(const s of [-1,1]){
    const arc=[[33,20],[34,20+6*s],[30,20+11*s],[24,20+13*s],[22,20+16*s]]
    bow.line(22,20+s*16,13+string,19,ivory[3])
    bow.path(arc,ink,5);bow.path(arc,bronze,3);bow.path(arc,light)
    bow.oval(22,20+16*s,2,2,gold);bow.dot(22,20+16*s,white)
  }
  bow.oval(32,20,4,4,ink);bow.oval(32,20,3,3,bronze)
  bow.oval(32,19,2,2,gold);bow.dot(32,19,white)
  if(n<5){
    bow.line(15,17,40,17,silver[4])
    bow.line(15,16,20,16,saffron[3])
    bow.poly([[36,14],[43,17],[36,20],[37,17]],white)
  } else if(n===5){
    bow.line(37,12,43,22,light);bow.line(36,20,46,15,white)
  }
  bows.blit(bow,n*48,0)
}
bows.save('crossbow')
const bolt=new Pixels(32,10)
bolt.line(3,5,28,5,ink,4)
bolt.line(2,5,24,5,gold,2);bolt.line(5,4,24,4,white)
for(const s of [-1,1]){
  bolt.poly([[0,5+4*s],[8,5+4*s],[13,5],[5,5]],saffron[2])
  bolt.line(2,5+3*s,9,5+s,saffron[4])
}
bolt.poly([[20,0],[32,5],[20,10],[22,5]],ink)
bolt.poly([[21,1],[32,5],[21,9],[23,5]],gold)
bolt.poly([[21,1],[32,5],[22,5]],white)
bolt.save('quarrel')
