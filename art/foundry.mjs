// The aqueduct and the foundry use the same arch, with basalt and fired clay.
import { Pixels, mix, random } from './pixels.mjs'

const ink = '100e20'
const { round, sin, cos, PI } = Math
const cold = ['15162b', '292943', '494666', '685d78', '9a8293']
const warm = ['221528', '44273a', '69414a', '925358', 'ce8155']
function block(b, x, y, w, h, palette, noise) {
  const [shadow, base, face, edge, glint] = palette
  b.rect(x, y, w, h, shadow)
  b.rect(x + 1, y + 1, w - 2, h - 2, base)
  b.rect(x + 1, y + 1, w - 3, h - 5, mix(base, face, .36 + noise(4) * .1))
  b.rect(x + 1, y + 1, w - 3, 1, edge)
  b.rect(x + 1, y + 1, 1, h - 4, face)
  b.rect(x + 2, y + 1, 2, 1, glint)
  for (let k = 0; k < 4; k++)
    b.rect(x + 2 + noise(w - 6), y + 3 + noise(h - 6), noise(2) + 1, 1, k % 2 ? face : base)
}
function arch(b, x, y, inside, outside, p) {
  const point = (r, a) => [round(x + r * cos(a)), round(y - r * sin(a))]
  for (let i = 0; i < 13; i++) {
    const a = i * PI / 13, z = (i + 1) * PI / 13
    const cap = i == 6, r = outside + (cap ? 4 : 0), s = inside - (cap ? 3 : 0)
    const shape = (l, h) => [point(l, a), point(h, a), point(h, z), point(l, z)]
    b.poly(shape(s - 2, r + 2), ink)
    b.poly(shape(s, r), p[1])
    b.poly(shape(s + 3, r - 1), mix(p[1], p[2], cap ? 1 : .53 + i % 3 * .13))
    b.line(...point(r - 1, a), ...point(r - 1, z), p[3])
    b.line(...point(s + 2, a), ...point(s + 2, z), p[4])
    b.line(...point(s, a), ...point(r, a), p[0])
    if (i % 3 === 0) {
      const [u, v] = point(r - 6, (a + z) / 2)
      b.rect(u - 1, v - 1, 3, 3, p[1])
      b.dot(u - 1, v - 1, p[4])
    }
  }
}

function drain() {
  const d = new Pixels(112, 80), dice = random(803)
  for (const sign of [-1, 1]) {
    const x = sign === -1 ? 0 : 83
    for (let j = 0; j < 5; j++) block(d, x, 20 + j * 13, 29, 13, cold, dice)
    block(d, sign === -1 ? 0 : 95, 10, 17, 15, cold, dice)
  }
  d.oval(56, 49, 33, 32, '0a0c1e')
  d.rect(24, 48, 65, 34, '0a0c1e')
  for (let x = 33; x < 82; x += 8) {
    d.rect(x, 21, 4, 33, '20243e')
    d.rect(x, 27, 1, 24, '495471')
    d.rect(x, 44, 4, 1, '68809a')
  }
  d.rect(30, 40, 54, 4, '24243b')
  d.rect(30, 40, 54, 1, '4b4d69')
  for (let x of [18, 83]) {
    for (let i = 0; i < 3; i++) block(d, x, 46 + i * 12, 12, 12, cold, dice)
    block(d, x - 3, 42, 18, 9, cold, dice)
  }
  arch(d, 56, 46, 28, 40, cold)
  d.poly([[56, 5], [63, 12], [56, 25], [49, 12]], ink)
  d.poly([[56, 7], [61, 12], [56, 22], [51, 12]], '675271')
  d.poly([[56, 9], [59, 12], [56, 17], [53, 12]], '75b5c3')
  d.line(54, 12, 56, 10, 'cccabc')
  d.rect(30, 50, 53, 30, '172e49')
  d.save('spillway')
}

function chimney() {
  const b = new Pixels(72, 96), noise = random(162)
  b.rect(3, 0, 66, 96, ink)
  for (let j = 0; j < 8; j++) {
    const split = 16 + (j % 2) * 14 + noise(8)
    block(b, 5, j * 12, split, 12, warm, noise)
    block(b, 5 + split, j * 12, 62 - split, 12, warm, noise)
    for (let k = 0; k < 4; k++) {
      const x = k < 2 ? k * 3 + 5 : 63 - (k - 2) * 4
      b.rect(x, j * 12, 3, 12, k % 2 ? '432638' : '301c30')
    }
  }
  for (let x of [9, 60]) {
    b.rect(x - 2, 0, 4, 96, '201527')
    b.rect(x - 1, 0, 1, 96, '633c42')
  }
  for (let y of [6, 52]) {
    b.rect(1, y, 70, 9, ink)
    b.rect(2, y + 1, 68, 4, '4b3241')
    b.rect(2, y + 1, 68, 1, '95604e')
    for (let x of [5, 15, 55, 65]) b.rect(x, y + 2, 2, 2, 'b67952')
  }
  b.save('flue')
}

function kiln(f) {
  const b = new Pixels(116, 112), dice = random(641)
  const t = f * PI / 6
  b.rect(14, 23, 88, 88, ink)
  b.rect(4, 51, 108, 61, ink)
  b.oval(58, 60, 39, 40, '471226')
  for (let y = 33; y < 111; y++)
    b.rect(23, y, 71, 1, mix('54162a', 'fd5c22', (y - 36) / 74))
  for (let i = 0; i < 11; i++) {
    const x = 27 + 6 * i, wave = t + i * 4
    const tip = 69 + sin(i * 5 + t) * 10 + sin(3 * t + i) * 5 - (5 - Math.abs(i - 5)) * 3
    for (let y = 108; y >= tip; y--) {
      const z = (y - tip) / (108 - tip)
      const u = round(x + (1 - z) * (4 * sin(y * .145 + wave) + 1.5 * cos(y * .26 + t)))
      const w = Math.max(1, round(7 * z ** .72))
      b.rect(u - w, y, 2 * w, 1, z > .54 ? 'ffac29' : z > .26 ? 'fd6522' : 'e53a27')
      if (z > .3) b.rect(u - w + 2, y, 2 * w - 3, 1, z > .68 ? 'fff490' : 'ffb632')
    }
    const y = 90 - (i * 13 + 5 * f) % 60
    b.rect(x + 2 * sin(t + i), y, 1, 2, 'ffb139')
  }
  for (let x = 28; x < 90; x += 10) {
    b.rect(x - 1, 33, 4, 75, '280f21')
    b.rect(x - 1, 42, 1, 66, 'ad3b28')
    b.rect(x + 2, 64, 1, 44, '742232')
    b.poly([[x, 47],[x + 4, 56],[x, 54],[x - 3, 56]], '2c1526')
  }
  for (const y of [61, 89]) {
    b.rect(18, y, 83, 6, ink)
    b.rect(18, y, 83, 1, 'c55328')
    for (let x = 28; x < 90; x += 10) b.rect(x, y + 2, 2, 2, '9f4533')
  }
  for (const x of [6, 95]) {
    for (let j = 0; j < 4; j++) {
      block(b, x, 55 + j * 14, 16, 14, warm, dice)
      b.rect(x + (x < 58 ? 14 : 0), 56 + j * 14, 2, 12, 'd96a36')
    }
  }
  arch(b, 58, 57, 37, 51, warm)
  for (const x of [0, 92]) {
    block(b, x + 1, 54, 22, 9, warm, dice)
    block(b, x + 1, 98, 22, 12, warm, dice)
  }
  for (let i = 0; i < 25; i++) {
    const x = 24 + dice(70), y = 100 + dice(10)
    b.oval(x, y, 3, 2, '702531')
    b.line(x - 1, y - 2, x + 1, y - 2, sin(t + i) > .2 ? 'ffde73' : 'f78837')
  }
  b.rect(0, 108, 116, 4, '1b1022')
  b.rect(2, 108, 112, 1, 'c75b34')
  for (const [w, c] of [[10, ink], [8, 'e19848'], [7, '582437'], [4, 'f34d2c'], [2, 'fff486']])
    b.poly([[58, 14 - 1.32*w], [58 + w, 14], [58, 14 + 1.52*w], [58 - w, 14]], c)
  return b
}
drain()
chimney()
const hearth = new Pixels(116 * 12, 112)
for (let i = 0; i < 12; i++) hearth.blit(kiln(i), 116 * i, 0)
hearth.save('hearth')
