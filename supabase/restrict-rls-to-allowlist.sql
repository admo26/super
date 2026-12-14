-- Restrict RLS to the family allowlist (existing Super database).
--
-- Run this once in the Supabase SQL editor for the SUPER project.
-- Merging the code change does not alter the live database by itself.
--
-- BEFORE RUNNING: replace the three placeholder addresses in the INSERT
-- below with the real family account addresses -- all three accounts that
-- should keep access. Edit them only here in the SQL editor; never commit
-- real addresses to the public repo. If the placeholders are left in place
-- (or the allowlist ends up empty) the guard below aborts the whole
-- transaction and nothing changes, so you cannot lock yourself out by
-- running this unedited.
--
-- Effect: every table policy changes from "any authenticated user" to
-- "authenticated AND on public.app_allowlist". The allowlist table itself
-- has RLS enabled with no policies, so API users cannot read it; policies
-- consult it via the SECURITY DEFINER public.is_allowlisted() function,
-- which only answers whether the caller's own JWT email is listed.
-- Cron, import and seed jobs use the secret (service-role) key, which
-- bypasses RLS, so they are unaffected.
--
-- Lockout / recovery: if an account is missing from the allowlist it will
-- see an empty planner (queries return no rows / writes are rejected), but
-- nothing is deleted. To recover, open the SQL editor (it runs as postgres
-- and bypasses RLS) and insert the missing address:
--   insert into public.app_allowlist (email) values ('...')
--   on conflict (email) do nothing;
-- To fully roll back, re-run supabase/harden-existing-rls.sql plus the
-- manage/update/delete policies from git history, or drop the Allowlisted
-- policies and recreate the Authenticated ones from schema.sql history.
--
-- This script is idempotent and can be re-run safely.

begin;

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


-- >>> EDIT THESE THREE PLACEHOLDERS in the SQL editor before running <<<
insert into public.app_allowlist (email) values
  ('family-account-1@example.com'),
  ('family-account-2@example.com'),
  ('family-account-3@example.com')
on conflict (email) do nothing;

-- Guard: abort (rolling back everything) if placeholders were not replaced
-- or the allowlist is empty, rather than applying policies nobody passes.
do $$
begin
  if exists (select 1 from public.app_allowlist where email like '%@example.com') then
    raise exception 'Replace the example.com placeholder addresses with the real family accounts before running this script.';
  end if;
  if not exists (select 1 from public.app_allowlist) then
    raise exception 'app_allowlist is empty; insert the family accounts before applying allowlist policies.';
  end if;
end $$;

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

drop policy if exists "Authenticated can read recipes" on public.recipes;
drop policy if exists "Allowlisted can read recipes" on public.recipes;
create policy "Allowlisted can read recipes"
on public.recipes
for select
to authenticated
using (public.is_allowlisted());

drop policy if exists "Authenticated can read order history items" on public.order_history_items;
drop policy if exists "Allowlisted can read order history items" on public.order_history_items;
create policy "Allowlisted can read order history items"
on public.order_history_items
for select
to authenticated
using (public.is_allowlisted());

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

commit;
