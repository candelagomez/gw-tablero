# Seguimiento comercial (tablero web)

Página estática (GitHub Pages) con login de Supabase. Muestra solo números: leads repartidos por día y vendedor,
ausencias y difusiones. Los datos los sube `python -m gw.cli tablero subir` desde `gw-bases`.

## Puesta en marcha (una sola vez)

1. **Supabase**: crear un proyecto (región São Paulo). En *SQL Editor*, pegar y correr `supabase/esquema.sql`.
2. **Que nadie se pueda registrar solo**: *Authentication → Sign In / Providers → Email*: desactivar
   "Allow new users to sign up".
3. **Usuarios**: *Authentication → Users → Add user → Create new user* (mail y contraseña, con "Auto Confirm User").
   Después, en *SQL Editor*: `insert into tablero_acceso (email, nombre) values ('mail@empresa.com.ar', 'Nombre');`
4. **Claves** (*Project Settings → API Keys*):
   - la **pública** (`sb_publishable_…`) y la URL del proyecto van en `config.js` de este repositorio;
   - la **secreta** (`sb_secret_…`) va solo en el `.env` de `gw-bases` como `SUPABASE_SERVICE_KEY`, junto con
     `SUPABASE_URL`. Nunca en GitHub.
5. **GitHub**: crear el repositorio `gw-tablero`, subir estos archivos y activar *Settings → Pages* (rama `main`,
   carpeta raíz).
6. **Primera carga**, en la carpeta de `gw-bases`: `docker compose up -d --build` y después
   `docker compose exec app python -m gw.cli tablero subir`.

## Uso diario

Después de cada reparto o difusión: `docker compose exec app python -m gw.cli tablero subir`.

## Probar en la compu sin Supabase

Con `config.js` vacío, la página abierta en `localhost` lee `datos-prueba.json` (no se sube a GitHub):
`python -m gw.cli tablero subir --prueba datos-prueba.json` y `python -m http.server 8765`.
