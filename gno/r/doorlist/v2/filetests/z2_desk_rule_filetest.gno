// PKGPATH: gno.land/r/g1jg8mtutu9khhfwc4nxmuhcpftf0pajdhfvsqf5/outside2
package outside2

// A realm that holds a ticket cannot give it away through the resale desk to
// itself, and cannot list above the cap.

import (
	doorlist "gno.land/r/g1jg8mtutu9khhfwc4nxmuhcpftf0pajdhfvsqf5/doorlist/v2"
)

func main(cur realm) {
	id := doorlist.CreateEvent(cross(cur), "Desk test", "", "2010-06-01T18:00:00Z", 60, 5, 0, 1, 1000, 0, "")
	tid := doorlist.GetTicket(cross(cur), id)
	doorlist.List(cross(cur), tid, 0)
	_, _, listed, _ := doorlist.TicketStatus(tid)
	println("listed:", listed)
	doorlist.BuyListed(cross(cur), tid)
}

// Error:
// this is your own listing
