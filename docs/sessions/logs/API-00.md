# API-00: Sign in to the Claude API (2026-12-14)

Result: done.

Changed:
- `docs/sessions/steps/API-00-claude-api-sign-in.md`: result line added under Notes. No code changed, so no work commit (last work commit stays a598e9b).

Verified:
- `ant auth status`: active profile `default`, user_oauth, logged in to Flynn's Individual Org, workspace "Mergevale" (wrkspc_015q45aHdMoSzy6PR3xvjPQF). No `ANTHROPIC_API_KEY` set.
- `ant models list`: returned the model list (claude-fable-5-2 and others).
- One tiny test call: `ant messages create --model claude-haiku-5-5 --max-tokens 16 --message '{role: user, content: "Say hi"}'`. It answered (msg_011Ci14gAXDBVh2kZAcXQG61; 12 input and 14 output tokens, a fraction of a cent). This also shows credits are in place.

Not verified:
- Credit balance and remaining amount: the call succeeded, but I did not read the Console Billing page.
- Whether the OAuth token refreshes by itself: `ant auth status` shows it expires 2026-12-14 08:08 -05:00 (about 7.5 hours after the check). I did not test a call after expiry.

Problems and plan fixes:
- None. The step's own procedure (coach Flynn for sign-in) was already done on 2026-12-14; this session only checked it and ran the test call, which Flynn approved for unattended running in the 7e05894 state commit.

Follow-ups:
- Check `ant auth status` before API-01 or any batch. If the token has expired and `ant` cannot renew it, Flynn runs `ant auth login` again in Terminal (one step, his browser).
- API-01 (batch helper) is next in the Claude API line, after the story steps.
