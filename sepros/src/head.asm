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

	;mov byte [gs:0], 'H'
	;mov byte [gs:1], 0x07

	mov dx, CTOOL_SERIAL_DEBUG

	; +1, 00
	inc dx
	xor al, al
	out dx, al

	; +3, 80
	add dx, 2
	add al, 0x80
	out dx, al

	; +0, 03
	sub dx, 3
	sub al, 0x80 - 3
	out dx, al

	; +1, 00
	inc dx
	xor al, al
	out dx, al

	; +3, 03
	add dx, 2
	add al, 3
	out dx, al

	; +2, C7
	dec dx
	add al, 0xc7 - 3
	out dx, al

	; +4, 0B
	add dx, 2
	sub al, 0x0b - 0xc7
	out dx, al

	.loopbackTest:
		nop
		
		; +4, 1E
		add al, 0x1e - 0xb
		out dx, al

		; +0, AE
		sub dx, 4
		mov al, 0xae
		out dx, al

		nop
		nop

		in al, dx
		cmp al, 0xae
		jnz .error

		; +4, 0F
		add dx, 4
		sub al, 0xae - 0xf
		out dx, al

	sub dx, 4
	mov bl, 'K'
	call serialOutput

	cli
	hlt
	jmp $

.error:
	cli
	hlt
	jmp $

serialOutput:
	.waitTransmitEmpty:
		add dx, 5
		in al, dx
		and al, 0x20
		jz .waitTransmitEmpty
	sub dx, 5
	mov al, bl
	out dx, al
	ret
