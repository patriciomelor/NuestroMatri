# 🗂️ Diagrama del Nuevo Sistema de Invitados y Grupos

## Estructura de Datos

```
┌─────────────────────────────────────────────────────────────────┐
│                     NUEVA LÓGICA DE INVITADOS                    │
└─────────────────────────────────────────────────────────────────┘

┌──────────────────┐         ┌──────────────────┐
│  guest_groups    │         │     guests       │
│  (Familias)      │◄────────│  (Personas)      │
├──────────────────┤         ├──────────────────┤
│ id (UUID)        │         │ id (UUID)        │
│ name (texto)     │◄─┐      │ first_name       │
│ side             │  │      │ last_name        │
│ invite_code      │  └──────│ group_id (NULL?) │◄─── NUEVO: Ahora puede ser NULL
│ created_at       │         │ table_id (NULL?) │
└──────────────────┘         │ side             │
                             │ guest_type       │
                             │ plus_one_allowed │
                             │ is_plus_one      │
                             │ plus_one_of      │
                             │ created_at       │
                             └──────────────────┘
                                      │
                                      ▼
                             ┌──────────────────┐
                             │ seating_tables   │
                             │  (Mesas)         │
                             ├──────────────────┤
                             │ id (UUID)        │
                             │ name (texto)     │
                             │ capacity         │
                             │ shape            │
                             │ sort             │
                             │ created_at       │
                             └──────────────────┘
```

## Flujo de Uso

```
                        INICIO
                          │
                ┌─────────┴─────────┐
                │                   │
                ▼                   ▼
        ┌──────────────┐    ┌──────────────┐
        │ Registrar    │    │ Crear Grupo  │
        │ Invitado Sin │    │ Directamente │
        │ Grupo        │    │              │
        └──────────────┘    └──────────────┘
                │                   │
                └─────────┬─────────┘
                          ▼
                ┌──────────────────────┐
                │ Invitado SIN Grupo   │
                │ (ID: uuid-1)         │
                │ (group_id: NULL)     │
                └──────────────────────┘
                          │
        ┌─────────────────┼─────────────────┐
        │                 │                 │
        ▼                 ▼                 ▼
   ┌─────────┐   ┌──────────────┐   ┌──────────────┐
   │ Dejar   │   │ Asignar a    │   │ Crear nuevo  │
   │ Sin     │   │ grupo        │   │ grupo con    │
   │ Grupo   │   │ existente    │   │ este invitado│
   └─────────┘   └──────────────┘   └──────────────┘
        │              │                   │
        └──────────────┼───────────────────┘
                       ▼
        ┌──────────────────────────┐
        │ Invitado CON Grupo       │
        │ (ID: uuid-1)             │
        │ (group_id: uuid-grupo-1) │
        └──────────────────────────┘
                       │
        ┌──────────────┴──────────────┐
        │                             │
        ▼                             ▼
   ┌─────────┐              ┌──────────────┐
   │ Asignar │              │ Mover a otra │
   │ a Mesa  │              │ mesa o grupo │
   │ (junto  │              │              │
   │ con su  │              └──────────────┘
   │ grupo)  │
   └─────────┘
        │
        ▼
   ┌─────────────┐
   │   LISTO     │
   │  para       │
   │  Boda       │
   └─────────────┘
```

## Ejemplo Visual: Tres Escenarios

### Escenario 1: Registrar Primero, Agrupar Después

```
1. Registrar Juan
   │
   ├─► guests {id: uuid-1, name: "Juan", group_id: NULL, table_id: NULL}
   │
   ├─► Registrar María
   │   │
   │   ├─► guests {id: uuid-2, name: "María", group_id: NULL, table_id: NULL}
   │   │
   │   └─► Registrar Pedro
   │       │
   │       └─► guests {id: uuid-3, name: "Pedro", group_id: NULL, table_id: NULL}
   │
   ▼
   AHORA: 3 invitados sin grupo
   
   
2. Crear grupo "Familia García"
   │
   └─► guest_groups {id: uuid-grupo-1, name: "Familia García"}
   
   
3. Asignar los 3 invitados al grupo
   │
   ├─► guests {id: uuid-1, name: "Juan", group_id: uuid-grupo-1}
   │
   ├─► guests {id: uuid-2, name: "María", group_id: uuid-grupo-1}
   │
   └─► guests {id: uuid-3, name: "Pedro", group_id: uuid-grupo-1}
   
   ▼
   LISTO: 3 invitados en su grupo
```

### Escenario 2: Crear Grupo Directo con Invitados

```
1. Crear grupo con personas
   │
   ├─► guest_groups {id: uuid-grupo-2, name: "Familia Pérez"}
   │
   └─► guests (array de 2 personas)
       │
       ├─► guests {id: uuid-4, name: "Carlos", group_id: uuid-grupo-2}
       │
       └─► guests {id: uuid-5, name: "Ana", group_id: uuid-grupo-2}
   
   ▼
   LISTO: Grupo creado con sus 2 miembros
```

### Escenario 3: Mesa Mixta (CON y SIN grupo)

```
1. Crear mesa
   │
   └─► seating_tables {id: uuid-mesa-1, name: "Mesa 1", capacity: 10}


2. Asignar invitados (mezcla de grupos y sin grupo)
   │
   ├─► guests {id: uuid-1, name: "Juan", group_id: uuid-grupo-1, table_id: uuid-mesa-1}
   │   (Juan tiene grupo - su familia va en la mesa)
   │
   ├─► guests {id: uuid-6, name: "Luis", group_id: NULL, table_id: uuid-mesa-1}
   │   (Luis NO tiene grupo - asignado individualmente)
   │
   └─► guests {id: uuid-7, name: "Rosa", group_id: uuid-grupo-3, table_id: uuid-mesa-1}
       (Rosa tiene grupo diferente a Juan - pero está en la misma mesa)


   MESA 1 OCUPACIÓN:
   ┌─────────────────────────┐
   │ Mesa 1 (10 lugares)     │
   ├─────────────────────────┤
   │ • Juan (Grupo 1)        │
   │ • María (Grupo 1)       │
   │ • Pedro (Grupo 1)       │
   │ • Luis (Sin grupo)      │
   │ • Rosa (Grupo 3)        │
   │ • Ana (Grupo 3)         │
   │ • Carlos (Grupo 3)      │
   │ • (3 lugares vacíos)    │
   └─────────────────────────┘

   ▼
   FLEXIBLE: Puedes mezclar grupos y personas sin grupo
```

## Tabla Comparativa: ANTES vs AHORA

```
┌──────────────────────────┬──────────────────────┬──────────────────────┐
│ Funcionalidad            │ ANTES ❌              │ AHORA ✅              │
├──────────────────────────┼──────────────────────┼──────────────────────┤
│ Registrar sin grupo      │ ❌ No posible         │ ✅ Posible            │
│ Crear grupo sin personas │ ✅ Sí                │ ✅ Sí                 │
│ Mover entre grupos       │ ✅ Sí                │ ✅ Sí                 │
│ Mesa solo con grupo      │ ✅ Requerido          │ ✅ Opcional           │
│ Mesa mixta               │ ⚠️ Complicado         │ ✅ Fácil              │
│ Personas sin grupo       │ ❌ No                 │ ✅ Sí                 │
│ Flexibilidad             │ 3/10                 │ 10/10                 │
│ Facilidad de uso         │ 5/10                 │ 9/10                 │
│ Cambios rápidos          │ 4/10                 │ 10/10                 │
└──────────────────────────┴──────────────────────┴──────────────────────┘
```

## Nuevas Funciones SQL

```
┌─────────────────────────────────────────────────────────────────┐
│                 FUNCIONES DISPONIBLES                            │
├─────────────────────────────────────────────────────────────────┤
│                                                                   │
│ register_guest_no_group()                                        │
│   ├─ INPUT: nombre, apellido, lado, tipo                        │
│   └─ OUTPUT: ID del nuevo invitado                              │
│       Uso: Registrar invitados sin grupo                        │
│                                                                   │
│ create_group_and_add_guests()                                    │
│   ├─ INPUT: nombre grupo, lado, [IDs invitados]                │
│   └─ OUTPUT: ID del nuevo grupo                                 │
│       Uso: Crear grupo y opcionalmente añadir personas         │
│                                                                   │
│ add_guests_to_group()                                            │
│   ├─ INPUT: ID grupo, [IDs invitados]                          │
│   └─ OUTPUT: Cantidad actualizada                               │
│       Uso: Asignar personas existentes a un grupo               │
│                                                                   │
│ remove_guests_from_group()                                       │
│   ├─ INPUT: [IDs invitados]                                     │
│   └─ OUTPUT: Cantidad actualizada                               │
│       Uso: Remover personas de sus grupos                       │
│                                                                   │
│ get_ungrouped_guests()                                           │
│   ├─ INPUT: (ninguno)                                           │
│   └─ OUTPUT: Lista de personas sin grupo                        │
│       Uso: Ver quiénes no tienen grupo                          │
│                                                                   │
│ get_group_with_members()                                         │
│   ├─ INPUT: ID grupo                                           │
│   └─ OUTPUT: Grupo con todos sus miembros                       │
│       Uso: Ver detalles de un grupo                             │
│                                                                   │
│ get_guest_stats()                                                │
│   ├─ INPUT: (ninguno)                                           │
│   └─ OUTPUT: Total, con grupo, sin grupo, por lado             │
│       Uso: Dashboard con estadísticas                           │
│                                                                   │
└─────────────────────────────────────────────────────────────────┘
```

## Índices Creados (para rendimiento)

```
guests_no_group_idx
  └─ Búsquedas rápidas de invitados sin grupo
  
guests_side_idx
  └─ Búsquedas rápidas por lado (novio/novia/común)
```

## Row Level Security (RLS)

```
┌────────────────────────────────────────┐
│          PERMISOS POR USUARIO           │
├────────────────────────────────────────┤
│                                         │
│  AUTHENTICATED (Novios)                 │
│  ├─ SELECT: Todos los datos            │
│  ├─ INSERT: Nuevos invitados/grupos    │
│  ├─ UPDATE: Modificar invitados        │
│  └─ DELETE: Borrar invitados           │
│                                         │
│  ANON (Invitados en RSVP)               │
│  ├─ Acceso: Solo funciones públicas     │
│  ├─ rsvp_search()                       │
│  ├─ rsvp_group_members()                │
│  ├─ rsvp_by_code()                      │
│  └─ rsvp_submit()                       │
│                                         │
└────────────────────────────────────────┘
```

---

Diagram Version: 1.0  
Last Updated: 2024-12-23
