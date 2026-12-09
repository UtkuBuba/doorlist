# Doorlist demo video (target 2:45, max 3:00)

Record on Onyx with the deployed realm, Adena in a desktop browser for the
host, and a phone (or a second browser profile with its own Adena account) for
the guest. Screen at 1440×900 or larger, browser zoom 125% so text is
readable. Narration in English, calm, one idea per shot. Captions in
*italics* are optional on-screen text.

## 0:00–0:15 · Hook
**Screen:** the door screen full screen, QR code changing as the progress bar
runs out.
**Say:** "This QR code changes every thirty seconds. Scan it at the door and you're
checked in on gno.land. Photograph it for a friend at home, and it's dead
before they can use it. This is Doorlist."

## 0:15–0:35 · The problem
**Screen:** Doorlist home page in gnoweb (`/r/g1gly3c9dw3wsua4lh23eyth0xdtfpstzdmfk949/doorlist`).
**Say:** "Meetups on gno.land run on spreadsheets and sign-up forms, and
'proof of attendance' usually means 'clicked a link'. Doorlist puts the whole
event in one realm: tickets, waitlist, payment, the door, and a badge that
other realms can trust."

## 0:35–1:05 · Host creates an event
**Screen:** `:host` page → click *Create it* → gnoweb Actions form prefilled
→ fill title "Gnomes & Ale", venue, start, capacity 3, price 1 GNOT → Adena
signs → event page.
**Say:** "Hosting is one transaction from gnoweb. The event page shows date,
venue, seats and price. Everything you see is rendered by the realm itself;
there is no backend."
**Screen:** add one speaker from the page; open `:event/1/poster`.
**Say:** "The poster's QR code is generated on chain, by a QR encoder written
in pure Gno. Same output as libqrencode, byte for byte."

## 1:05–1:30 · Guest gets a ticket
**Screen:** phone/guest browser: scan poster → event page → *Get a ticket
(1 GNOT)* → Adena confirm → seats go 0 → 1.
**Say:** "A guest scans the poster and takes a ticket. The GNOT stays in the
realm, not with the host, until the guest actually walks in. Give the ticket
back before the start and you get it all back; the first person on the
waitlist takes your seat."
*(optional: show a second guest landing on the waitlist when capacity is full)*

## 1:30–2:10 · The door
**Screen:** host opens *door screen* from the event page → *Make door key* →
*Open the transaction in gnoweb* → Adena signs `OpenDoor` → status turns
green → *Show the door screen*.
**Say:** "On the day, the host opens the door screen. It makes a secret seed
that never leaves this laptop and puts only a fingerprint on chain: the end of
a SHA-256 hash chain. Every thirty seconds the screen reveals the previous
link of the chain."
**Screen:** guest scans the screen → gnoweb opens `CheckIn` with the code
filled in → confirm → counter on the screen goes to 1 / 1.
**Say:** "Scanning opens the check-in transaction with the code already
filled in. The realm hashes the code forward to the last one it accepted;
if it matches, you're in. Nobody can compute the next code, and an old one
goes stale within a minute."
*(optional, 5 s: try the previous minute's code from a screenshot → "wrong or
expired door code")*

## 2:10–2:35 · Badge and composability
**Screen:** guest's page `:u/<addr>` with the gnome-hat badge → `r/regulars`
→ sign the wall → note appears; then a stranger's attempt fails.
**Say:** "Every guest who walks in gets a badge. Any realm can read it with
one call. Anyone can host an event, so this wall counts only events by hosts
it trusts — and a stranger who admits their friend at their own party gets
nowhere."

## 2:35–2:50 · Money and wrap-up
**Screen:** event page, Door section; README in GitHub, scrolled to the
repository table.
**Say:** "Ticket money stays in the realm until the event is over, so a host
can't admit a friend early and run with it. Guests get full refunds until
the start, and everything back if the event is cancelled. Doorlist is three reusable pieces: a QR encoder, a
rotating door code, and the event realm — all open source, tested, and live
on Onyx."

## Checklist before recording
- Event start about 1 hour ahead, so tickets are still on sale and the door
  can open (doors open up to 3 hours early).
- Guest account funded from the faucet; host account is the event owner.
- Clear `localStorage` on the door screen if you reuse the browser.
- Close notifications; hide bookmarks bar.
