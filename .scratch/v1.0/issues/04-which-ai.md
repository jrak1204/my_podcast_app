# Which AI finds the ads

Type: grilling
Status: resolved

## Question

Groq turns the audio into text. What finds the ads in that text?

## Options

1. **Claude Haiku**, with its own Claude API key.
2. **A model hosted by Groq**, so one account is enough.

## Answer

Option 2 (John, 2026-12-27): they would "prefer not to have to pay for more Claude subscriptions for this".

Tested the same day: `openai/gpt-oss-120b` is as good as Haiku on the test episodes. The smaller `gpt-oss-20b` mostly missed 2 of 20 breaks.
