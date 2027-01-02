; src/boot.asm

bits 16

; BIOS Reader
; ????_C -b- Count
; ????_S -w- Sector
; ????_E -b- Segment
; ????_B -w- Base
; ????_D -b- Device
; Device not found => default

HEAD_C equ 3
HEAD_S equ 1
HEAD_E equ 0
HEAD_B equ 0x7e00
HEAD_D equ 0x81

USER_C equ 1
USER_S equ 1
USER_E equ 0
USER_B equ 0x8400
USER_D equ 0x82

_start:
	.initializeSegmentRegister:
		xor ax, ax
		mov ds, ax
		mov es, ax
		mov fs, ax
		mov ax, 0xb800
		mov gs, ax

	.saveBootDrive:
		mov [bootDrive], dl

	jmp .readHead
	.previousRead:
		mov ah, 2
		xor ch, ch
		xor dh, dh
		mov dl, [bootDrive]
		ret
	
	.readHead:
		call .previousRead
		mov al, HEAD_C
		mov bx, HEAD_B
		mov cl, HEAD_S

		mov si, HEAD_E
		xchg si, ax
		mov es, ax
		xchg si, ax

		mov dl, HEAD_D

		int 0x13
		jc .error

	.readUser:
		call .previousRead
		mov al, USER_C
		mov bx, USER_B
		mov cl, USER_S

		mov si, USER_E
		xchg si, ax
		mov es, ax
		xchg si, ax

		mov dl, USER_D

		int 0x13
		jc .error

	jmp far HEAD_E:HEAD_B

.error:
	mov byte [gs:0x00], 'E'
	mov byte [gs:0x01], 0x07
	
	cli
	hlt
	jmp $

bootDrive:
	db 1


times 510 - ($-$$) db 0	
dw 0xAA55
