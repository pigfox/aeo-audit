#!/usr/bin/env bash
# aeo-check.sh <url> : quick AEO checks on a homepage. Needs curl, grep, awk, sed.
set -u
url="${1:-}"
[ -z "$url" ] && { echo "usage: aeo-check.sh https://example.com" >&2; exit 2; }
case "$url" in http://*|https://*) ;; *) url="https://$url";; esac
base="$(printf '%s' "$url" | sed -E 's#^(https?://[^/]+).*#\1#')"
html="$(curl -sL --max-time 20 -A 'aeo-audit/1.0' "$url")" || { echo "FAIL fetch $url"; exit 1; }
[ -z "$html" ] && { echo "FAIL empty response from $url"; exit 1; }
flat="$(printf '%s' "$html" | tr '\n' ' ')"
res() { printf '%-5s %-18s %s\n' "$1" "$2" "$3"; }

title="$(printf '%s' "$flat" | sed -nE 's#.*<title[^>]*>([^<]*)</title>.*#\1#Ip')"
n=${#title}
if [ "$n" -ge 30 ] && [ "$n" -le 60 ]; then res PASS title "$n chars: $title"
else res FAIL title "$n chars (want 30-60): $title"; fi

if printf '%s' "$flat" | grep -qiE '<meta[^>]+name=.description.[^>]*content="[^"]{50,}'; then res PASS meta-description present
else res WARN meta-description "missing or under 50 chars"; fi

if printf '%s' "$flat" | grep -qiE '<link[^>]+rel=.canonical'; then res PASS canonical present
else res WARN canonical missing; fi

if ! printf '%s' "$flat" | grep -qi 'application/ld+json'; then
  res FAIL json-ld "none found"
else
  res PASS json-ld found
  for t in Organization WebSite; do
    if printf '%s' "$flat" | grep -qE "\"@type\"[[:space:]]*:[[:space:]]*(\[[^]]*)?\"$t\""; then res PASS "type:$t" present
    else res FAIL "type:$t" absent; fi
  done
  if printf '%s' "$flat" | grep -qE '"@type"[[:space:]]*:[[:space:]]*(\[[^]]*)?"FAQPage"'; then res PASS "type:FAQPage" present
  else res WARN "type:FAQPage" "absent (optional)"; fi
  if printf '%s' "$flat" | grep -qE '"@type"[[:space:]]*:[[:space:]]*(\[[^]]*)?"(SoftwareApplication|WebApplication|Service|Product|LocalBusiness|Article)"'; then res PASS "type:specific" "present"
  else res WARN "type:specific" "no Service/Product/App/LocalBusiness/Article type"; fi
fi

robots="$(curl -sL --max-time 15 "$base/robots.txt")"
if [ -z "$robots" ] || printf '%s' "$robots" | grep -qi '<html'; then
  res WARN robots.txt missing
else
  # a group blocks a bot if its user-agent list includes the bot and it has "Disallow: /"
  blocks() { # $1 = agent name to match (lowercase)
    printf '%s\n' "$robots" | tr -d '\r' | awk -v b="$1" '
      { l=tolower($0) }
      l ~ /^[ \t]*user-agent:/ { if (prev!="ua") { match_g=0 } v=$0; sub(/^[^:]*:[ \t]*/,"",v); if (tolower(v)==b) match_g=1; prev="ua"; next }
      l ~ /^[ \t]*disallow:[ \t]*\/[ \t]*(#.*)?$/ { if (match_g) f=1 }
      { prev="x" }
      END{ exit !f }'
  }
  for bot in GPTBot ClaudeBot PerplexityBot Google-Extended CCBot Applebot-Extended; do
    if blocks "$(printf '%s' "$bot" | tr 'A-Z' 'a-z')"; then res FAIL "bot:$bot" "Disallow: / for this agent"
    else res PASS "bot:$bot" "not blocked by its own rule"; fi
  done
  if blocks '*'; then res FAIL "robots:*" "Disallow: / for all agents"; else res PASS "robots:*" "site not fully blocked"; fi
fi

code="$(curl -s -o /dev/null -w '%{http_code}' --max-time 15 "$base/llms.txt")"
if [ "$code" = 200 ]; then res PASS llms.txt present; else res WARN llms.txt "absent (optional, http $code)"; fi
code="$(curl -s -o /dev/null -w '%{http_code}' --max-time 15 "$base/sitemap.xml")"
if [ "$code" = 200 ]; then res PASS sitemap.xml present; else res WARN sitemap.xml "http $code"; fi
