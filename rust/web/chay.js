// Nối các hàm WebGL2 còn thiếu, luồng phụ dựng phố và phần tải gói.
(() => {
  const done = [], workers = []; let turn = 0;
  miniquad_add_plugin({ name: 'chaytet', version: 1, register_plugin(o) {
    const e = o.env, u8 = () => new Uint8Array(wasm_memory.buffer);
    e.glDeleteVertexArrays = (n, p) => { const a = new Int32Array(wasm_memory.buffer, p, n); for (const i of a) { gl.deleteVertexArray(GL.vaos[i]); GL.vaos[i] = null; } };
    e.glDepthMask = (f) => gl.depthMask(!!f);
    e.glPolygonOffset = (a, b) => gl.polygonOffset(a, b);
    e.glRenderbufferStorage = (t, f, w, h) => gl.renderbufferStorage(t, f, w, h);
    e.glTexParameterf = (t, k, v) => { if (k === 0x84FE && !gl.getExtension('EXT_texture_filter_anisotropic')) return; gl.texParameterf(t, k, v); };
    e.glUniform2f = (l, a, b) => gl.uniform2f(GL.uniforms[l], a, b);
    e.glUniform3f = (l, a, b, c) => gl.uniform3f(GL.uniforms[l], a, b, c);
    e.glUniform4f = (l, a, b, c, d) => gl.uniform4f(GL.uniforms[l], a, b, c, d);
    e.glTexImage2D = (t, l, i, w, h, b, f, y, p) => gl.texImage2D(t, l, i, w, h, b, f, y, p ? u8().subarray(p, p + w * h * 4) : null);
    e.glUniform1i = (l, a) => { if (l >= 0) gl.uniform1i(GL.uniforms[l], a); };
    e.glTexImage3D = (t, l, i, w, h, d, b, f, y, p) => gl.texImage3D(t, l, i, w, h, d, b, f, y, p ? u8().subarray(p) : null);
    e.glTexSubImage3D = (t, l, x, y, z, w, h, d, f, ty, p) => gl.texSubImage3D(t, l, x, y, z, w, h, d, f, ty, u8().subarray(p, p + w * h * d * 4));
    e.ct_save = (p, n) => { try { localStorage.setItem('chaytet-rust', new TextDecoder().decode(u8().slice(p, p + n))); } catch {} };
    e.ct_load = (p, m) => { try { const b = new TextEncoder().encode(localStorage.getItem('chaytet-rust') || ''); if (b.length > m) return 0; u8().set(b, p); return b.length; } catch { return 0; } };
    e.ct_post = (k, a, b) => workers[turn++ % workers.length].postMessage([k, a, b]);
    e.ct_poll = () => done.length ? done[0].length : 0;
    e.ct_take = (p) => u8().set(done.shift(), p);
  } });
  // trình duyệt chỉ cho phát tiếng sau lần bấm đầu tiên
  let ac = null;
  const wake = () => { if (typeof wasm_exports === 'undefined' || !wasm_exports?.snd_fill) return; if (ac) { ac.resume(); return; }
    ac = new AudioContext(); const n = ac.createScriptProcessor(1024, 0, 1);
    n.onaudioprocess = (e) => { const o = e.outputBuffer.getChannelData(0); if (document.hidden) { o.fill(0); return; } o.set(new Float32Array(wasm_memory.buffer, wasm_exports.snd_fill(o.length, ac.sampleRate), o.length)); };
    n.connect(ac.destination); };
  for (const k of ['keydown', 'pointerdown']) addEventListener(k, wake, true);
  const say = document.getElementById('p');
  (async () => {
    const r = await fetch('chay-tet.wasm'), all = +r.headers.get('content-length') || 0, parts = []; let n = 0;
    const rd = r.body.getReader();
    for (;;) { const { done: d, value } = await rd.read(); if (d) break; parts.push(value); n += value.length; say.textContent = `đang tải ${(n / 1048576).toFixed(0)}${all > n ? ' / ' + (all / 1048576).toFixed(0) : ''} MB`; }
    const buf = await new Blob(parts).arrayBuffer();
    const mod = await WebAssembly.compile(buf);
    for (let i = 0; i < Math.max(1, Math.min(3, (navigator.hardwareConcurrency || 4) - 2)); i++) { const w = new Worker('tho.js'); w.onmessage = (e) => done.push(e.data); w.postMessage({ mod }); workers.push(w); }
    document.getElementById('t').remove();
    load(URL.createObjectURL(new Blob([buf], { type: 'application/wasm' })));
  })().catch((e) => { say.textContent = 'Không mở được: ' + e.message; });
})();
