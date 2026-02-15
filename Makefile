# STAR ASCEND - NES Build (CC65)
CC = cc65
CA = ca65
LD = ld65
CFG = nes.cfg
TARGET = star_ascend.nes

C_SRC = star_ascend.c
ASM_SRC = crt0.s chr_data.s

C_ASM = star_ascend.s.gen
OBJS = crt0.o star_ascend.o chr_data.o

all: $(TARGET)

# C -> assembly -> object
star_ascend.o: $(C_SRC)
	$(CC) -Oi -t none --cpu 6502 -o $(C_ASM) $(C_SRC)
	$(CA) -o $@ $(C_ASM)

# Assembly -> object
crt0.o: crt0.s
	$(CA) -o $@ $<

chr_data.o: chr_data.s
	$(CA) -o $@ $<

# Link (with CC65 runtime library for 'none' target)
RTLIB = /usr/local/Cellar/cc65/2.19/share/cc65/lib/none.lib

$(TARGET): $(OBJS) $(CFG)
	$(LD) -C $(CFG) -o $@ $(OBJS) $(RTLIB)

clean:
	rm -f $(OBJS) $(C_ASM) $(TARGET)

run: $(TARGET)
	open -a Mesen $(TARGET)

.PHONY: all clean run
