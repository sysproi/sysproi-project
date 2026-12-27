.code16

_start:
	xorw %ax, %ax
	movw %ax, %ds
	movw %ax, %es
	movw %ax, %fs
	movw %ax, %ss
	movw $0xb800, %ax
	movw %ax, %gs
	movw $0x7c00, %sp

	movb $'H', %gs:(0)
	movb $0x07, %gs:(1)

	cli
	hlt
	jmp .
