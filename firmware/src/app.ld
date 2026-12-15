/* noknok USB application linker - CH32V203
 * The application runs UNDER the noknok USB bootloader, so it is linked at the
 * 0x2000 offset (the bootloader occupies the low 8 KB) and the top 16 B of RAM
 * are reserved for the no-init handoff cell at 0x200027F0 (same as the
 * bootloader), so 0xB0 ENTER_BOOTLOADER can pass the magic across a warm reset.
 * Flash is addressed via the 0x00000000 alias (as ch32fun does for V20x); the
 * bootloader programs this image to the real 0x08002000 and jumps to 0x00002000.
 * Since DEV-102 (Dec 2026): FLASH ends at 0x7E00 (layout 4 has the stage-1 control
 * block at 0x7E00), and a 20-byte app header sits at a FIXED app base + 0x200,
 * just past the vector table (0xFC B): stage-1 2.1.0 reads it at every boot to
 * decide whether to arm the watchdog (three strikes, ADR-017).
 */

ENTRY( InterruptVector )
MEMORY
{
  FLASH (rx) : ORIGIN = 0x00002000, LENGTH = 0x5E00    /* app region (0x2000 .. 0x7E00) */
  EXT (rx)   : ORIGIN = 0x08008000, LENGTH = 192K      /* extended flash (unused here)  */
  RAM (xrw)  : ORIGIN = 0x20000000, LENGTH = 10224     /* 10 KB - 16 B (handoff cell)   */
}
SECTIONS
{
  .init :
  {
   _sinit = .;
   . = ALIGN(4);
   KEEP(*(SORT_NONE(.init)))
   . = ALIGN(4);
   _einit = .;
  } >FLASH AT>FLASH
  ASSERT( (ADDR(.init) & 0x3FF) == 0, "vector table must start on a 1 KB boundary" )
  /* noknok app header (DEV-102): {"NKA1", "V203", 4, version, flags} at app base + 0x200.
   * The explicit AT() keeps the load address equal to the address. */
  .app_hdr ORIGIN(FLASH) + 0x200 : AT(ORIGIN(FLASH) + 0x200)
  {
   KEEP(*(.app_hdr))
  } >FLASH
  ASSERT( SIZEOF(.init) <= 0x200, "vector table has grown into the app header slot" )
  ASSERT( ADDR(.app_hdr) == ORIGIN(FLASH) + 0x200 && LOADADDR(.app_hdr) == ADDR(.app_hdr) && SIZEOF(.app_hdr) == 20,
          "app header must be 20 bytes at app base + 0x200" )
  .text :
  {
   . = ALIGN(4);
   *(.text)
   *(.text.*)
   *(.rodata)
   *(.rodata*)
   *(.gnu.linkonce.t.*)
   . = ALIGN(4);
  } >FLASH AT>FLASH
  .fini :
  {
   KEEP(*(SORT_NONE(.fini)))
   . = ALIGN(4);
  } >FLASH AT>FLASH
  PROVIDE( _etext = . );
  PROVIDE( _eitcm = . );
  .preinit_array :
  {
   PROVIDE_HIDDEN (__preinit_array_start = .);
   KEEP (*(.preinit_array))
   PROVIDE_HIDDEN (__preinit_array_end = .);
  } >FLASH AT>FLASH
  .init_array :
  {
   PROVIDE_HIDDEN (__init_array_start = .);
   KEEP (*(SORT_BY_INIT_PRIORITY(.init_array.*) SORT_BY_INIT_PRIORITY(.ctors.*)))
   KEEP (*(.init_array EXCLUDE_FILE (*crtbegin.o *crtbegin?.o *crtend.o *crtend?.o ) .ctors))
   PROVIDE_HIDDEN (__init_array_end = .);
  } >FLASH AT>FLASH
  .fini_array :
  {
   PROVIDE_HIDDEN (__fini_array_start = .);
   KEEP (*(SORT_BY_INIT_PRIORITY(.fini_array.*) SORT_BY_INIT_PRIORITY(.dtors.*)))
   KEEP (*(.fini_array EXCLUDE_FILE (*crtbegin.o *crtbegin?.o *crtend.o *crtend?.o ) .dtors))
   PROVIDE_HIDDEN (__fini_array_end = .);
  } >FLASH AT>FLASH
  .ctors :
  {
   KEEP (*crtbegin.o(.ctors))
   KEEP (*crtbegin?.o(.ctors))
   KEEP (*(EXCLUDE_FILE (*crtend.o *crtend?.o ) .ctors))
   KEEP (*(SORT(.ctors.*)))
   KEEP (*(.ctors))
  } >FLASH AT>FLASH
  .dtors :
  {
   KEEP (*crtbegin.o(.dtors))
   KEEP (*crtbegin?.o(.dtors))
   KEEP (*(EXCLUDE_FILE (*crtend.o *crtend?.o ) .dtors))
   KEEP (*(SORT(.dtors.*)))
   KEEP (*(.dtors))
  } >FLASH AT>FLASH
  .dalign :
  {
   . = ALIGN(4);
   PROVIDE(_data_vma = .);
  } >RAM AT>FLASH
  .dlalign :
  {
   . = ALIGN(4);
   PROVIDE(_data_lma = .);
  } >FLASH AT>FLASH
  .data :
  {
   . = ALIGN(4);
   __global_pointer$ = . + 0x3fc;
   *(.gnu.linkonce.r.*)
   *(.data .data.*)
   *(.gnu.linkonce.d.*)
   . = ALIGN(8);
   *(.sdata .sdata.*)
   *(.sdata2*)
   *(.gnu.linkonce.s.*)
   . = ALIGN(8);
   *(.srodata.cst16)
   *(.srodata.cst8)
   *(.srodata.cst4)
   *(.srodata.cst2)
   *(.srodata .srodata.*)
   . = ALIGN(4);
   PROVIDE( _edata = .);
  } >RAM AT>FLASH
  .bss :
  {
   . = ALIGN(4);
   PROVIDE( _sbss = .);
   *(.sbss*)
   *(.gnu.linkonce.sb.*)
   *(.bss*)
   *(.gnu.linkonce.b.*)
   *(COMMON*)
   . = ALIGN(4);
   PROVIDE( _ebss = .);
  } >RAM
  PROVIDE( _end = _ebss);
  PROVIDE( end = . );
  PROVIDE( _eusrstack = ORIGIN(RAM) + LENGTH(RAM));   /* = 0x200027F0 (handoff cell just above) */
  /DISCARD/ : {
   *(.note .note.*)
   *(.eh_frame .eh_frame.*)
   *(.comment .comment.*)
   *(.ARM.extab* .gnu.linkonce.armextab.*)
   *(.ARM.exidx*)
  }
}
