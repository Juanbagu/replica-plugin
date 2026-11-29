/// Configuración de Supabase.
///
/// La clave "anon/publishable" está pensada para ir en el cliente: es pública y
/// no da acceso a nada por sí sola — la seguridad la imponen las políticas RLS
/// del servidor (cada usuario solo ve lo suyo). La clave service_role NUNCA va aquí.
const supabaseUrl = 'https://uubgcquutmfsretcwdey.supabase.co';
const supabaseAnonKey =
    'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InV1YmdjcXV1dG1mc3JldGN3ZGV5Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3OTU5NDE0MDIsImV4cCI6MjExMTUxNzQwMn0.WfiWau9Khwaq-9mjA7583nIM7gvE14008vFfJ_8iE-s';
