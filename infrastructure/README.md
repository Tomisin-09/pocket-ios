# Infrastructure

| Folder | What it is | State |
|---|---|---|
| [`support/`](support/README.md) | The server behind the app's Contact Support form (ADR 0350) | Built, on AWS |
| *none yet* | The Claude API proxy (ADRs 0002 and 0187) | Parked (ADR 0211), nothing built |

## Rules for anything in here

- **This repo is public, and the AWS account also holds Docket's customer data.** No account number,
  personal address or key goes in git. Nothing on GitHub can reach AWS: changes go live by hand, from a
  signed-in Mac.
- **Share the account with Docket and nothing else** (ADR 0187 D18). Each service has its own Terraform
  state, role and logs.
- **State** lives in the account's existing Terraform bucket, one key for each service, under `redmoon/`.
  Terraform locks it with a file in the bucket, so there's no lock table to make.
- **`api.redmoonpracticestudio.co.uk` belongs to Red Moon's server**, and its DNS zone is in `support/`. The
  app has that address built in, so nothing may move it or delete the zone.

## The Claude proxy (parked)

What follows was planned for a **thin proxy for the Claude API**, used by the practice planner (Phase 4).
It's kept for when the proxy comes back. The API key lives there, never in the app. See
`docs/decisions/0002-ai-proxy-backend.md`, and ADR 0187, which corrects it.

- **Production** is one Lambda. It would be Terraform in a folder of its own beside `support/`, which is the
  layout to copy.
- **Development** runs on your own machine or off AWS, so it's quick to change without production's lockdown.
- **The app picks the address by build configuration** (`Configuration/Pocket-{Debug,Release}.xcconfig`):
  Debug uses `http://localhost:8787`, and Release is empty on purpose, so a shipped build can't call it.
- **Callers prove themselves with App Attest,** and each subscriber's quota rides an opaque token minted at
  purchase (ADR 0187 D3). There is no Sign in with Apple and no account, so Apple's account-deletion rule
  never applies.
- **The API key never reaches the client.**
