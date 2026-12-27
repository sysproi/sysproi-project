ENTRY(0x7e00)

SECTIONS
{
	. = 0x7e00;

	.bss  : { *(.bss) *(COMMON) }
	.text : { *(.text) }
	.data : { *(.data) }

	/DISCARD/ : { *(.comment) }
}
