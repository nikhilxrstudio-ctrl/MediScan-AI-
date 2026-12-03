# MediVault AI — Cloudflare Worker Gemini Proxy

Deploy this tiny Cloudflare Worker so your `GEMINI_API_KEY` stays strictly on the server (in `.dev.vars` locally and **Cloudflare Encrypted Secrets** in production). The mobile `.apk` contains **zero API keys**, so Google Secret Scanning will never revoke your key and users can scan without entering anything.

---

## Option A: Fastest Setup in Cloudflare Dashboard (No CLI Required)

1. Generate a fresh Gemini API key in **Google AI Studio** / **Google Cloud Console** (do **not** put it in Flutter code or GitHub).
2. Log in to [Cloudflare Dashboard](https://dash.cloudflare.com/) (free account) -> **Workers & Pages** -> **Create** -> **Create Worker**.
3. Name it `medivault-ai-proxy` and click **Deploy**.
4. Click **Edit code**, paste the contents of [`src/index.js`](src/index.js), and click **Deploy**.
5. Open your Worker's **Settings** -> **Variables and Secrets** -> **Add**:
   - **Type:** `Secret` (encrypted)
   - **Variable name:** `GEMINI_API_KEY` -> `<your-gemini-api-key>`
   - **Variable name:** `STRIPE_SECRET_KEY` -> `<your-stripe-secret-key>`
   - Click **Save / Deploy**.
6. Copy your Worker URL (e.g. `https://medivault-ai-proxy.<your-subdomain>.workers.dev`) and test `<url>/health` in a browser (`"configured": true`, `"stripe_configured": true`).

---

## Option B: Deploy via CLI (`wrangler`)

```bash
cd backend/cloudflare-worker
npm install

# 1. Local test with .dev.vars (already gitignored)
cp .dev.vars.example .dev.vars
# edit .dev.vars with your new GEMINI_API_KEY
npm run dev

# 2. Deploy to Cloudflare & upload encrypted secret
npx wrangler login
npm run deploy
npx wrangler secret put GEMINI_API_KEY
```

---

## Connect to MediVault AI Flutter App

Build or run the Flutter app with `--dart-define=AI_PROXY_URL=https://medivault-ai-proxy.<your-subdomain>.workers.dev` (and omit or empty `GEMINI_API_KEY`):

```bash
fvm flutter build apk --release --split-per-abi --obfuscate \
  --split-debug-info=build/debug_symbols \
  --dart-define=GEMINI_API_KEY= \
  --dart-define=AI_PROXY_URL=https://medivault-ai-proxy.<your-subdomain>.workers.dev
```
