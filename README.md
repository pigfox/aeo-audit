# aeo-audit

A free Claude Code skill that audits a website for AI answer engine readiness (AEO): title length, meta description, canonical, Schema.org JSON-LD (Organization, WebSite, a specific type, FAQPage), robots.txt rules for AI crawlers (GPTBot, ClaudeBot, PerplexityBot, Google-Extended, CCBot, Applebot-Extended), llms.txt and sitemap. The mechanical checks are one bash script (curl, grep, awk, sed only); Claude judges the rest (entity facts, FAQ structure, answerability) and writes the fixes.

## Install

    git clone https://github.com/pigfox/aeo-audit ~/.claude/skills/aeo-audit

Per project: copy the folder to `.claude/skills/aeo-audit/`. Restart Claude Code.

## Use

In Claude Code: `aeo-audit https://yoursite.com`. Or run the script alone:

    bash ~/.claude/skills/aeo-audit/scripts/aeo-check.sh https://yoursite.com

Output is one line per check: PASS, WARN or FAIL, the check name, and the value seen. Exit code is 1 only if the page cannot be fetched.

## Tests

    bash tests/run-tests.sh

Serves a good and a bad fixture site on 127.0.0.1 (needs python3) and checks 7 results, including that `Disallow: /` under `User-agent: GPTBot` is a FAIL and that a missing llms.txt is only a WARN. All 7 pass.

## Honest limits

llms.txt is a proposal, not read by every engine, so it is never a FAIL. Nobody can guarantee an AI engine will cite a site. The skill never invents ratings, reviews or prices in suggested markup.

For a fuller SEO and AEO score of business sites, see https://triremes.com.

MIT licensed. Made by Pigfox - https://triremes.com
