# 📋 Guía: Nueva Lógica de Invitados y Grupos

## Resumen de Cambios

La lógica de invitados ha sido refactorizada para permitir:

1. **Inscribir invitados primero** sin asignarles grupo
2. **Crear grupos/familias** después
3. **Asignar invitados** a grupos existentes
4. **Crear mesas** con personas con o sin grupos

## Cambios en la Base de Datos

### Nuevas Funciones

#### 1. `register_guest_no_group()`
Inscribe un invitado individual sin grupo.

```sql
SELECT public.register_guest_no_group(
  p_first_name := 'Juan',
  p_last_name := 'Pérez',
  p_side := 'comun',          -- 'novio', 'novia' o 'comun'
  p_guest_type := 'adulto',   -- 'adulto' o 'nino'
  p_phone := '912345678',
  p_email := 'juan@example.com',
  p_notes := 'Notas adicionales'
) AS guest_id;
```

#### 2. `create_group_and_add_guests()`
Crea un grupo (familia) y opcionalmente añade invitados a él.

```sql
SELECT public.create_group_and_add_guests(
  p_group_name := 'Familia García',
  p_side := 'novio',
  p_guest_ids := ARRAY['uuid1', 'uuid2', 'uuid3'],  -- opcional
  p_notes := 'Notas del grupo'
) AS group_id;
```

#### 3. `add_guests_to_group()`
Añade invitados existentes a un grupo.

```sql
SELECT public.add_guests_to_group(
  p_group_id := 'uuid-del-grupo',
  p_guest_ids := ARRAY['uuid1', 'uuid2']
) AS updated_count;
```

#### 4. `remove_guests_from_group()`
Remueve invitados de un grupo (quedan sin grupo).

```sql
SELECT public.remove_guests_from_group(
  p_guest_ids := ARRAY['uuid1', 'uuid2']
) AS updated_count;
```

#### 5. `get_ungrouped_guests()`
Obtiene todos los invitados sin grupo.

```sql
SELECT * FROM public.get_ungrouped_guests();
```

Resultado:
```
guest_id | full_name | side | guest_type | phone | email | notes | created_at
---------+-----------+------+------------+-------+-------+-------+------------
```

#### 6. `get_group_with_members()`
Obtiene un grupo con todos sus miembros.

```sql
SELECT * FROM public.get_group_with_members('uuid-del-grupo');
```

#### 7. `get_guest_stats()`
Obtiene estadísticas de invitados.

```sql
SELECT * FROM public.get_guest_stats();
```

Resultado:
```
total_guests | with_group | without_group | by_side
--------------+------------+---------------+--------
100          | 85         | 15            | {"novio": 40, "novia": 35, "comun": 25}
```

## Flujo de Uso Recomendado

### Escenario 1: Registrar invitados primero, agrupar después

```sql
-- 1. Registrar invitados individuales
SELECT public.register_guest_no_group('Juan', 'Pérez', 'comun', 'adulto');
SELECT public.register_guest_no_group('María', 'García', 'comun', 'adulto');
SELECT public.register_guest_no_group('Pedro', 'López', 'novio', 'adulto');

-- 2. Ver invitados sin grupo
SELECT * FROM public.get_ungrouped_guests();

-- 3. Crear grupos
SELECT public.create_group_and_add_guests(
  'Familia Pérez',
  'comun',
  ARRAY['id-juan', 'id-maría']
);

-- 4. Los restantes quedan sin grupo (pueden ser asignados después)
```

### Escenario 2: Crear grupo con invitados

```sql
-- Crear grupo directamente con sus miembros
SELECT public.create_group_and_add_guests(
  'Familia Riquelme',
  'novia',
  ARRAY['id1', 'id2', 'id3']
);
```

### Escenario 3: Crear mesas con personas de diferentes grupos

```sql
-- Las mesas pueden contener:
-- - Personas del mismo grupo
-- - Personas de diferentes grupos
-- - Personas sin grupo

INSERT INTO public.seating_tables (name, capacity, shape) 
VALUES ('Mesa 1', 10, 'redonda');

-- Asignar invitados a la mesa (con o sin grupo)
UPDATE public.guests 
SET table_id = 'mesa-uuid'
WHERE id IN ('guest1', 'guest2', 'guest3');
```

## Cambios en la Base de Datos

### Tabla `guest_groups`
- Sin cambios estructurales (ya estaba bien diseñada)
- Ahora se usa para agrupar invitados por familias o grupos de amigos

### Tabla `guests`
- `group_id` ahora es completamente opcional (NULL)
- Nuevos índices para búsquedas rápidas:
  - `guests_no_group_idx`: invitados sin grupo
  - `guests_side_idx`: invitados por lado

### Mesas (`seating_tables`)
- Sin cambios, pero ahora pueden tener invitados sin grupo

## Migraciones

Se han creado dos nuevas migraciones:

1. **0004_refactor_guests_groups.sql**: 
   - Nuevas funciones para gestionar invitados y grupos
   - Nuevos índices
   - Cambios de permisos

2. **0005_insert_guests.sql**:
   - Inserta todos los invitados de la boda
   - Crea los grupos/familias

## Cambios en la API (si existe)

Si tienes una API (TypeScript/Node), necesitarás actualizar:

1. **Endpoints de invitados**:
   - POST `/api/guests` - Registrar invitado sin grupo
   - POST `/api/guests/:id/group/:groupId` - Asignar a grupo
   - DELETE `/api/guests/:id/group` - Remover de grupo

2. **Endpoints de grupos**:
   - POST `/api/groups` - Crear grupo
   - POST `/api/groups/:id/members` - Añadir invitados
   - DELETE `/api/groups/:id/members` - Remover invitados

3. **Endpoints de consultas**:
   - GET `/api/guests/ungrouped` - Invitados sin grupo
   - GET `/api/groups/:id/members` - Miembros de un grupo
   - GET `/api/stats/guests` - Estadísticas

## Notas Importantes

- Los invitados pueden existir sin grupo
- Los grupos sirven para organizar familias o grupos de amigos
- Las mesas son independientes de los grupos (pueden mezclar)
- Los `plus_one` siguen funcionando igual pero ahora heredan el grupo del invitado principal
- El RSVP sigue siendo por `invite_code` del grupo (si existe)

## Rollback (si es necesario)

Si algo sale mal, simplemente no ejecutes las migraciones 0004 y 0005. Los datos anteriores seguirán intactos porque el schema base es compatible.

---

**Fecha**: 2024-12-23  
**Versión**: 1.0
