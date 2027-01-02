bits 64

%include "mkdbg.asm"

_start:
	clc
	call dbg.cftest ;cftest:13

	jmp $

dbg:
	MKDBG .cftest, .serialOutput
