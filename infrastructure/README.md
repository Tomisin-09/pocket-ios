# Infrastructure

> **Start here (2026-12-08):** the first backend to be built is **practice summaries** (ADR 0349),
> with the in-app **support form** moving onto it (ADR 0350), not the proxy below. See
> [`practice-summaries/README.md`](practice-summaries/README.md), the brief for the cloud engineer.
> Nothing is built yet. The rest of this file describes the Claude API
> proxy, which is parked (ADR 0211). It is kept for when the proxy comes back.

Pocket's first planned backend component was a **thin proxy for the Claude API** used by the
practice planner (Phase 4). The API key lives here, never in the app. See
`docs/decisions/0002-ai-proxy-backend.md`.

## Footprint (deliberately tiny)

V1 does **not** stand up the parked AWS collaboration layer (DynamoDB/S3 for
shared setlists). Prod is one Lambda behind API Gateway, plus optionally a
static privacy-policy page (S3 + CloudFront).

```
infrastructure/
  prod/        Terraform for the AWS prod proxy (Lambda + API Gateway)  [Phase 4]
  README.md
```

## Environments

| Env | Where | How the app reaches it |
|---|---|---|
| Local dev | A local server, or a non-AWS host (Cloudflare Worker / Vercel) | Debug build → `POCKET_API_BASE_URL = http://localhost:8787` |
| Prod | AWS (Lambda + API Gateway), Terraform-managed | Release build → prod base URL |

Running the proxy locally / off-AWS for dev is intentional: it keeps the
interface accessible and fast to iterate, without prod's lockdown. The app
selects the base URL by build configuration (`project.yml`), so no code change
is needed to switch environments.

## State & safety (Docket lessons)

- Keep Terraform state in a single remote backend (S3 + DynamoDB lock) once prod
  lands.
- Apply one change at a time — concurrent applies race the state lock.
- ~~The proxy authenticates callers with the Sign-in-with-Apple identity token and
  rate-limits per user~~ — **superseded by ADR 0187 D3.** There is no Sign in with
  Apple and no account: abuse resistance is **App Attest**, and the per-subscriber
  quota rides an **opaque token minted at purchase**. The app stays account-free
  (ADR 0113), so Apple's account-deletion obligation never attaches. It never
  returns the API key to the client, which is the half that stands unchanged.

> Terraform is added in Phase 4. This directory is a placeholder until then —
> **still true as of 2026-09-10**: ADR 0187 S2 (a dev proxy on `localhost:8787`)
> has not started, and nothing here has been built. The two corrections above were
> made from the app side, because this is the first file S2 opens.