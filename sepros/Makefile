# Makefile

FCONF ?= config.toml

CTOOL_SERIAL_DEBUG := $(shell tomlq '.tool.serial.debug' $(FCONF))

DIR_SRC ?= src
DIR_LNK ?= lnk
DIR_INC ?= include
DIR_OUT ?= out
DIR_BIN ?= bin
DIR_ELF ?= elf
DIR_DSK ?= dsk
DIR_LOG ?= log
DIR_NOVNC ?= $(HOME)/.config/novnc
DIRS_AUTOGEN ?= $(DIR_OUT) $(DIR_BIN) $(DIR_ELF) $(DIR_DSK) $(DIR_LOG)

FBOOT ?= boot
FHEAD ?= head
FUSER ?= user
DBOOT ?= sepros-boot
DISK_BOOT ?= $(DIR_DSK)/$(DBOOT).img

AS = nasm
SYS_ASFLAGS = -w+all
USR_ASFLAGS ?=
NOV_ASFLAGS = -f elf64 \
	-DCTOOL_SERIAL_DEBUG=$(CTOOL_SERIAL_DEBUG) -I $(DIR_INC)
ASFLAGS = $(SYS_ASFLAGS) $(USR_ASFLAGS) $(NOV_ASFLAGS)

LD = ld.lld
SYS_LDFLAGS =
USR_LDFLAGS ?=
NOV_LDFLAGS =
LDFLAGS = $(SYS_LDFLAGS) $(USR_LDFLAGS) $(NOV_LDFLAGS)

OBJCP = llvm-objcopy
SYS_OBJCPFLAGS =
USR_OBJCPFLAGS ?=
NOV_OBJCPFLAGS = -O binary
OBJCPFLAGS = $(SYS_OBJCPFLAGS) $(USR_OBJCPFLAGS) $(NOV_OBJCPFLAGS)

define COMPILE ?=
	$(AS) $(ASFLAGS) -o $(DIR_OUT)/$(1).o $(DIR_SRC)/$(1).asm
	$(LD) $(LDFLAGS) -T $(DIR_LNK)/$(1).ld -o $(DIR_ELF)/$(1).elf $(DIR_OUT)/$(1).o
	$(OBJCP) -O binary $(DIR_ELF)/$(1).elf $(DIR_BIN)/$(1).bin
endef

define CHECK ?=
	@echo -n "checking $(1) existed... "
	@[ -f $(1) ] && { echo "yes"; } || { echo "no"; exit 1; }
endef

define FCHECK ?=
	@echo -n "checking $(2) size (threshold: $(2))... "
	@[ $$(stat -c%s "$(1)" | tr -d '\n') -gt $(2) ] \
		&& { echo "no"; exit 2; } || { echo "yes"; }
endef

all: ddwrite


clean:
	rm -rf $(DIRS_AUTOGEN)

mkgen: clean
	mkdir -p $(DIRS_AUTOGEN)

reset: mkgen


exist-check:
	$(call CHECK,$(DIR_SRC)/$(FBOOT).asm)
	$(call CHECK,$(DIR_SRC)/$(FHEAD).asm)
	$(call CHECK,$(DIR_SRC)/$(FUSER).asm)
	$(call CHECK,$(DIR_INC)/mkdbg.asm)
	
	$(call CHECK,$(DIR_LNK)/$(FBOOT).ld)
	$(call CHECK,$(DIR_LNK)/$(FHEAD).ld)
	$(call CHECK,$(DIR_LNK)/$(FUSER).ld)
	
check: exist-check


compile: reset check
	$(call COMPILE,$(FBOOT))
	$(call COMPILE,$(FHEAD))
	$(call COMPILE,$(FUSER))


filesize-check: compile
	$(call FCHECK,$(DIR_BIN)/$(FBOOT).bin,512)
	$(call FCHECK,$(DIR_BIN)/$(FHEAD).bin,1536)
	$(call FCHECK,$(DIR_BIN)/$(FUSER).bin,512)

scheck: filesize-check


ddwrite: scheck
	dd if=/dev/zero of=$(DISK_BOOT) bs=512 count=2880
	dd if=$(DIR_BIN)/$(FBOOT).bin of=$(DISK_BOOT) bs=512 count=1 seek=0
	dd if=$(DIR_BIN)/$(FHEAD).bin of=$(DISK_BOOT) bs=512 count=3 seek=1
	dd if=$(DIR_BIN)/$(FUSER).bin of=$(DISK_BOOT) bs=512 count=1 seek=4


run: ddwrite
	qemu-system-x86_64 -S \
		-drive file=$(DISK_BOOT),format=raw,if=ide \
		-m 256M \
		-display vnc=:1 \
		-serial tcp::4444,server,nowait \
		-monitor stdio \
		-D $(DIR_LOG)/qemu.log \
		-d int,cpu_reset,guest_errors

novnc:
	websockify --web=$(DIR_NOVNC) 6080 \
		localhost:5901

ncat:
	ncat 127.0.0.1 4444

.PHONY: all \
	clean mkgen reset \
	exist-check check \
	compile \
	filesize-check scheck \
	ddwrite \
	run novnc ncat
