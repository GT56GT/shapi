//go:build !unix

package main

// raiseNofileLimit is a no-op on platforms without POSIX rlimits.
func raiseNofileLimit() {}
