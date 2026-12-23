# The support server

The app's **Contact Support** form posts a message here, and it's emailed to
support@decooperations.co.uk. Nothing is stored. Why it's built this way is ADR 0350.

    app → API Gateway (rate limit) → Lambda (`handler.py`) → Amazon SES → support@decooperations.co.uk

- **Address:** `POST https://api.redmoonpracticestudio.co.uk/v1/support`
- **Where:** London (`eu-west-2`), in the AWS account Docket also uses
- **Names:** everything in AWS is called `red-moon-support…`
- **What it takes and answers:** ADR 0350 D4, and `test_handler.py`

There is one copy and it's live: every Red Moon build from 1.7 on posts to it.

## What would break it

- **Letting `redmoonpracticestudio.co.uk` lapse,** or removing the four `api` NS records at IONOS.
- **Deleting the DNS zone.** A new one gets different name servers, so the records at IONOS would point at
  nothing. Terraform refuses to delete it (`prevent_destroy`).
- **Deleting the support inbox's identity in SES.** The account is in SES's sandbox on purpose, and can only
  email an address that has confirmed.
- **Cleaning up the AWS account** as if everything in it were Docket's.
- **Renaming a field on one side.** The app's tests and these share
  `PocketTests/Fixtures/support-message.json`, so both would fail.
- **Python 3.14's end of support on AWS, 30 June 2029.** Move `runtime` in `main.tf`, and the version in
  `.github/workflows/support-server.yml`, before then.

The certificate renews itself.

## When a message doesn't get through

The player keeps their message and is shown the support address, and an alarm emails the address in
`terraform.tfvars`. The log has one line for each request, and nothing about the player:

```sh
aws logs tail /aws/lambda/red-moon-support --since 1d --format short
```

| `reason` | What happened |
|---|---|
| `sent` | It's in the inbox |
| `sent without a Reply-To` | SES wouldn't take the player's address as a reply address. It's in the email's text: copy it from there |
| `bad address`, `no message`, `message too long`, `too big`, `not a message` | Refused, and the form said why |
| `not sent: …` | SES said no. The rest is its error's name: `MessageRejected` means an address isn't confirmed, and anything about limits means the 200 a day or one a second |

A request over the rate limit never reaches the function, so it isn't in the log.

**If someone floods it,** this turns it off, and the app tells players to email instead:

```sh
aws lambda put-function-concurrency --function-name red-moon-support --reserved-concurrent-executions 0
aws lambda delete-function-concurrency --function-name red-moon-support   # and on again
```

The lasting answer to a flood is App Attest (ADR 0350 D3).

## Changing it

Merge first, then apply from an up-to-date `main`, so what's live is always what's on `main`.

```sh
python3 -m unittest discover infrastructure/support    # no AWS, no installs

aws sso login --profile <profile>                      # lasts eight hours
export AWS_PROFILE=<profile>
cd infrastructure/support
mkdir -p .build
terraform init -backend-config=backend.hcl             # once in each checkout
terraform plan -out=.build/support.tfplan              # read this before going on
terraform apply .build/support.tfplan
```

Terraform 1.10 or newer. On Tomisin's Mac that's `mise exec terraform@1.10.5 -- terraform`.

**After changing a provider's version,** record its checksums for GitHub's Linux machines as well as the Mac's,
or the `Support server` check fails with *missing or corrupted provider plugins*:

```sh
terraform providers lock -platform=darwin_arm64 -platform=linux_amd64
```

**Then check it from outside.** The first sends a real email to the support inbox. The second is refused with
a reason and sends nothing:

```sh
url=https://api.redmoonpracticestudio.co.uk/v1/support
curl -i $url -H 'content-type: application/json' -d @../../PocketTests/Fixtures/support-message.json   # 204
curl -i $url -H 'content-type: application/json' -d '{"message":"Hi","replyAddress":"me@gmail"}'       # 422
```

**To undo a change,** revert it and apply again. Nothing is stored, so there's nothing to migrate back.

## Two files git doesn't hold

This repo is public, so these stay on the Mac, in this folder. Both are ignored by git.

- **`backend.hcl`** says which bucket holds Terraform's state. The name has the AWS account number in it;
  `aws s3 ls | grep terraform-state` prints it.

  ```hcl
  bucket = "…"
  ```

- **`terraform.tfvars`** says who the alarm emails.

  ```hcl
  alarm_address = "…"
  ```

## Building it again from nothing

Only for a new AWS account, or if the state is lost. IONOS has to point at the DNS zone before the
certificate can be issued, so it takes two applies:

1. `terraform apply -target=aws_route53_zone.api -target=aws_sesv2_email_identity.inbox -target=aws_sns_topic_subscription.alarm`
2. At IONOS, add what `terraform output name_servers` prints: four records, type NS, hostname `api`.
3. Click the two links Amazon emails, to the support inbox (within 24 hours) and to the alarm's address.
4. When `dig +noall +answer +authority NS api.redmoonpracticestudio.co.uk @ns1024.ui-dns.org` shows the four
   name servers, run `terraform apply`. The certificate can take several minutes.
5. `aws sesv2 get-email-identity --email-identity api.redmoonpracticestudio.co.uk --query VerificationStatus`
   should say `SUCCESS` before the first message will send.
