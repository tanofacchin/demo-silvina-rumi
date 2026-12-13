-- Sistema de pedidos Silvina Rumi: correr una sola vez en Supabase > SQL Editor

create table if not exists clientes (
  id uuid primary key default gen_random_uuid(),
  creado timestamptz not null default now(),
  tipo text not null default 'may',          -- 'may' comercio | 'min' consumidor final
  nombre text not null,
  comercio text,
  cuit text,
  telefono text not null unique,             -- solo dígitos, identifica al cliente
  email text,
  provincia text,
  localidad text,
  direccion text,
  cp text,
  notas text
);

create table if not exists pedidos (
  id bigint generated always as identity primary key,
  creado timestamptz not null default now(),
  cliente_id uuid not null references clientes(id) on delete cascade,
  tipo text not null,
  items jsonb not null,                      -- [{producto, opcion, cantidad, unidades, subtotal}]
  cajas int not null default 0,
  unidades int not null default 0,
  total numeric,
  comentarios text,
  estado text not null default 'nuevo'       -- nuevo | confirmado | enviado | entregado | cancelado
);

create table if not exists mensajes (
  id bigint generated always as identity primary key,
  creado timestamptz not null default now(),
  cliente_id uuid not null references clientes(id) on delete cascade,
  texto text not null
);

-- Emails que pueden entrar al panel (agregá el del dueño abajo)
create table if not exists duenos (email text primary key);
alter table duenos enable row level security;
-- insert into duenos (email) values ('mail-del-dueno@ejemplo.com');

create or replace function es_dueno() returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from duenos where email = auth.jwt()->>'email')
$$;

-- Solo los dueños logueados pueden leer y modificar
alter table clientes enable row level security;
alter table pedidos enable row level security;
alter table mensajes enable row level security;

drop policy if exists dueno_clientes on clientes;
drop policy if exists dueno_pedidos on pedidos;
drop policy if exists dueno_mensajes on mensajes;
create policy dueno_clientes on clientes for all to authenticated using (es_dueno()) with check (es_dueno());
create policy dueno_pedidos on pedidos for all to authenticated using (es_dueno()) with check (es_dueno());
create policy dueno_mensajes on mensajes for all to authenticated using (es_dueno()) with check (es_dueno());

-- La tienda pública solo puede CREAR pedidos, a través de esta función.
-- Si el teléfono ya existe, actualiza los datos del cliente; si no, lo crea.
create or replace function crear_pedido(p jsonb)
returns bigint
language plpgsql
security definer
set search_path = public
as $$
declare
  cid uuid;
  pid bigint;
  tel text := regexp_replace(coalesce(p->'cliente'->>'telefono',''), '\D', '', 'g');
begin
  if length(tel) < 6 then raise exception 'Teléfono inválido'; end if;
  if jsonb_array_length(coalesce(p->'items','[]'::jsonb)) = 0 then raise exception 'Pedido vacío'; end if;

  insert into clientes (tipo, nombre, comercio, cuit, telefono, email, provincia, localidad, direccion, cp)
  values (p->>'tipo', p->'cliente'->>'nombre', p->'cliente'->>'comercio', p->'cliente'->>'cuit', tel,
          p->'cliente'->>'email', p->'cliente'->>'provincia', p->'cliente'->>'localidad',
          p->'cliente'->>'direccion', p->'cliente'->>'cp')
  on conflict (telefono) do update set
    tipo = excluded.tipo, nombre = excluded.nombre,
    comercio = coalesce(nullif(excluded.comercio,''), clientes.comercio),
    cuit = coalesce(nullif(excluded.cuit,''), clientes.cuit),
    email = coalesce(nullif(excluded.email,''), clientes.email),
    provincia = excluded.provincia, localidad = excluded.localidad,
    direccion = coalesce(nullif(excluded.direccion,''), clientes.direccion),
    cp = coalesce(nullif(excluded.cp,''), clientes.cp)
  returning id into cid;

  insert into pedidos (cliente_id, tipo, items, cajas, unidades, total, comentarios)
  values (cid, p->>'tipo', p->'items', coalesce((p->>'cajas')::int,0), coalesce((p->>'unidades')::int,0),
          (p->>'total')::numeric, p->>'comentarios')
  returning id into pid;

  return pid;
end $$;

revoke all on function crear_pedido(jsonb) from public;
grant execute on function crear_pedido(jsonb) to anon, authenticated;
