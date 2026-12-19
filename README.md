# MedAtlas — Healthcare without borders

A web app for international patients (US, Canada, the Gulf) to compare accredited
hospitals in Delhi NCR, estimate the full cost of a treatment trip, and request a quote.

**Frontend:** plain HTML/CSS/JS (no build step).
**Backend:** Supabase (Postgres + Auth + auto REST API).
**Hosting:** Vercel (frontend) + Supabase (backend). No separate server needed.

> **Important about the data.** There is **no public real-time API** for Indian hospital
> surgery prices — no provider offers one. The database *is* your live data source: you and
> your coordinators maintain hospitals, prices and inclusions, and the site reads them in
> real time. The seed data uses **real Delhi NCR hospital names** with **indicative** prices
> and **unverified** accreditations — confirm every price with the hospital and verify each
> accreditation on the official JCI / NABH directories before going live.
> MedAtlas is not a hospital and does not give medical advice.

## Files

```
index.html            the whole app
config.js             your Supabase URL + anon key (edit this)
vercel.json           static hosting config
supabase/schema.sql   database tables + Row Level Security
supabase/seed.sql     procedures + real Delhi NCR hospitals + indicative prices
```

## Run locally

```bash
python3 -m http.server 8000
# open http://localhost:8000
```
With `config.js` empty it runs in offline/demo mode on the built-in data.

---

## Deploy — step by step

### 1) Supabase (database + auth)
1. Create a free project at https://supabase.com.
2. **SQL Editor → New query** → paste `supabase/schema.sql` → **Run**.
3. New query → paste `supabase/seed.sql` → **Run**. (Hospitals + procedures now load.)
4. **Project Settings → API**: copy the **Project URL** and the **anon public** key.
5. Paste both into `config.js`.

### 2) Google sign-in (via Supabase)
1. **Google Cloud Console** → create an **OAuth 2.0 Client ID** (Web application).
2. Authorized redirect URI: your Supabase callback —
   `https://<your-project-ref>.supabase.co/auth/v1/callback`.
3. In **Supabase → Authentication → Providers → Google**: paste the Google client ID + secret, enable it.
4. In **Supabase → Authentication → URL Configuration**: add your Vercel site URL to the allowed redirect URLs.

Until this is done, the app shows a clearly-labelled demo sign-in button.

### 3) GitHub + Vercel (frontend hosting)
1. Push this folder to a GitHub repo.
2. At https://vercel.com → **Add New → Project** → import the repo.
3. Framework preset: **Other** (it's static). Deploy.
4. Open the Vercel URL. Add that URL to Supabase's allowed redirect URLs (step 2.4).

### (Optional) Railway instead of Vercel
You can host the static frontend on Railway too, or run a custom Node/Express API on Railway
in front of Supabase if you later need server-side logic. For this MVP it isn't required —
Supabase already provides the API and auth.

---

## What works now
- Browse procedures; compare up to 3 hospitals; full live trip estimator; six-step quote
  form (saves to the `quotes` table when Supabase is configured); in-page assistant; Google
  sign-in via Supabase; multi-currency with **live** rates from open.er-api.com.

## Before real patients use it
- Replace indicative prices with confirmed hospital package prices; verify accreditations and
  set `verified_on`.
- Refine home-country benchmarks per country (currently a US baseline × country factor).
- Add secure, encrypted storage for uploaded medical documents (Supabase Storage + policies);
  the current upload field is a demo and does not store files.
- Add reviewed legal pages (privacy, terms, medical disclaimer, cookie, data deletion).
- Consider wiring the assistant to a real model/API for free-form answers.

## Tech notes
- All data mutations are protected by Row Level Security (see `schema.sql`): catalog tables are
  public-read; quotes are insert-only for visitors and readable only by their owner; profiles
  and saved estimates are owner-only.
- The `anon` key is safe to expose in the browser — RLS is what protects the data.
