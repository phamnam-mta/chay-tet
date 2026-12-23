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
    // số byte mỗi điểm ảnh theo kiểu dữ liệu, để cắt đúng khúc nhớ
    const bpp = (f, y) => (f === 0x1903 ? 1 : f === 0x1908 ? 4 : 3) * (y === 0x140B ? 2 : y === 0x1406 ? 4 : 1);
    const px = (p, n, y) => !p ? null : y === 0x140B ? new Uint16Array(u8().slice(p, p + n).buffer) : u8().subarray(p, p + n);
    e.glTexImage2D = (t, l, i, w, h, b, f, y, p) => gl.texImage2D(t, l, i, w, h, b, f, y, px(p, w * h * bpp(f, y), y));
    e.glTexSubImage2D = (t, l, x, y, w, h, f, ty, p) => gl.texSubImage2D(t, l, x, y, w, h, f, ty, px(p, w * h * bpp(f, ty), ty));
    e.glUniform1i = (l, a) => { if (l >= 0) gl.uniform1i(GL.uniforms[l], a); };
    e.glUniform1f = (l, a) => { if (l >= 0) gl.uniform1f(GL.uniforms[l], a); };
    const fl = (p, n) => new Float32Array(wasm_memory.buffer, p, n);
    e.glUniform4fv = (l, n, p) => { if (l >= 0) gl.uniform4fv(GL.uniforms[l], fl(p, 4 * n)); };
    e.glUniformMatrix4fv = (l, n, t, p) => { if (l >= 0) gl.uniformMatrix4fv(GL.uniforms[l], !!t, fl(p, 16 * n)); };
    e.glTexImage3D = (t, l, i, w, h, d, b, f, y, p) => gl.texImage3D(t, l, i, w, h, d, b, f, y, px(p, w * h * d * bpp(f, y), y));
    e.glTexSubImage3D = (t, l, x, y, z, w, h, d, f, ty, p) => gl.texSubImage3D(t, l, x, y, z, w, h, d, f, ty, u8().subarray(p, p + w * h * d * 4));
    // chữ và dữ liệu trả về game nằm trong `box`, game chép sang ngay sau đó
    const str = (p, n) => new TextDecoder().decode(u8().slice(p, p + n)), enc = new TextEncoder(); let box = null;
    const give = (v) => { box = typeof v === 'string' ? enc.encode(v) : v; return box.length; };
    const files = new Map(), http = new Map(); let hn = 0;
    e.ct_box = (p) => { u8().set(box, p); box = null; };
    e.ct_get = (p, n) => { try { return give(localStorage.getItem('chaytet:' + str(p, n)) || ''); } catch { return 0; } };
    e.ct_put = (p, n, v, m) => { try { localStorage.setItem('chaytet:' + str(p, n), str(v, m)); } catch {} };
    e.ct_now = () => Date.now() / 1000;
    e.ct_open = (p, n) => { open(str(p, n), '_blank', 'noopener'); };
    e.ct_js = (p, n) => { let r; try { r = (0, eval)(str(p, n)); } catch { r = undefined; } if (r === undefined || r === null || typeof r === 'object') return -1; return give(JSON.stringify(r)); };
    e.ct_post_http = (u, n, b, m) => { const id = ++hn; http.set(id, null); fetch(str(u, n), { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: str(b, m) }).then((r) => r.ok ? r.text() : '').catch(() => '').then((t) => http.set(id, t)); return id; };
    e.ct_reply = (id) => { const t = http.get(id); if (typeof t !== 'string') return -1; http.delete(id); return give(t); };
    // tải tệp kèm theo khi cần tới: -1 đang tải, -2 không có
    e.ct_fetch = (p, n) => { const k = str(p, n), f = files.get(k); if (f instanceof Uint8Array) { files.delete(k); return give(f); } if (f === undefined) { files.set(k, 1); const u = 'kho/' + k.replace('/', '_') + (k.endsWith('.jpg') ? '' : '.wasm');
      const go = (left) => fetch(u).then((r) => { if (!r.ok) throw 0; return r.arrayBuffer(); }).then((b) => files.set(k, new Uint8Array(b))).catch(() => { if (left) setTimeout(go, 2500, left - 1); else files.set(k, 2); }); go(3); } return f === 2 ? -2 : -1; };
    e.ct_event = () => window.ctEvents?.length ? give(JSON.stringify(window.ctEvents.shift())) : -1;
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
  const say = document.getElementById('p'), bar = document.querySelector('#bar div'), cover = document.getElementById('t');
  addEventListener('visibilitychange', () => { if (document.hidden) window.ctEvents.push(['hide']); });
  addEventListener('pagehide', () => window.ctEvents.push(['hide']));
  document.getElementById('glcanvas').addEventListener('webglcontextlost', () => { cover.style.display = 'grid'; say.innerHTML = 'Máy vừa ngủ nên hình bị mất. Game đã tự lưu, <a href="">mở lại</a> rồi chọn Chơi tiếp.'; });
  (async () => {
    if (!document.createElement('canvas').getContext('webgl2')) throw new Error('trình duyệt không có WebGL2, hãy dùng Chrome, Edge hoặc Firefox mới');
    const all = window.CT_SIZE, mb = (x) => (x / 1048576).toFixed(0), parts = []; let n = 0;
    for (const f of ['chay-tet.0.wasm', 'chay-tet.1.wasm']) {
      const r = await fetch(f); if (!r.ok) throw new Error('mạng trục trặc (' + r.status + ')');
      const rd = r.body.getReader();
      for (;;) { const { done: d, value } = await rd.read(); if (d) break; parts.push(value); n += value.length; bar.style.width = Math.min(100, 100 * n / all) + '%'; say.textContent = `Đang tải ${Math.min(mb(n), mb(all))} / ${mb(all)} MB`; }
    }
    say.textContent = 'Đang mở game…';
    const buf = await new Blob(parts).arrayBuffer();
    const mod = await WebAssembly.compile(buf);
    for (let i = 0; i < Math.max(1, Math.min(3, (navigator.hardwareConcurrency || 4) - 2)); i++) { const w = new Worker('tho.js'); w.onmessage = (e) => done.push(e.data); w.postMessage({ mod }); workers.push(w); }
    load(new Response(buf, { headers: { 'Content-Type': 'application/wasm' } }));
    const t = setInterval(() => { if (typeof wasm_exports !== 'undefined' && wasm_exports) { clearInterval(t); setTimeout(() => { cover.style.display = 'none'; document.getElementById('glcanvas').focus(); }, 400); } }, 60);
  })().catch((e) => { say.textContent = 'Không mở được: ' + e.message; });
})();
