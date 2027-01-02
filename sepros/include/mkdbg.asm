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
