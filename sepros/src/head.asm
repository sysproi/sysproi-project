bits 16

_start:
	xor ax, ax
	mov ds, ax
	mov es, ax
	mov fs, ax
	mov ss, ax
	mov sp, 0x7c00
	mov ax, 0xb800
	mov gs, ax

	mov byte [gs:0], 'H'
	mov byte [gs:1], 0x07

	cli
	hlt
	jmp $
