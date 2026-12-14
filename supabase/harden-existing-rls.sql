-- One-off hardening for an existing Super database.
--
-- Run this once in the Supabase SQL editor. Merging the code change does not
-- alter the live database by itself.
--
-- Effect: removes anonymous (anon) SELECT access from all nine tables.
-- Reads and writes then require an authenticated Supabase user, which is how
-- the app already accesses the database (server client with the signed-in
-- family user's session). Cron, import and seed jobs use the secret
-- (service-role) key, which bypasses RLS, so they are unaffected.
--
-- This script is idempotent and can be re-run safely.

drop policy if exists "Public can read weekly plans" on public.weekly_plans;
drop policy if exists "Authenticated can read weekly plans" on public.weekly_plans;
create policy "Authenticated can read weekly plans"
on public.weekly_plans
for select
to authenticated
using (true);

drop policy if exists "Public can read weekly plan meals" on public.weekly_plan_meals;
drop policy if exists "Authenticated can read weekly plan meals" on public.weekly_plan_meals;
create policy "Authenticated can read weekly plan meals"
on public.weekly_plan_meals
for select
to authenticated
using (true);

drop policy if exists "Public can read weekly cadence items" on public.weekly_plan_cadence_items;
drop policy if exists "Authenticated can read weekly cadence items" on public.weekly_plan_cadence_items;
create policy "Authenticated can read weekly cadence items"
on public.weekly_plan_cadence_items
for select
to authenticated
using (true);

drop policy if exists "Public can read weekly plan items" on public.weekly_plan_items;
drop policy if exists "Authenticated can read weekly plan items" on public.weekly_plan_items;
create policy "Authenticated can read weekly plan items"
on public.weekly_plan_items
for select
to authenticated
using (true);

drop policy if exists "Public can read weekly forgotten suggestions" on public.weekly_plan_forgotten_suggestions;
drop policy if exists "Authenticated can read weekly forgotten suggestions" on public.weekly_plan_forgotten_suggestions;
create policy "Authenticated can read weekly forgotten suggestions"
on public.weekly_plan_forgotten_suggestions
for select
to authenticated
using (true);

drop policy if exists "Public can read pending ad hoc items" on public.pending_ad_hoc_items;
drop policy if exists "Authenticated can read pending ad hoc items" on public.pending_ad_hoc_items;
create policy "Authenticated can read pending ad hoc items"
on public.pending_ad_hoc_items
for select
to authenticated
using (true);

drop policy if exists "Public can read recipes" on public.recipes;
drop policy if exists "Authenticated can read recipes" on public.recipes;
create policy "Authenticated can read recipes"
on public.recipes
for select
to authenticated
using (true);

drop policy if exists "Public can read order history items" on public.order_history_items;
drop policy if exists "Authenticated can read order history items" on public.order_history_items;
create policy "Authenticated can read order history items"
on public.order_history_items
for select
to authenticated
using (true);

drop policy if exists "Public can read recurring cadence items" on public.recurring_cadence_items;
drop policy if exists "Authenticated can read recurring cadence items" on public.recurring_cadence_items;
create policy "Authenticated can read recurring cadence items"
on public.recurring_cadence_items
for select
to authenticated
using (true);
