# DoraHacks BUIDL texts (copy and paste)

Deployed on Onyx (`onyx-1`) on 9 December 2026; v3 (tickets on sale until the end of an event) on 13 December.

## Name
Doorlist

## Tagline (one line)
Events on gno.land with a door that knows who came: GRC721 tickets, a rotating QR check-in, and feedback only people who were in the room can give.

## Short description
Doorlist runs meetups end to end in one realm. Hosts create an event from gnoweb with a programme over days and tracks, and anyone can propose a talk. Guests take free or paid tickets: every ticket is a GRC721 token, the money stays in the realm until the event is over, tickets stay on sale until the end so latecomers can buy at the door, a waitlist fills freed seats before the start, and tickets change hands only on a resale desk capped at face value plus the event's markup. At the venue a door screen shows a QR code that changes every 30 seconds; scanning it opens a gnoweb transaction link that checks the guest in. The codes come from a SHA-256 hash chain whose end is the only thing on chain, so an admission means the guest was seen at the door. That is what makes the last part possible: **only guests checked in at the door can rate the sessions and vote in the host's polls, one voice each.** Attendance is readable by any realm; the QR codes on gnoweb pages are drawn on chain by a QR encoder written in pure Gno.

## Links
- Live realm (Onyx): https://onyx.testnets.gno.land/r/g1gly3c9dw3wsua4lh23eyth0xdtfpstzdmfk949/doorlist/v3
- Try it now: Judges' table https://onyx.testnets.gno.land/r/g1gly3c9dw3wsua4lh23eyth0xdtfpstzdmfk949/doorlist/v3:event/1 and its demo door https://utkububa.github.io/doorlist/door.html?realm=gno.land%2Fr%2Fg1gly3c9dw3wsua4lh23eyth0xdtfpstzdmfk949%2Fdoorlist%2Fv3&event=1&web=https%3A%2F%2Fonyx.testnets.gno.land&chain=onyx-1&title=Judges%27+table&seed=ce28450fcc2b66b393794ed19db44ecf&opens=1797202800&slot=300&slots=23772 (free, open until 2027-03-06)
- Live evidence: a paid rehearsal run end to end on Onyx by two disclosed demo accounts, every step a real transaction with its block and deposit listed in the README: https://onyx.testnets.gno.land/r/g1gly3c9dw3wsua4lh23eyth0xdtfpstzdmfk949/doorlist/v3:event/2
- Packages: /p/…/qrcode, /p/…/doorcode/v2, /p/…/agenda, /p/…/feedback; second realm reading attendance: /r/…/regulars/v3
- Door screen: https://utkububa.github.io/doorlist/door.html
- Repository: https://github.com/UtkuBuba/doorlist
- Demo video: https://youtu.be/iC7OMAEAFy8 (English captions; recorded on v1, whose flows v3 keeps)
- Deploy transactions: v3 realm `DQMKsOt2rUAqvZyNpVxGtIqlevcPD5Gj9qjgRF7rqqI=` (block 1823646) and regulars/v3 `qGOWXoj3G4j21I5DCo6kO3RtpvfphlViN9B62aa4wPA=` (1823649); v2 realm `vDhVNqtYN582N1BlPxVTLPvocEoYJcrGK+46Q/9DfG0=` (block 1729721); packages doorcode/v2 `n/fP7+NfbNE66QtACT91kkZrokrQZ7G9zjwo/jZErlc=` (1729707), agenda `r+NAYxyrxXJY4wm66ZtTMzV+P03/3AoAcEBnuZ4g3PY=` (1729712), feedback `9yzC1h10FuSKcu6kVpejnpFcytT2YI4DwhKseTCOAYM=` (1729716), regulars/v2 `3KF4JTjOdgZpwRT4fgXGbaIiMQ2WXlgcy8fDj5ske94=` (1729725); v1 in blocks 1727153–1727159

## What it does (longer, for the "details" field)

**For guests** (no terminal: gnoweb + Adena): open the event page, take a ticket, scan the door screen at the venue, confirm. The ticket page shows it stamped ADMITTED and a badge appears on your page. Afterwards, rate the talks and vote in the polls; only door-checked guests can. Latecomers can buy a ticket at the door until the end. Plans changed? Give the ticket back for a full refund before the start, or list it on the resale desk.

**For hosts**: create the event with seats, price, tickets per address, a resale markup cap and a no-show fee; build the programme (days, tracks, sessions) and accept or decline talk proposals; print the poster (its QR is rendered on chain); open the door screen on a laptop at the entrance (green flash, chime and vibration on each admission, works offline); admit anyone without a phone by hand (they confirm it later); ask polls; download the calendar (.ics) and the guest list (.csv); withdraw what the event earned after it ends.

**For builders**: four reusable packages and a read API.
- `p/qrcode`: QR Code encoder and SVG renderer in pure Gno, byte for byte like libqrencode.
- `p/doorcode/v2`: rotating presence codes from a hash chain.
- `p/agenda`: programme with tracks and talk proposals.
- `p/feedback`: ratings and one-vote polls, eligibility left to the caller.
- `r/doorlist/v3` read API: `HasAttended`, `DoorVerified`, `AttendedHostedBy`, `Token()` (read-only GRC721), `SessionRating`, `PollResult`, `EventICS`, `GuestsCSV`. `r/regulars/v3` is a second realm that lets only door-checked guests of trusted hosts sign its wall.

## How it uses Gno
- Gnoweb is the whole frontend: `Render` with `p/nt/mux` routes, GnoConnect transaction links (`$help&func=…&.send=…`) for every action, SVG tickets, badges and QR codes drawn in the realm.
- A GRC721 ledger (`p/nt/grc721`) with an extension that refuses every transfer the resale desk did not start, and a read-only teller for other realms.
- Cross-realm reads: other realms import the realm and gate features on door-verified attendance.
- Payments follow the `IsUserCall()` + exact `OriginSend()` rule from the Gno security guide; money moves only by pull.

## Compared with the closest entry
Admit One (also ticketing) gives each holder their own admission transaction. Doorlist's door code means an admission was seen at the door, which is why ratings and polls can be limited to people who were there. Doorlist also adds returns before the start, a waitlist, a multi-day programme with proposals, exports, and on-chain QR posters. The README has a factual comparison table and an honest Limits section.

## Team
Solo builder.

## Tests
76 tests and filetests across eleven packages (`gno test ./p/... ./r/...`), two gnodev end-to-end scripts, two independent code reviews with every finding fixed. The QR encoders (Gno and the door screen's JavaScript) were checked against libqrencode and decoded with zbar.
