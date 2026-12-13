// Capa de datos: usa Supabase si está configurado, si no, el navegador (modo demo).
(function () {
  const C = window.SR_CONFIG || {};
  const soloDigitos = s => String(s || '').replace(/\D/g, '');
  const usaSB = !!(C.SUPABASE_URL && C.SUPABASE_ANON_KEY && window.supabase);
  const sb = usaSB ? window.supabase.createClient(C.SUPABASE_URL, C.SUPABASE_ANON_KEY) : null;

  // ---------- modo demo (localStorage) ----------
  const LK = 'sr-db-demo-v1';
  const leer = () => { try { return JSON.parse(localStorage.getItem(LK)) || null; } catch (e) { return null; } };
  const vacio = () => ({ clientes: [], pedidos: [], mensajes: [], seq: 0, mseq: 0 });
  const guardar = d => { try { localStorage.setItem(LK, JSON.stringify(d)); } catch (e) {} };
  const uid = () => 'c' + Date.now().toString(36) + Math.random().toString(36).slice(2, 7);

  const local = {
    async crearPedido(p) {
      const d = leer() || vacio();
      const tel = soloDigitos(p.cliente.telefono);
      if (tel.length < 6) throw new Error('Teléfono inválido');
      let c = d.clientes.find(x => x.telefono === tel);
      const datos = { tipo: p.tipo, ...p.cliente, telefono: tel };
      if (c) { for (const k in datos) if (datos[k] || k === 'tipo') c[k] = datos[k]; }
      else { c = { id: uid(), creado: new Date().toISOString(), notas: '', ...datos }; d.clientes.push(c); }
      const id = ++d.seq;
      d.pedidos.push({ id, creado: new Date().toISOString(), cliente_id: c.id, tipo: p.tipo, items: p.items,
        cajas: p.cajas, unidades: p.unidades, total: p.total, comentarios: p.comentarios, estado: 'nuevo' });
      guardar(d); return id;
    },
    async todo() { const d = leer() || vacio(); return { clientes: d.clientes, pedidos: d.pedidos, mensajes: d.mensajes }; },
    async editarPedido(id, cambios) { const d = leer() || vacio(); Object.assign(d.pedidos.find(x => x.id === id) || {}, cambios); guardar(d); },
    async editarCliente(id, cambios) { const d = leer() || vacio(); Object.assign(d.clientes.find(x => x.id === id) || {}, cambios); guardar(d); },
    async registrarMensaje(cliente_id, texto) { const d = leer() || vacio(); d.mensajes.push({ id: ++d.mseq, creado: new Date().toISOString(), cliente_id, texto }); guardar(d); },
    async sesion() { return { email: 'modo demo' }; },
    async entrar() {}, async salir() {},
    borrarTodo() { guardar(vacio()); },
    cargarEjemplo(fn) { guardar(fn(vacio())); }
  };

  // ---------- Supabase ----------
  const nube = {
    async crearPedido(p) {
      const { data, error } = await sb.rpc('crear_pedido', { p });
      if (error) throw error; return data;
    },
    async todo() {
      const [c, p, m] = await Promise.all([
        sb.from('clientes').select('*').order('creado', { ascending: false }),
        sb.from('pedidos').select('*').order('id', { ascending: false }),
        sb.from('mensajes').select('*').order('id', { ascending: false }).limit(2000)
      ]);
      const e = c.error || p.error || m.error; if (e) throw e;
      return { clientes: c.data, pedidos: p.data, mensajes: m.data };
    },
    async editarPedido(id, cambios) { const { error } = await sb.from('pedidos').update(cambios).eq('id', id); if (error) throw error; },
    async editarCliente(id, cambios) { const { error } = await sb.from('clientes').update(cambios).eq('id', id); if (error) throw error; },
    async registrarMensaje(cliente_id, texto) { const { error } = await sb.from('mensajes').insert({ cliente_id, texto }); if (error) throw error; },
    async sesion() { const { data } = await sb.auth.getSession(); return data.session ? { email: data.session.user.email } : null; },
    async entrar(email, password) { const { error } = await sb.auth.signInWithPassword({ email, password }); if (error) throw error; },
    async salir() { await sb.auth.signOut(); }
  };

  window.SR_DB = Object.assign(usaSB ? nube : local, { modo: usaSB ? 'supabase' : 'demo', soloDigitos });
})();
