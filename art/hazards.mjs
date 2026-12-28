// Floor objects share a horizontal baseline. Each cel is drawn at its own
// extension, so the outline, veins and bevels stay one pixel wide.
import { Pixels, mix } from './pixels.mjs'

const ink = '100e20', brass = 'c2763c', gold = 'fabb5d', light = 'ffefaf'
const atlas = new Pixels(112 * 10, 48 * 3)
function steel(t) {
  const b = new Pixels(112, 48)
  b.rect(18, 38, 76, 8, ink)
  b.rect(19, 39, 74, 4, '33253c')
  for (let i = 0; i < 7; i++) {
    const x = 26 + 10 * i, y = 40 - Math.round(4 + t * (i % 2 ? 18 : 22))
    b.rect(x - 5, 39, 10, 3, '877490')
    b.rect(x - 4, 39, 9, 3, ink)
    b.poly([[x - 5, 40], [x, y - 1], [x + 5, 40]], ink)
    b.poly([[x - 3, 39], [x, y + 1], [x + 3, 39]], '504363')
    b.poly([[x - 3, 39], [x, y + 1], [x, 39]], 'a09dc4')
    b.line(x - 3, 39, x, y, 'faf7e3')
    b.line(x + 2, 39, x, y + 2, 'b86960')
    b.line(x, y, x, Math.min(39, y + 5), 'fff9d1')
    if (t > .25) {
      b.dot(x - 1, y + 6, 'ffffff')
      b.dot(x, y + 8, 'ffffff')
      b.line(x, 38, x, 38 - Math.round(t * 7), 'ff6938')
      b.dot(x, 37, gold)
    }
    b.rect(x - 4, 42, 9, 3, '493249')
    b.line(x - 4, 42, x + 3, 42, '9d8493')
    b.rect(x - 2, 42, 5, 2, '641c33')
    b.rect(x - 1, 42, 3, 1, mix('e9532f', light, t))
  }
  for (const x of [19, 90]) {
    b.rect(x, 40, 3, 5, '875041')
    b.rect(x, 40, 3, 1, gold)
    b.dot(x + 1, 43, light)
  }
  return b
}

function rose(b, x, y) {
  b.oval(x, y, 4, 3, ink)
  b.oval(x, y, 3, 3, '751533')
  b.path([[x-3,y],[x-2,y-2],[x+1,y-2],[x+2,y-1],[x+1,y+1],[x-1,y+1]], 'ea2a51')
  b.line(x-1,y-2,x+1,y-2,'ff8774')
  b.dot(x-1, y, light)
  b.line(x+3,y,x+1,y+2,'b52844')
}
function thorns(t, royal) {
  const b = new Pixels(112, 48)
  const span = royal ? 52 : 36
  const n = royal ? 7 : 5
  const vine = (pts, size) => {
    b.path(pts, ink, size + 2)
    b.path(pts, '2d323e', size)
    b.path(pts.map(([x, y]) => [x - 1, y - 1]), '598075')
  }
  for (let i = 0; i < n; i++) {
    const x = 56 + (i - (n - 1) / 2) * 14
    const s = i % 2 ? -1 : 1
    const h = Math.round(4 + t * ((royal ? 32 : 22) - (i * 3 + 1) % 7))
    const y = 40 - h
    // Crooked flowering stems unfurl first. The thorn curves back on itself.
    const tip = x - Math.round(s * t * 5)
    const knee = 40 - Math.round(h * .42)
    if (t > .12) {
      vine([[x - 4*s,40],[x + 3*s,knee],[x + 3*s,y + h*.29]], 4)
      b.poly([[x+2*s,knee+1],[x+8*s,knee-5],[x+3*s,knee-4]], '9e3150')
      b.dot(x + 8*s, knee - 5, 'ffb07e')
    }
    b.poly([[x - 5*s, 40], [x - 2*s, knee], [x - 2*s, y+h*.25],
      [tip, y-1], [x + 5*s, y+h*.29], [x + 5*s, knee], [x, 40]], ink)
    b.poly([[x - 3*s, 40], [x, knee], [x - s, y+h*.28],
      [tip, y], [x + 3*s, y+h*.31], [x + 3*s, knee]], '9a1d41')
    b.path([[x-2*s,39],[x,knee],[x-s,y+h*.28],[tip,y]], 'fd4054', 2)
    b.path([[x,y+h*.44],[x-s,y+h*.27],[tip,y]], 'ffbc81')
    b.line(tip, y, tip+s, y+1, 'fff3b1')
    if (t > .46) {
      b.poly([[x,knee+4],[x-5*s,knee-3],[x+2*s,knee]], 'd4254c')
      b.line(x-5*s,knee-3,x-2*s,knee-2,'ffb381')
    }
  }
  for (const s of [-1, 1]) {
    for (let i = 0; i < span; i += 13) {
      const x = 56 + (i - 1) * s
      vine([[x,41],[x+5*s,38],[x+10*s,40],[x+14*s,40]], 2)
      b.poly([[x+3*s,40],[x+8*s,35],[x+7*s,39]], '376456')
      b.dot(x+7*s,36,'8a9e63')
    }
  }
  for (const dx of (royal ? [-36,-8,22,44] : [-19,18])) rose(b, 56+dx, 38)
  return b
}
for (let i = 0; i < 10; i++) {
  atlas.blit(steel(i/9), 112*i, 0)
  atlas.blit(thorns(i/9, false), 112*i, 48)
  atlas.blit(thorns(i/9, true), 112*i, 96)
}
atlas.save('thorns')

// Cast bronze with a flared lip, two moulding rings, an acanthus border
// and a ruby set into the raised lozenge. The clapper has its own pivot.
const bell = new Pixels(64, 64)
for (const x of [25,32,39]) {
  bell.oval(x, 9, 5, 7, ink)
  bell.oval(x, 8, 4, 5, brass)
  bell.oval(x, 9, 2, 4, ink)
  bell.line(x-3, 6, x-2, 4, light)
}
bell.oval(32,55,29,6,ink)
bell.oval(32,55,27,5,'954a33')
bell.oval(32,55,25,4,'341925')
const radii = [9,13,15,16,17,17,18,18,18,17,17,16,16,16,16,16,16,16,16,16,
  16,16,16,16,17,17,17,18,18,19,19,20,20,21,22,23,24,25,26,27,28,28,28,29,29]
for (let j = 0; j < radii.length; j++) {
  const y = j + 10, r = radii[j]
  const trim = [4,7,10,31,34,38,42].includes(j)
  const groove = [5,8,11,32,35,39,43].includes(j)
  for (let x = -r; x <= r; x++) {
    const f = x/r, g = 1 - f*f
    const v = y + Math.round(2*g)
    const shade = f < -.91 ? 2 : f < -.76 ? 3 : f < -.65 ? 4 : f < -.56 ? 5 :
      f < -.38 ? 4 : f < -.2 ? 3 : f < .16 ? 2 : f < .66 ? 1 : f < .85 ? 0 : 1
    const k = Math.min(7, Math.max(0, shade + (trim ? 2 : groove ? -2 : 0)))
    const c = ['452338','693342','914631','b66337','d5893e',gold,'ffe493',light][k]
    bell.dot(32+x,v,Math.abs(x) === r || j === 44 ? ink : c)
  }
}
for (const d of [-1,1]) {
  for (const dx of [6,12]) {
    const a = 32+d*dx, b = 25-(dx/6)
    bell.path([[a-3,b],[a,b+5],[a+3,b]], '63333a')
    bell.path([[a-2,b],[a,b+3],[a+2,b]], gold)
  }
  bell.path([[32+d*6,36],[32+d*10,34],[32+d*12,31],[32+d*10,31]], '602836', 2)
  bell.path([[32+d*6,35],[32+d*10,33],[32+d*12,30],[32+d*10,30]], brass)
}
for (const [r,h,c] of [[7,10,'542232'],[6,9,brass],[5,8,gold],[4,6,ink],[3,5,'951942'],[2,3,'f54448']])
  bell.poly([[32-r,34],[32,34-h],[32+r,34],[32,34+h]], c)
bell.line(31,33,32,32,light)
bell.save('vesper')
