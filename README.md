# Vibe Hunt

Directory for AI-vibed apps and jobs—**Rails 8.1**, **SQLite** (with WAL), **Solid Cache / Queue / Cable** (no Redis), optional **Polar** checkouts for paid placement tiers, and **Kamal** + **Thruster** for deployment.

## Prerequisites

- Ruby 4.0+ (see `.ruby-version`)
- SQLite 3

## Setup

```bash
bin/setup
```

## Environment variables

| Key | Purpose |
| --- | --- |
| `POLAR_CHECKOUT_PRO` | Checkout URL for Tier 2 / Pro (30-day window, one-time) |
| `POLAR_CHECKOUT_PARTNER` | Checkout URL for Tier 3 / Partner (90-day window, one-time) |
| `POLAR_WEBHOOK_SECRET` | `whsec_…` secret from Polar for Standard Webhooks verification (required in production) |

Checkout URLs should include `listing_id` as a query param **or** send the same value inside Polar metadata so the webhook processor can find the record. The app appends `listing_id=<id>` automatically when the URL is present.

## Development flow

```bash
bin/rails db:seed   # optional demo user: founder@vibehunt.dev / password
bin/dev             # runs Rails + Tailwind watch (needed for CSS changes)
```

- Visit `/` for the live feed. In **development**, entries from `data/ux_apps.json` are appended after real listings so you get full-card UI demos even with an empty database. Production uses only real `Listing` rows.
- **Styles:** The layout loads `tailwind.css` from `app/assets/builds/` (via `stylesheet_link_tag "tailwind"`). If the page looks like unstyled HTML, run `bin/rails tailwindcss:build` or use `bin/dev` so `tailwindcss:watch` keeps that file updated.
- **Theme:** Light mode uses a soft paper background with Dracula-style purple/pink/cyan accents; dark mode uses the classic Dracula palette. The header toggle stores your choice in `localStorage` (`vh-theme`); first visit follows `prefers-color-scheme`.
- Sign up at `/registration/new` or log in via `/session/new`.
- Submit at `/listings/new` (3 steps: main info → media → review). **Tier 1 (free)** publishes immediately with no Polar. **Tier 2 / 3** go to checkout → **Simulate payment** (development only) or real Polar webhook.

Background work uses Solid Queue in production. Locally, Active Job defaults to the async adapter; use `bin/jobs` if you want the full supervisor + recurring tasks.

## Tests

```bash
bin/rails test
```

## Deployment

See `config/deploy.yml` (Kamal) and the project execution plan. Production uses separate SQLite files for primary, cache, queue, and cable databases under `storage/`.
