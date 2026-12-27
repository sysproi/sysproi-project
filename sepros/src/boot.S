.code16

# BIOS Reader
# ????_C -b- Count
# ????_S -w- Sector
# ????_E -b- Segment
# ????_B -w- Base
# ????_D -b- Device
# Device not found => default
.equ HEAD_C, 1
.equ HEAD_S, 2
.equ HEAD_E, 0
.equ HEAD_B, 0x7e00

_start:
	.initializeSegmentRegister:
		xorw %ax, %ax
		movw %ax, %ds
		movw %ax, %es
		movw %ax, %fs
		movw $0xb800, %ax
		movw %ax, %gs

	.saveBootDrive:
		movb %dl, bootDrive

	.previousRead:
		movb $0x02, %ah
		xorb %ch, %ch
		xorb %dh, %dh
		movb bootDrive, %dl
	
	.readHead:
		movb $HEAD_C, %al
		movw $HEAD_B, %bx
		movb $HEAD_S, %cl
		
		movw $HEAD_E, %si
		xchgw %si, %ax
		movw %ax, %es
		xchgw %si, %ax

		int $0x13
		jc .error

	ljmp $HEAD_E, $HEAD_B

.error:
	movb $'H', %gs:(0x00)
	movb $0x07, %gs:(0x01)
	cli
	hlt
	jmp .

bootDrive:
	.space 1

.org 510	
.word 0xAA55
