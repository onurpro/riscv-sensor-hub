# Archived milestones

Early bring-up firmware, kept as it was when each milestone worked. These
target older hardware (64-256 byte BRAM, RV32I without M) and the old
per-folder build (`make -f ../../Makefile` no longer applies), so they are
not expected to build or run against the current bitstream as-is.

Several of them link `_start` by file order rather than pinning it to
address 0 -- see `common/link.ld` for the fix.
