package main

import "gno.land/p/g1jg8mtutu9khhfwc4nxmuhcpftf0pajdhfvsqf5/qrcode"

func main() {
	q, _ := qrcode.EncodeWithMask("https://onyx.testnets.gno.land/r/g1jg8mtutu9khhfwc4nxmuhcpftf0pajdhfvsqf5/doorlist:event/12", qrcode.Medium, 3)
	println(q.Version(), len(q.Markdown("x")))
}

// Output:
// 6 6329

// Gas:
// 122494884
