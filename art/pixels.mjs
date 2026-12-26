// A tiny offline pixel brush. The game ships the finished PNGs and never runs Node.
import { writeFileSync } from 'node:fs'
import { crc32, deflateSync } from 'node:zlib'

function u32(n) {
  const b = Buffer.alloc(4)
  b.writeUInt32BE(n)
  return b
}
function chunk(type, bytes) {
  const block = Buffer.concat([Buffer.from(type), bytes])
  return Buffer.concat([u32(bytes.length), block, u32(crc32(block))])
}

const inks = new Map()
function ink(c) {
  if (typeof c === 'number') return c
  if (!inks.has(c)) {
    if (!/^[\da-f]{6}([\da-f]{2})?$/i.test(c)) throw Error('Bad ink ' + c)
    inks.set(c, parseInt(c.length === 6 ? c + 'ff' : c, 16))
  }
  return inks.get(c)
}
export function mix(a, b, t) {
  const p = ink(a), q = ink(b)
  t = Math.max(0, Math.min(1, t))
  let v = 0
  for (let k = 24; k >= 0; k -= 8)
    v = v * 256 + Math.round((p >>> k & 255) * (1 - t) + (q >>> k & 255) * t)
  return v
}
export function random(seed) {
  return n => {
    seed = Math.imul(1664525, seed) + 1013904223 >>> 0
    return Math.floor(n * seed / 4294967296)
  }
}
const { round, abs, max, min, floor, ceil } = Math
export class Pixels {
  constructor(w, h) {
    this.w = w
    this.h = h
    this.data = new Uint32Array(w * h)
  }
  at(x, y) {
    return x >= 0 && y >= 0 && x < this.w && y < this.h ? this.data[y * this.w + x] : 0
  }
  dot(x, y, c) {
    x = round(x)
    y = round(y)
    if (x >= 0 && y >= 0 && x < this.w && y < this.h) this.data[y * this.w + x] = ink(c)
  }
  rect(x, y, w, h, c) {
    const l = max(0, round(x)), r = min(this.w, round(x + w))
    if (l >= r) return
    for (let j = max(0, round(y)); j < min(this.h, round(y + h)); j++)
      this.data.fill(ink(c), j * this.w + l, j * this.w + r)
  }
  line(x, y, u, v, c, size = 1) {
    const n = max(1, ceil(abs(x-u)), ceil(abs(y-v))), r = floor(size/2)
    for (let i = 0; i <= n; i++)
      this.rect(x + (u-x)*i/n-r, y + (v-y)*i/n-r, size, size, c)
  }
  path(points, c, size = 1) {
    for (let i = 1; i < points.length; i++) this.line(...points[i-1], ...points[i], c, size)
  }
  poly(points, c) {
    const ys = points.map(p => p[1])
    for (let y = round(min(...ys)); y <= round(max(...ys)); y++) {
      const xs = []
      for (let i = 0; i < points.length; i++) {
        const [x0, y0] = points[i], [x1, y1] = points[(i+1)%points.length]
        if ((y0 > y) !== (y1 > y)) xs.push(round(x0 + (y-y0)*(x1-x0)/(y1-y0)))
      }
      xs.sort((a,b) => a-b)
      for (let i=0; i<xs.length; i+=2) this.rect(xs[i], y, xs[i+1]-xs[i]+1, 1, c)
    }
    this.path([...points,points[0]], c)
  }
  oval(cx, cy, rx, ry, c) {
    for (let y = -ry; y <= ry; y++) {
      const x = round(rx * Math.sqrt(1 - (y/ry)**2))
      this.rect(cx-x, cy+y, x*2+1, 1, c)
    }
  }
  blit(src, x, y, flip = false) {
    for (let j = 0; j < src.h; j++)
      for (let i = 0; i < src.w; i++) {
        const c = src.at(i,j)
        if (c & 255) this.dot(x + (flip ? src.w-1-i : i), y + j, c)
      }
  }
  save(name) {
    const header = Buffer.concat([u32(this.w), u32(this.h), Buffer.from([8,6,0,0,0])])
    const stride = this.w*4+1, pixels = Buffer.alloc(stride*this.h)
    this.data.forEach((v, i) => pixels.writeUInt32BE(v, 1+i*4+floor(i/this.w)))
    writeFileSync(new URL('../assets/game/dusk/' + name + '.png', import.meta.url),
      Buffer.concat([Buffer.from('89504e470d0a1a0a','hex'), chunk('IHDR', header),
        chunk('IDAT', deflateSync(pixels, {level: 9})), chunk('IEND', Buffer.alloc(0))]))
  }
}
