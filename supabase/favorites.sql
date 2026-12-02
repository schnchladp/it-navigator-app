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
