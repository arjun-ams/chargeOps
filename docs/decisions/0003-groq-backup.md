# 0003: Groq as the backup AI

## Problem
Gemini's free plan allows 20 requests a day (seen 22 Dec 2026) and is often busy.

## Choice
When Gemini fails, ask Groq `openai/gpt-oss-120b` on its free plan, through RubyLLM's OpenAI
address. After a failure, go straight to Groq for 10 minutes.

## Why
Arjun asked for Groq as the backup, free models only.

## What we rejected
Paid billing; pacing calls to 5 a minute (it cannot get past a daily limit).

## What it costs
- Prompts and tool results also go to Groq. All data is simulated.
- Groq has its own limits; 8,000 tokens a minute is likely the tight one.
