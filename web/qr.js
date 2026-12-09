// QR Code encoder for the door screen: the same algorithm as the on-chain
// gno.land/p/.../qrcode package (byte mode, versions 1-40, levels L/M/Q/H),
// which follows Project Nayuki's QR Code generator (MIT License).
// Usage: const q = QR.encode(text, "M"); q.size; q.get(x, y); QR.toSVG(q, 4)
(function (root) {
  "use strict";
  const ECC = { L: 0, M: 1, Q: 2, H: 3 };
  const FORMAT_BITS = [1, 0, 3, 2];
  const ECC_PER_BLOCK = [
    [-1, 7, 10, 15, 20, 26, 18, 20, 24, 30, 18, 20, 24, 26, 30, 22, 24, 28, 30, 28, 28, 28, 28, 30, 30, 26, 28, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30],
    [-1, 10, 16, 26, 18, 24, 16, 18, 22, 22, 26, 30, 22, 22, 24, 24, 28, 28, 26, 26, 26, 26, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28],
    [-1, 13, 22, 18, 26, 18, 24, 18, 22, 20, 24, 28, 26, 24, 20, 30, 24, 28, 28, 26, 30, 28, 30, 30, 30, 30, 28, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30],
    [-1, 17, 28, 22, 16, 22, 28, 26, 26, 24, 28, 24, 28, 22, 24, 24, 30, 28, 28, 26, 28, 30, 24, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30],
  ];
  const NUM_BLOCKS = [
    [-1, 1, 1, 1, 1, 1, 2, 2, 2, 2, 4, 4, 4, 4, 4, 6, 6, 6, 6, 7, 8, 8, 9, 9, 10, 12, 12, 12, 13, 14, 15, 16, 17, 18, 19, 19, 20, 21, 22, 24, 25],
    [-1, 1, 1, 1, 2, 2, 4, 4, 4, 5, 5, 5, 8, 9, 9, 10, 10, 11, 13, 14, 16, 17, 17, 18, 20, 21, 23, 25, 26, 28, 29, 31, 33, 35, 37, 38, 40, 43, 45, 47, 49],
    [-1, 1, 1, 2, 2, 4, 4, 6, 6, 8, 8, 8, 10, 12, 16, 12, 17, 16, 18, 21, 20, 23, 23, 25, 27, 29, 34, 34, 35, 38, 40, 43, 45, 48, 51, 53, 56, 59, 62, 65, 68],
    [-1, 1, 1, 2, 4, 4, 4, 5, 6, 8, 8, 11, 11, 16, 16, 18, 16, 19, 21, 25, 25, 25, 34, 30, 32, 35, 37, 40, 42, 45, 48, 51, 54, 57, 60, 63, 66, 70, 74, 77, 81],
  ];

  const EXP = new Uint8Array(512), LOG = new Int16Array(256);
  for (let i = 0, x = 1; i < 255; i++) {
    EXP[i] = x; LOG[x] = i;
    x <<= 1; if (x & 0x100) x ^= 0x11d;
  }
  for (let i = 255; i < 512; i++) EXP[i] = EXP[i - 255];
  const mul = (a, b) => (a && b ? EXP[LOG[a] + LOG[b]] : 0);

  function rawModules(v) {
    let r = (16 * v + 128) * v + 64;
    if (v >= 2) {
      const n = Math.floor(v / 7) + 2;
      r -= (25 * n - 10) * n - 55;
      if (v >= 7) r -= 36;
    }
    return r;
  }
  const dataCodewords = (v, e) => Math.floor(rawModules(v) / 8) - ECC_PER_BLOCK[e][v] * NUM_BLOCKS[e][v];

  function rsDivisor(deg) {
    const r = new Uint8Array(deg); r[deg - 1] = 1;
    let root = 1;
    for (let i = 0; i < deg; i++) {
      for (let j = 0; j < deg; j++) { r[j] = mul(r[j], root); if (j + 1 < deg) r[j] ^= r[j + 1]; }
      root = mul(root, 2);
    }
    return r;
  }
  function rsRemainder(data, div) {
    const r = new Uint8Array(div.length);
    for (const b of data) {
      const f = b ^ r[0];
      r.copyWithin(0, 1); r[r.length - 1] = 0;
      for (let i = 0; i < r.length; i++) r[i] ^= mul(div[i], f);
    }
    return r;
  }

  function encode(text, level) {
    const e = ECC[level || "M"];
    const data = new TextEncoder().encode(text);
    let v = 0;
    for (let i = 1; i <= 40; i++) {
      if (4 + (i <= 9 ? 8 : 16) + data.length * 8 <= dataCodewords(i, e) * 8) { v = i; break; }
    }
    if (!v) throw new Error("data too long for a QR Code");

    // data codewords
    const cap = dataCodewords(v, e) * 8, bits = [];
    const put = (val, n) => { for (let i = n - 1; i >= 0; i--) bits.push((val >>> i) & 1); };
    put(4, 4); put(data.length, v <= 9 ? 8 : 16);
    for (const c of data) put(c, 8);
    put(0, Math.min(4, cap - bits.length));
    put(0, (8 - (bits.length % 8)) % 8);
    for (let pad = 0xec; bits.length < cap; pad ^= 0xec ^ 0x11) put(pad, 8);
    const dc = new Uint8Array(bits.length / 8);
    bits.forEach((b, i) => { dc[i >> 3] |= b << (7 - (i & 7)); });

    // error correction and interleaving
    const nb = NUM_BLOCKS[e][v], eccLen = ECC_PER_BLOCK[e][v];
    const raw = Math.floor(rawModules(v) / 8), nShort = nb - (raw % nb), shortLen = Math.floor(raw / nb);
    const div = rsDivisor(eccLen), blocks = [];
    for (let i = 0, k = 0; i < nb; i++) {
      const len = shortLen - eccLen + (i < nShort ? 0 : 1);
      const dat = dc.slice(k, k + len); k += len;
      const blk = Array.from(dat);
      if (i < nShort) blk.push(0);
      blocks.push(blk.concat(Array.from(rsRemainder(dat, div))));
    }
    const cw = [];
    for (let i = 0; i < blocks[0].length; i++)
      for (let j = 0; j < nb; j++)
        if (i !== shortLen - eccLen || j >= nShort) cw.push(blocks[j][i]);

    // matrix
    const size = v * 4 + 17, mod = new Uint8Array(size * size), fn = new Uint8Array(size * size);
    const set = (x, y, d) => { mod[y * size + x] = d ? 1 : 0; fn[y * size + x] = 1; };
    for (let i = 0; i < size; i++) { set(6, i, i % 2 === 0); set(i, 6, i % 2 === 0); }
    const finder = (cx, cy) => {
      for (let dy = -4; dy <= 4; dy++) for (let dx = -4; dx <= 4; dx++) {
        const x = cx + dx, y = cy + dy;
        if (x < 0 || y < 0 || x >= size || y >= size) continue;
        const d = Math.max(Math.abs(dx), Math.abs(dy));
        set(x, y, d !== 2 && d !== 4);
      }
    };
    finder(3, 3); finder(size - 4, 3); finder(3, size - 4);
    if (v > 1) {
      const n = Math.floor(v / 7) + 2, step = Math.floor((v * 8 + n * 3 + 5) / (n * 4 - 4)) * 2;
      const pos = [6];
      for (let i = n - 1, p = size - 7; i >= 1; i--, p -= step) pos[i] = p;
      for (let i = 0; i < n; i++) for (let j = 0; j < n; j++) {
        if ((i === 0 && j === 0) || (i === 0 && j === n - 1) || (i === n - 1 && j === 0)) continue;
        for (let dy = -2; dy <= 2; dy++) for (let dx = -2; dx <= 2; dx++)
          set(pos[i] + dx, pos[j] + dy, Math.max(Math.abs(dx), Math.abs(dy)) !== 1);
      }
    }
    const format = (mask) => {
      const d = (FORMAT_BITS[e] << 3) | mask;
      let r = d;
      for (let i = 0; i < 10; i++) r = (r << 1) ^ ((r >>> 9) * 0x537);
      const b = ((d << 10) | r) ^ 0x5412, bit = (i) => (b >>> i) & 1;
      for (let i = 0; i <= 5; i++) set(8, i, bit(i));
      set(8, 7, bit(6)); set(8, 8, bit(7)); set(7, 8, bit(8));
      for (let i = 9; i < 15; i++) set(14 - i, 8, bit(i));
      for (let i = 0; i < 8; i++) set(size - 1 - i, 8, bit(i));
      for (let i = 8; i < 15; i++) set(8, size - 15 + i, bit(i));
      set(8, size - 8, 1);
    };
    format(0);
    if (v >= 7) {
      let r = v;
      for (let i = 0; i < 12; i++) r = (r << 1) ^ ((r >>> 11) * 0x1f25);
      const b = (v << 12) | r;
      for (let i = 0; i < 18; i++) {
        const a = size - 11 + (i % 3), c = Math.floor(i / 3), bit = (b >>> i) & 1;
        set(a, c, bit); set(c, a, bit);
      }
    }
    let i = 0;
    for (let right = size - 1; right >= 1; right -= 2) {
      if (right === 6) right = 5;
      const up = ((right + 1) & 2) === 0;
      for (let vert = 0; vert < size; vert++) {
        const y = up ? size - 1 - vert : vert;
        for (let j = 0; j < 2; j++) {
          const idx = y * size + right - j;
          if (!fn[idx] && i < cw.length * 8) { mod[idx] = (cw[i >> 3] >>> (7 - (i & 7))) & 1; i++; }
        }
      }
    }
    const MASKS = [
      (x, y) => (x + y) % 2 === 0, (x, y) => y % 2 === 0, (x) => x % 3 === 0, (x, y) => (x + y) % 3 === 0,
      (x, y) => (Math.floor(x / 3) + Math.floor(y / 2)) % 2 === 0, (x, y) => ((x * y) % 2) + ((x * y) % 3) === 0,
      (x, y) => (((x * y) % 2) + ((x * y) % 3)) % 2 === 0, (x, y) => (((x + y) % 2) + ((x * y) % 3)) % 2 === 0,
    ];
    const apply = (m) => {
      for (let y = 0; y < size; y++) for (let x = 0; x < size; x++)
        if (!fn[y * size + x] && MASKS[m](x, y)) mod[y * size + x] ^= 1;
    };
    const PA = [1, 0, 1, 1, 1, 0, 1, 0, 0, 0, 0], PB = [0, 0, 0, 0, 1, 0, 1, 1, 1, 0, 1];
    const penalty = () => {
      let r = 0;
      for (let pass = 0; pass < 2; pass++) for (let a = 0; a < size; a++) {
        let run = 0, prev = -1;
        const at = (b) => (pass === 0 ? mod[a * size + b] : mod[b * size + a]);
        for (let b = 0; b < size; b++) {
          const c = at(b);
          if (b > 0 && c === prev) run++;
          else { if (run >= 5) r += run - 2; run = 1; prev = c; }
          if (b >= 10) {
            let ma = true, mb = true;
            for (let k = 0; k < 11 && (ma || mb); k++) { const q = at(b - 10 + k); if (q !== PA[k]) ma = false; if (q !== PB[k]) mb = false; }
            if (ma || mb) r += 40;
          }
        }
        if (run >= 5) r += run - 2;
      }
      for (let y = 0; y < size - 1; y++) for (let x = 0; x < size - 1; x++) {
        const c = mod[y * size + x];
        if (c === mod[y * size + x + 1] && c === mod[(y + 1) * size + x] && c === mod[(y + 1) * size + x + 1]) r += 3;
      }
      let dark = 0; for (const c of mod) dark += c;
      const total = size * size;
      return r + (Math.floor((Math.abs(dark * 20 - total * 10) + total - 1) / total) - 1) * 10;
    };
    let best = 0, min = Infinity;
    for (let m = 0; m < 8; m++) {
      apply(m); format(m);
      const p = penalty();
      if (p < min) { min = p; best = m; }
      apply(m);
    }
    apply(best); format(best);
    return { version: v, size, mask: best, get: (x, y) => x >= 0 && y >= 0 && x < size && y < size && mod[y * size + x] === 1 };
  }

  function toSVG(q, border, dark, light) {
    const dim = q.size + 2 * border;
    let d = "";
    for (let y = 0; y < q.size; y++) {
      for (let x = 0; x < q.size; ) {
        if (!q.get(x, y)) { x++; continue; }
        const s = x; while (x < q.size && q.get(x, y)) x++;
        d += `M${s + border},${y + border}h${x - s}v1h-${x - s}z`;
      }
    }
    return `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 ${dim} ${dim}" shape-rendering="crispEdges">` +
      `<rect width="100%" height="100%" fill="${light || "#fff"}"/><path fill="${dark || "#000"}" d="${d}"/></svg>`;
  }

  function toText(q) {
    let s = "";
    for (let y = 0; y < q.size; y++) { for (let x = 0; x < q.size; x++) s += q.get(x, y) ? "#" : "."; s += "\n"; }
    return s;
  }

  const api = { encode, toSVG, toText };
  if (typeof module !== "undefined" && module.exports) module.exports = api;
  else root.QR = api;
})(this);
