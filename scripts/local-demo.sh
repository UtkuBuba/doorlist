#!/usr/bin/env bash
# End-to-end run against a local gnodev chain:
# create a paid event, buy a ticket, open the door, check in with a door code.
#
# Needs: gnodev running from gno/ (see README), gnokey keys "test1" (the
# public gno test account, also the realm deployer) and "guest" in $GNOKEY_HOME,
# both with empty passwords. Never use these keys anywhere else.
set -euo pipefail

GNOKEY=${GNOKEY:-gnokey}
HOME_DIR=${GNOKEY_HOME:?set GNOKEY_HOME to the local test keybase}
RPC=${RPC:-127.0.0.1:26657}
CHAIN=${CHAIN:-dev}
NS=${NS:-g1jg8mtutu9khhfwc4nxmuhcpftf0pajdhfvsqf5}
REALM=gno.land/r/$NS/doorlist
PY=${PY:-python3}

call() { # key func args...
  local key=$1 fn=$2; shift 2
  local args=()
  for a in "$@"; do
    case $a in --send=*) args+=(-send "${a#--send=}") ;; *) args+=(-args "$a") ;; esac
  done
  printf '\n' | "$GNOKEY" maketx call -pkgpath "$REALM" -func "$fn" "${args[@]}" \
    -gas-fee 1000000ugnot -gas-wanted 50000000 -broadcast -chainid "$CHAIN" -remote "$RPC" \
    -home "$HOME_DIR" -insecure-password-stdin "$key" | grep -E "^(OK|DATA|GAS USED|ERROR)|panic|Error" || true
}
query() { "$GNOKEY" query vm/qeval -data "$REALM.$1" -remote "$RPC" | sed -n 's/^data: //p'; }

GUEST=$("$GNOKEY" list -home "$HOME_DIR" | sed -n 's/.*guest (local) - addr: \([^ ]*\).*/\1/p')

echo "== fund the guest"
printf '\n' | "$GNOKEY" maketx send -to "$GUEST" -send 50000000ugnot -gas-fee 1000000ugnot -gas-wanted 2000000 \
  -broadcast -chainid "$CHAIN" -remote "$RPC" -home "$HOME_DIR" -insecure-password-stdin test1 | grep -E "^OK|ERROR" || true

START=$($PY -c 'import datetime as d;print((d.datetime.now(d.timezone.utc)+d.timedelta(hours=2)).replace(microsecond=0).isoformat())')
echo "== create a paid event starting $START"
call test1 CreateEvent "Gnomes & Ale: Prague meetup" "U Fleku, Prague" "$START" 150 40 1000000 "Talks about realms, then ale."
ID=$(query 'lastID' | grep -o '^([0-9]*' | tr -d '(')
echo "event id: $ID"

echo "== guest takes a ticket (1 GNOT)"
call guest GetTicket "$ID" --send=1000000ugnot

echo "== host opens the door"
read -r SEED OPENS ANCHOR <<<"$($PY - <<'EOF'
import hashlib, os, time
seed = os.urandom(16); slots = 180
chain = [seed]
for _ in range(slots): chain.append(hashlib.sha256(chain[-1]).digest()[:16])
opens = int(time.time()) // 60 * 60
print(seed.hex(), opens, chain[slots].hex())
EOF
)"
call test1 OpenDoor "$ID" "$ANCHOR" "$OPENS" 60 180
echo "door window: $("$GNOKEY" query vm/qeval -data "$REALM.DoorWindow($ID)" -remote "$RPC" | tr '\n' ' ')"

echo "== guest scans the door: check in with the current code"
CODE=$($PY - "$SEED" "$OPENS" <<'EOF'
import hashlib, sys, time
seed, opens, slots = bytes.fromhex(sys.argv[1]), int(sys.argv[2]), 180
i = (int(time.time()) - opens) // 60
b = seed
for _ in range(slots - 1 - i): b = hashlib.sha256(b).digest()[:16]
print(b.hex())
EOF
)
call guest CheckIn "$ID" "$CODE"
echo "== checking in twice is refused"
call guest CheckIn "$ID" "$CODE" | grep -m1 -o "you are already in" || true

echo "== results"
echo "HasAttended: $(query "HasAttended($ID, address(\"$GUEST\"))")"
echo "Stats: $(query "Stats($ID)" | tr '\n' ' ')"
echo "== the owner is paid only after the event ends:"
call test1 Withdraw "$ID" | grep -m1 -o "nothing to withdraw" || true
