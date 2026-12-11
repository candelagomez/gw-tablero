-- Tablero comercial: tablas de solo números (sin teléfonos ni nombres de clientes).
-- Correr una vez entero en Supabase → SQL Editor. Se puede volver a correr: no borra datos.
--
-- Quién puede ver: solo usuarios con sesión iniciada Y cuyo mail esté en tablero_acceso.
-- Quién puede escribir: nadie desde la página. Solo el script de gw-bases con la clave secreta, a través de
-- tablero_reemplazar().

create table if not exists public.tablero_asignados (
  fecha    date not null,
  vendedor text not null,
  n        int  not null,
  primary key (fecha, vendedor)
);

create table if not exists public.tablero_repartos (
  id        int  primary key,
  fecha     date not null,
  presentes text[] not null default '{}'
);

create table if not exists public.tablero_difusiones (
  etiqueta    text primary key,
  fecha       date not null,
  base        text not null,
  linea       text not null default '',
  enviadas    int  not null,
  con_interes int  not null,
  sin_interes int  not null
);

create table if not exists public.tablero_difusion_vendedor (
  etiqueta text not null,
  vendedor text not null,
  n        int  not null,
  primary key (etiqueta, vendedor)
);

create table if not exists public.tablero_meta (
  clave text primary key,
  valor jsonb not null
);

-- Lista de quienes pueden ver el tablero. Se edita solo desde el SQL Editor.
create table if not exists public.tablero_acceso (
  email    text primary key,
  nombre   text,
  agregado timestamptz not null default now()
);

-- ---------------------------------------------------------------- permisos (RLS)
alter table public.tablero_asignados         enable row level security;
alter table public.tablero_repartos          enable row level security;
alter table public.tablero_difusiones        enable row level security;
alter table public.tablero_difusion_vendedor enable row level security;
alter table public.tablero_meta              enable row level security;
alter table public.tablero_acceso            enable row level security;   -- sin políticas: nadie la lee desde afuera

revoke all on public.tablero_asignados, public.tablero_repartos, public.tablero_difusiones,
              public.tablero_difusion_vendedor, public.tablero_meta, public.tablero_acceso
  from anon, authenticated;
grant select on public.tablero_asignados, public.tablero_repartos, public.tablero_difusiones,
                public.tablero_difusion_vendedor, public.tablero_meta
  to authenticated;

create or replace function public.tablero_puede_ver() returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from public.tablero_acceso
                 where lower(email) = lower(coalesce(auth.jwt() ->> 'email', '')));
$$;
revoke all on function public.tablero_puede_ver() from public, anon;
grant execute on function public.tablero_puede_ver() to authenticated;

do $$
declare t text;
begin
  foreach t in array array['tablero_asignados', 'tablero_repartos', 'tablero_difusiones',
                           'tablero_difusion_vendedor', 'tablero_meta'] loop
    execute format('drop policy if exists "lectura con acceso" on public.%I', t);
    execute format('create policy "lectura con acceso" on public.%I for select to authenticated '
                   'using (public.tablero_puede_ver())', t);
  end loop;
end $$;

-- ---------------------------------------------------------------- carga (solo con la clave secreta)
-- Reemplaza todo en una sola transacción: la página nunca ve datos a medias.
create or replace function public.tablero_reemplazar(datos jsonb) returns jsonb
language plpgsql security definer set search_path = public as $$
begin
  delete from public.tablero_asignados where true;
  delete from public.tablero_repartos where true;
  delete from public.tablero_difusion_vendedor where true;
  delete from public.tablero_difusiones where true;

  insert into public.tablero_asignados (fecha, vendedor, n)
    select x.fecha, x.vendedor, x.n
    from jsonb_to_recordset(coalesce(datos -> 'asignados', '[]')) as x(fecha date, vendedor text, n int);
  insert into public.tablero_repartos (id, fecha, presentes)
    select x.id, x.fecha, coalesce(x.presentes, '{}')
    from jsonb_to_recordset(coalesce(datos -> 'repartos', '[]')) as x(id int, fecha date, presentes text[]);
  insert into public.tablero_difusiones (etiqueta, fecha, base, linea, enviadas, con_interes, sin_interes)
    select x.etiqueta, x.fecha, x.base, coalesce(x.linea, ''), x.enviadas, x.con_interes, x.sin_interes
    from jsonb_to_recordset(coalesce(datos -> 'difusiones', '[]'))
      as x(etiqueta text, fecha date, base text, linea text, enviadas int, con_interes int, sin_interes int);
  insert into public.tablero_difusion_vendedor (etiqueta, vendedor, n)
    select x.etiqueta, x.vendedor, x.n
    from jsonb_to_recordset(coalesce(datos -> 'difusion_vendedor', '[]')) as x(etiqueta text, vendedor text, n int);
  insert into public.tablero_meta (clave, valor) values ('meta', coalesce(datos -> 'meta', '{}'))
    on conflict (clave) do update set valor = excluded.valor;

  return jsonb_build_object(
    'asignados', (select count(*) from public.tablero_asignados),
    'repartos', (select count(*) from public.tablero_repartos),
    'difusiones', (select count(*) from public.tablero_difusiones));
end $$;
revoke all on function public.tablero_reemplazar(jsonb) from public, anon, authenticated;
grant execute on function public.tablero_reemplazar(jsonb) to service_role;

-- ---------------------------------------------------------------- dar acceso a alguien
-- 1) Authentication → Users → Add user → Create new user (mail y contraseña, "Auto Confirm User").
-- 2) Agregar su mail acá:
-- insert into public.tablero_acceso (email, nombre) values ('alguien@empresa.com.ar', 'Nombre');
-- Para sacarle el acceso: delete from public.tablero_acceso where email = 'alguien@empresa.com.ar';
