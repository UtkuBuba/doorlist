// Package regulars is the tavern wall: only people who have checked in at
// a Doorlist event can write on it. It shows how another realm uses
// Doorlist attendance as a permission, in a few lines.
package regulars

import (
	"strconv"
	"strings"
	"time"

	"gno.land/p/nt/markdown/sanitize/v0"
	"gno.land/r/g1jg8mtutu9khhfwc4nxmuhcpftf0pajdhfvsqf5/doorlist"
)

const (
	maxNote  = 280
	maxNotes = 500 // the oldest notes fall off the wall
	showLast = 50
)

type note struct {
	author address
	text   string
	at     time.Time
	visits int // Doorlist check-ins when the note was written
}

var notes []note

// Sign writes a note on the wall. It needs at least one Doorlist check-in.
func Sign(cur realm, text string) {
	author := cur.Previous().Address()
	visits := doorlist.AttendanceCount(author)
	if visits == 0 {
		panic("regulars only: check in at a Doorlist event first")
	}
	text = strings.Join(strings.Fields(text), " ")
	if text == "" || len(text) > maxNote {
		panic("a note is 1 to 280 bytes")
	}
	notes = append(notes, note{author: author, text: text, at: time.Now(), visits: visits})
	if len(notes) > maxNotes {
		notes = notes[len(notes)-maxNotes:]
	}
}

// Render shows the newest notes, with how many events each author attended.
func Render(path string) string {
	var b strings.Builder
	b.WriteString("# The regulars' wall\n\n")
	b.WriteString("Only people who checked in at a [Doorlist](/r/g1jg8mtutu9khhfwc4nxmuhcpftf0pajdhfvsqf5/doorlist) event can write here. ")
	b.WriteString("[Sign the wall](/r/g1jg8mtutu9khhfwc4nxmuhcpftf0pajdhfvsqf5/regulars$help&func=Sign)\n\n")
	if len(notes) == 0 {
		b.WriteString("*The wall is still clean.*\n")
		return b.String()
	}
	for i := len(notes) - 1; i >= 0 && i >= len(notes)-showLast; i-- {
		n := notes[i]
		s := n.author.String()
		b.WriteString("> " + sanitize.InlineText(n.text) + "\n>\n> — " + s[:8] + "…" + s[len(s)-4:] +
			" · " + strconv.Itoa(n.visits) + " event(s) · " + n.at.UTC().Format("2 Jan 2006") + "\n\n")
	}
	return b.String()
}
