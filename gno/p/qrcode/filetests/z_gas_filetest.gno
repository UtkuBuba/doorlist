package main

import "gno.land/p/g1jg8mtutu9khhfwc4nxmuhcpftf0pajdhfvsqf5/qrcode"

func main() {
	q, _ := qrcode.EncodeWithMask("https://onyx.testnets.gno.land/r/g1us8428u2a5satrlxzagqqa5m6vmuze025anjlj/doorlist:event/12", qrcode.Medium, 3)
	println(q.Version(), len(q.Markdown("x")))
}

// Output:
// 6 3992

// Gas:
// 90508536
