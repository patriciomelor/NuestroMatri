-- =====================================================================
-- Script simplificado para insertar invitados y grupos
-- Este es un enfoque alternativo más legible
-- =====================================================================

-- Limpiar datos previos (opcional - comentar si ya existen invitados)
-- DELETE FROM public.guests WHERE added_by IS NULL;
-- DELETE FROM public.guest_groups WHERE id NOT IN (SELECT DISTINCT group_id FROM public.guests WHERE group_id IS NOT NULL);

-- =====================================================================
-- FAMILIA DEL NOVIO
-- =====================================================================

-- Grupo 1: Tía Cecilia y Cristofer
INSERT INTO public.guest_groups (name, side) VALUES ('Tía Cecilia y Cristofer', 'novio') 
RETURNING id as "Grupo 1 ID";

-- (Usar el ID retornado en las próximas queries)
-- Por ejemplo: SELECT '...' as grupo_1_id;

-- Para simplificar, usaremos una consulta con CTE que crea todos los grupos y luego inserta a los guests

-- =====================================================================
-- INSERCIÓN COMBINADA: Crear grupos e insertar guests
-- =====================================================================

WITH nuevo_grupo AS (
  INSERT INTO public.guest_groups (name, side) 
  VALUES 
    ('Tía Cecilia y Cristofer', 'novio'),
    ('Tío Raul Farellone y Raul Paine', 'novio'),
    ('Tía Ely', 'novio'),
    ('Paula y Esmeralda', 'novio'),
    ('Gabriela y Reinaldo', 'novio'),
    ('Tía María, Cecibel y Luis Abraham', 'novio'),
    ('Raulito, Raul y Josefa', 'novio'),
    ('Teresa', 'novio'),
    ('Cristian y Carola', 'novio'),
    ('Tía Nica', 'novio'),
    ('Antonio, Pamela y Ely', 'novio'),
    ('David y Fer', 'comun'),
    ('Patricio y Alejandra', 'comun'),
    ('Yentzen, Amalia, Emilia, Mariana y Santiago', 'comun'),
    ('Jaime, Karen, Amparo, Josefa y Pedro', 'comun'),
    ('Ana Cossio y Nico Sotomayor', 'comun'),
    ('Sharis y Jhony', 'comun'),
    ('Nicolas Vera, Ignacio Aranguiz y Nico Palominos', 'comun'),
    ('Luz García, Carla Ormeño, Matías Tapia y otros', 'comun'),
    ('Marce y Novio Marce', 'comun'),
    ('Valeri Espinoza, Ale Ferreira y otros', 'comun'),
    ('Cecilia Riquelme y otros (Familia Novio)', 'novia'),
    ('Joyada Bascur y otros (Familia Madre Novio)', 'novia'),
    ('Patricia Bascur y otros', 'novia')
  RETURNING id, name, side
),
ids_por_grupo AS (
  SELECT 
    row_number() OVER () as fila,
    id,
    name
  FROM nuevo_grupo
)
-- Ahora se pueden insertar los guests con sus correspondientes group_ids
SELECT 'Grupos creados: ' || count(*) FROM nuevo_grupo;

-- =====================================================================
-- ALTERNATIVA: Insertar uno por uno (más control)
-- =====================================================================

-- Si necesitas insertar con más control, puedes hacer esto:

-- 1. Crear los grupos y capturar sus IDs
CREATE TEMP TABLE temp_grupos (
  grupo_num INT,
  grupo_id UUID,
  grupo_nombre TEXT,
  lado TEXT
);

-- 2. Insertar los grupos
INSERT INTO public.guest_groups (name, side) VALUES ('Tía Cecilia y Cristofer', 'novio');
INSERT INTO public.guest_groups (name, side) VALUES ('Tío Raul Farellone y Raul Paine', 'novio');
INSERT INTO public.guest_groups (name, side) VALUES ('Tía Ely', 'novio');
INSERT INTO public.guest_groups (name, side) VALUES ('Paula y Esmeralda', 'novio');
INSERT INTO public.guest_groups (name, side) VALUES ('Gabriela y Reinaldo', 'novio');
INSERT INTO public.guest_groups (name, side) VALUES ('Tía María, Cecibel y Luis Abraham', 'novio');
INSERT INTO public.guest_groups (name, side) VALUES ('Raulito, Raul y Josefa', 'novio');
INSERT INTO public.guest_groups (name, side) VALUES ('Teresa', 'novio');
INSERT INTO public.guest_groups (name, side) VALUES ('Cristian y Carola', 'novio');
INSERT INTO public.guest_groups (name, side) VALUES ('Tía Nica', 'novio');
INSERT INTO public.guest_groups (name, side) VALUES ('Antonio, Pamela y Ely', 'novio');

-- Familia Pastoral (lado común)
INSERT INTO public.guest_groups (name, side) VALUES ('David y Fer', 'comun');
INSERT INTO public.guest_groups (name, side) VALUES ('Patricio y Alejandra', 'comun');
INSERT INTO public.guest_groups (name, side) VALUES ('Yentzen, Amalia, Emilia, Mariana y Santiago', 'comun');
INSERT INTO public.guest_groups (name, side) VALUES ('Jaime, Karen, Amparo, Josefa y Pedro', 'comun');

-- Amigos en común
INSERT INTO public.guest_groups (name, side) VALUES ('Ana Cossio y Nico Sotomayor', 'comun');
INSERT INTO public.guest_groups (name, side) VALUES ('Sharis y Jhony', 'comun');
INSERT INTO public.guest_groups (name, side) VALUES ('Nicolas Vera, Ignacio Aranguiz y Nico Palominos', 'comun');
INSERT INTO public.guest_groups (name, side) VALUES ('Luz García, Carla Ormeño, Matías Tapia y otros', 'comun');
INSERT INTO public.guest_groups (name, side) VALUES ('Marce y Novio Marce', 'comun');
INSERT INTO public.guest_groups (name, side) VALUES ('Valeri Espinoza, Ale Ferreira y otros', 'comun');

-- Familia Novio (lado novia)
INSERT INTO public.guest_groups (name, side) VALUES ('Cecilia Riquelme y otros (Familia Novio)', 'novia');
INSERT INTO public.guest_groups (name, side) VALUES ('Joyada Bascur y otros (Familia Madre Novio)', 'novia');
INSERT INTO public.guest_groups (name, side) VALUES ('Patricia Bascur y otros', 'novia');

-- =====================================================================
-- Verificar que los grupos fueron creados
-- =====================================================================
SELECT id, name, side FROM public.guest_groups ORDER BY created_at DESC LIMIT 24;

-- =====================================================================
-- AHORA INSERTAR LOS GUESTS
-- =====================================================================

-- Para obtener los IDs de los grupos, puedes usar esto:
-- SELECT id FROM public.guest_groups WHERE name = 'Tía Cecilia y Cristofer';

-- Luego insertar con esos IDs:
-- INSERT INTO public.guests (first_name, last_name, side, guest_type, group_id)
-- VALUES ('Tía', 'Cecilia', 'novio', 'adulto', 'ID_DEL_GRUPO');

-- O usar una consulta más inteligente:

-- Preparar mapping de grupos
WITH grupos AS (
  SELECT 
    id,
    name,
    side
  FROM public.guest_groups
  WHERE created_at > now() - interval '5 minutes'  -- Solo los recién creados
)
INSERT INTO public.guests (first_name, last_name, side, guest_type, group_id)
SELECT 
  'Tía', 'Cecilia', 'novio', 'adulto', 
  (SELECT id FROM grupos WHERE name = 'Tía Cecilia y Cristofer')
UNION ALL SELECT 'Cristofer', '', 'novio', 'adulto', (SELECT id FROM grupos WHERE name = 'Tía Cecilia y Cristofer')
UNION ALL SELECT 'Tío Raul', 'Farellone', 'novio', 'adulto', (SELECT id FROM grupos WHERE name = 'Tío Raul Farellone y Raul Paine')
UNION ALL SELECT 'Tío Raul', 'Paine', 'novio', 'adulto', (SELECT id FROM grupos WHERE name = 'Tío Raul Farellone y Raul Paine')
UNION ALL SELECT 'Tía', 'Ely', 'novio', 'adulto', (SELECT id FROM grupos WHERE name = 'Tía Ely')
UNION ALL SELECT 'Paula', '', 'novio', 'adulto', (SELECT id FROM grupos WHERE name = 'Paula y Esmeralda')
UNION ALL SELECT 'Esmeralda', '', 'novio', 'adulto', (SELECT id FROM grupos WHERE name = 'Paula y Esmeralda')
UNION ALL SELECT 'Gabriela', '', 'novio', 'adulto', (SELECT id FROM grupos WHERE name = 'Gabriela y Reinaldo')
UNION ALL SELECT 'Reinaldo', '', 'novio', 'adulto', (SELECT id FROM grupos WHERE name = 'Gabriela y Reinaldo')
UNION ALL SELECT 'Tía', 'María', 'novio', 'adulto', (SELECT id FROM grupos WHERE name = 'Tía María, Cecibel y Luis Abraham')
UNION ALL SELECT 'Cecibel', '', 'novio', 'adulto', (SELECT id FROM grupos WHERE name = 'Tía María, Cecibel y Luis Abraham')
UNION ALL SELECT 'Luis', 'Abraham', 'novio', 'adulto', (SELECT id FROM grupos WHERE name = 'Tía María, Cecibel y Luis Abraham')
UNION ALL SELECT 'Raulito', '', 'novio', 'adulto', (SELECT id FROM grupos WHERE name = 'Raulito, Raul y Josefa')
UNION ALL SELECT 'Raul', '', 'novio', 'adulto', (SELECT id FROM grupos WHERE name = 'Raulito, Raul y Josefa')
UNION ALL SELECT 'Josefa', '', 'novio', 'adulto', (SELECT id FROM grupos WHERE name = 'Raulito, Raul y Josefa')
UNION ALL SELECT 'Teresa', '', 'novio', 'adulto', (SELECT id FROM grupos WHERE name = 'Teresa')
UNION ALL SELECT 'Cristian', '', 'novio', 'adulto', (SELECT id FROM grupos WHERE name = 'Cristian y Carola')
UNION ALL SELECT 'Carola', '', 'novio', 'adulto', (SELECT id FROM grupos WHERE name = 'Cristian y Carola')
UNION ALL SELECT 'Tía', 'Nica', 'novio', 'adulto', (SELECT id FROM grupos WHERE name = 'Tía Nica')
UNION ALL SELECT 'Antonio', '', 'novio', 'adulto', (SELECT id FROM grupos WHERE name = 'Antonio, Pamela y Ely')
UNION ALL SELECT 'Pamela', '', 'novio', 'adulto', (SELECT id FROM grupos WHERE name = 'Antonio, Pamela y Ely')
UNION ALL SELECT 'Ely', '', 'novio', 'adulto', (SELECT id FROM grupos WHERE name = 'Antonio, Pamela y Ely')
-- Familia Pastoral
UNION ALL SELECT 'David', '', 'comun', 'adulto', (SELECT id FROM grupos WHERE name = 'David y Fer')
UNION ALL SELECT 'Fer', '', 'comun', 'adulto', (SELECT id FROM grupos WHERE name = 'David y Fer')
UNION ALL SELECT 'Patricio', '', 'comun', 'adulto', (SELECT id FROM grupos WHERE name = 'Patricio y Alejandra')
UNION ALL SELECT 'Alejandra', '', 'comun', 'adulto', (SELECT id FROM grupos WHERE name = 'Patricio y Alejandra')
UNION ALL SELECT 'Yentzen', '', 'comun', 'adulto', (SELECT id FROM grupos WHERE name = 'Yentzen, Amalia, Emilia, Mariana y Santiago')
UNION ALL SELECT 'Amalia', '', 'comun', 'adulto', (SELECT id FROM grupos WHERE name = 'Yentzen, Amalia, Emilia, Mariana y Santiago')
UNION ALL SELECT 'Emilia', '', 'comun', 'adulto', (SELECT id FROM grupos WHERE name = 'Yentzen, Amalia, Emilia, Mariana y Santiago')
UNION ALL SELECT 'Mariana', '', 'comun', 'adulto', (SELECT id FROM grupos WHERE name = 'Yentzen, Amalia, Emilia, Mariana y Santiago')
UNION ALL SELECT 'Santiago', '', 'comun', 'nino', (SELECT id FROM grupos WHERE name = 'Yentzen, Amalia, Emilia, Mariana y Santiago')
UNION ALL SELECT 'Jaime', '', 'comun', 'adulto', (SELECT id FROM grupos WHERE name = 'Jaime, Karen, Amparo, Josefa y Pedro')
UNION ALL SELECT 'Karen', '', 'comun', 'adulto', (SELECT id FROM grupos WHERE name = 'Jaime, Karen, Amparo, Josefa y Pedro')
UNION ALL SELECT 'Amparo', '', 'comun', 'adulto', (SELECT id FROM grupos WHERE name = 'Jaime, Karen, Amparo, Josefa y Pedro')
UNION ALL SELECT 'Josefa', '', 'comun', 'adulto', (SELECT id FROM grupos WHERE name = 'Jaime, Karen, Amparo, Josefa y Pedro')
UNION ALL SELECT 'Pedro', '', 'comun', 'adulto', (SELECT id FROM grupos WHERE name = 'Jaime, Karen, Amparo, Josefa y Pedro')
-- Amigos en común
UNION ALL SELECT 'Ana', 'Cossio', 'comun', 'adulto', (SELECT id FROM grupos WHERE name = 'Ana Cossio y Nico Sotomayor')
UNION ALL SELECT 'Nico', 'Sotomayor', 'comun', 'adulto', (SELECT id FROM grupos WHERE name = 'Ana Cossio y Nico Sotomayor')
UNION ALL SELECT 'Sharis', '', 'comun', 'adulto', (SELECT id FROM grupos WHERE name = 'Sharis y Jhony')
UNION ALL SELECT 'Jhony', '', 'comun', 'adulto', (SELECT id FROM grupos WHERE name = 'Sharis y Jhony')
UNION ALL SELECT 'Nicolas', 'Vera', 'comun', 'adulto', (SELECT id FROM grupos WHERE name = 'Nicolas Vera, Ignacio Aranguiz y Nico Palominos')
UNION ALL SELECT 'Ignacio', 'Aranguiz', 'comun', 'adulto', (SELECT id FROM grupos WHERE name = 'Nicolas Vera, Ignacio Aranguiz y Nico Palominos')
UNION ALL SELECT 'Nico', 'Palominos', 'comun', 'adulto', (SELECT id FROM grupos WHERE name = 'Nicolas Vera, Ignacio Aranguiz y Nico Palominos')
UNION ALL SELECT 'Luz', 'García', 'comun', 'adulto', (SELECT id FROM grupos WHERE name = 'Luz García, Carla Ormeño, Matías Tapia y otros')
UNION ALL SELECT 'Carla', 'Ormeño', 'comun', 'adulto', (SELECT id FROM grupos WHERE name = 'Luz García, Carla Ormeño, Matías Tapia y otros')
UNION ALL SELECT 'Matías', 'Tapia', 'comun', 'adulto', (SELECT id FROM grupos WHERE name = 'Luz García, Carla Ormeño, Matías Tapia y otros')
UNION ALL SELECT 'Javier', 'Aravena', 'comun', 'adulto', (SELECT id FROM grupos WHERE name = 'Luz García, Carla Ormeño, Matías Tapia y otros')
UNION ALL SELECT 'Angelo', 'Aravena', 'comun', 'adulto', (SELECT id FROM grupos WHERE name = 'Luz García, Carla Ormeño, Matías Tapia y otros')
UNION ALL SELECT 'Yazna', 'Urrutia', 'comun', 'adulto', (SELECT id FROM grupos WHERE name = 'Luz García, Carla Ormeño, Matías Tapia y otros')
UNION ALL SELECT 'Noe', 'Aravena', 'comun', 'adulto', (SELECT id FROM grupos WHERE name = 'Luz García, Carla Ormeño, Matías Tapia y otros')
UNION ALL SELECT 'Marce', '', 'comun', 'adulto', (SELECT id FROM grupos WHERE name = 'Marce y Novio Marce')
UNION ALL SELECT 'Novio', 'Marce', 'comun', 'adulto', (SELECT id FROM grupos WHERE name = 'Marce y Novio Marce')
UNION ALL SELECT 'Valeri', 'Espinoza', 'comun', 'adulto', (SELECT id FROM grupos WHERE name = 'Valeri Espinoza, Ale Ferreira y otros')
UNION ALL SELECT 'Ale', 'Ferreira', 'comun', 'adulto', (SELECT id FROM grupos WHERE name = 'Valeri Espinoza, Ale Ferreira y otros')
UNION ALL SELECT 'Cami', 'Bosco', 'comun', 'adulto', (SELECT id FROM grupos WHERE name = 'Valeri Espinoza, Ale Ferreira y otros')
UNION ALL SELECT 'Leonel', 'Sánchez', 'comun', 'adulto', (SELECT id FROM grupos WHERE name = 'Valeri Espinoza, Ale Ferreira y otros')
UNION ALL SELECT 'Carla', 'Osorio', 'comun', 'adulto', (SELECT id FROM grupos WHERE name = 'Valeri Espinoza, Ale Ferreira y otros')
UNION ALL SELECT 'Manuel', 'Stuardo', 'comun', 'adulto', (SELECT id FROM grupos WHERE name = 'Valeri Espinoza, Ale Ferreira y otros')
UNION ALL SELECT 'Dafne', 'Bustamante', 'comun', 'adulto', (SELECT id FROM grupos WHERE name = 'Valeri Espinoza, Ale Ferreira y otros')
UNION ALL SELECT 'Claudio', 'Bascur', 'comun', 'adulto', (SELECT id FROM grupos WHERE name = 'Valeri Espinoza, Ale Ferreira y otros')
UNION ALL SELECT 'Danitza', 'Valenzuela', 'comun', 'adulto', (SELECT id FROM grupos WHERE name = 'Valeri Espinoza, Ale Ferreira y otros')
UNION ALL SELECT 'Pablo', 'Aravena', 'comun', 'adulto', (SELECT id FROM grupos WHERE name = 'Valeri Espinoza, Ale Ferreira y otros')
UNION ALL SELECT 'Kelly', 'Opazo', 'comun', 'adulto', (SELECT id FROM grupos WHERE name = 'Valeri Espinoza, Ale Ferreira y otros')
-- Familia Novio
UNION ALL SELECT 'Cecilia', 'Riquelme', 'novia', 'adulto', (SELECT id FROM grupos WHERE name = 'Cecilia Riquelme y otros (Familia Novio)')
UNION ALL SELECT 'Valentina', 'Melo', 'novia', 'adulto', (SELECT id FROM grupos WHERE name = 'Cecilia Riquelme y otros (Familia Novio)')
UNION ALL SELECT 'Sebastián', 'Barrientos', 'novia', 'adulto', (SELECT id FROM grupos WHERE name = 'Cecilia Riquelme y otros (Familia Novio)')
UNION ALL SELECT 'Alcia', 'Bascur', 'novia', 'adulto', (SELECT id FROM grupos WHERE name = 'Cecilia Riquelme y otros (Familia Novio)')
UNION ALL SELECT 'Lorena', 'Riquelme', 'novia', 'adulto', (SELECT id FROM grupos WHERE name = 'Cecilia Riquelme y otros (Familia Novio)')
UNION ALL SELECT 'Felipe', 'Riquelme', 'novia', 'adulto', (SELECT id FROM grupos WHERE name = 'Cecilia Riquelme y otros (Familia Novio)')
UNION ALL SELECT 'Nicole', 'Marín', 'novia', 'adulto', (SELECT id FROM grupos WHERE name = 'Cecilia Riquelme y otros (Familia Novio)')
UNION ALL SELECT 'Mauricio', 'Riquelme', 'novia', 'adulto', (SELECT id FROM grupos WHERE name = 'Cecilia Riquelme y otros (Familia Novio)')
UNION ALL SELECT 'Mario', 'Melo', 'novia', 'adulto', (SELECT id FROM grupos WHERE name = 'Cecilia Riquelme y otros (Familia Novio)')
UNION ALL SELECT 'Lidia', 'Pino', 'novia', 'adulto', (SELECT id FROM grupos WHERE name = 'Cecilia Riquelme y otros (Familia Novio)')
UNION ALL SELECT 'Patricio', 'Melo', 'novia', 'adulto', (SELECT id FROM grupos WHERE name = 'Cecilia Riquelme y otros (Familia Novio)')
UNION ALL SELECT 'Viviana', 'Melo', 'novia', 'adulto', (SELECT id FROM grupos WHERE name = 'Cecilia Riquelme y otros (Familia Novio)')
-- Familia por lado de la madre novio - Grupo 1
UNION ALL SELECT 'Joyada', 'Bascur', 'novia', 'adulto', (SELECT id FROM grupos WHERE name = 'Joyada Bascur y otros (Familia Madre Novio)')
UNION ALL SELECT 'Elsa', 'Bascur', 'novia', 'adulto', (SELECT id FROM grupos WHERE name = 'Joyada Bascur y otros (Familia Madre Novio)')
UNION ALL SELECT 'Sonia', 'Bascur', 'novia', 'adulto', (SELECT id FROM grupos WHERE name = 'Joyada Bascur y otros (Familia Madre Novio)')
UNION ALL SELECT 'René', 'Maldonado', 'novia', 'adulto', (SELECT id FROM grupos WHERE name = 'Joyada Bascur y otros (Familia Madre Novio)')
UNION ALL SELECT 'Evelin', 'Bascur', 'novia', 'adulto', (SELECT id FROM grupos WHERE name = 'Joyada Bascur y otros (Familia Madre Novio)')
UNION ALL SELECT 'Andrés', 'Abarca', 'novia', 'adulto', (SELECT id FROM grupos WHERE name = 'Joyada Bascur y otros (Familia Madre Novio)')
UNION ALL SELECT 'Loyda', 'Bascur', 'novia', 'adulto', (SELECT id FROM grupos WHERE name = 'Joyada Bascur y otros (Familia Madre Novio)')
UNION ALL SELECT 'Juana', 'Bascur', 'novia', 'adulto', (SELECT id FROM grupos WHERE name = 'Joyada Bascur y otros (Familia Madre Novio)')
-- Familia por lado de la madre novio - Grupo 2
UNION ALL SELECT 'Patricia', 'Bascur', 'novia', 'adulto', (SELECT id FROM grupos WHERE name = 'Patricia Bascur y otros')
UNION ALL SELECT 'Guillermo', 'Ruminot', 'novia', 'adulto', (SELECT id FROM grupos WHERE name = 'Patricia Bascur y otros')
UNION ALL SELECT 'Jannet', 'Bascur', 'novia', 'adulto', (SELECT id FROM grupos WHERE name = 'Patricia Bascur y otros')
UNION ALL SELECT 'Mini', '', 'novia', 'nino', (SELECT id FROM grupos WHERE name = 'Patricia Bascur y otros')
UNION ALL SELECT 'Julio', '', 'novia', 'adulto', (SELECT id FROM grupos WHERE name = 'Patricia Bascur y otros');

-- =====================================================================
-- Verificar inserción
-- =====================================================================
SELECT 'Total grupos creados:' as descripcion, count(*) as cantidad FROM public.guest_groups
UNION ALL
SELECT 'Total invitados creados:', count(*) FROM public.guests WHERE not is_plus_one
UNION ALL
SELECT 'Invitados lado novio:', count(*) FROM public.guests WHERE not is_plus_one AND side = 'novio'
UNION ALL
SELECT 'Invitados lado novia:', count(*) FROM public.guests WHERE not is_plus_one AND side = 'novia'
UNION ALL
SELECT 'Invitados en común:', count(*) FROM public.guests WHERE not is_plus_one AND side = 'comun'
UNION ALL
SELECT 'Invitados sin grupo:', count(*) FROM public.guests WHERE not is_plus_one AND group_id IS NULL;

-- =====================================================================
-- Ver grupos creados
-- =====================================================================
SELECT id, name, side, 
       (SELECT count(*) FROM public.guests WHERE group_id = public.guest_groups.id AND not is_plus_one) as miembros,
       created_at
FROM public.guest_groups
ORDER BY side, name;
