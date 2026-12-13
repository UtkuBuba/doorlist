# Doorlist

**Events on gno.land with a door that knows who came.**

Doorlist is a realm for meetups, workshops and parties. Hosts create an event,
guests take a ticket (free or paid in GNOT), and every ticket is a GRC721
token. At the venue a door screen shows a QR code that changes every 30
seconds; scanning it opens a gnoweb transaction link that checks the guest
in. A code is only good while it is on screen, so an admission means the
guest was seen at the door, as far as a public chain allows (see the
[trust model](#trust-model)). Other realms can read attendance with one call.

No backend, no indexer, no app to install, no keeper bot. Gnoweb is the
frontend, and the QR codes on its pages are drawn on chain.

<p align="center"><img src="docs/door-checkin.gif" alt="The door screen's QR code is scanned by a phone, the guest confirms CheckIn, and the counter on the screen goes from 0 to 1" width="720"></p>

**Only people who were in the room can rate the talks.** Session ratings and
polls are open only to guests whose ticket was checked in with a door code,
one voice each. A system where guests admit themselves cannot promise that.

| | |
|---|---|
| Realm (v3) | [`gno.land/r/g1gly3c9dw3wsua4lh23eyth0xdtfpstzdmfk949/doorlist/v3`](https://onyx.testnets.gno.land/r/g1gly3c9dw3wsua4lh23eyth0xdtfpstzdmfk949/doorlist/v3) |
| Network | Onyx testnet (`onyx-1`) |
| Status | Live. v3 since 2026-12-13: submitted in block 1823646 and enabled in block 1839055 (21:01 UTC), with `r/regulars/v3` (1823649, enabled 1841071). v3 is v2 with tickets on sale until the end of an event ([Versions](#versions)). v2 (2026-12-09, block 1729721) and v1 (2026-12-09, block 1727157, the version in the video) stay on chain. |
| Try it now | [Judges' table](https://onyx.testnets.gno.land/r/g1gly3c9dw3wsua4lh23eyth0xdtfpstzdmfk949/doorlist/v3:event/1) (free, open until 2027-03-06) · its [demo door](https://utkububa.github.io/doorlist/door.html?realm=gno.land%2Fr%2Fg1gly3c9dw3wsua4lh23eyth0xdtfpstzdmfk949%2Fdoorlist%2Fv3&event=1&web=https%3A%2F%2Fonyx.testnets.gno.land&chain=onyx-1&title=Judges%27+table&seed=ce28450fcc2b66b393794ed19db44ecf&opens=1797202800&slot=300&slots=23772) (a door screen with a public seed, so you can check in from anywhere) |
| Demo video | [youtu.be/iC7OMAEAFy8](https://youtu.be/iC7OMAEAFy8) (2:46, recorded on v1 with real transactions on Onyx; v3 keeps every page and flow it shows) |
| Packages | [`p/qrcode`](https://onyx.testnets.gno.land/p/g1gly3c9dw3wsua4lh23eyth0xdtfpstzdmfk949/qrcode) (block 1727153) · [`p/doorcode/v2`](https://onyx.testnets.gno.land/p/g1gly3c9dw3wsua4lh23eyth0xdtfpstzdmfk949/doorcode/v2) (1729707) · [`p/agenda`](https://onyx.testnets.gno.land/p/g1gly3c9dw3wsua4lh23eyth0xdtfpstzdmfk949/agenda) (1729712) · [`p/feedback`](https://onyx.testnets.gno.land/p/g1gly3c9dw3wsua4lh23eyth0xdtfpstzdmfk949/feedback) (1729716) · second realm [`r/regulars/v3`](https://onyx.testnets.gno.land/r/g1gly3c9dw3wsua4lh23eyth0xdtfpstzdmfk949/regulars/v3) (1823649) |
| Door screen | https://utkububa.github.io/doorlist/door.html (opened from an event page) |

## Contents

- [Try it in 60 seconds](#try-it-in-60-seconds) · [Architecture](#architecture)
- [What a guest sees](#what-a-guest-sees) · [What a host does](#what-a-host-does)
- [How the door code works](#how-the-door-code-works)
- [Programme, proposals and feedback](#programme-proposals-and-feedback) · [Exports](#exports)
- [Try it from a terminal](#try-it-from-a-terminal) · [API](#api) · [Use it from your realm](#use-it-from-your-realm) · [Packages](#packages)
- [Live evidence](#live-evidence) · [Where the storage deposit goes](#where-the-storage-deposit-goes) · [Trust model](#trust-model) · [Limits](#limits)
- [Compared with Admit One](#compared-with-admit-one)
- [Tests](#tests) · [Versions](#versions) · [Run it locally](#run-it-locally) · [Deploy](#deploy) · [Layout](#layout)

## Try it in 60 seconds

No terminal needed: a browser with the [Adena](https://www.adena.app) wallet
on Onyx, and test GNOT from the [faucet](https://faucet.gno.land).

1. Open the [Judges' table](https://onyx.testnets.gno.land/r/g1gly3c9dw3wsua4lh23eyth0xdtfpstzdmfk949/doorlist/v3:event/1) and click **Get a ticket**.
   gnoweb opens the `GetTicket` form with the event filled in; press
   *Execute* and confirm in Adena.
2. Open the [demo door](https://utkububa.github.io/doorlist/door.html?realm=gno.land%2Fr%2Fg1gly3c9dw3wsua4lh23eyth0xdtfpstzdmfk949%2Fdoorlist%2Fv3&event=1&web=https%3A%2F%2Fonyx.testnets.gno.land&chain=onyx-1&title=Judges%27+table&seed=ce28450fcc2b66b393794ed19db44ecf&opens=1797202800&slot=300&slots=23772) on another screen (or another tab) and
   scan its QR code with your phone, or click the code's link. gnoweb opens
   `CheckIn` with the code filled in; confirm. The screen flashes green.
3. Open your page, `:u/<your address>`: your ticket is stamped ADMITTED and a
   badge is waiting. On the event's **Feedback** page you can now rate the
   session and vote in the poll, because the door checked you in.

The Judges' table is hosted by a demo account (see [Live evidence](#live-evidence)).

## Architecture

```mermaid
flowchart LR
  subgraph Browser
    GW[gnoweb pages<br/>Render + transaction links]
    DS[door screen<br/>web/door.html + qr.js<br/>seed stays here]
    W[wallet<br/>Adena or gnokey]
  end
  subgraph Onyx["gno.land (Onyx)"]
    R[r/doorlist/v3<br/>events, tickets, escrow,<br/>door, attendance]
    L[(GRC721 ledger<br/>desk-only transfers)]
    QR[p/qrcode]
    DC[p/doorcode/v2]
    AG[p/agenda]
    FB[p/feedback]
    RG[r/regulars/v3<br/>reads attendance]
  end
  GW -- "qrender" --> R
  W -- "GetTicket, BuyListed, CheckIn, RateSession, Vote…" --> R
  DS -- "OpenDoor (anchor only)" --> R
  DS -. "QR: CheckIn link with the code" .-> W
  R --- L
  R --> QR & DC & AG & FB
  RG -- "DoorVerified, EventOwner" --> R
```

## What a guest sees

1. A poster at the venue or a link in a chat leads to the event page in
   gnoweb: date, venue, programme, seats left, price and the event's rules
   (tickets per address, resale cap, no-show fee).
2. **Get a ticket** is a transaction link. The wallet signs `GetTicket`, with
   the price attached for paid events; the guest receives a GRC721 ticket,
   drawn on its own page (`:ticket/7-3`) and stamped VALID. Tickets stay on
   sale until the end, so a latecomer can buy one at the door. Before the
   start, a full event gives a waitlist place, which becomes a seat by itself
   when one frees up; once it has started, a full event is sold out.
3. Plans change? **Give it back** before the start for a full refund, or put it
   on the **resale desk** at no more than face value plus the event's markup.
4. At the door the guest scans the screen. Their phone opens
   `…/doorlist/v3$help&func=CheckIn&eventID=7&code=…` with the code filled
   in, and they confirm. The ticket is stamped ADMITTED.
5. A badge appears on their page (`:u/<address>`): a gnome hat in a colour of
   its own, with the event's initials and date. After the event the used
   ticket can be **discarded** to take back its storage deposit; the badge
   stays.

## What a host does

1. **Create** the event from `:host`: title, venue, local start time with
   offset, length (up to 120 days), seats, price, tickets per address,
   resale markup cap and no-show fee.
2. Add speakers and co-hosts; print the poster (`:event/<id>/poster`), whose
   QR code points to the event page.
3. **On the day** open the door screen on a laptop or tablet at the entrance.
   It makes a random seed that never leaves the device and asks for one
   `OpenDoor` transaction carrying only the seed's fingerprint.
4. Guests without a phone are admitted by hand (`Admit`, from 30 minutes
   before the start; the event page counts them separately). If more people
   checked in than came through the door, `Revoke` takes an admission back.
5. **Get paid** once the event is over: `Withdraw` sends the price of every
   admitted ticket and the no-show fee of every unused one. Until then the
   money stays in the realm.

## How the door code works

```mermaid
sequenceDiagram
  participant S as Door screen (host's device)
  participant R as r/doorlist/v3
  participant G as Guest's phone + wallet
  S->>S: seed = 16 random bytes<br/>L0 = seed, L(k+1) = SHA-256(Lk)[:16]
  S->>R: OpenDoor(event, anchor = L(n), opens, 30 s, n slots)
  loop every slot i
    S->>S: show QR of CheckIn link with code L(n-1-i)
  end
  G->>R: CheckIn(event, code)  (scanned from the screen)
  R->>R: hash the code forward to the last one it accepted
  R-->>G: admitted + badge
```

The realm stores only the end of a hash chain. Each code hashes to the code
shown before it, so the realm can check a code with a few SHA-256 calls, but
nobody can compute the next code from the ones already shown. The realm
accepts the current slot's code and its neighbours (block time lags, door
screen clocks drift) and keeps the newest accepted code as a checkpoint, so a
check-in costs one hash per slot since the previous one. This lives in its own
package, [`p/doorcode`](gno/p/doorcode/v2/doorcode.gno), with nothing specific
to events in it.

## Programme, proposals and feedback

The core team's wishlist for an event dApp
([gnolang/gno#3482](https://github.com/gnolang/gno/issues/3482)) asks for a
programme with sessions and speakers and for talk submissions. Doorlist has
both, and closes the loop with feedback only attendees can give:

- **Programme.** Hosts add sessions (`AddSession`) on any day of the event,
  in tracks (rooms). The event page and `:event/<id>/agenda` show one table
  per day, with a Track column when there is more than one.
- **Talk proposals.** Anyone can offer a talk (`ProposeSession`). Hosts accept
  it into the programme at a time and track (`AcceptProposal`) or decline it
  with a note (`RejectProposal`); the agenda page lists pending proposals
  with accept and reject links.
- **Ratings and polls, by people who were there.** `RateSession` (1 to 5
  stars, once the session has started, until 30 days after the event) and
  `Vote` on a host's poll (`CreatePoll`) accept only guests checked in with a
  door code, one voice each. A host's hand admission is not enough. Results
  are on `:event/<id>/feedback`, and other realms can read them
  (`SessionRating`, `PollResult`, `DoorVerified`).

## Exports

- **Calendar:** `EventICS(eventID)` returns an iCalendar file with the event
  and every session; `:event/<id>/calendar` shows it.
- **Guest list:** `GuestsCSV(eventID)` returns ticket, holder, state, how and
  when each ticket was admitted, and whether a hand admission was confirmed.
- The door screen's organiser view (`door.html?…&tools=1`, linked from the
  calendar page) downloads both as files.

## Try it from a terminal

On Onyx you need a gnokey key with test GNOT from the
[faucet](https://faucet.gno.land), or a wallet that signs gnoweb's
transaction links.

```sh
DL=gno.land/r/g1gly3c9dw3wsua4lh23eyth0xdtfpstzdmfk949/doorlist/v3
ONYX="-gas-fee 100000ugnot -gas-wanted 50000000 -broadcast -chainid onyx-1 -remote https://rpc.onyx.testnets.gno.land:443"

# Judges' table: free, open until 2027-03-06
gnokey maketx call -pkgpath $DL -func GetTicket -args 1 $ONYX <your key>     # prints your ticket id
# open the demo door (link above) and scan it with your phone, or copy the code it shows:
gnokey maketx call -pkgpath $DL -func CheckIn -args 1 -args <code> $ONYX <your key>
# then see your ticket stamped ADMITTED and your badge:
#   https://onyx.testnets.gno.land/r/g1gly3c9dw3wsua4lh23eyth0xdtfpstzdmfk949/doorlist/v3:u/<your address>
```

The event pages' links (**Get a ticket**, **Buy**, **Give back**, …) open
gnoweb's form for the same calls. For a paid call, switch on gnoweb's
"add coins" option or the realm answers "attach exactly … ugnot".

## API

| Function | Who | What it does |
|---|---|---|
| `CreateEvent(title, venue, start, durationMinutes, capacity, price, maxPerAddr, markupBps, noShowBps, description) int` | anyone (becomes the owner) | Puts an event on sale. `start` is RFC 3339 with an offset. |
| `UpdateEvent`, `AddCoHost`, `RemoveCoHost` | owner | Event text and co-hosts. |
| `AddSession`, `RemoveSession`, `AcceptProposal`, `RejectProposal`, `CreatePoll` | hosts | The programme, proposals and polls. |
| `ProposeSession(eventID, title, speaker, minutes, abstract) int` | anyone, before the end | Offers a talk. |
| `RateSession(eventID, sessionID, stars)` / `Vote(eventID, pollID, option)` | guests checked in with a door code | One voice each. |
| `GetTicket(eventID) string` | a user, attaching exactly the price, until the end | Mints the next ticket (a seat; when full, a waitlist place before the start and "sold out" after it); returns its id, e.g. `7-3`. |
| `ReturnTicket(ticketID)` | the holder, before the start | Full refund; the first waitlist place takes the seat. |
| `List(ticketID, price)` / `Unlist(ticketID)` | the holder, before the start | Puts an unused seat on the resale desk, at most face value plus the markup. |
| `BuyListed(ticketID)` | a user, from a minute after listing, attaching the listed price | Buys from the desk; the seller is paid at once, the face value stays in escrow with the ticket. |
| `OpenDoor(eventID, anchor, opensUnix, slotSeconds, slots)` / `CloseDoor` | hosts | Starts or ends check-in by door code. |
| `CheckIn(eventID, code)` | a holder at the door | Admits one of the caller's seats with the code on the screen. |
| `Admit(eventID, guest)` / `Revoke(ticketID)` | hosts | Admission by hand (never of a host), and taking one back before the end. |
| `Confirm(ticketID)` | the holder of a hand-admitted ticket | Agrees they were let in; only then is its full price the owner's. |
| `CancelEvent(eventID, note)` | owner, before anyone is in | Makes every ticket refundable in full. |
| `Refund(ticketID) int64` | the holder | Full price if cancelled, or a waitlist place after the start; price minus the no-show fee, after the end, for a seat never used or admitted by hand without the holder's confirmation. Burns the ticket. |
| `Discard(ticketID)` | the holder of a used ticket, after the end | Burns it and frees its storage deposit; the attendance stays. |
| `Withdraw(eventID) int64` | owner, after the end | Prices of tickets checked in at the door or confirmed by their holders, plus the no-show fee of every other ticket. |
| `Token()`, `HasAttended`, `DoorVerified`, `AttendedHostedBy`, `AttendanceCount`, `EventsAttended`, `AdmittedBy`, `HasTicket`, `TicketsOf`, `TicketStatus`, `IsHost`, `EventOwner`, `EventTitle`, `Stats`, `InEscrow`, `DoorWindow`, `SessionRating`, `PollResult`, `EventICS`, `GuestsCSV` | query | Read the state. `Token()` is a read-only GRC721 view. |

Bounds: title 80 bytes, venue 120, description 2,000; an event lasts 1 minute
to 120 days; 1 to 5,000 seats and up to 1,000 waitlist places; 1 to 10 tickets
per address; resale markup up to 50%; no-show fee 0 to 100%.

## Use it from your realm

```go
import doorlist "gno.land/r/g1gly3c9dw3wsua4lh23eyth0xdtfpstzdmfk949/doorlist/v3"

const organiser address = "g1..." // a host you trust

func Join(cur realm) {
	caller := cur.Previous().Address()
	if doorlist.AttendedHostedBy(caller, organiser) < 3 {
		panic("this club is for people who came to three of our meetups")
	}
	// ...
}
```

`doorlist.Token()` answers GRC721's questions (`OwnerOf`, `BalanceOf`,
`TotalSupply`) and refuses its writes. [`r/regulars/v3`](gno/r/regulars/v3)
is a complete second realm built on this: a wall only guests checked in with
a door code at a trusted host's event can sign. A friend admitted by hand,
or a stranger running a door for their own party, gets nowhere.

And a QR code in any page:

```go
import "gno.land/p/g1gly3c9dw3wsua4lh23eyth0xdtfpstzdmfk949/qrcode"

func Render(string) string {
	q, _ := qrcode.EncodeWithMask("https://gno.land/r/demo/boards", qrcode.Medium, 3)
	return q.Markdown("scan me")
}
```

## Packages

Four pure packages hold the parts that are not about money, each with its
own tests and doc comments, and importable by any realm:

| Package | What it does |
|---|---|
| [`p/qrcode`](gno/p/qrcode) | QR Code encoder and SVG renderer, byte for byte like libqrencode. `qrcode.MustEncode(url, qrcode.Medium).Markdown("scan me")` |
| [`p/doorcode/v2`](gno/p/doorcode/v2) | Rotating presence codes from a SHA-256 chain: `doorcode.New(anchor, opens, 30, slots)`, then `door.Check(code, now)`. |
| [`p/agenda`](gno/p/agenda) | A programme of days, tracks and sessions with talk proposals: `AddSession`, `Propose`, `Accept`, `Reject`, `Markdown`. |
| [`p/feedback`](gno/p/feedback) | 1-5 star ratings and one-vote polls; the caller decides who may speak (Doorlist: door-verified guests). |

The tickets, escrow and attendance live in the realm, because they are
state and money: other realms use them through the read API above, as
`r/regulars/v3` does.

## Live evidence

Two demo accounts run the public demos, so nothing here is presented as real
usage: the host `g1upfgp9axf4c5pcp8ztuyztqma2mqfws7xljkdj` and the guest
`g1j4l7f4m2ry546hu0n0w0zx9xfz9z9xcw549754`.

- **[Judges' table](https://onyx.testnets.gno.land/r/g1gly3c9dw3wsua4lh23eyth0xdtfpstzdmfk949/doorlist/v3:event/1)** (v3, event 1), hosted by the demo host, is
  the event for judges to try.
- **[Rehearsal](https://onyx.testnets.gno.land/r/g1gly3c9dw3wsua4lh23eyth0xdtfpstzdmfk949/doorlist/v3:event/2)** (v3, event 2) was a 12-minute paid event
  (0.5 GNOT, 20% no-show fee) run end to end on Onyx on 13 December 2026,
  with the second ticket bought at the door after the start. Every step
  below is a real transaction; the block numbers can be looked up on any
  Onyx explorer. A first run of it, on v2 event 3 on 9 December, gave the
  same deposits to within a few bytes.
- **Earlier tables.** v2 event 1 was cancelled before anyone took a ticket,
  because a setup script had added a stray poll to it; the scripts now check
  every transaction's result, and the ids and titles it changes, before
  sending the next one. v2 event 2 was cancelled on 13 December and moved to
  v3, because v2 stops selling tickets once an event has started.

## Where the storage deposit goes

gno.land locks 100 ugnot per byte of state from whoever sends the
transaction that adds it, and pays it back to whoever frees it. Every
transaction also paid a 0.1 GNOT fee. Measured in the rehearsal:

| Step | Block | State | Deposit | Paid by / back to |
|---|---|---|---|---|
| Create an event | 1841147 | +12,940 bytes | 1.29 GNOT | the host |
| Add a session | 1841148 | +2,191 bytes | 0.22 GNOT | the host |
| Create a poll | 1841149 | +3,234 bytes | 0.32 GNOT | the host |
| Take a first ticket | 1841150 | +9,644 bytes | 0.96 GNOT | the guest |
| List on the resale desk | 1841151 | +1,384 bytes | 0.14 GNOT | the holder |
| Take the listing back | 1841152 | −1,354 bytes | 0.14 GNOT back | the holder |
| Open the door | 1841153 | +2,020 bytes | 0.20 GNOT | the host |
| Take a second ticket at the door, after the start | 1841251 | +6,959 bytes | 0.70 GNOT | the guest |
| Check in with a door code | 1841252 | +4,178 bytes | 0.42 GNOT | the guest |
| Vote in the poll | 1841253 | +1,064 bytes | 0.11 GNOT | the guest |
| Rate a session | 1841254 | +3,947 bytes | 0.39 GNOT | the guest |
| Refund the unused ticket after the end | 1841463 | −6,947 bytes | 0.69 GNOT back, and 0.4 GNOT of the price | the holder |
| Withdraw | 1841464 | no change | 0.6 GNOT paid out: the admitted ticket's 0.5 and the 0.1 no-show fee | the owner |
| Discard the used ticket | 1841465 | −7,986 bytes | 0.80 GNOT back | the holder |

The door was opened a second time (block 1841166) because the script was
restarted after its first run stopped at a vote sent before the check-in;
reopening replaces the door and its state, so it adds no bytes.

After these steps the event holds nothing in escrow. A first ticket costs its
holder about 1 GNOT of deposit on top of its price, and most of it comes back
when the ticket is refunded, returned or discarded.

## Trust model

**What the owner can do with your money: nothing before the end.** Ticket
money stays in the realm until the event is over, and then the owner can
take only the price of admitted tickets and the no-show fee of unused ones.
The owner cannot cancel once anyone is inside, cannot move tickets, and
cannot touch the resale desk.

**What a buyer risks: the no-show fee.** Until the start you can give the
ticket back for its full price. If the event is cancelled, you get the full
price back. If it does not happen and the owner never cancels, you get the
price minus the fee stated on the event page after the end.

**What an admission means: seen at the door.** A check-in needs a code that
only the door screen shows, for 30 seconds at a time. Hand admissions are a
host's word: they are counted separately on the event page and marked on the
ticket, a host cannot admit themselves, and the owner earns such a ticket's
full price only if its holder confirms it. Ratings and polls count door
check-ins only.

**What the resale desk guarantees.** A ticket moves only inside `BuyListed`:
the GRC721 ledger carries a rule that refuses every other transfer, and
`Token()` hands out a view that cannot write (a test and two filetests try
every GRC721 route from inside and from another realm). A listing is capped
at face value plus the event's markup, opens to buyers a minute after it is
posted, and counts against the buyer's tickets-per-address limit.

**What the realm checks on every call.** Paying functions accept coins only
from a direct user call (`IsUserCall` together with the exact `OriginSend`),
and a test sends a payment through a code realm to show it is refused. Money
leaves only by pull (`ReturnTicket`, `Refund`, `BuyListed` paying its seller,
`Withdraw`), never in a loop over guests. The money tests check what the
realm holds against what it owes.

## Limits

- **The door code is shared within a slot.** Everyone who arrives in the same
  30 seconds scans the same code, and once a guest's transaction is public, a
  ticket holder watching the chain could reuse it for a few seconds. Binding
  codes to people needs an app on the guest's phone; Doorlist works with
  gnoweb and any wallet. Short slots, ticket-only check-in, the guest list
  with times, and `Revoke` keep this small.
- **A badge is worth what its host is worth.** Anyone can host an event and
  admit friends. Realms should count hosts they trust (`AttendedHostedBy`).
- **One person, many wallets.** The per-address limit does not stop someone
  with several addresses.
- **A resale can still be arranged.** The minute's wait makes a pre-arranged
  resale a race the seller can lose, not impossible.
- **Refunds are of the face value.** A resale buyer paid up to the markup
  more; a cancellation or a no-show refund returns the ticket's price.
- **The seller is not paid for the storage deposit.** Buying a ticket locks a
  storage deposit for its bytes; after a resale, whoever later frees the
  ticket (a refund or `Discard`) gets that deposit back.
- **The owner waits for the end.** Organisers are paid after the event, not as
  guests walk in.
- **The Judges' table door is public.** Its seed is in the link so judges can
  try a check-in from anywhere; admissions there prove nothing about
  presence, and its host is a demo account nobody should trust.
- **Time comes from block time.** On a local gnodev chain, a block's time is
  when the previous block was committed, so time-gated calls need a block in
  between (`scripts/local-demo-v2.sh` sends one).
- **Not audited.** Two reviews by AI reviewers given only the code, one of v1
  and one of v2; their findings were fixed before each deploy.

## Compared with Admit One

[Admit One](https://github.com/sontrh/admit-one) is another ticketing realm
in this hackathon, and a good one; v2 took several ideas from it (GRC721
tickets, a capped resale desk with a listing delay, a per-address cap, a
no-show fee, `Discard`, a standing event for judges). Where the two differ:

| | Doorlist v3 | Admit One v2 |
|---|---|---|
| Ticket is a GRC721 token, moved only by a capped resale desk | yes | yes |
| Listing delay, per-address cap counting resales | yes | yes |
| No-show fee stated up front, the rest refundable after the end | yes | yes |
| Discard a used ticket to recover its deposit | yes | yes |
| Check-in | the holder scans a code only the door screen shows; hosts can admit by hand | the holder's own transaction between start and end |
| Give a ticket back before the start for a full refund | yes | no (resale only) |
| Waitlist that fills freed seats by itself | yes | no |
| Programme with days and tracks, talk proposals, co-hosts | yes | no |
| Ratings and polls limited to guests seen at the door | yes | no |
| Calendar (.ics) and guest list (.csv) exports | yes | no |
| Poster with an on-chain QR code | yes | no |
| Attendance for other realms | `HasAttended`, and `AttendedHostedBy` to trust specific hosts | `Attended` |
| Organiser paid | after the end | as each guest is admitted |
| Settlement | pull-based, nothing to run | optional Lamplighter job at the end |
| Resale buyer pays the seller's storage deposit | no | yes |

## Tests

`gno test ./p/... ./r/...` runs 76 tests and filetests across eleven packages:

- **`r/doorlist/v3`** (17 tests, 2 filetests; `r/doorlist/v2` has the same
  minus the two for sales during an event): a latecomer buying after the
  start and checking in, sold out with no waitlist once started, nothing on
  sale and a closed door after the end; validation of every event
  parameter; tickets as tokens, the per-address cap, waitlist promotion and
  returns; the ledger refusing transfers from its view and from the ledger
  itself; the resale desk (cap, listing delay, own listing, buyer's cap,
  exact payment, seller paid at once, escrow unchanged, a code realm refused);
  a no-show fee from purchase to withdrawal ending with the realm holding
  exactly 0; cancellation refunding tickets and waitlist places in full;
  door check-in of two tickets by one address, codes from the wrong slot,
  revocation; hand admissions that pay in full only once confirmed; returns
  that cannot exhaust an event; price and date limits; a programme over two
  days with accepted and declined proposals; ratings and votes refused to
  hand-admitted guests and to people who never came; the .ics and CSV
  exports; hand admission and co-host permissions; every page, markdown and
  table injection. The filetests reach the realm from another realm and
  try every GRC721 write the view offers, and a self-purchase on the desk.
- **`r/doorlist`** (v1), **`r/regulars`**, **`r/regulars/v2`** and **`r/regulars/v3`** (a door
  check-in counts; a hand admission and a stranger's own door do not).
- **`p/agenda`**, **`p/feedback`**: ordering across days and tracks,
  proposals, limits, copies that cannot write back; ratings that replace
  instead of adding, one vote per poll, closed polls.
- **`p/doorcode`**, **`p/doorcode/v2`**: slot arithmetic, grace in both
  directions, stale, future and foreign codes, a 90-day door and a check-in
  after two idle days.
- **`p/qrcode`**: symbols compared with libqrencode byte for byte, version
  boundaries, capacity tables, SVG and base64 output, gas of a poster code.

End to end on a local gnodev chain: `scripts/local-demo.sh` (v1) and
`scripts/local-demo-v2.sh` (a paid event, a resale refused in its first
minute then accepted, a second ticket refused by the per-address cap, the
door opened with a fresh hash chain, and the resale buyer checking in). The
door screen's JavaScript QR encoder (`web/qr.js`) was checked against
`p/qrcode` symbol by symbol and decoded with zbar. The demo video's
transactions are on Onyx (v1, event 3).

## Versions

- **v3** (2026-12-13), `…/doorlist/v3` and `r/regulars/v3`, on v2's
  packages. v2 sold tickets only before the start, so a standing event (the
  Judges' table) stopped selling once it began, and nobody could buy at the
  door. v3 sells until the end; once an event has started, a full event is
  sold out instead of offering a waitlist place. Its pages also say "1 seat"
  and show a closed door after the end. Nothing else changed.
- **v2** (2026-12-09), `…/doorlist/v2` with `p/doorcode/v2`. Tickets became
  GRC721 tokens with a resale desk (price cap, one-minute listing delay,
  ledger shut to any other move), a tickets-per-address limit that counts
  resales, a no-show fee set at creation (100% reproduces v1), `Discard`,
  events of up to 120 days, doors of up to 120 days for standing events, a
  programme with tracks and talk proposals (`p/agenda`), ratings and polls
  for door-verified guests (`p/feedback`), hand admissions confirmed by
  their guests, .ics and CSV exports, and `r/regulars/v2`. The door screen
  flashes, chimes and vibrates on each admission and keeps working offline.
  Everything v1 did is kept (speakers became sessions).
- **v1** (2026-12-09), `…/doorlist` with `p/doorcode`: one ticket per address,
  no resale, no-show money to the owner, doors of up to a day. It is the
  version in the video and stays on chain. Two strings on its pages are out
  of date: the home page says the code changes every minute (the door screen
  defaults to 30 seconds), and the host guide says admitted guests' money is
  paid at once (the code pays it after the end, as this README says).

## Run it locally

Needs Go and the gno tools from the `chain/mainnet` branch (what Onyx runs).

```bash
git clone --depth 1 -b chain/mainnet https://github.com/gnolang/gno.git ../gno
(cd ../gno && make install)
export GNOROOT=$(cd ../gno && pwd)

cd gno && gno test ./p/... ./r/...      # unit tests and filetests
gnodev local -extra-root .              # chain + gnoweb on http://127.0.0.1:8888
```

In another terminal, with local test keys `test1` (gnodev's public test
account), `guest` and `guest2`, all with empty passwords:

```bash
GNOKEY_HOME=/tmp/doorlist-keys ./scripts/local-demo-v2.sh
```

To try the door screen against gnodev, serve `web/` (`python3 -m http.server`)
and open `door.html?realm=gno.land/r/g1jg8mtutu9khhfwc4nxmuhcpftf0pajdhfvsqf5/doorlist/v3&event=1&chain=dev&web=http://127.0.0.1:8888`.

## Deploy

```bash
scripts/deploy.sh <your gnokey key name> onyx
```

The source uses gnodev's test address as namespace; the script copies `gno/`
to `build/`, replaces it with your address, runs the tests on the copy and
sends one `addpkg` per package that is not on chain yet. `r/regulars` trusts
the deploying address as its first host.

## Layout

```
gno/p/qrcode/          QR Code encoder and SVG renderer (v1 and v2 use it)
gno/p/doorcode/        rotating door codes, v1; v2/ allows standing doors
gno/p/agenda/          programme, tracks and talk proposals
gno/p/feedback/        ratings and one-vote polls
gno/r/doorlist/        the v1 realm; v2/, and v3/ the current realm (ledger.gno: GRC721 and the desk rule)
gno/r/regulars/        example realm that reads attendance (v1; v2/ and v3/ count door check-ins)
web/door.html, qr.js   the door screen (GitHub Pages)
scripts/               local end-to-end runs and the deploy script
docs/                  video script, captions, GIF and DoraHacks texts
```

## Credits

The QR encoder follows the structure of Project Nayuki's QR Code generator
(MIT License), rewritten for Gno. Built on `p/nt/avl`, `p/nt/grc721`,
`p/nt/mux`, `p/nt/markdown/sanitize` and `p/moul/txlink` from the gno.land
examples. The resale desk's ledger rule follows the approach Admit One
describes.

## License

MIT
