KDIR ?= /lib/modules/$(shell uname -r)/build
CROSS_COMPILE ?=
ADDR ?= 0

.PHONY: all clean disasm locate
all:
	$(MAKE) -C "$(KDIR)" M="$(CURDIR)" modules

clean:
	$(MAKE) -C "$(KDIR)" M="$(CURDIR)" clean

disasm: all
	$(CROSS_COMPILE)objdump -drS -j .init.text hello.ko

locate: all
	$(CROSS_COMPILE)addr2line -e hello.ko -j .init.text -f -i "$(ADDR)"
