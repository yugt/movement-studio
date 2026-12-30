// Bounding-volume tree of a triangle soup, stored depth-first with skip links so a shader can walk it without a stack.
// nodes: 2 texels each  (min.xyz, skip) (max.xyz, leaf ? first*16+count : -1)      tris: 6 texels each  v0,mat | e1 | e2 | n0 | n1 | n2
export function build(P, N, M, leaf = 4) {
  const n = M.length, C = new Float32Array(n * 3), B = new Float32Array(n * 6), idx = new Uint32Array(n);
  for (let i = 0; i < n; i++) { idx[i] = i; for (let a = 0; a < 3; a++) { const x = P[i * 9 + a], y = P[i * 9 + 3 + a], z = P[i * 9 + 6 + a]; B[i * 6 + a] = Math.min(x, y, z); B[i * 6 + 3 + a] = Math.max(x, y, z); C[i * 3 + a] = (B[i * 6 + a] + B[i * 6 + 3 + a]) / 2; } }
  const nodes = []; const K = 12, area = b => { const x = b[3] - b[0], y = b[4] - b[1], z = b[5] - b[2]; return x < 0 ? 0 : x * y + y * z + z * x; }, empty = () => [1e9, 1e9, 1e9, -1e9, -1e9, -1e9], grow = (b, i) => { for (let a = 0; a < 3; a++) { b[a] = Math.min(b[a], B[i * 6 + a]); b[a + 3] = Math.max(b[a + 3], B[i * 6 + 3 + a]); } }, join = (b, c) => { for (let a = 0; a < 3; a++) { b[a] = Math.min(b[a], c[a]); b[a + 3] = Math.max(b[a + 3], c[a + 3]); } };
  (function rec(s, e) {
    const b = empty(), cb = [1e9, 1e9, 1e9, -1e9, -1e9, -1e9]; for (let k = s; k < e; k++) { const i = idx[k]; grow(b, i); for (let a = 0; a < 3; a++) { cb[a] = Math.min(cb[a], C[i * 3 + a]); cb[a + 3] = Math.max(cb[a + 3], C[i * 3 + a]); } }
    const at = nodes.length; nodes.push([...b, -1, 0]); let best = Infinity, ba = -1, bk = 0;
    if (e - s > leaf) for (let a = 0; a < 3; a++) { const w = cb[a + 3] - cb[a]; if (w < 1e-7) continue; const bb = Array.from({ length: K }, empty), c = new Array(K).fill(0);
      for (let k = s; k < e; k++) { const i = idx[k], q = Math.min(K - 1, Math.floor((C[i * 3 + a] - cb[a]) / w * K)); c[q]++; grow(bb[q], i); }
      const R = []; let r = empty(), m = 0; for (let q = K - 1; q > 0; q--) { join(r, bb[q]); m += c[q]; R[q] = area(r) * m; } r = empty(); m = 0; for (let q = 0; q < K - 1; q++) { join(r, bb[q]); m += c[q]; const cost = area(r) * m + R[q + 1]; if (m && m < e - s && cost < best) { best = cost; ba = a; bk = q; } } }
    if (ba < 0) { if (e - s > 15) { const m = (s + e) >> 1; rec(s, m); rec(m, e); } else nodes[at][6] = s * 16 + (e - s); }
    else { const w = cb[ba + 3] - cb[ba]; let i = s, j = e - 1; while (i <= j) { const q = Math.min(K - 1, Math.floor((C[idx[i] * 3 + ba] - cb[ba]) / w * K)); if (q <= bk) i++; else { const t = idx[i]; idx[i] = idx[j]; idx[j--] = t; } } rec(s, i); rec(i, e); }
    nodes[at][7] = nodes.length;
  })(0, n);
  return { nodes, idx, P, N, M };
}
export function pack(trees) {
  const W = 2048, nn = trees.reduce((s, t) => s + t.nodes.length, 0), nt = trees.reduce((s, t) => s + t.M.length, 0), H = c => Math.ceil(c / W), nd = new Float32Array(W * H(nn * 2) * 4), td = new Float32Array(W * H(nt * 6) * 4), range = []; let n0 = 0, t0 = 0;
  for (const T of trees) { range.push([n0, n0 + T.nodes.length]); T.nodes.forEach((b, i) => { const o = (n0 + i) * 8; nd.set([b[0], b[1], b[2], n0 + b[7], b[3], b[4], b[5], b[6] < 0 ? -1 : b[6] + t0 * 16], o); });
    for (let k = 0; k < T.M.length; k++) { const i = T.idx[k], p = i * 9, o = (t0 + k) * 24, P = T.P, N = T.N; for (let a = 0; a < 3; a++) { td[o + a] = P[p + a]; td[o + 4 + a] = P[p + 3 + a] - P[p + a]; td[o + 8 + a] = P[p + 6 + a] - P[p + a]; for (let v = 0; v < 3; v++) td[o + 12 + v * 4 + a] = N[p + v * 3 + a]; } td[o + 3] = T.M[i]; }
    n0 += T.nodes.length; t0 += T.M.length; }
  return { W, nd, nh: H(nn * 2), td, th: H(nt * 6), range, nodes: nn, tris: nt };
}
// the hairspring changes shape: same tree, new boxes. T.P/T.N are updated in place.
export function refit(T) { const { nodes, idx, P } = T; for (let i = nodes.length - 1; i >= 0; i--) { const b = nodes[i]; b[0] = b[1] = b[2] = 1e9; b[3] = b[4] = b[5] = -1e9; if (b[6] >= 0) { const s = Math.floor(b[6] / 16), c = b[6] % 16; for (let k = s; k < s + c; k++) for (let v = 0; v < 3; v++) for (let a = 0; a < 3; a++) { const x = P[idx[k] * 9 + v * 3 + a]; if (x < b[a]) b[a] = x; if (x > b[a + 3]) b[a + 3] = x; } } else for (const c of [i + 1, nodes[i + 1][7]]) for (let a = 0; a < 3; a++) { b[a] = Math.min(b[a], nodes[c][a]); b[a + 3] = Math.max(b[a + 3], nodes[c][a + 3]); } } }
