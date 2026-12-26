ENTRY(0x7c00)

SECTIONS
{
	. = 0x7c00;

	.bss  : { *(.bss) *(COMMON) }
	.text : { *(.text) }
	.data : { *(.data) }

	/DISCARD/ : { *(.comment) }
}
