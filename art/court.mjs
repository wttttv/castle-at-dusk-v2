// Character sheets, 128 × 80 per pose. Coordinates below are relative to the soles.
// The back foot, weapon hand and cape tip have their own tracks, including during recoil.
import { Pixels, mix, random } from './pixels.mjs'
const { round, max, min, abs, sin, cos, PI, floor } = Math
const ink = '100c20', boot='272037', edge='473353'
const bronze='935042', gold='ed9a50', light='ffe3a2', white='fff9da'
const silver=['24203b','3f3657','736789','beb6cc','fff4ea']
const scarlet=['320e2c','68112f','ae143c','eb2947','ff7960']
const jade=['111a32','19334c','215365','41848a','7ad0be']
const lapis=['170f34','362151','603880','a65db0','ffa4bd']
const steel=['14162f','2b2c4a','54587b','868db0','c9d5ed']
const leather=['241327','492539','814137','bc6e45','edb177']
const ivory=['261e3e','4d3e61','84768d','c4b8b2','fff5cc']
const saffron=['371630','772538','b34a37','e68238','ffe087']
const specs={
  captain: {coat:saffron, armor:ivory, cloak:saffron, hip:25, torso:21, size:10, trail:37, hue:'ffc051'},
  vampire: {coat:scarlet, armor:silver, cloak:scarlet, hip:22, torso:17, size:6, trail:34, hue:'ff596a'},
  knight: {coat:leather, armor:steel, cloak:jade, hip:24, torso:20, size:9, trail:30, hue:'ffa750'},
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
  const heavy=kind==='knight'||kind==='captain', spear=kind==='huntress', robe=kind==='magus'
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
  if(act==='dash'){
    fore=[2,-3,8,-12];rear=[-18,-4,-8,-10]; by=-17; sx=8;sy=-27
    wind=1.7; hand=[15,-19];off=[-9,-22];angle=-.05
  }
  if(act==='crouch' || act==='kneel'){
    bx=-3;by=-10; sx=7;sy=-18+bounce; wind=.52
    const a=act==='kneel'?0:sin(n*PI/4)
    rear=[-13-5*a,0,-3,-4]; fore=[10+6*a,0,9+4*a,-10]
    hand=[8,sy+9]; off=[12,sy+7]; angle=.08; bend=1
    if(act==='kneel'){ by=-13;sx=3;sy=-26+bounce;hand=[-8,sy+9];off=[8,sy+12];angle=.16 }
  }
  if(act==='attack' || act==='riposte'){
    const up=act==='riposte'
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
      const path=heavy?
        [[3,5,-1.06],[-7,-1,-2.36],[-6,-2,-2.45],[8,-1,-1.23],[20,10,-.04],[18,16,.22],[14,17,.4],[10,17,.66]]:
        up?[[1,14,.62],[-5,12,2.77],[7,19,.49],[20,9,-.08],[18,2,-.63],[12,0,-1.12],[8,3,-.88],[6,12,.18]]:
        [[6,6,-1.26],[-6,-1,-2.66],[7,-2,-1.25],[19,9,-.06],[18,14,.24],[13,16,.38],[10,17,.52],[7,16,.66]]
      const [x,y,a]=path[n]; hand=[x,sy+y]; angle=a
      if(n>=contact-1 && n<=contact+1) sweep=up?-1:1
      if(heavy) off=[hand[0]-4,hand[1]+3]
    }
  }
  if(act==='feed'){
    sx=[5,8,9,8,6,4,0,-2][n];sy+=2
    hand=[-6,sy+16];angle=2.62;off=[sx+14,sy+4+bounce]
    fore=[10,0,10,-10]
    wind=.56
  }
  if(act==='coronation' || act==='reign'){
    // Both feet remain on the dais. Lift the blade, settle the shoulders and
    // hold the final pose, leaving room above the hair for the three gems.
    const t=act==='reign'?1:(1-cos(n*PI/7))*.5
    sx=1-round(3*t);sy-=round(t)
    fore=[8,0,9,-10];rear=[-10,0,-6,-10]
    hand=[6+round(t*9+4*sin(PI*t)),sy+round(16-17*t)]
    angle=.66-t*1.95
    off=[7,sy+11]
    wind=.12+.4*t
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
  return {bx,by,sx,sy,fore,rear,hand,off,angle,wind,bend,sweep}
}

function paint(kind,act,n){
  const art=new Pixels(128,80)
  const {coat,armor,cloak,trail,size:w,hue}=specs[kind]
  const hero=kind==='vampire', captain=kind==='captain', heavy=kind==='knight'||captain, spear=kind==='huntress', robe=kind==='magus'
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
  if(hero){
    poly([[sx-9,sy-7],[sx+3,sy],[sx+10,sy-4],[sx+5,sy+6],[sx-3,sy+5]],scarlet[2])
    line(sx-10,sy-7,sx-1,sy-2,scarlet[4])
    oval(X-2,Y-1,7,7,ink)
    poly([[X-3,Y-5],[X+5,Y-4],[X+6,Y+1],[X+4,Y+5],[X+1,Y+6],[X-4,Y+1]],'ca7880')
    poly([[X,Y-4],[X+5,Y-3],[X+5,Y+1],[X+6,Y+2],[X+4,Y+5],[X+2,Y+4]],'ffe3ce')
    rect(X+3,Y+1,2,2,white)
    rect(X+2,Y-1,4,1,ink);dot(X+4,Y,'ff1328')
    rect(X+3,Y+3,2,1,'7f233c');dot(X+4,Y+4,'fffafa')
    poly([[X-4,Y+4],[X-2,Y-1],[X,Y-4],[X+2,Y-2],[X+5,Y-5],[X+2,Y-8],[X-5,Y-8],[X-10,Y-3],[X-13,Y+3],[X-6,Y+2],[X-10,Y+6]],ink)
    path([[X-9,Y-3],[X-5,Y-7],[X+1,Y-7],[X+4,Y-5]],silver[2])
    path([[X-6,Y-3],[X-3,Y-5],[X,Y-5],[X+2,Y-3]],silver[3])
    path([[X-5,Y],[X-9,Y+1],[X-13-wind*3,Y+4+bend]],edge)
    line(X-3,Y-1,X,Y+2,'d28b8f');dot(X-1,Y+3,light)
    dot(X+3,Y-2,white)
    if(act==='reign'||(act==='coronation'&&n>=1)){
      const x=X-2, y=Y-5-(act==='reign'?0:round((7-n)**2*.36))
      const spikes=[[x-8,y-6],[x-3,y-3],[x,y-9],[x+3,y-3],[x+8,y-6],[x+6,y],[x-6,y],[x-8,y-6]]
      poly(spikes,bronze);path(spikes,ink,3);path(spikes,gold)
      line(x-6,y-1,x+6,y-1,light)
      for (const [k,c] of [[-5,'fa6e9a'],[0,'ffbc44'],[5,'71ffff']]){
        oval(x+k,y-2,1,k===0?2:1,c)
        dot(x+k,y-3,white)
      }
      if(act==='reign'&&n<3) {
        const d=1+(n===1?2:0)
        line(x-d,y-9,x+d,y-9,white);line(x,y-9-d,x,y-9+d,white)
      }
    }
  }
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
  dot(sx+3,sy+3,hero?scarlet[3]:hue)
  if(act==='feed'){
    const [u,v]=off
    for(let i=0;i<5;i++){
      const a=i*PI*.4+wave
      line(u+cos(a)*4,v+sin(a)*4,u+cos(a)*6,v+sin(a)*6,scarlet[3])
    }
    oval(u,v,3,3,'ff224f');oval(u,v,1,2,light)
  }
  const [u,v]=hand
  const at=(d,h=0)=>[u+cos(angle)*d-sin(angle)*h,v+sin(angle)*d+cos(angle)*h]
  if(hero||heavy){
    const len=heavy?38:33
    const width=heavy?3:2
    if(sweep) {
      const t=heavy?n-4:n-3
      for(const [amount,offset,color] of [[1.34,-5,hero?'d9296735':'ff841837'],[1.18,-2,hero?'ff426882':'ff9735ab'],[1.01,0,hero?'ffedeeec':'fff6d8ec'],[.71,2,'ffd38695']]){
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
    poly([at(4,-width),at(len-6,-width+1),at(len),at(len-5,width-1),at(4,width)],heavy?gold:'ddddec')
    line(...at(5,1),...at(len-5,1),heavy?bronze:silver[2])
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
  if(kind==='vampire') rows.push('crouch','dash','feed','riposte','coronation','reign')
  else if(kind!=='magus') rows.push('slam','kneel')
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
