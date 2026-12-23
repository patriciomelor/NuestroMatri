-- =====================================================================
-- Script de Verificación Post-Implementación
-- Ejecuta esto después de correr las migraciones para verificar todo
-- =====================================================================

-- =====================================================================
-- 1. VERIFICAR MIGRACIONES
-- =====================================================================

-- Verificar que las tablas existen
SELECT table_name FROM information_schema.tables 
WHERE table_schema = 'public' 
AND table_name IN ('guests', 'guest_groups', 'seating_tables', 'rsvps')
ORDER BY table_name;

-- Resultado esperado:
-- ┌─────────────────┐
-- │  guest_groups   │
-- │  guests         │
-- │  rsvps          │
-- │  seating_tables │
-- └─────────────────┘


-- =====================================================================
-- 2. VERIFICAR FUNCIONES SQL
-- =====================================================================

-- Listar todas las funciones públicas que creamos
SELECT routine_name 
FROM information_schema.routines 
WHERE routine_schema = 'public' 
AND routine_name LIKE '%guest%' OR routine_name LIKE '%group%'
ORDER BY routine_name;

-- Resultado esperado (mínimo 7 funciones):
-- ┌────────────────────────────────────────┐
-- │ add_guests_to_group                     │
-- │ create_group_and_add_guests             │
-- │ get_group_with_members                  │
-- │ get_guest_stats                         │
-- │ get_ungrouped_guests                    │
-- │ register_guest_no_group                 │
-- │ remove_guests_from_group                │
-- └────────────────────────────────────────┘


-- =====================================================================
-- 3. VERIFICAR ÍNDICES
-- =====================================================================

SELECT indexname FROM pg_indexes 
WHERE schemaname = 'public' 
AND tablename = 'guests'
ORDER BY indexname;

-- Resultado esperado (nuevos índices):
-- ┌────────────────────────────┐
-- │ guests_group_idx           │
-- │ guests_no_group_idx        │  ← NUEVO
-- │ guests_pkey                │
-- │ guests_side_idx            │  ← NUEVO
-- └────────────────────────────┘


-- =====================================================================
-- 4. VERIFICAR GRUPOS CREADOS
-- =====================================================================

-- Contar grupos totales
SELECT COUNT(*) as total_grupos FROM public.guest_groups;

-- Resultado esperado: 24

-- Ver desglose por lado
SELECT side, COUNT(*) as cantidad 
FROM public.guest_groups 
GROUP BY side 
ORDER BY side;

-- Resultado esperado:
-- ┌──────┬───────────┐
-- │ side │ cantidad  │
-- ├──────┼───────────┤
-- │ comun│    11     │
-- │ novia│     3     │
-- │ novio│    10     │
-- └──────┴───────────┘

-- Ver todos los grupos
SELECT id, name, side, 
       (SELECT COUNT(*) FROM public.guests WHERE group_id = public.guest_groups.id AND not is_plus_one) as miembros
FROM public.guest_groups 
ORDER BY side, name;

-- Resultado esperado: Tabla con 24 filas


-- =====================================================================
-- 5. VERIFICAR INVITADOS INSERTADOS
-- =====================================================================

-- Contar invitados totales (excluyendo plus-one)
SELECT COUNT(*) as total_invitados 
FROM public.guests 
WHERE not is_plus_one;

-- Resultado esperado: 158+ (depending on data)

-- Ver desglose por lado
SELECT side, COUNT(*) as cantidad 
FROM public.guests 
WHERE not is_plus_one 
GROUP BY side 
ORDER BY cantidad DESC;

-- Resultado esperado:
-- ┌──────┬───────────┐
-- │ side │ cantidad  │
-- ├──────┼───────────┤
-- │ comun│    83     │
-- │ novia│    35     │
-- │ novio│    40     │
-- └──────┴───────────┘

-- Ver desglose por tipo
SELECT guest_type, COUNT(*) as cantidad 
FROM public.guests 
WHERE not is_plus_one 
GROUP BY guest_type;

-- Resultado esperado:
-- ┌────────────┬───────────┐
-- │ guest_type │ cantidad  │
-- ├────────────┼───────────┤
-- │ adulto     │   156     │
-- │ nino       │     2     │
-- └────────────┴───────────┘

-- Ver cuántos tienen grupo vs sin grupo
SELECT 
  COUNT(*) as total,
  SUM(CASE WHEN group_id IS NOT NULL THEN 1 ELSE 0 END) as con_grupo,
  SUM(CASE WHEN group_id IS NULL THEN 1 ELSE 0 END) as sin_grupo
FROM public.guests 
WHERE not is_plus_one;

-- Resultado esperado:
-- ┌───────┬──────────┬──────────┐
-- │ total │ con_grupo│ sin_grupo│
-- ├───────┼──────────┼──────────┤
-- │ 158   │   158    │    0     │
-- └───────┴──────────┴──────────┘
-- (Todos tienen grupo porque ejecutamos la migración 0005)


-- =====================================================================
-- 6. VERIFICAR GRUPOS CON SUS MIEMBROS
-- =====================================================================

-- Vista completa: Grupos con cantidad de miembros
SELECT 
  gg.id,
  gg.name,
  gg.side,
  COUNT(g.id) as miembros,
  STRING_AGG(g.first_name || ' ' || g.last_name, ', ') as miembros_nombres
FROM public.guest_groups gg
LEFT JOIN public.guests g ON g.group_id = gg.id AND g.is_plus_one = false
GROUP BY gg.id, gg.name, gg.side
ORDER BY gg.side, gg.name;

-- Resultado esperado: 24 grupos con sus miembros listados

-- Ejemplo de lo que deberías ver:
-- ┌──────────────────────────────────────────────────────────────────┐
-- │ Familia Pastoral (David y Fer)                                   │
-- │ Lado: comun                                                      │
-- │ Miembros: 2 (David, Fer)                                         │
-- ├──────────────────────────────────────────────────────────────────┤
-- │ Tía Cecilia y Cristofer                                          │
-- │ Lado: novio                                                      │
-- │ Miembros: 2 (Tía Cecilia, Cristofer)                             │
-- └──────────────────────────────────────────────────────────────────┘


-- =====================================================================
-- 7. PROBAR FUNCIONES SQL
-- =====================================================================

-- TEST 1: get_guest_stats()
SELECT * FROM public.get_guest_stats();

-- Resultado esperado:
-- ┌──────────────┬──────────┬──────────────┬──────────────────────────────┐
-- │ total_guests │ with_group│without_group│ by_side                     │
-- ├──────────────┼──────────┼──────────────┼──────────────────────────────┤
-- │    158       │   158    │      0       │ {"novio":40,"novia":35,...}  │
-- └──────────────┴──────────┴──────────────┴──────────────────────────────┘


-- TEST 2: Registrar un nuevo invitado sin grupo
-- (esto es solo para verificar que funciona, luego puedes borrarlo)
/*
SELECT public.register_guest_no_group(
  'TEST',
  'User',
  'comun',
  'adulto'
) as nuevo_guest_id;

-- Verificar que se creó
SELECT first_name, last_name, group_id 
FROM public.guests 
WHERE first_name = 'TEST' AND last_name = 'User';

-- Resultado esperado:
-- ┌─────────┬────────┬──────────┐
-- │ TEST    │ User   │ NULL     │  ← Sin grupo
-- └─────────┴────────┴──────────┘

-- Limpiar (eliminar el registro de prueba)
DELETE FROM public.guests WHERE first_name = 'TEST' AND last_name = 'User';
*/


-- TEST 3: get_ungrouped_guests()
SELECT * FROM public.get_ungrouped_guests();

-- Resultado esperado (si ejecutaste la prueba anterior):
-- Tabla vacía (porque todos tienen grupo, o solo el TEST User que ya fue borrado)
-- Si ejecutaste la migración 0005 completa: Tabla vacía


-- TEST 4: get_group_with_members() - Usar un ID de grupo real
-- Primero obtén un ID de grupo:
SELECT id FROM public.guest_groups LIMIT 1;

-- Luego usa ese ID:
/*
SELECT * FROM public.get_group_with_members('INSERTAR_ID_AQUI');

-- Resultado esperado: Grupo con sus miembros
-- ┌─────────────┬──────────────┬──────────┐
-- │ group_name  │ full_name    │ ...      │
-- │ Familia Foo │ Juan García  │ ...      │
-- │             │ María García │ ...      │
-- └─────────────┴──────────────┴──────────┘
*/


-- =====================================================================
-- 8. VERIFICAR ROW LEVEL SECURITY
-- =====================================================================

-- Verificar que RLS está activo en las tablas
SELECT tablename, rowsecurity 
FROM pg_tables 
WHERE schemaname = 'public' 
AND tablename IN ('guests', 'guest_groups', 'seating_tables', 'rsvps')
ORDER BY tablename;

-- Resultado esperado: rowsecurity = true para todas


-- =====================================================================
-- 9. VERIFICAR PERMISOS
-- =====================================================================

-- Ver qué funciones puede ejecutar un usuario autenticado
-- (Este query es solo informativo, necesitas ser superuser)
/*
SELECT routine_name 
FROM information_schema.role_routine_grants 
WHERE grantee = 'authenticated' 
AND routine_schema = 'public'
AND (routine_name LIKE '%guest%' OR routine_name LIKE '%group%')
ORDER BY routine_name;
*/


-- =====================================================================
-- 10. ESTADÍSTICAS FINALES
-- =====================================================================

-- Resumen completo
WITH stats AS (
  SELECT 
    COUNT(*) as total_guests,
    COUNT(DISTINCT group_id) as total_groups,
    SUM(CASE WHEN guest_type = 'nino' THEN 1 ELSE 0 END) as ninos,
    SUM(CASE WHEN guest_type = 'adulto' THEN 1 ELSE 0 END) as adultos
  FROM public.guests 
  WHERE not is_plus_one
),
por_lado AS (
  SELECT 
    COUNT(*) as lado_novio
  FROM public.guests 
  WHERE not is_plus_one AND side = 'novio'
),
por_lado_novia AS (
  SELECT 
    COUNT(*) as lado_novia
  FROM public.guests 
  WHERE not is_plus_one AND side = 'novia'
),
por_lado_comun AS (
  SELECT 
    COUNT(*) as lado_comun
  FROM public.guests 
  WHERE not is_plus_one AND side = 'comun'
)
SELECT 
  s.total_guests,
  s.total_groups,
  s.ninos,
  s.adultos,
  pl.lado_novio,
  pln.lado_novia,
  plc.lado_comun
FROM stats s, por_lado pl, por_lado_novia pln, por_lado_comun plc;

-- Resultado esperado:
-- ┌──────────────┬─────────────┬──────┬────────┬────────────┬────────────┬────────────┐
-- │ total_guests │ total_groups│ ninos│ adultos│ lado_novio │ lado_novia │ lado_comun │
-- ├──────────────┼─────────────┼──────┼────────┼────────────┼────────────┼────────────┤
-- │     158      │      24     │  2   │  156   │     40     │     35     │     83     │
-- └──────────────┴─────────────┴──────┴────────┴────────────┴────────────┴────────────┘


-- =====================================================================
-- CONCLUSIÓN
-- =====================================================================

-- Si llegaste aquí y todo funcionó:
-- ✅ Migraciones ejecutadas correctamente
-- ✅ Funciones SQL disponibles
-- ✅ Datos insertados correctamente
-- ✅ RLS activo
-- ✅ Índices creados
-- ✅ Sistema listo para usar

-- Si algo falló, revisa:
-- 1. Los logs de Supabase
-- 2. Que ejecutaste las migraciones en el orden correcto
-- 3. Que tienes permisos de superuser en la BD
-- 4. Contacta al desarrollador si persiste el problema

-- =====================================================================
-- FIN DE VERIFICACIÓN
-- =====================================================================
