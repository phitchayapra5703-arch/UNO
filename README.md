# UNO REAL

Responsive React + Vite card game with a local practice mode, PWA shell, and Supabase room foundation.

## Run locally
1. Install Node.js 20+.
2. `npm install`
3. `cp .env.example .env` (PowerShell: `Copy-Item .env.example .env`)
4. `npm run dev`

Practice mode works without Supabase. It supports 2–4 seats, 7-card hands, legal-play checks, skip, reverse, draw two, wild, wild four, drawing, and a basic bot.

## Supabase setup
1. Create a Supabase project.
2. In Authentication > Providers, enable **Anonymous Sign-ins**.
3. Copy Project URL and anon/public key into `.env`:
   - `VITE_SUPABASE_URL`
   - `VITE_SUPABASE_ANON_KEY`
4. Run the complete `supabase/schema.sql` in the Supabase SQL Editor. This version is safe to run again.
5. In Supabase > Project Settings > API Keys, copy the Project URL and Publishable key (or legacy anon key).
6. For local development, put them in `.env` as `VITE_SUPABASE_URL` and `VITE_SUPABASE_ANON_KEY`, then restart Vite.
7. For Cloudflare Pages deployment, open Workers & Pages > your Pages project > Settings > Environment variables. Add both variables for **Production** (and Preview if needed), then trigger a new deployment. Vite embeds `VITE_` variables at build time, so adding them without rebuilding will not update the deployed site.
8. In Supabase > Authentication > Providers, confirm Anonymous Sign-Ins is enabled.

Never put a Supabase Secret key or `service_role` key in a `VITE_` variable or browser code.

### Online status — important
The online foundation creates/joins real Supabase rooms, uses anonymous Supabase identities, and subscribes to actual Postgres changes. The SQL intentionally blocks starting/playing until a server-authoritative game engine migration is installed. Room creation and joining are supported by the included SQL. This is fail-closed by design: the UI must not pretend online gameplay is working or trust client-submitted game state. Before public launch, implement the `uno_start_room` and `uno_game_action` RPCs to generate/deal/shuffle cards and validate every move inside PostgreSQL (or a trusted Edge Function), and expose only each player's own hand through a private player-state channel/table. Do not store all hands in a publicly readable room row for production.

## PWA / Android
Deploy the built site over HTTPS. Open it in Chrome on Android and use **Install app** / **Add to Home screen**. Vite serves `public/manifest.webmanifest`, `public/sw.js`, and the icon.

## Project structure
- `src/lib/cards.js` — deck, shuffle, rules, local game state
- `src/lib/online.js` — Supabase auth, rooms, realtime subscriptions
- `src/components/Card.jsx` — card UI
- `src/components/PlayerSeat.jsx` — player seats
- `src/App.jsx` — screens and game orchestration
- `src/styles.css` — responsive premium table/card styling
- `supabase/schema.sql` — room schema and fail-closed RPC foundation

## Production checklist
- Implement server-authoritative online engine and per-player private hand delivery.
- Add UNO call/penalty rules and full ruleset tests.
- Add rate limits, room expiry/cleanup, reconnection and presence.
- Add accessibility, sound settings, and end-to-end tests.
- Use licensed/original artwork and fonts; verify game-name/trademark permissions before commercial distribution.
