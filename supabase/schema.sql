-- IT Навигатор: схема базы данных для Supabase (PostgreSQL).
-- Выполнить один раз: Supabase → SQL Editor → вставить файл → Run.
-- Затем выполнить seed.sql (справочник навыков и демо-вакансии).

-- Справочник навыков. Вес (1–3) задаёт администратор.
create table if not exists public.skills (
  id        text primary key,
  name      text    not null,
  category  text    not null,
  weight    integer not null check (weight between 1 and 3),
  aliases   text[]  not null default '{}'
);

-- Вакансии. Источник: 'demo' (учебные данные) или 'hh' (загрузка скриптом hh_sync.py).
create table if not exists public.vacancies (
  id           text primary key,
  title        text not null,
  company      text not null,
  direction    text not null check (direction in ('backend','frontend','qa','analytics','ml')),
  level        text not null check (level in ('intern','junior')),
  city         text not null default '',
  format       text not null check (format in ('office','remote','hybrid')),
  salary_from  integer,
  description  text not null default '',
  url          text,
  source       text not null default 'demo',
  is_active    boolean not null default true,
  published_at timestamptz,
  updated_at   timestamptz not null default now()
);

create index if not exists vacancies_active_idx on public.vacancies (is_active, direction);

-- Какие навыки требует вакансия (связь «многие ко многим»).
create table if not exists public.vacancy_skills (
  vacancy_id text not null references public.vacancies(id) on delete cascade,
  skill_id   text not null references public.skills(id)    on delete cascade,
  primary key (vacancy_id, skill_id)
);

-- Профиль пользователя (один на пользователя).
create table if not exists public.profiles (
  user_id        uuid primary key references auth.users(id) on delete cascade,
  direction      text    not null default 'backend',
  city           text    not null default '',
  format         text    not null default 'any',
  desired_salary integer,
  threshold      integer not null default 70 check (threshold between 50 and 100),
  updated_at     timestamptz not null default now()
);

-- Навыки пользователя (реально освоенные).
create table if not exists public.user_skills (
  user_id  uuid not null references auth.users(id)    on delete cascade,
  skill_id text not null references public.skills(id) on delete cascade,
  primary key (user_id, skill_id)
);

-- Защита данных на уровне строк (RLS).
alter table public.skills         enable row level security;
alter table public.vacancies      enable row level security;
alter table public.vacancy_skills enable row level security;
alter table public.profiles       enable row level security;
alter table public.user_skills    enable row level security;

-- Справочник и вакансии читают все (в том числе без входа). Менять их клиент не может:
-- запись делает только скрипт hh_sync.py с ключом service_role, который обходит RLS.
drop policy if exists "skills читают все"         on public.skills;
drop policy if exists "вакансии читают все"       on public.vacancies;
drop policy if exists "связи вакансий читают все" on public.vacancy_skills;

create policy "skills читают все"
  on public.skills for select to anon, authenticated using (true);

create policy "вакансии читают все"
  on public.vacancies for select to anon, authenticated using (is_active);

create policy "связи вакансий читают все"
  on public.vacancy_skills for select to anon, authenticated using (true);

-- Профиль и навыки видит и меняет только их владелец.
drop policy if exists "профиль: владелец"       on public.profiles;
drop policy if exists "навыки пользователя: владелец" on public.user_skills;

create policy "профиль: владелец"
  on public.profiles for all to authenticated
  using (auth.uid() = user_id) with check (auth.uid() = user_id);

create policy "навыки пользователя: владелец"
  on public.user_skills for all to authenticated
  using (auth.uid() = user_id) with check (auth.uid() = user_id);

-- Избранные вакансии и имя пользователя в облаке.
-- Выполнить один раз: Supabase -> SQL Editor -> вставить -> Run. Повторный запуск безопасен.

create table if not exists public.favorites (
  user_id    uuid not null references auth.users(id)       on delete cascade,
  vacancy_id text not null references public.vacancies(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (user_id, vacancy_id)
);

alter table public.favorites enable row level security;

drop policy if exists "избранное: владелец" on public.favorites;
create policy "избранное: владелец"
  on public.favorites for all to authenticated
  using (auth.uid() = user_id) with check (auth.uid() = user_id);

alter table public.profiles add column if not exists display_name text not null default '';
