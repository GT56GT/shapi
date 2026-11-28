//go:build unix

package main

import (
	"log"

	"golang.org/x/sys/unix"
)

// raiseNofileLimit lifts RLIMIT_NOFILE to the hard cap so a 2000-goroutine
// pool does not starve on open sockets. Soft-only raise: the hard limit is
// the kernel ceiling and cannot be exceeded without privilege.
func raiseNofileLimit() {
	var lim unix.Rlimit
	if err := unix.Getrlimit(unix.RLIMIT_NOFILE, &lim); err != nil {
		log.Printf("[api] getrlimit failed: %v", err)
		return
	}
	if lim.Cur >= lim.Max {
		return
	}
	target := lim
	target.Cur = target.Max
	if err := unix.Setrlimit(unix.RLIMIT_NOFILE, &target); err != nil {
		// Non-fatal: containers often cap the hard limit below what we want.
		log.Printf("[api] setrlimit nofile failed: %v (cur=%d max=%d)", err, lim.Cur, lim.Max)
		return
	}
	log.Printf("[api] nofile raised %d -> %d", lim.Cur, target.Cur)
}
