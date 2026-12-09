#!/usr/bin/env bash
# End-to-end run of Doorlist v2 against a local gnodev chain: a paid event,
# two tickets, a resale through the desk after its minute, the door opened
# with a fresh hash chain, and a check-in with the current code.
#
# Needs: gnodev running from gno/, and gnokey keys "test1" (gnodev's public
# test account), "guest" and "guest2" in $GNOKEY_HOME with empty passwords.
# Never use these keys anywhere else.
set -euo pipefail

GNOKEY=${GNOKEY:-gnokey}
HOME_DIR=${GNOKEY_HOME:?set GNOKEY_HOME to the local test keybase}
RPC=${RPC:-127.0.0.1:26657}
CHAIN=${CHAIN:-dev}
NS=${NS:-g1jg8mtutu9khhfwc4nxmuhcpftf0pajdhfvsqf5}
REALM=gno.land/r/$NS/doorlist/v2
PY=${PY:-python3}

call() { # key func args... [--send=coins]
  local key=$1 fn=$2; shift 2
  local args=()
  for a in "$@"; do
    case $a in --send=*) args+=(-send "${a#--send=}") ;; *) args+=(-args "$a") ;; esac
  done
  printf '\n' | "$GNOKEY" maketx call -pkgpath "$REALM" -func "$fn" "${args[@]}" \
    -gas-fee 1000000ugnot -gas-wanted 60000000 -broadcast -chainid "$CHAIN" -remote "$RPC" \
    -home "$HOME_DIR" -insecure-password-stdin "$key" 2>&1 | grep -E "^OK|VM panic" | sed "s/.*VM panic: /refused: /" | head -1 || true
}
query() { "$GNOKEY" query vm/qeval -data "$REALM.$1" -remote "$RPC" | sed -n 's/^data: //p'; }
addr() { "$GNOKEY" list -home "$HOME_DIR" | sed -n "s/.* $1 (local) - addr: \([^ ]*\).*/\1/p"; }

GUEST=$(addr guest); GUEST2=$(addr guest2)
for a in "$GUEST" "$GUEST2"; do
  printf '\n' | "$GNOKEY" maketx send -to "$a" -send 50000000ugnot -gas-fee 1000000ugnot -gas-wanted 2000000 \
    -broadcast -chainid "$CHAIN" -remote "$RPC" -home "$HOME_DIR" -insecure-password-stdin test1 >/dev/null 2>&1 || true
done

START=$($PY -c 'import datetime as d;print((d.datetime.now(d.timezone.utc)+d.timedelta(minutes=40)).replace(microsecond=0).isoformat())')
echo "== create a paid event (1 GNOT, 1 per address, resale +10%, no-show fee 20%)"
call test1 CreateEvent "Realms & Ale" "Prague" "$START" 120 30 1000000 1 1000 2000 "v2 local run"
ID=$(query 'lastID' | grep -o '^([0-9]*' | tr -d '(')
echo "event $ID"

echo "== guest takes ticket $ID-1"
call guest GetTicket "$ID" --send=1000000ugnot
echo "== guest lists it at the cap (1.1 GNOT)"
call guest List "$ID-1" 1100000
echo "== guest2 tries to buy at once (refused), then after the minute"
call guest2 BuyListed "$ID-1" --send=1100000ugnot
perl -e "select(undef,undef,undef,62)" # wait out the listing delay
# A block's time is when the previous block was committed, and gnodev makes
# blocks only for transactions: send one so the next block sees the time now.
printf '\n' | "$GNOKEY" maketx send -to "$GUEST" -send 1ugnot -gas-fee 1000000ugnot -gas-wanted 2000000 \
  -broadcast -chainid "$CHAIN" -remote "$RPC" -home "$HOME_DIR" -insecure-password-stdin test1 >/dev/null 2>&1
call guest2 BuyListed "$ID-1" --send=1100000ugnot
echo "owner of $ID-1 is guest2: $(query "TicketStatus(\"$ID-1\")" | head -1)"
echo "== guest2 cannot hold a second ticket"
call guest2 GetTicket "$ID" --send=1000000ugnot

echo "== host opens the door; guest2 checks in with the current code"
read -r SEED OPENS ANCHOR <<<"$($PY - <<'EOF'
import hashlib, os, time
seed = os.urandom(16); slots = 180
chain = [seed]
for _ in range(slots): chain.append(hashlib.sha256(chain[-1]).digest()[:16])
print(seed.hex(), int(time.time()) // 30 * 30, chain[slots].hex())
EOF
)"
call test1 OpenDoor "$ID" "$ANCHOR" "$OPENS" 30 180
CODE=$($PY - "$SEED" "$OPENS" <<'EOF'
import hashlib, sys, time
seed, opens, slots = bytes.fromhex(sys.argv[1]), int(sys.argv[2]), 180
b = seed
for _ in range(slots - 1 - (int(time.time()) - opens) // 30): b = hashlib.sha256(b).digest()[:16]
print(b.hex())
EOF
)
call guest2 CheckIn "$ID" "$CODE"
echo "HasAttended(guest2): $(query "HasAttended($ID, address(\"$GUEST2\"))")"
echo "InEscrow: $(query "InEscrow($ID)")"
