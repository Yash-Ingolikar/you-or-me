# Release checklist

What to check before a build goes to people outside the project.

## Never in this repository or in a build
- Cloudflare or TURN keys. They live only on Cloudflare: `npx wrangler secret put NAME` in `server/`.
- The live lobby address. It goes only in `server.txt`, next to the exe.
- `.env` files, sign-in files, personal details.

Scan the whole history first: `gitleaks git --log-opts="--all" --redact .` (last run 2026-12-22: 73 commits, nothing found).

## The lobby (`server/`)
1. `npm ci`, `npm audit`, `npm test`.
2. `npx wrangler deploy`.
3. Host and join once with the build that will be released.

It keeps no player data and only passes the messages two PCs need to find each other. Limits per
internet address: 10 new rooms and 20 code tries a minute. Rooms close after an hour. On Cloudflare's free plan a flood
can use up the day's 100,000 requests; the lobby then stops until 00:00 UTC and there is no bill.

If a TURN relay is added, the lobby must make short-lived passwords (an hour or two) with the key and
send those to the game. The key itself never goes in the game.

## The public build
- F3 dev mode ships, but asks for a password first. The password is never written in this repository, and the host refuses `dev_` commands from the partner.
- Export the public version: no test command-line options, no `tests/`, no benchmark files.
- Ship `docs/release/THIRD-PARTY-NOTICES.txt` next to the exe (the licences ask for it).
- Put the SHA-256 of the zip on the download page, so a changed copy can be spotted.

## What cannot be protected
Anything in a build can be unpacked by someone determined: scripts, models, music, films, `server.txt`.
Encrypting the game file only slows that down, because the key has to ship inside the exe. So no secret ever goes in a build.
In online play the two PCs talk directly, so each player's PC can see the other's internet address.
