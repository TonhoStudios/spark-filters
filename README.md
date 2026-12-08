# Spark Filters

[Português](README.pt-BR.md)

The rules [Spark Browser](https://github.com/BadTonho/SparkBrowser)'s shield uses to block ads, signed and
published here so they can be fixed without a new Spark release. When YouTube renames an ad field or
a class, the fix is an edit to [`rules/shield.json`](rules/shield.json).

## How it works

1. You edit a file in `rules/` and push to `main` (or merge a pull request).
2. The [workflow](.github/workflows/publish.yml) checks the rules, signs them with this repository's
   Ed25519 key and commits the result to `published/` (for example [`published/shield.json`](published/shield.json)).
3. Spark downloads the published file every few hours, checks the signature with the public key
   built into it and starts using the rules. The Rust checks apply at once and pages opened afterwards
   get the new page rules.

Spark carries a copy of the rules that were current when it was built, so the shield works without
this repository.

## Rules

The rules are **data, not code**: the scripts that use them stay in Spark. The worst a wrong rule can
do is hide too much or too little on a page.

`rules/shield.json`:

| Field | What Spark does with it |
|-------|-------------------------|
| `min_spark` | The oldest Spark version that understands this file. Older versions keep the rules they have. |
| `blocked_domains` | Requests to these hosts and their subdomains are blocked, by Spark and inside pages. |
| `hide_selectors` | Elements hidden on every site (generic ad boxes). |
| `youtube.player_ad_keys` | Fields removed from YouTube's player data, so the player has no ads to play. |
| `youtube.hide_selectors` | Ad boxes hidden on YouTube. |
| `youtube.skip_selectors` | Skip buttons that "Auto skip ads" presses. |
| `youtube.ad_player_classes` | Classes of the player while it shows an ad. |
| `youtube.ad_markers` | Elements that show an ad is playing, for ads that have no skip button. |

Checks, made here by [`scripts/check-rules.sh`](scripts/check-rules.sh) and again by Spark, which
refuses the whole file when one fails:

- Domains are lowercase host names with at least one dot (`example.com`, never `com`).
- Selectors are 1 to 200 characters and contain none of `{ } ; @ < >`, a backslash, `/*` or `*/`.
  Each one becomes its own CSS rule, so one selector a browser does not understand does not affect
  the others.
- Keys and classes are plain names (letters, digits, `_` and `-`).

Check a file locally (needs `jq`): `scripts/check-rules.sh rules/shield.json`.

## Published files

```json
{
  "payload": "{\"schema\":1,\"kind\":\"shield\",\"serial\":3,\"published\":\"...\",\"rules\":{...}}",
  "signature": "<base64 Ed25519 signature of the payload bytes>"
}
```

The payload is kept as a string so its bytes are exactly the ones signed. `serial` grows by one with
every change; Spark never accepts a lower serial than one it has seen, so an older file cannot be
replayed. Check a published file (needs `jq` and OpenSSL 3): `scripts/verify.sh published/shield.json`.

## The signing key

- The private key is the secret `FILTERS_SIGNING_KEY` (Ed25519, PEM) of the `signing` environment, which only workflows running from `main` can use. A copy is kept
  offline by the maintainer; it is never committed. It is **not** the key of
  [spark-tools](https://github.com/TonhoStudios/spark-tools): rules can never authorize a program.
- The public key is [`keys/signing-key.pub.pem`](keys/signing-key.pub.pem) and is built into Spark.
  The signing script refuses a secret that does not match it.
- To replace the key, add the new public key to Spark first (Spark accepts a list), release Spark,
  and only then change the secret and this file.

## License

[Apache License 2.0](LICENSE). Rules taken from other lists must keep those lists' licenses and be
noted here.
