# Super

A family weekly grocery and dinner planner — live at [moorefamily.fun](https://moorefamily.fun).

Super takes the repetition out of the weekly shop. It looks at the family's recent supermarket orders, works out which staples recur weekly, fortnightly, or monthly, rotates through a small library of family dinner recipes, and builds next week's dinners plus a grouped shopping list. It plans the shop; it never places an order.

This is a personal project for one household (Adam + Rosie). It is not a general-purpose product.

## Features

- **This Week (`/`)** — the current week's dinners at a glance, with links out to recipe sources where available.
- **Plan (`/cadence`)** — three tabs:
  - *Next Week's Meals* — edit next week's dinners and see the generated shopping list, grouped by aisle (Vegetables, Fruit, Protein, Dairy, Drinks, Bread & wraps, Snacks, Pantry, Frozen, Other).
  - *Staples* — edit the master recurring-staples list (weekly / fortnightly / monthly), which feeds future plans. If no master list exists yet, it starts from the latest saved week's staples.
  - *Recipe List* — search the recipe library by name, ingredient, or frequency.
- **Weekly generation** — builds next week's plan automatically from the last 12 orders:
  - Staple cadence is detected from order history: an item in ≥70% of orders is weekly, ≥35% fortnightly, ≥20% monthly.
  - Dinners are the weekly-anchor recipes plus rotation recipes that have gone longest without being scheduled, up to 5 dinners.
  - A monthly batch cook (Bolognese) is added as a separate freezer top-up, not counted as one of the five dinners.
  - The shopping list combines due cadence staples with the ingredients of the planned meals, de-duplicated.
  - Up to 10 "forgotten" suggestions flag staples that are overdue (weekly staples not ordered in 14 days, fortnightly in 21, monthly in 35).
  - Next week's order date is 7 days after the latest plan. Generation is skipped if a future plan already exists, and regenerating a week preserves any ad-hoc items already added.
- **Order History (`/history`)** — past shops grouped by order date and source, plus order-history import:
  - Upload a supermarket order PDF or screenshot (up to 10 MB). It is parsed into structured rows via the Vercel AI Gateway (`openai/gpt-4o-mini`), with a summary and confidence notes for anything uncertain, then saved to order history.
  - The repo also ships historical orders as CSVs in `data/` (`recent_orders*.csv`), seedable into Supabase.
- **Quick add** — add an ad-hoc item from the site header at any time; it is saved for the next shop and merged in when that week's plan is generated. Items on a generated list can be deleted.
- **Fallback plan** — with no Supabase configured, the home page falls back to `data/current_weekly_plan.json`, so the app still renders a plan.

## How the weekly plan is generated

`lib/weekly-generation.ts` (`generateWeeklyPlanDraft`) does the planning; `lib/weekly-plan-generation.ts` (`generateAndStoreNextWeeklyPlan`) loads history, cadence, and recipes from Supabase and stores the result. The current baked-in assumptions are:

- BBQ sauce, Kewpie mayo, oil, salt, pepper, and core pantry sauces are already on hand.
- The freezer batch is for Bolognese top-ups rather than an extra dinner.
- Fortnightly and monthly staples are only included when order history shows they are due again.
- Rotating dinner picks prioritise recipes that have gone longest without being scheduled.

Item grouping (which aisle a shopping item lands in) is regex-based, and pantry assumptions are hard-coded in `lib/weekly-generation.ts` — see [Known limitations](#known-limitations).

## Tech stack

| Layer | Choice |
| --- | --- |
| Framework | Next.js 16.2 (App Router), React 19.2, TypeScript 5.9 |
| Database / Auth | Supabase (`@supabase/ssr`, `supabase-js`) — Postgres + Google OAuth |
| Hosting | Vercel (cron + Analytics + Speed Insights) |
| Icons | lucide-react |
| AI (import parsing only) | Vercel AI Gateway, `openai/gpt-4o-mini` |

There are no tests, no lint script, and no CI configured in this repo.

## Project structure

```
app/                          # Next.js App Router
  page.tsx                    # / — This Week dinners
  cadence/                    # /cadence — Plan: next-week meals, staples editor, recipes
  history/                    # /history — order history + import manager
  import/                     # /import — redirects to /history
  recipes/                    # /recipes — redirects to /cadence?tab=recipes
  order-items/                # Shopping-list components (next-shop panel, quick add,
                              # ad-hoc form, forgotten suggestions) — not a route
  login/  auth/  unauthorized/ # Supabase Google OAuth flow
  api/
    cadence/save/  meals/save/  order-items/ad-hoc/   # Plan edits
    import-history/parse/  import-history/save/       # Order-history import
    cron/generate-next-week/                          # Weekly generation endpoint
lib/
  weekly-generation.ts        # Plan-draft algorithm (cadence, rotation, forgotten items)
  weekly-plan-generation.ts   # Loads Supabase data, generates + stores a week
  weekly-plan.ts              # Reads plans / cadence / ad-hoc items from Supabase
  order-history.ts            # Paginated order-history reads
  order-import.ts             # Types for parsed import payloads
  recipes.ts                  # Loads recipes from data/recipes.json
  types.ts  auth.ts  default-plan.ts  date-format.ts
  supabase/                   # Browser, server, and middleware clients
data/
  current_weekly_plan.json    # Fallback plan used when Supabase is not configured
  recipes.json / recipes.md   # Recipe library (source of truth for the app)
  recent_orders*.csv          # Historical orders, seedable into Supabase
  weekly_plan_*.md / next_order_draft_*.md   # Dated published plan snapshots
docs/index.html               # Published static weekly view
proxy.ts                      # Middleware: session refresh + email allowlist
scripts/
  seed_order_history.mjs  seed_weekly_plan.mjs  seed_recipes.mjs
  publish_weekly_order.sh     # Sync plan to Supabase, commit + push plan files
skills/supermarket-planner/   # Agent skill: planning rules and output templates
supabase/schema.sql           # Database schema + RLS policies
vercel.json                   # Vercel cron schedules
```

## Getting started

### Prerequisites

- Node.js (Next.js 16 requires Node 18.18+; use a current LTS release) and npm.
- A Supabase project (optional for a read-only look — without it the app shows the bundled fallback plan — but required for planning, editing, and generation).
- A Google Cloud OAuth client configured in Supabase Auth, since sign-in is Google-only.
- A Vercel AI Gateway API key, only if you want order-history import parsing to work.

### Install

```bash
git clone https://github.com/admo26/super.git
cd super
npm install
```

### Environment variables

Copy `.env.example` to `.env.local` and fill it in:

```bash
cp .env.example .env.local
```

| Variable | Required | Purpose |
| --- | --- | --- |
| `NEXT_PUBLIC_SUPABASE_URL` | Yes | Supabase project URL |
| `NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY` | Yes | Supabase publishable (anon) key |
| `SUPABASE_SECRET_KEY` | Yes | Supabase secret (service-role) key — used by the cron route and seed scripts; never expose it client-side |
| `CRON_SECRET` | Yes | Bearer token authorising `/api/cron/generate-next-week`; Vercel Cron sends it automatically when set, and the route rejects every request if it is not set |
| `AI_GATEWAY_API_KEY` | Only for import | Vercel AI Gateway key for parsing uploaded order PDFs/screenshots |
| `NEXT_PUBLIC_ALLOWED_AUTH_EMAILS` | Yes | Comma-separated allowlist of the family Google accounts — set it in your environment (Vercel / `.env.local`), never commit real addresses. There is no hardcoded fallback: if it is unset, everyone is denied |
| `NEXT_PUBLIC_SITE_URL` | No | Public site URL (`https://moorefamily.fun`) |

### Database setup

Apply `supabase/schema.sql` to your Supabase project (for example, via the Supabase SQL editor). It creates the tables — `weekly_plans`, `weekly_plan_meals`, `weekly_plan_cadence_items`, `recurring_cadence_items`, `weekly_plan_items`, `weekly_plan_forgotten_suggestions`, `pending_ad_hoc_items`, `recipes`, `order_history_items` — and enables row-level security. RLS policies require an authenticated Supabase user who is also on the private `public.app_allowlist` table for reads and writes; there is no anonymous access and no access for other authenticated users. The allowlist table is populated only via the SQL editor — real addresses are never committed — and until it is populated the policies fail closed. App access additionally rests on the email allowlist in `proxy.ts` (see [Access](#access)). For an existing database, run `supabase/harden-existing-rls.sql` once to remove anonymous read access, then `supabase/restrict-rls-to-allowlist.sql` (after replacing its placeholder addresses in the SQL editor) to restrict access to the family accounts.

Then seed the database from the repo data:

```bash
npm run seed:all
# or individually:
npm run seed:order-history   # data/recent_orders*.csv  → order_history_items
npm run seed:weekly-plan     # data/current_weekly_plan.json → weekly_plans (+ meals/items)
npm run seed:recipes         # data/recipes.json → recipes
```

The seed scripts read `NEXT_PUBLIC_SUPABASE_URL` and `SUPABASE_SECRET_KEY` from your shell environment. Note that the app itself loads recipes from `data/recipes.json`, not from the `recipes` table — the seeded table is currently only used as a mirror.

### Run

```bash
npm run dev     # http://localhost:3000
npm run build   # production build
npm start       # serve the production build
```

### Log in

Sign in with Google at `/login`. Access is restricted to the allowlist in `NEXT_PUBLIC_ALLOWED_AUTH_EMAILS`, which must be set in the environment — there is no default, and if it is unset everyone is denied. Anyone else who signs in is sent to `/unauthorized`; unauthenticated visitors are redirected to `/login`. Keep this list and the database `app_allowlist` table in sync: both should contain every family account that should have access.

## Deployment & automation

The app is deployed on Vercel at [moorefamily.fun](https://moorefamily.fun). Set the environment variables above in the Vercel project settings.

**Weekly generation cron** — `vercel.json` schedules `/api/cron/generate-next-week` twice on Thursdays (11:00 and 12:00 UTC). The route itself only runs when it is Friday 00:00 in `Pacific/Auckland`: 11:00 UTC matches during NZ daylight time (UTC+13) and 12:00 UTC during NZ standard time (UTC+12), so one of the two triggers always skips. The route calls `generateAndStoreNextWeeklyPlan()` and stores the new week in Supabase.

If the automatic run misses a week, generate one manually from **Plan → Next Week's Meals** ("Build next week's plan") — the same code path, via the `generateNextWeeklyPlan` server action.

**Publishing plan snapshots** — `scripts/publish_weekly_order.sh` syncs the current plan to Supabase (if configured) and commits/pushes the dated plan files, `data/current_weekly_plan.json`, and `docs/index.html`. See `AGENTS.md` for the repo's agent workflow rules.

## Important notes

- **This app never places a real supermarket order.** It builds a plan and a shopping list. Any real order is placed by a person, only with explicit approval — see `AGENTS.md` and `skills/supermarket-planner/SKILL.md`.
- **Access is family-only.** Authentication is Google OAuth behind an email allowlist (`lib/auth.ts`, `proxy.ts`). Do not widen the allowlist or the RLS policies; the database has no anonymous access and should stay that way.
- **Dates are Auckland dates.** Plan dates, the cron window, and "today" are all computed in `Pacific/Auckland`.
- **The repo data is a snapshot, not live state.** `data/current_weekly_plan.json` is dated 2026-06-04 and the order CSVs end in May 2026; live plans live in Supabase.

## Known limitations

- No tests, lint script, or CI.
- `lib/weekly-plan-generation.ts` fetches order history with `.limit(1000)`; the paginated fix in `lib/order-history.ts` is not used on the generation path, so very large histories could be truncated.
- Pantry assumptions are hard-coded (`lib/weekly-generation.ts`), and shopping-item grouping is regex-based, so unusual item names can land in the wrong aisle.
- Recipes are read from `data/recipes.json` even though a `recipes` table exists and is seeded — edits to the table alone won't change the app.
- Import parsing depends on the Vercel AI Gateway and can misread a PDF/screenshot; check the returned confidence notes before saving.

## License

Personal project — no license specified.
