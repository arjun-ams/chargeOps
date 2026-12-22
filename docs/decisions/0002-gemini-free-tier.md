# 0002: Gemini free tier for the AI

## Problem
The Ask bar (Morbis), "Explain this" and the morning briefing need a language model. No
provider was chosen.

## Choice
Google Gemini on its free tier, through the RubyLLM gem. The model is `gemini-4-hydrogen`, chosen by Arjun (first try: `gemini-3.8-flash`, often busy),
with `gemini-3.6-flash` as the spare. The
model name is a setting, so it can change without code. The key is read from `GEMINI_API_KEY`
in `.env`, which is never committed.

## Why
Arjun asked for Gemini and a free model.

## What we rejected
A paid model: the project is a portfolio build and nothing needs it.

## What it costs
- Google may use free-tier prompts and answers to improve its products. All our data is
  simulated, and the tools send no names, emails or phone numbers.
- Free limits are small and can change; the app needs a clear "AI is unavailable" message.
- To check when the Ask bar is built: that RubyLLM knows the model and it can call tools.

Source: https://ai.google.dev/gemini-api/docs/pricing, read 22 Dec 2026. `gemini-4-hydrogen` also has a free tier there (read the same day).
