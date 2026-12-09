# Doorlist

**Events on gno.land with a door that knows who came.**

Doorlist is a realm for meetups, workshops and parties. Hosts create an event,
guests take a ticket (free or paid in GNOT), and at the venue a door screen
shows a QR code that changes every 30 seconds. Scanning it opens a gnoweb
transaction link that checks the guest in. A code is only good while it is
on screen, so the attendance badge a guest gets says they were at the door,
as far as a public chain allows (see [what the door code proves](#what-the-door-code-proves)).
Other realms can read those badges with one function call.

No backend, no indexer, no app to install. Gnoweb is the frontend and the
QR codes on its pages are drawn on chain.

| | |
|---|---|
| Live realm (Onyx testnet) | [https://onyx.testnets.gno.land/r/g1gly3c9dw3wsua4lh23eyth0xdtfpstzdmfk949/doorlist](https://onyx.testnets.gno.land/r/g1gly3c9dw3wsua4lh23eyth0xdtfpstzdmfk949/doorlist) |
| Packages | [`p/qrcode`](https://onyx.testnets.gno.land/p/g1gly3c9dw3wsua4lh23eyth0xdtfpstzdmfk949/qrcode) · [`p/doorcode`](https://onyx.testnets.gno.land/p/g1gly3c9dw3wsua4lh23eyth0xdtfpstzdmfk949/doorcode) · example realm [`r/regulars`](https://onyx.testnets.gno.land/r/g1gly3c9dw3wsua4lh23eyth0xdtfpstzdmfk949/regulars) |
| Door screen | https://utkububa.github.io/doorlist/door.html (opened from an event page) |
| Demo video | https://youtu.be/iC7OMAEAFy8 |

## What a guest sees

1. A poster at the venue or a link in a chat leads to the event page in
   gnoweb: date, venue, programme, seats left, price.
2. **Get a ticket** is a transaction link. The wallet signs `GetTicket`, with
   the price attached for paid events. When the event is full the guest joins
   the waitlist and is moved up automatically when a seat frees.
3. At the door the guest scans the screen. Their phone opens
   `…/doorlist$help&func=CheckIn&eventID=7&code=…` with the code filled in,
   and they confirm.
4. A badge appears on their page (`:u/<address>`): a gnome hat in a colour of
   its own, with the event's initials and date.

## What a host does

1. **Create** the event from `:host` (title, venue, local start time with
   offset, length, capacity, price in ugnot).
2. Add speakers and co-hosts; print the poster page (`:event/<id>/poster`),
   whose QR code points to the event page.
3. **On the day** open the door screen on a laptop or tablet at the entrance.
   It makes a random seed that never leaves the device and asks for one
   `OpenDoor` transaction carrying only the seed's fingerprint.
4. Guests without a phone are admitted by hand (`Admit`, from 30 minutes
   before the start; the event page counts them separately). If more people
   checked in than came through the door, `Revoke` takes an admission back.
5. **Get paid** once the event is over: `Withdraw` sends the ticket money of
   everyone who held a seat. Until then it stays in the realm. Guests can give
   a ticket back for a full refund until the start; if the host cancels,
   everyone takes their money back with `ClaimRefund`.

## How the door code works

```mermaid
sequenceDiagram
  participant S as Door screen (host's device)
  participant R as r/doorlist
  participant G as Guest's phone + wallet
  S->>S: seed = 16 random bytes<br/>L0 = seed, L(k+1) = SHA-256(Lk)[:16]
  S->>R: OpenDoor(event, anchor = L(n), opens, 60 s, n slots)
  loop every minute i
    S->>S: show QR of CheckIn link with code L(n-1-i)
  end
  G->>R: CheckIn(event, code)  (scanned from the screen)
  R->>R: hash the code forward to the last accepted one
  R-->>G: admitted + badge
```

The realm stores only the end of a hash chain. Each code hashes to the code
shown before it, so the realm can check a code with a few SHA-256 calls, but
nobody can compute the next code from the ones already shown. The realm
accepts the current slot's code and its neighbours (block time lags, door
screen clocks drift), and keeps the newest accepted code as a checkpoint, so a
check-in costs one hash per slot since the previous one. This lives in its own
package, [`p/doorcode`](gno/p/doorcode/doorcode.gno), with nothing specific to
events in it.

### What the door code proves

A check-in proves that the guest holds a ticket and that someone at the door
saw the screen within the last minute or so. It does **not** bind the code to
one person: every guest in the same 30 seconds scans the same code, and once a
guest's transaction is public, a ticket holder watching the chain could reuse
it for a few seconds. Binding codes to guests would need an app on the guest's
phone, and the point of Doorlist is that gnoweb and a wallet are enough. So:

- slots are short (15–30 s by default) and a photo sent to someone at home
  goes stale before it is useful;
- only ticket holders can check in, and hosts see every admission with its
  time and method on the guest list and can `Revoke` the ones that do not add
  up;
- anyone can host an event and admit friends, so a badge is worth what its
  host is worth. Realms that give something away should count attendance at
  hosts they trust (`AttendedHostedBy`), as `r/regulars` does.

## What is in the repository

| Path | What it is |
|---|---|
| [`gno/r/doorlist`](gno/r/doorlist) | The realm: events, tickets, waitlist, escrowed payments, refunds, cancellation, door check-in, badges, gnoweb pages. |
| [`gno/p/qrcode`](gno/p/qrcode) | A QR Code encoder in pure Gno (byte mode, versions 1–40, levels L/M/Q/H, mask scoring) with SVG and markdown output. It produces the same symbols as libqrencode, byte for byte. Any realm can import it to put a scannable code in its `Render`. |
| [`gno/p/doorcode`](gno/p/doorcode) | Rotating door codes from a hash chain, with a one-slot grace for block-time lag. |
| [`gno/r/regulars`](gno/r/regulars) | A 60-line example realm: a wall only people who attended a Doorlist event can write on. |
| [`web/door.html`](web/door.html) | The door screen: one static file, no dependencies. [`web/qr.js`](web/qr.js) is a port of `p/qrcode` and draws identical codes. |
| [`scripts/`](scripts) | `local-demo.sh` runs the whole flow on gnodev; `deploy.sh` deploys under your address. |

## Using attendance in your own realm

```go
import "gno.land/r/g1gly3c9dw3wsua4lh23eyth0xdtfpstzdmfk949/doorlist"

const organiser address = "g1..." // a host you trust

func Join(cur realm) {
	caller := cur.Previous().Address()
	if doorlist.AttendedHostedBy(caller, organiser) < 3 {
		panic("this club is for people who came to three of our meetups")
	}
	// ...
}
```

Read API (no transaction needed): `HasAttended(eventID, addr)`,
`AttendedHostedBy(addr, host)`, `AttendanceCount(addr)`, `EventsAttended(addr)`,
`AdmittedBy(eventID, addr)`, `HasTicket(eventID, addr)`, `IsHost(eventID, addr)`,
`EventOwner(eventID)`, `EventTitle(eventID)`, `Stats(eventID)`,
`DoorWindow(eventID)`.

And a QR code in any page:

```go
import "gno.land/p/g1gly3c9dw3wsua4lh23eyth0xdtfpstzdmfk949/qrcode"

func Render(string) string {
	q, _ := qrcode.EncodeWithMask("https://gno.land/r/demo/boards", qrcode.Medium, 3)
	return q.Markdown("scan me")
}
```

## Design notes

- **Payments.** A paid `GetTicket` needs `cur.Previous().IsUserCall()` together
  with an exact `OriginSend`: only for a direct call are the attached coins
  sure to have reached the realm (a test covers a code realm trying to skip
  payment). Money moves only by pull (`ReturnTicket`, `ClaimRefund`,
  `Withdraw`); there are no loops over guests that pay anyone.
- **Accounting.** Each event keeps what it holds for active seats, the
  waitlist and admitted guests, and what the owner has withdrawn. The owner
  is paid only after the end, so admitting a few people early and walking
  away with the money does not work; before the end, cancelling refunds
  everyone and is refused only once someone is inside.
- **Rendering.** Every user-supplied string goes through
  `p/nt/markdown/sanitize`; path segments are parsed, never echoed raw. The
  home page reads upcoming events from an index ordered by end time and a
  guest list shows 300 rows, so page cost does not grow with the realm's
  history. The number of addresses that may ever hold a ticket for one event
  is capped.
- **Gas.** gnoweb renders only base64 SVG data URIs, and `encoding/base64` is
  interpreted, so `p/qrcode` writes each row as one stroked path and has its
  own small base64 loop: a version-6 poster code costs about 90M gas in a
  query (the query limit is 3,000M). With a fixed mask the 8-way mask scoring
  is skipped; any mask gives a valid code.

## Run it locally

Needs Go and the gno tools from the `chain/mainnet` branch (what Onyx runs).

```bash
git clone --depth 1 -b chain/mainnet https://github.com/gnolang/gno.git ../gno
(cd ../gno && make install)
export GNOROOT=$(cd ../gno && pwd)

cd gno && gno test ./p/... ./r/...      # unit tests
gnodev local -extra-root .              # chain + gnoweb on http://127.0.0.1:8888
```

In another terminal, with two local test keys (`test1` = gnodev's public test
account, `guest` = any new key), all with empty passwords:

```bash
GNOKEY_HOME=/tmp/doorlist-keys ./scripts/local-demo.sh
```

It creates a paid event, buys a ticket, opens the door with a fresh hash
chain, checks in with the current code, shows that a second check-in is
refused and withdraws the admitted guest's payment.

To try the door screen against gnodev, serve `web/` (`python3 -m http.server`)
and open `door.html?realm=gno.land/r/g1jg8mtutu9khhfwc4nxmuhcpftf0pajdhfvsqf5/doorlist&event=1&chain=dev&web=http://127.0.0.1:8888`.

## Deploy

```bash
scripts/deploy.sh <your gnokey key name> onyx
```

The source uses gnodev's test address as namespace; the script copies `gno/`
to `build/`, replaces it with your address, runs the tests on the copy and
sends one `addpkg` per package. Everything is deployed under your address,
and `r/regulars` trusts that address as its first host.

## Tests

`gno test ./p/... ./r/...` runs 25 tests: libqrencode golden symbols, version
boundaries and capacity tables for the QR encoder; slot arithmetic, grace and
expiry for door codes; and for the realm, free and paid ticket flows,
waitlist promotion, returns, cancellation with refunds, withdrawals, door
check-in with fresh, stale, future and foreign codes, co-host permissions, a
payment-bypass attempt through a code realm, every page, and markdown
injection in titles and table cells, admissions by hand and their
revocation, and a stranger farming badges at their own event without getting
past a realm that trusts specific hosts. The door screen's JavaScript
encoder (`web/qr.js`) was checked against `p/qrcode` symbol by symbol and
decoded with zbar.

## Credits

The QR encoder follows the structure of Project Nayuki's QR Code generator
(MIT License), rewritten for Gno. Built on `p/nt/avl`, `p/nt/mux`,
`p/nt/markdown/sanitize` and `p/moul/txlink` from the gno.land examples.

## License

MIT
