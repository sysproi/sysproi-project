; src/head.asm

; Code

%include "mkdbg.asm"

bits 16

PML4T_ADDR equ 0x1000
PDPT_ADDR  equ 0x2000
PDT_ADDR   equ 0x3000

SIZEOF_PAGETAB equ 4096*3 / 4
SIZEOF_PAGE    equ 0x1000

PDT_HUGE_ADDR_MASK equ 0
PT_ADDR_MASK equ 0xffffffffff000

PT_PRESENT equ 1
PT_READABLE equ 2
PT_PS equ (1 << 7)
PT_US equ (1 << 2)

section .text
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
	call real.cftest ;cftest:1

	jmp goProtected

.error:
	cli
	hlt
	jmp $

openA20:
	call .mebibyteNonLoopbackTest
	jnc .ok

	; INT 0x15
	mov ax, 0x2403
	int 0x15
	jc .kbc

	test ah, ah
	jnz .kbc

	mov ax, 0x2402
	int 0x15
	jc .kbc
	test ah, ah
	jnz .kbc
	test al, al
	jnz .ok

	mov ax, 0x2401
	int 0x15
	jc .kbc
	test ah, ah
	jnz .kbc
	
	call .mebibyteNonLoopbackTest
	jnc .ok

	; kbc
	.kbc:
		cli

		call .kbc__wait
		mov al, 0xad
		out 0x64, al

		call .kbc__wait
		mov al, 0xd0
		out 0x64, al

		call .kbc__wait2
		in al, 0x60
		push ax

		call .kbc__wait
		mov al, 0xd1
		out 0x64, al

		call .kbc__wait
		pop ax
		or al, 2
		out 0x60, al

		call .kbc__wait
		mov al, 0xae
		out 0x64, al

		call .kbc__wait
		sti

		call .mebibyteNonLoopbackTest
		jnc .ok
		jmp .fastA20Gate

		.kbc__wait:
			in al, 0x64
			test al, 2
			jnz .kbc__wait
			ret

		.kbc__wait2:
			in al, 0x64
			test al, 1
			jz .kbc__wait2
			ret

	.fastA20Gate:
		in al, 0x92
		or al, 2
		out 0x92, al

	call .mebibyteNonLoopbackTest
	jc .error

	.mebibyteNonLoopbackTest:
		nop
		nop
		
		mov byte [0x500], 0xea
		mov byte [fs:0x510], 0xae
		cmp byte [0x500], 0xae
		jnz .ok

.error:
	stc
	ret

.ok:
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
	call prot.cftest ;cftest:2

	cli
	mov al, 0xff
	out 0x21, al
	out 0xa1, al
	
	call checkCpuid
	call prot.cftest ;cftest:3

	call checkCpuidExtensions
	call prot.cftest ;cftest:4

	call checkCpuidLongMode
	call prot.cftest ;cftest:5

	.disablePaging32:
		mov eax, cr0
		and eax, ~(1 << 31)
		mov cr0, eax
		clc
	call prot.cftest ;cftest:6

	call createPagetable
	call prot.cftest ;cftest:7

	.enableFlags:
		mov eax, PML4T_ADDR
		mov cr3, eax
		
		; PAE
		mov eax, cr4
		or eax, (1 << 5)
		mov cr4, eax

		; LME
		mov ecx, 0xc0000080
		rdmsr
		or eax, (1 << 8)
		wrmsr

		; PG
		mov eax, cr0
		or eax, (1 << 31)
		mov cr0, eax
		
		clc
	call prot.cftest ;cftest:8

	push 0x18
	push .longmode
	retf

bits 64
	.longmode:
		mov ax, 0x20
		mov ds, ax
		mov es, ax
		mov ss, ax
		mov rsp, 0x7c00
		jmp lstart

bits 32
checkCpuid:
	pushfd
	pop eax

	mov ecx, eax
	xor eax, (1 << 21)

	push eax
	popfd
	pushfd
	pop eax

	xor eax, ecx
	jnz stateset.ok
	jmp stateset.fail

checkCpuidExtensions:
	mov eax, 0x80000000
	cpuid
	cmp eax, 0x80000001
	jnb stateset.ok
	jmp stateset.fail

checkCpuidLongMode:
	mov eax, 0x80000001
	cpuid
	test edx, (1 << 29)
	jnz stateset.ok
	jmp stateset.fail

createPagetable:
	mov edi, PML4T_ADDR
	xor eax, eax
	mov ecx, SIZEOF_PAGETAB
	rep stosd

	mov edi, PML4T_ADDR
	mov dword [edi], PDPT_ADDR & PT_ADDR_MASK | PT_PRESENT | PT_READABLE | PT_US
	
	mov edi, PDPT_ADDR
	mov dword [edi], PDT_ADDR & PT_ADDR_MASK | PT_PRESENT | PT_READABLE | PT_US

	mov edi, PDT_ADDR
	mov ecx, PDT_HUGE_ADDR_MASK
	mov edx, ecx
	or edx, PT_PRESENT | PT_READABLE | PT_PS | PT_US
	mov dword [edi], edx
	add ecx, 0x200000
	mov edx, ecx
	or edx, PT_PRESENT | PT_READABLE | PT_PS | PT_US
	mov dword [edi + 8], edx

	invlpg [0x000000]
	invlpg [0x200000]

	jmp stateset.ok

stateset:
	.ok:
		clc
		ret
	.fail:
		stc
		ret

bits 64
lstart:
	clc
	call lm.cftest ;cftest:9

	mov rax, rsp
	mov dword [rel tss.rsp0_lo], eax
	mov dword [rel tss.ist1_lo], eax
	shr rax, 32
	mov dword [rel tss.rsp0_hi], eax
	mov dword [rel tss.ist1_hi], eax
	mov word [rel tss.iopb], tss.end - tss
	clc
	call lm.cftest ;cftest:10

	lea rdi, [rel gdt.tss]
	mov eax, (tss.end - tss - 1) & 0xffff
	mov [rdi], ax
	lea rax, [rel tss]
	mov [rdi + 2], ax
	shr rax, 16
	mov [rdi + 4], al
	mov byte [rdi + 5], 0x89
	mov byte [rdi + 6], 0x00
	mov byte [rdi + 7], 0x00
	shr rax, 8
	mov [rdi + 8], eax
	mov dword [rdi + 12], 0
	clc
	call lm.cftest ;cftest:11

	lgdt [rel gdt.ptr64]

	mov ax, 0x38
	ltr ax
	clc
	call lm.cftest ;cftest:12

	.toUserspace:
		cli
		mov ax, 0x33
		mov ds, ax
		mov es, ax
		push 0x33
		push 0x7c00
		pushfq
		and qword [rsp], ~(1 << 14)
		or  qword [rsp],  (3 << 12)
		push 0x2b
		push 0x8400
		iretq

; Data
section .data
gdt:
	.null:
		; 0x00
		dq 0x0000000000000000
	.protected:
		; 0x08, 0x10
		dq 0x00CF9A000000FFFF ; ring0 code
		dq 0x00CF92000000FFFF ; ring0 data
	.longmode:
		; 0x18, 0x20
		dq 0x00AF9A000000FFFF ; ring0 code
		dq 0x00AF92000000FFFF ; ring0 data
		; 0x28, 0x30
		dq 0x00AFFA000000FFFF ; ring3 code
		dq 0x00AFF2000000FFFF ; ring3 data
	.tss: ; reserved
		; 0x38, 0x40
		dq 0x0000000000000000
		dq 0x0000000000000000
	.end:
	
	.ptr:
		dw .end - .null - 1
		dd .null
	.ptr64:
		dw .end - .null - 1
		dq .null

tss:
	.reserved0: resd 1
	
	.rsp0_lo: resd 1
	.rsp0_hi: resd 1
	.rsp1_lo: resd 1
	.rsp1_hi: resd 1
	.rsp2_lo: resd 1
	.rsp2_hi: resd 1

	.reserved1: resd 2

	.ist1_lo: resd 1
	.ist1_hi: resd 1
	.ist2_lo: resd 1
	.ist2_hi: resd 1
	.ist3_lo: resd 1
	.ist3_hi: resd 1
	.ist4_lo: resd 1
	.ist4_hi: resd 1
	.ist5_lo: resd 1
	.ist5_hi: resd 1
	.ist6_lo: resd 1
	.ist6_hi: resd 1
	.ist7_lo: resd 1
	.ist7_hi: resd 1

	.reserved2: resd 2
	.iopb: resw 1

	.pad: resw 1

	.end:

bits 16
real:
	MKDBG .cftest, .serialOutput

bits 32
prot:
	MKDBG .cftest, .serialOutput

bits 64
lm:
	MKDBG .cftest, .serialOutput
