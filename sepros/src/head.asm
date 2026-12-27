; Code

bits 16

_start:
	xor ax, ax
	mov ds, ax
	mov es, ax
	mov ss, ax
	mov sp, 0x7c00

	mov ax, 0xffff ; for A20 Test
	mov fs, ax
	mov ax, 0xb800 ; for VGA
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

	;sub dx, 4
	;mov bl, 'K'
	;call serialOutput

	call openA20
	call cftest

	jmp goProtected

.error:
	cli
	hlt
	jmp $

%macro MKDBG 2
%1:
	mov dx, CTOOL_SERIAL_DEBUG
	jc %%.cftest__fail

	%%.cftest__success:
		mov bl, '.'
		call %2
		ret

	%%.cftest__fail:
		mov bl, 'F'
		call %2
		cli
		hlt
		jmp $

%2:
	%%.waitTransmitEmpty:
		add dx, 5
		in al, dx
		and al, 0x20
		jz %%.waitTransmitEmpty
	sub dx, 5
	mov al, bl
	out dx, al
	ret
%endmacro

MKDBG cftest, serialOutput

openA20:
	in al, 0x92
	or al, 2
	out 0x92, al

	nop
	nop

	.mebibyteNonLoopbackTest:
		mov byte [0x500], 0xea
		mov byte [fs:0x510], 0xae
		cmp byte [0x500], 0xae
		jnz .success
		
		.failure:
			stc ; Fail
			ret

	.success:
		clc
		ret

goProtected:
	cli

	lgdt [gdt.ptr]

	mov eax, cr0
	or eax, 1
	mov cr0, eax

	jmp 8:.protected

bits 32
	.protected:
		mov ax, 0x10
		mov ds, ax
		mov es, ax
		mov fs, ax
		mov gs, ax
		mov ss, ax
		mov esp, 0x7c00
		jmp pstart

pstart:
	clc
	call prot.cftest

	cli
	hlt
	jmp $

; Data
gdt:
	.null:
		dq 0x0000000000000000
	.protected:
		dq 0x00CF9A000000FFFF ; ring0 code
		dq 0x00CF92000000FFFF ; ring0 code
	.end:
	
	.ptr:
		dw .end - .null - 1
		dd .null

prot:
	MKDBG .cftest, .serialOutput
