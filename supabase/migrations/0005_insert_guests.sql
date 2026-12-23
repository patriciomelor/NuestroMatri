-- =====================================================================
-- Insertar invitados con sus grupos/familias
-- =====================================================================

-- Desactivar temporalmente los triggers si es necesario
-- set session replication role = replica;

-- =====================================================================
-- FAMILIA DEL NOVIO - Lado "novio"
-- =====================================================================

-- Grupo: Familia Cercana 1
insert into public.guest_groups (name, side) values ('Tía Cecilia y Cristofer', 'novio') returning id;
-- Luego usar este ID para los guests

-- Usar WITH para obtener los IDs de los grupos y usarlos
with grupo_1 as (
  insert into public.guest_groups (name, side) values ('Tía Cecilia y Cristofer', 'novio') returning id
),
grupo_2 as (
  insert into public.guest_groups (name, side) values ('Tío Raul Farellone y Raul Paine', 'novio') returning id
),
grupo_3 as (
  insert into public.guest_groups (name, side) values ('Tía Ely', 'novio') returning id
),
grupo_4 as (
  insert into public.guest_groups (name, side) values ('Paula y Esmeralda', 'novio') returning id
),
grupo_5 as (
  insert into public.guest_groups (name, side) values ('Gabriela y Reinaldo', 'novio') returning id
),
grupo_6 as (
  insert into public.guest_groups (name, side) values ('Tía María, Cecibel y Luis Abraham', 'novio') returning id
),
grupo_7 as (
  insert into public.guest_groups (name, side) values ('Raulito, Raul y Josefa', 'novio') returning id
),
grupo_8 as (
  insert into public.guest_groups (name, side) values ('Teresa', 'novio') returning id
),
grupo_9 as (
  insert into public.guest_groups (name, side) values ('Cristian y Carola', 'novio') returning id
),
grupo_10 as (
  insert into public.guest_groups (name, side) values ('Tía Nica', 'novio') returning id
),
grupo_11 as (
  insert into public.guest_groups (name, side) values ('Antonio, Pamela y Ely', 'novio') returning id
),
grupo_12 as (
  insert into public.guest_groups (name, side) values ('David y Fer', 'comun') returning id
),
grupo_13 as (
  insert into public.guest_groups (name, side) values ('Patricio y Alejandra', 'comun') returning id
),
grupo_14 as (
  insert into public.guest_groups (name, side) values ('Yentzen, Amalia, Emilia, Mariana y Santiago', 'comun') returning id
),
grupo_15 as (
  insert into public.guest_groups (name, side) values ('Jaime, Karen, Amparo, Josefa y Pedro', 'comun') returning id
),
grupo_16 as (
  insert into public.guest_groups (name, side) values ('Ana Cossio y Nico Sotomayor', 'comun') returning id
),
grupo_17 as (
  insert into public.guest_groups (name, side) values ('Sharis y Jhony', 'comun') returning id
),
grupo_18 as (
  insert into public.guest_groups (name, side) values ('Nicolas Vera, Ignacio Aranguiz y Nico Palominos', 'comun') returning id
),
grupo_19 as (
  insert into public.guest_groups (name, side) values ('Luz García, Carla Ormeño, Matías Tapia y otros', 'comun') returning id
),
grupo_20 as (
  insert into public.guest_groups (name, side) values ('Marce y Novio Marce', 'comun') returning id
),
grupo_21 as (
  insert into public.guest_groups (name, side) values ('Valeri Espinoza, Ale Ferreira y otros', 'comun') returning id
),
grupo_22 as (
  insert into public.guest_groups (name, side) values ('Cecilia Riquelme y otros (Familia Novio)', 'novia') returning id
),
grupo_23 as (
  insert into public.guest_groups (name, side) values ('Joyada Bascur y otros (Familia Madre Novio)', 'novia') returning id
),
grupo_24 as (
  insert into public.guest_groups (name, side) values ('Patricia Bascur y otros', 'novia') returning id
)

-- Ahora insertar los guests con sus group_id correspondientes
insert into public.guests (first_name, last_name, side, guest_type, group_id)
select 'Tía', 'Cecilia', 'novio', 'adulto', (select id from grupo_1)
union all select 'Cristofer', '', 'novio', 'adulto', (select id from grupo_1)
union all select 'Tío Raul', 'Farellone', 'novio', 'adulto', (select id from grupo_2)
union all select 'Tío Raul', 'Paine', 'novio', 'adulto', (select id from grupo_2)
union all select 'Tía', 'Ely', 'novio', 'adulto', (select id from grupo_3)
union all select 'Paula', '', 'novio', 'adulto', (select id from grupo_4)
union all select 'Esmeralda', '', 'novio', 'adulto', (select id from grupo_4)
union all select 'Gabriela', '', 'novio', 'adulto', (select id from grupo_5)
union all select 'Reinaldo', '', 'novio', 'adulto', (select id from grupo_5)
union all select 'Tía', 'María', 'novio', 'adulto', (select id from grupo_6)
union all select 'Cecibel', '', 'novio', 'adulto', (select id from grupo_6)
union all select 'Luis', 'Abraham', 'novio', 'adulto', (select id from grupo_6)
union all select 'Raulito', '', 'novio', 'adulto', (select id from grupo_7)
union all select 'Raul', '', 'novio', 'adulto', (select id from grupo_7)
union all select 'Josefa', '', 'novio', 'adulto', (select id from grupo_7)
union all select 'Teresa', '', 'novio', 'adulto', (select id from grupo_8)
union all select 'Cristian', '', 'novio', 'adulto', (select id from grupo_9)
union all select 'Carola', '', 'novio', 'adulto', (select id from grupo_9)
union all select 'Tía', 'Nica', 'novio', 'adulto', (select id from grupo_10)
union all select 'Antonio', '', 'novio', 'adulto', (select id from grupo_11)
union all select 'Pamela', '', 'novio', 'adulto', (select id from grupo_11)
union all select 'Ely', '', 'novio', 'adulto', (select id from grupo_11)

-- Familia Pastoral
union all select 'David', '', 'comun', 'adulto', (select id from grupo_12)
union all select 'Fer', '', 'comun', 'adulto', (select id from grupo_12)
union all select 'Patricio', '', 'comun', 'adulto', (select id from grupo_13)
union all select 'Alejandra', '', 'comun', 'adulto', (select id from grupo_13)
union all select 'Yentzen', '', 'comun', 'adulto', (select id from grupo_14)
union all select 'Amalia', '', 'comun', 'adulto', (select id from grupo_14)
union all select 'Emilia', '', 'comun', 'adulto', (select id from grupo_14)
union all select 'Mariana', '', 'comun', 'adulto', (select id from grupo_14)
union all select 'Santiago', '', 'comun', 'nino', (select id from grupo_14)
union all select 'Jaime', '', 'comun', 'adulto', (select id from grupo_15)
union all select 'Karen', '', 'comun', 'adulto', (select id from grupo_15)
union all select 'Amparo', '', 'comun', 'adulto', (select id from grupo_15)
union all select 'Josefa', '', 'comun', 'adulto', (select id from grupo_15)
union all select 'Pedro', '', 'comun', 'adulto', (select id from grupo_15)

-- Amigos en común
union all select 'Ana', 'Cossio', 'comun', 'adulto', (select id from grupo_16)
union all select 'Nico', 'Sotomayor', 'comun', 'adulto', (select id from grupo_16)
union all select 'Sharis', '', 'comun', 'adulto', (select id from grupo_17)
union all select 'Jhony', '', 'comun', 'adulto', (select id from grupo_17)
union all select 'Nicolas', 'Vera', 'comun', 'adulto', (select id from grupo_18)
union all select 'Ignacio', 'Aranguiz', 'comun', 'adulto', (select id from grupo_18)
union all select 'Nico', 'Palominos', 'comun', 'adulto', (select id from grupo_18)
union all select 'Luz', 'García', 'comun', 'adulto', (select id from grupo_19)
union all select 'Carla', 'Ormeño', 'comun', 'adulto', (select id from grupo_19)
union all select 'Matías', 'Tapia', 'comun', 'adulto', (select id from grupo_19)
union all select 'Javier', 'Aravena', 'comun', 'adulto', (select id from grupo_19)
union all select 'Angelo', 'Aravena', 'comun', 'adulto', (select id from grupo_19)
union all select 'Yazna', 'Urrutia', 'comun', 'adulto', (select id from grupo_19)
union all select 'Noe', 'Aravena', 'comun', 'adulto', (select id from grupo_19)
union all select 'Marce', '', 'comun', 'adulto', (select id from grupo_20)
union all select 'Novio', 'Marce', 'comun', 'adulto', (select id from grupo_20)
union all select 'Valeri', 'Espinoza', 'comun', 'adulto', (select id from grupo_21)
union all select 'Ale', 'Ferreira', 'comun', 'adulto', (select id from grupo_21)
union all select 'Cami', 'Bosco', 'comun', 'adulto', (select id from grupo_21)
union all select 'Leonel', 'Sánchez', 'comun', 'adulto', (select id from grupo_21)
union all select 'Carla', 'Osorio', 'comun', 'adulto', (select id from grupo_21)
union all select 'Manuel', 'Stuardo', 'comun', 'adulto', (select id from grupo_21)
union all select 'Dafne', 'Bustamante', 'comun', 'adulto', (select id from grupo_21)
union all select 'Claudio', 'Bascur', 'comun', 'adulto', (select id from grupo_21)
union all select 'Danitza', 'Valenzuela', 'comun', 'adulto', (select id from grupo_21)
union all select 'Pablo', 'Aravena', 'comun', 'adulto', (select id from grupo_21)
union all select 'Kelly', 'Opazo', 'comun', 'adulto', (select id from grupo_21)

-- Familia Novio
union all select 'Cecilia', 'Riquelme', 'novia', 'adulto', (select id from grupo_22)
union all select 'Valentina', 'Melo', 'novia', 'adulto', (select id from grupo_22)
union all select 'Sebastián', 'Barrientos', 'novia', 'adulto', (select id from grupo_22)
union all select 'Alcia', 'Bascur', 'novia', 'adulto', (select id from grupo_22)
union all select 'Lorena', 'Riquelme', 'novia', 'adulto', (select id from grupo_22)
union all select 'Felipe', 'Riquelme', 'novia', 'adulto', (select id from grupo_22)
union all select 'Nicole', 'Marín', 'novia', 'adulto', (select id from grupo_22)
union all select 'Mauricio', 'Riquelme', 'novia', 'adulto', (select id from grupo_22)
union all select 'Mario', 'Melo', 'novia', 'adulto', (select id from grupo_22)
union all select 'Lidia', 'Pino', 'novia', 'adulto', (select id from grupo_22)
union all select 'Patricio', 'Melo', 'novia', 'adulto', (select id from grupo_22)
union all select 'Viviana', 'Melo', 'novia', 'adulto', (select id from grupo_22)

-- Familia por lado de la madre novio - Grupo 1
union all select 'Joyada', 'Bascur', 'novia', 'adulto', (select id from grupo_23)
union all select 'Elsa', 'Bascur', 'novia', 'adulto', (select id from grupo_23)
union all select 'Sonia', 'Bascur', 'novia', 'adulto', (select id from grupo_23)
union all select 'René', 'Maldonado', 'novia', 'adulto', (select id from grupo_23)
union all select 'Evelin', 'Bascur', 'novia', 'adulto', (select id from grupo_23)
union all select 'Andrés', 'Abarca', 'novia', 'adulto', (select id from grupo_23)
union all select 'Loyda', 'Bascur', 'novia', 'adulto', (select id from grupo_23)
union all select 'Juana', 'Bascur', 'novia', 'adulto', (select id from grupo_23)

-- Familia por lado de la madre novio - Grupo 2
union all select 'Patricia', 'Bascur', 'novia', 'adulto', (select id from grupo_24)
union all select 'Guillermo', 'Ruminot', 'novia', 'adulto', (select id from grupo_24)
union all select 'Jannet', 'Bascur', 'novia', 'adulto', (select id from grupo_24)
union all select 'Mini', '', 'novia', 'nino', (select id from grupo_24)
union all select 'Julio', '', 'novia', 'adulto', (select id from grupo_24);

-- Reactivar triggers si fue necesario
-- set session replication role = default;

-- Verificar inserción
select 'Total grupos creados:' as descripcion, count(*) as cantidad from public.guest_groups
union all
select 'Total invitados creados:', count(*) from public.guests where not is_plus_one
union all
select 'Invitados lado novio:', count(*) from public.guests where not is_plus_one and side = 'novio'
union all
select 'Invitados lado novia:', count(*) from public.guests where not is_plus_one and side = 'novia'
union all
select 'Invitados en común:', count(*) from public.guests where not is_plus_one and side = 'comun';
