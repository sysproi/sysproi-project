.code16

_start:
	cli
	hlt
	jmp .

.org 510
.word 0xAA55
