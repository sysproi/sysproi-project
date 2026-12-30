; src/head.asm

; Code

bits 16

PML4T_ADDR equ 0x1000
PDPT_ADDR  equ 0x2000
PDT_ADDR   equ 0x3000
PT_ADDR    equ 0x4000

SIZEOF_PAGETAB equ 4096
SIZEOF_PTENTRY equ 8
SIZEOF_PAGE    equ 0x1000

ENTRIES_RERPT equ 512
PT_ADDR_MASK equ 0xffffffffff000
PT_PRESENT equ 1
PT_READABLE equ 2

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
		jnz .success
		
		.failure:
			stc ; Fail
			ret

	.success:
		clc
		ret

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
	mov dword [edi], PDPT_ADDR & PT_ADDR_MASK | PT_PRESENT | PT_READABLE
	
	mov edi, PDPT_ADDR
	mov dword [edi], PDT_ADDR & PT_ADDR_MASK | PT_PRESENT | PT_READABLE

	mov edi, PDT_ADDR
	mov dword [edi], PT_ADDR & PT_ADDR_MASK | PT_PRESENT | PT_READABLE

	mov edi, PT_ADDR
	mov ebx, PT_PRESENT | PT_READABLE
	mov ecx, ENTRIES_RERPT

	.setEntry:
		mov dword [edi], ebx
		add ebx, SIZEOF_PAGE
		add edi, SIZEOF_PTENTRY
		loop .setEntry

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
	call lm.serialOutput ;cftest:9

	cli
	hlt
	jmp $

; Data
gdt:
	.null:
		dq 0x0000000000000000
	.protected:
		dq 0x00CF9A000000FFFF ; ring0 code
		dq 0x00CF92000000FFFF ; ring0 data
	.longmode:
		dq 0x00AF9A000000FFFF ; ring0 code
		dq 0x00AF92000000FFFF ; ring0 data
	.end:
	
	.ptr:
		dw .end - .null - 1
		dd .null

bits 16
real:
	MKDBG .cftest, .serialOutput

bits 32
prot:
	MKDBG .cftest, .serialOutput

bits 64
lm:
	MKDBG .cftest, .serialOutput
