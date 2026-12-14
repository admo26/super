create extension if not exists "pgcrypto";

create table if not exists public.weekly_plans (
  id uuid primary key default gen_random_uuid(),
  order_date date not null,
  analysis_window text,
  created_at timestamptz not null default now()
);

create table if not exists public.weekly_plan_meals (
  id uuid primary key default gen_random_uuid(),
  weekly_plan_id uuid not null references public.weekly_plans(id) on delete cascade,
  position integer not null default 0,
  name text not null,
  type text not null,
  note text not null,
  recipe_url text
);

create table if not exists public.weekly_plan_cadence_items (
  id uuid primary key default gen_random_uuid(),
  weekly_plan_id uuid not null references public.weekly_plans(id) on delete cascade,
  position integer not null default 0,
  cadence text not null check (cadence in ('weekly', 'fortnightly', 'monthly')),
  name text not null,
  qty text not null,
  note text not null
);

create table if not exists public.recurring_cadence_items (
  id uuid primary key default gen_random_uuid(),
  position integer not null default 0,
  cadence text not null check (cadence in ('weekly', 'fortnightly', 'monthly')),
  name text not null,
  qty text not null,
  note text not null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.weekly_plan_items (
  id uuid primary key default gen_random_uuid(),
  weekly_plan_id uuid not null references public.weekly_plans(id) on delete cascade,
  position integer not null default 0,
  name text not null,
  qty text not null,
  reason text not null,
  meal text not null,
  "group" text not null
);

create table if not exists public.weekly_plan_forgotten_suggestions (
  id uuid primary key default gen_random_uuid(),
  weekly_plan_id uuid not null references public.weekly_plans(id) on delete cascade,
  position integer not null default 0,
  name text not null,
  qty text not null,
  "group" text not null,
  last_ordered date not null,
  times_ordered integer not null,
  note text not null
);

create table if not exists public.pending_ad_hoc_items (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  qty text not null default '1',
  target_order_date date not null,
  created_at timestamptz not null default now()
);

create table if not exists public.recipes (
  id uuid primary key default gen_random_uuid(),
  name text not null unique,
  source text not null,
  cook_frequency text not null,
  serving_pattern text not null,
  rotation_notes text not null,
  ingredients_to_map text[] not null default '{}'
);

create table if not exists public.order_history_items (
  id uuid primary key default gen_random_uuid(),
  imported_at timestamptz not null default now(),
  order_date date,
  item_name text not null,
  quantity text,
  unit text,
  category text,
  notes text,
  source_type text not null default 'manual_import',
  source_name text
);

alter table public.weekly_plans enable row level security;
alter table public.weekly_plan_meals enable row level security;
alter table public.weekly_plan_cadence_items enable row level security;
alter table public.weekly_plan_items enable row level security;
alter table public.weekly_plan_forgotten_suggestions enable row level security;
alter table public.pending_ad_hoc_items enable row level security;
alter table public.recipes enable row level security;
alter table public.order_history_items enable row level security;
alter table public.recurring_cadence_items enable row level security;

-- Private allowlist of family accounts permitted by RLS.
-- No real addresses are committed to this public repo: populate this table
-- only in the Supabase SQL editor (see supabase/restrict-rls-to-allowlist.sql
-- for a guarded script with placeholders). RLS is enabled with no policies,
-- so anon/authenticated API users cannot read the list; only the SQL editor
-- (postgres) and the secret/service-role key can. Until rows are inserted,
-- every policy below fails closed for API users.
create table if not exists public.app_allowlist (
  email text primary key,
  created_at timestamptz not null default now()
);

alter table public.app_allowlist enable row level security;
revoke all on public.app_allowlist from anon, authenticated;

-- Boolean check for the caller's own JWT email. SECURITY DEFINER so policies
-- can consult the private allowlist without granting API users read access
-- to it; it reveals nothing beyond whether the caller is allowlisted.
create or replace function public.is_allowlisted()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.app_allowlist
    where lower(email) = lower(coalesce(auth.jwt() ->> 'email', ''))
  );
$$;

revoke all on function public.is_allowlisted() from public, anon;
grant execute on function public.is_allowlisted() to authenticated;


drop policy if exists "Public can read weekly plans" on public.weekly_plans;
drop policy if exists "Authenticated can read weekly plans" on public.weekly_plans;
drop policy if exists "Allowlisted can read weekly plans" on public.weekly_plans;
create policy "Allowlisted can read weekly plans"
on public.weekly_plans
for select
to authenticated
using (public.is_allowlisted());

drop policy if exists "Authenticated can manage weekly plans" on public.weekly_plans;
drop policy if exists "Allowlisted can manage weekly plans" on public.weekly_plans;
create policy "Allowlisted can manage weekly plans"
on public.weekly_plans
for insert
to authenticated
with check (public.is_allowlisted());

drop policy if exists "Authenticated can update weekly plans" on public.weekly_plans;
drop policy if exists "Allowlisted can update weekly plans" on public.weekly_plans;
create policy "Allowlisted can update weekly plans"
on public.weekly_plans
for update
to authenticated
using (public.is_allowlisted())
with check (public.is_allowlisted());

drop policy if exists "Authenticated can delete weekly plans" on public.weekly_plans;
drop policy if exists "Allowlisted can delete weekly plans" on public.weekly_plans;
create policy "Allowlisted can delete weekly plans"
on public.weekly_plans
for delete
to authenticated
using (public.is_allowlisted());

drop policy if exists "Public can read weekly plan meals" on public.weekly_plan_meals;
drop policy if exists "Authenticated can read weekly plan meals" on public.weekly_plan_meals;
drop policy if exists "Allowlisted can read weekly plan meals" on public.weekly_plan_meals;
create policy "Allowlisted can read weekly plan meals"
on public.weekly_plan_meals
for select
to authenticated
using (public.is_allowlisted());

drop policy if exists "Authenticated can manage weekly plan meals" on public.weekly_plan_meals;
drop policy if exists "Allowlisted can manage weekly plan meals" on public.weekly_plan_meals;
create policy "Allowlisted can manage weekly plan meals"
on public.weekly_plan_meals
for insert
to authenticated
with check (public.is_allowlisted());

drop policy if exists "Authenticated can update weekly plan meals" on public.weekly_plan_meals;
drop policy if exists "Allowlisted can update weekly plan meals" on public.weekly_plan_meals;
create policy "Allowlisted can update weekly plan meals"
on public.weekly_plan_meals
for update
to authenticated
using (public.is_allowlisted())
with check (public.is_allowlisted());

drop policy if exists "Authenticated can delete weekly plan meals" on public.weekly_plan_meals;
drop policy if exists "Allowlisted can delete weekly plan meals" on public.weekly_plan_meals;
create policy "Allowlisted can delete weekly plan meals"
on public.weekly_plan_meals
for delete
to authenticated
using (public.is_allowlisted());

drop policy if exists "Public can read weekly cadence items" on public.weekly_plan_cadence_items;
drop policy if exists "Authenticated can read weekly cadence items" on public.weekly_plan_cadence_items;
drop policy if exists "Allowlisted can read weekly cadence items" on public.weekly_plan_cadence_items;
create policy "Allowlisted can read weekly cadence items"
on public.weekly_plan_cadence_items
for select
to authenticated
using (public.is_allowlisted());

drop policy if exists "Authenticated can manage weekly cadence items" on public.weekly_plan_cadence_items;
drop policy if exists "Allowlisted can manage weekly cadence items" on public.weekly_plan_cadence_items;
create policy "Allowlisted can manage weekly cadence items"
on public.weekly_plan_cadence_items
for insert
to authenticated
with check (public.is_allowlisted());

drop policy if exists "Authenticated can update weekly cadence items" on public.weekly_plan_cadence_items;
drop policy if exists "Allowlisted can update weekly cadence items" on public.weekly_plan_cadence_items;
create policy "Allowlisted can update weekly cadence items"
on public.weekly_plan_cadence_items
for update
to authenticated
using (public.is_allowlisted())
with check (public.is_allowlisted());

drop policy if exists "Authenticated can delete weekly cadence items" on public.weekly_plan_cadence_items;
drop policy if exists "Allowlisted can delete weekly cadence items" on public.weekly_plan_cadence_items;
create policy "Allowlisted can delete weekly cadence items"
on public.weekly_plan_cadence_items
for delete
to authenticated
using (public.is_allowlisted());

drop policy if exists "Public can read weekly plan items" on public.weekly_plan_items;
drop policy if exists "Authenticated can read weekly plan items" on public.weekly_plan_items;
drop policy if exists "Allowlisted can read weekly plan items" on public.weekly_plan_items;
create policy "Allowlisted can read weekly plan items"
on public.weekly_plan_items
for select
to authenticated
using (public.is_allowlisted());

drop policy if exists "Authenticated can manage weekly plan items" on public.weekly_plan_items;
drop policy if exists "Allowlisted can manage weekly plan items" on public.weekly_plan_items;
create policy "Allowlisted can manage weekly plan items"
on public.weekly_plan_items
for insert
to authenticated
with check (public.is_allowlisted());

drop policy if exists "Authenticated can update weekly plan items" on public.weekly_plan_items;
drop policy if exists "Allowlisted can update weekly plan items" on public.weekly_plan_items;
create policy "Allowlisted can update weekly plan items"
on public.weekly_plan_items
for update
to authenticated
using (public.is_allowlisted())
with check (public.is_allowlisted());

drop policy if exists "Authenticated can delete weekly plan items" on public.weekly_plan_items;
drop policy if exists "Allowlisted can delete weekly plan items" on public.weekly_plan_items;
create policy "Allowlisted can delete weekly plan items"
on public.weekly_plan_items
for delete
to authenticated
using (public.is_allowlisted());

drop policy if exists "Public can read weekly forgotten suggestions" on public.weekly_plan_forgotten_suggestions;
drop policy if exists "Authenticated can read weekly forgotten suggestions" on public.weekly_plan_forgotten_suggestions;
drop policy if exists "Allowlisted can read weekly forgotten suggestions" on public.weekly_plan_forgotten_suggestions;
create policy "Allowlisted can read weekly forgotten suggestions"
on public.weekly_plan_forgotten_suggestions
for select
to authenticated
using (public.is_allowlisted());

drop policy if exists "Authenticated can manage weekly forgotten suggestions" on public.weekly_plan_forgotten_suggestions;
drop policy if exists "Allowlisted can manage weekly forgotten suggestions" on public.weekly_plan_forgotten_suggestions;
create policy "Allowlisted can manage weekly forgotten suggestions"
on public.weekly_plan_forgotten_suggestions
for insert
to authenticated
with check (public.is_allowlisted());

drop policy if exists "Authenticated can update weekly forgotten suggestions" on public.weekly_plan_forgotten_suggestions;
drop policy if exists "Allowlisted can update weekly forgotten suggestions" on public.weekly_plan_forgotten_suggestions;
create policy "Allowlisted can update weekly forgotten suggestions"
on public.weekly_plan_forgotten_suggestions
for update
to authenticated
using (public.is_allowlisted())
with check (public.is_allowlisted());

drop policy if exists "Authenticated can delete weekly forgotten suggestions" on public.weekly_plan_forgotten_suggestions;
drop policy if exists "Allowlisted can delete weekly forgotten suggestions" on public.weekly_plan_forgotten_suggestions;
create policy "Allowlisted can delete weekly forgotten suggestions"
on public.weekly_plan_forgotten_suggestions
for delete
to authenticated
using (public.is_allowlisted());

drop policy if exists "Public can read pending ad hoc items" on public.pending_ad_hoc_items;
drop policy if exists "Authenticated can read pending ad hoc items" on public.pending_ad_hoc_items;
drop policy if exists "Allowlisted can read pending ad hoc items" on public.pending_ad_hoc_items;
create policy "Allowlisted can read pending ad hoc items"
on public.pending_ad_hoc_items
for select
to authenticated
using (public.is_allowlisted());

drop policy if exists "Authenticated can manage pending ad hoc items" on public.pending_ad_hoc_items;
drop policy if exists "Allowlisted can manage pending ad hoc items" on public.pending_ad_hoc_items;
create policy "Allowlisted can manage pending ad hoc items"
on public.pending_ad_hoc_items
for insert
to authenticated
with check (public.is_allowlisted());

drop policy if exists "Authenticated can update pending ad hoc items" on public.pending_ad_hoc_items;
drop policy if exists "Allowlisted can update pending ad hoc items" on public.pending_ad_hoc_items;
create policy "Allowlisted can update pending ad hoc items"
on public.pending_ad_hoc_items
for update
to authenticated
using (public.is_allowlisted())
with check (public.is_allowlisted());

drop policy if exists "Authenticated can delete pending ad hoc items" on public.pending_ad_hoc_items;
drop policy if exists "Allowlisted can delete pending ad hoc items" on public.pending_ad_hoc_items;
create policy "Allowlisted can delete pending ad hoc items"
on public.pending_ad_hoc_items
for delete
to authenticated
using (public.is_allowlisted());

drop policy if exists "Public can read recipes" on public.recipes;
drop policy if exists "Authenticated can read recipes" on public.recipes;
drop policy if exists "Allowlisted can read recipes" on public.recipes;
create policy "Allowlisted can read recipes"
on public.recipes
for select
to authenticated
using (public.is_allowlisted());

drop policy if exists "Public can read order history items" on public.order_history_items;
drop policy if exists "Authenticated can read order history items" on public.order_history_items;
drop policy if exists "Allowlisted can read order history items" on public.order_history_items;
create policy "Allowlisted can read order history items"
on public.order_history_items
for select
to authenticated
using (public.is_allowlisted());

drop policy if exists "Public can read recurring cadence items" on public.recurring_cadence_items;
drop policy if exists "Authenticated can read recurring cadence items" on public.recurring_cadence_items;
drop policy if exists "Allowlisted can read recurring cadence items" on public.recurring_cadence_items;
create policy "Allowlisted can read recurring cadence items"
on public.recurring_cadence_items
for select
to authenticated
using (public.is_allowlisted());

drop policy if exists "Authenticated can manage recurring cadence items" on public.recurring_cadence_items;
drop policy if exists "Allowlisted can manage recurring cadence items" on public.recurring_cadence_items;
create policy "Allowlisted can manage recurring cadence items"
on public.recurring_cadence_items
for insert
to authenticated
with check (public.is_allowlisted());

drop policy if exists "Authenticated can update recurring cadence items" on public.recurring_cadence_items;
drop policy if exists "Allowlisted can update recurring cadence items" on public.recurring_cadence_items;
create policy "Allowlisted can update recurring cadence items"
on public.recurring_cadence_items
for update
to authenticated
using (public.is_allowlisted())
with check (public.is_allowlisted());

drop policy if exists "Authenticated can delete recurring cadence items" on public.recurring_cadence_items;
drop policy if exists "Allowlisted can delete recurring cadence items" on public.recurring_cadence_items;
create policy "Allowlisted can delete recurring cadence items"
on public.recurring_cadence_items
for delete
to authenticated
using (public.is_allowlisted());
