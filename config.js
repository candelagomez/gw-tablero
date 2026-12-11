// Datos públicos de Supabase (Project Settings → API). La clave pública (publishable / anon) puede estar acá:
// lo que protege los datos son los permisos de cada tabla (supabase/esquema.sql), no esta clave.
// NUNCA pongas acá la clave secreta (secret / service_role): esa va solo en el .env de gw-bases.
window.TABLERO = {
  url: "https://xunyigahcvafguzidekp.supabase.co",    // por ejemplo "https://abcdefgh.supabase.co"
  clave: "sb_publishable_gQLZ_SqFpo9xOez-bj8fKg_nE_983Dp"   // clave pública: empieza con "sb_publishable_" (o la "anon" vieja)
};
