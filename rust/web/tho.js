// Luồng phụ: nạp cùng gói wasm, chỉ dùng hàm dựng phố.
let ex = null, wait = [];
onmessage = async (e) => {
  if (e.data.mod) {
    const imp = {};
    for (const i of WebAssembly.Module.imports(e.data.mod)) if (i.kind === 'function') (imp[i.module] ||= {})[i.name] = () => 0;
    ex = (await WebAssembly.instantiate(e.data.mod, imp)).exports;
    for (const w of wait) run(w); wait = [];
  } else if (ex) run(e.data); else wait.push(e.data);
};
function run([k, a, b]) {
  const n = ex.w_build(k, a, b), out = new Uint8Array(n + 12);
  new Int32Array(out.buffer, 0, 3).set([k, a, b]);
  out.set(new Uint8Array(ex.memory.buffer, ex.w_ptr(), n), 12);
  postMessage(out, [out.buffer]);
}
