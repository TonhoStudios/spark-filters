#!/usr/bin/env bash
# Checks a rules file before it is signed. Spark makes the same checks and refuses the whole file
# when one fails, so a rule that passes here is one Spark will use.
#
#   scripts/check-rules.sh rules/shield.json
set -euo pipefail

RULES="$1"
jq -e '
  def strings($max): type == "array" and length <= $max and all(.[]; type == "string");
  def names: strings(100) and all(.[]; test("^[A-Za-z_][A-Za-z0-9_-]{0,63}$"));
  # One rule per selector is written to a style sheet, so nothing may end the rule or open another.
  def selectors: strings(500) and all(.[]; length > 0 and length <= 200
    and (test("[{};@<>]") | not) and (explode | any(. == 92) | not)
    and (contains("/*") | not) and (contains("*/") | not));
  (.min_spark | type == "string" and test("^[0-9]+[.][0-9]+[.][0-9]+$"))
  and (.blocked_domains | strings(2000)
    and all(.[]; test("^[a-z0-9]([a-z0-9-]*[a-z0-9])?([.][a-z0-9]([a-z0-9-]*[a-z0-9])?)+$") and length <= 253))
  and (.hide_selectors | selectors)
  and (.youtube | type == "object")
  and (.youtube.player_ad_keys | names)
  and (.youtube.hide_selectors | selectors)
  and (.youtube.skip_selectors | selectors)
  and (.youtube.ad_player_classes | names)
  and (.youtube.ad_markers | selectors)
' "$RULES" > /dev/null || { echo "$RULES does not pass the checks (README.md, \"Rules\")" >&2; exit 1; }
echo "$RULES passes the checks"
