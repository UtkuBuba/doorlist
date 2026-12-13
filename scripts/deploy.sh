#!/usr/bin/env bash
# Deploy Doorlist under your own address-based namespace.
#
#   scripts/deploy.sh <gnokey key name> [onyx|mainnet]
#
# The source uses the public test address g1jg8mtutu9khhfwc4nxmuhcpftf0pajdhfvsqf5
# (gnodev's test1) as namespace. This script copies gno/ to build/, swaps that
# address for yours, runs the tests on the copy, then sends one addpkg per
# package. gnokey asks for your key's password at each step; nothing is
# stored. Needs gno and gnokey on PATH (or GNO / GNOKEY set) and GNOROOT for
# the tests.
set -euo pipefail

KEY=${1:?usage: scripts/deploy.sh <gnokey key name> [onyx|mainnet]}
NET=${2:-onyx}
GNO=${GNO:-gno}
GNOKEY=${GNOKEY:-gnokey}
abs() { case $1 in */*) echo "$(cd "$(dirname "$1")" && pwd)/$(basename "$1")" ;; *) echo "$1" ;; esac; }
GNO=$(abs "$GNO"); GNOKEY=$(abs "$GNOKEY")
case $NET in
  onyx)    CHAIN=onyx-1;    RPC=https://rpc.onyx.testnets.gno.land:443; WEB=https://onyx.testnets.gno.land ;;
  mainnet) CHAIN=gnoland-1; RPC=https://rpc.gno.land:443;               WEB=https://gno.land ;;
  *) echo "network must be onyx or mainnet" >&2; exit 1 ;;
esac

ROOT=$(cd "$(dirname "$0")/.." && pwd)
DEV_NS=g1jg8mtutu9khhfwc4nxmuhcpftf0pajdhfvsqf5
ADDR=$("$GNOKEY" list | sed -n "s/.* $KEY (.*) - addr: \([^ ]*\).*/\1/p" | head -1)
[ -n "$ADDR" ] || { echo "no key named $KEY in gnokey list" >&2; exit 1; }
echo "Deploying to $CHAIN as $ADDR"

BUILD=$ROOT/build/$NET
rm -rf "$BUILD"; mkdir -p "$BUILD"
cp -R "$ROOT/gno/." "$BUILD/"
grep -rl "$DEV_NS" "$BUILD" | while read -r f; do sed -i.bak "s/$DEV_NS/$ADDR/g" "$f" && rm "$f.bak"; done

echo "== tests on the deployable copy"
(cd "$BUILD" && "$GNO" test ./p/... ./r/...)

deploy() { # dir pkgpath max-deposit
  local status
  status=$("$GNOKEY" query vm/qpkgmeta_json -data "$2" -remote "$RPC" 2>/dev/null | sed -n 's/.*"status":"\([a-z]*\)".*/\1/p')
  if [ "$status" = live ] || [ "$status" = inert ]; then
    echo "== $2 is already on chain ($status), skipping"
    return
  fi
  echo "== addpkg $2"
  # A failed send (for example an account sequence that has not caught up)
  # is safe to repeat: run the script again and it skips what is on chain.
  "$GNOKEY" maketx addpkg -pkgdir "$1" -pkgpath "$2" \
    -gas-fee 10000000ugnot -gas-wanted 400000000 -max-deposit "$3" \
    -broadcast -chainid "$CHAIN" -remote "$RPC" "$KEY" || echo "!! $2 was not deployed; run the script again"
  perl -e 'select(undef, undef, undef, 6)' # let the next transaction see this one's sequence
}

deploy "$BUILD/p/qrcode"   "gno.land/p/$ADDR/qrcode"   200000000ugnot
deploy "$BUILD/p/doorcode" "gno.land/p/$ADDR/doorcode" 100000000ugnot
deploy "$BUILD/r/doorlist" "gno.land/r/$ADDR/doorlist" 300000000ugnot
deploy "$BUILD/r/regulars" "gno.land/r/$ADDR/regulars" 100000000ugnot
# v2 (v1 stays on chain; these are new paths)
deploy "$BUILD/p/doorcode/v2" "gno.land/p/$ADDR/doorcode/v2" 100000000ugnot
deploy "$BUILD/p/agenda"      "gno.land/p/$ADDR/agenda"      100000000ugnot
deploy "$BUILD/p/feedback"    "gno.land/p/$ADDR/feedback"    100000000ugnot
deploy "$BUILD/r/doorlist/v2" "gno.land/r/$ADDR/doorlist/v2" 500000000ugnot
deploy "$BUILD/r/regulars/v2" "gno.land/r/$ADDR/regulars/v2" 100000000ugnot
# v3: tickets on sale until the end (v1 and v2 stay on chain)
deploy "$BUILD/r/doorlist/v3" "gno.land/r/$ADDR/doorlist/v3" 500000000ugnot
deploy "$BUILD/r/regulars/v3" "gno.land/r/$ADDR/regulars/v3" 100000000ugnot

echo "== status (\"live\" once the approver has enabled each package)"
for p in "p/$ADDR/qrcode" "p/$ADDR/doorcode" "r/$ADDR/doorlist" "r/$ADDR/regulars" "p/$ADDR/doorcode/v2" "p/$ADDR/agenda" "p/$ADDR/feedback" "r/$ADDR/doorlist/v2" "r/$ADDR/regulars/v2" "r/$ADDR/doorlist/v3" "r/$ADDR/regulars/v3"; do
  printf '%-70s ' "gno.land/$p"
  "$GNOKEY" query vm/qpkgmeta_json -data "gno.land/$p" -remote "$RPC" | sed -n 's/.*"status":"\([a-z]*\)".*/\1/p'
done
echo
echo "Realm pages: $WEB/r/$ADDR/doorlist (v1), $WEB/r/$ADDR/doorlist/v2 and $WEB/r/$ADDR/doorlist/v3"
