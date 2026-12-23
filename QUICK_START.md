# ⚡ QUICK START: Nueva Lógica de Invitados

## 📋 En 3 Pasos

### 1️⃣ Ejecutar Migraciones en Supabase

Copia y pega en **SQL Editor** de Supabase:

```sql
-- Paso 1: Ejecuta el contenido de supabase/migrations/0004_refactor_guests_groups.sql
-- Paso 2: Ejecuta el contenido de supabase/migrations/0005_insert_guests.sql
```

**Resultado**: 24 grupos + 158 personas ✅

### 2️⃣ Verificar que Funcionó

```sql
-- Copia y pega en Supabase SQL Editor
SELECT * FROM public.get_guest_stats();
```

**Resultado esperado**:
```
{
  "total_guests": 158,
  "with_group": 158,
  "without_group": 0,
  "by_side": {"novio": 40, "novia": 35, "comun": 83}
}
```

### 3️⃣ Integrar en tu App (Opcional)

Copia el componente desde:
```
src/components/GuestManagementExample.tsx
```

---

## 🎯 Casos de Uso Rápidos

### Registrar un nuevo invitado
```sql
SELECT public.register_guest_no_group('Juan', 'Pérez', 'comun', 'adulto');
```

### Crear un grupo
```sql
SELECT public.create_group_and_add_guests('Mi Familia', 'novio');
```

### Añadir invitados a un grupo
```sql
SELECT public.add_guests_to_group(
  'grupo-uuid',
  ARRAY['guest-uuid-1', 'guest-uuid-2']
);
```

### Ver invitados sin grupo
```sql
SELECT * FROM public.get_ungrouped_guests();
```

---

## 📂 Archivos Importantes

| Archivo | Propósito |
|---------|-----------|
| `supabase/migrations/0004_refactor_guests_groups.sql` | Nuevas funciones |
| `supabase/migrations/0005_insert_guests.sql` | Inserta los datos |
| `GUESTS_SYSTEM_GUIDE.md` | Guía completa |
| `SYSTEM_DIAGRAM.md` | Diagramas visuales |
| `GUESTS_INSERT_ALTERNATIVE.sql` | Alternativa con ejemplos |
| `VERIFICATION_SCRIPT.sql` | Script de testing |
| `src/components/GuestManagementExample.tsx` | Componentes React |

---

## ❓ FAQ Rápido

**P: ¿Pierdo mis datos actuales?**  
R: No. Las migraciones son aditivas y compatibles.

**P: ¿Debo usar los grupos?**  
R: No. Los invitados pueden estar sin grupo.

**P: ¿Las mesas se ven afectadas?**  
R: No. Las mesas funcionan igual, solo más flexible.

**P: ¿Puedo mezclar grupos en una mesa?**  
R: Sí, ahora es posible.

---

## 🔗 Siguiente Paso

Lee `GUESTS_SYSTEM_GUIDE.md` para más detalles.

