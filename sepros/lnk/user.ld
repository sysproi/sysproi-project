ENTRY(0x8400)

SECTIONS
{
	. = 0x8400;

	.bss  : { *(.bss) *(COMMON) }
	.text : { *(.text) }
	.data : { *(.data) }

	/DISCARD/ : { *(.comment) }
}
