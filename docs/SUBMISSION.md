# DoraHacks BUIDL texts (copy and paste)

Deployed on Onyx (`onyx-1`) on 9 December 2026.

## Name
Doorlist

## Tagline (one line)
Events on gno.land with a door that knows who came: tickets, a rotating QR check-in, and badges other realms can read.

## Short description
Doorlist runs meetups end to end in one realm. Hosts create events from gnoweb; guests take free or paid tickets (GNOT held by the realm until the event is over) and join a waitlist that moves up by itself. At the venue a door screen shows a QR code that changes every 30 seconds: scanning it opens a gnoweb transaction link that checks the guest in. The codes come from a SHA-256 hash chain whose end is the only thing on chain, so a photo sent to someone at home expires within a minute or two. Every guest who comes gets an on-chain badge that any realm can check with `HasAttended`. The QR codes on gnoweb pages are drawn on chain by a QR encoder written in pure Gno, which matches libqrencode byte for byte.

## Links
- Live realm (Onyx): https://onyx.testnets.gno.land/r/g1gly3c9dw3wsua4lh23eyth0xdtfpstzdmfk949/doorlist
- Packages: https://onyx.testnets.gno.land/p/g1gly3c9dw3wsua4lh23eyth0xdtfpstzdmfk949/qrcode · https://onyx.testnets.gno.land/p/g1gly3c9dw3wsua4lh23eyth0xdtfpstzdmfk949/doorcode
- Example consumer realm: https://onyx.testnets.gno.land/r/g1gly3c9dw3wsua4lh23eyth0xdtfpstzdmfk949/regulars
- Door screen: https://utkububa.github.io/doorlist/door.html
- Repository: https://github.com/UtkuBuba/doorlist
- Demo video: https://youtu.be/iC7OMAEAFy8
- Deploy transactions (onyx-1, deployer g1gly3c9dw3wsua4lh23eyth0xdtfpstzdmfk949):
  - p/qrcode `8b8RitgWCKObvDusjIz5IuYlL5ayCxM8kmo6ReWz1JU=` (height 1727153)
  - p/doorcode `UgvNdHwZtQIOkRBeMmyjJtbois131JQncqe09SZJBco=` (1727155)
  - r/doorlist `phfbFTyqRp7oxUwzs+Nbv0c/BBxozvwwFelF1YN2Fzw=` (1727157)
  - r/regulars `MAdaQsGTwTfQO/vKLff/C+ahv1IntWzmpvBs084bYFg=` (1727159)

## What it does (longer, for the "details" field)

**For guests**: open the event page, take a ticket (signed in the wallet, price attached for paid events), scan the door screen at the venue, confirm. A badge appears on your page.

**For hosts**: create the event, add speakers and co-hosts, print the poster (its QR is rendered on chain), open the door screen on a laptop at the entrance, admit anyone without a phone by hand, withdraw what admitted guests paid. Guests can return tickets for a full refund until the start; cancelling refunds everyone.

**For builders**: three reusable pieces.
- `p/qrcode`: QR Code encoder and SVG renderer in pure Gno (versions 1–40, L/M/Q/H). Put a scannable QR in any `Render`.
- `p/doorcode`: rotating presence codes from a hash chain, with a checkpoint so a check is a few hashes.
- `r/doorlist` read API: `HasAttended`, `AttendanceCount`, `EventsAttended`, `HasTicket`, `IsHost`, `Stats`. `r/regulars` shows a realm gating a feature on attendance in three lines.

## How it uses Gno
- Gnoweb is the whole frontend: `Render` with `p/nt/mux` routes, GnoConnect transaction links (`$help&func=...&.send=...`) for every action, SVG images drawn in the realm.
- Cross-realm reads: other realms import the realm and call its read functions.
- Payments follow the `IsUserCall()` + exact `OriginSend()` rule from the Gno security guide, with a test of a code realm trying to skip payment.
- Pull-based refunds and withdrawals; bounded loops in every page.

## Team
Solo builder.

## Tests
25 tests (`gno test ./p/... ./r/...`) and a gnodev end-to-end script. The QR encoders (Gno and the door screen's JavaScript port) were checked against libqrencode and decoded with zbar.
