# hex2bin.py - convert Intel HEX to a binary text file, one byte per line
HEX_FILE = "program.hex"
OUT_FILE = "binout.txt"
SIZE = 4096          # same size as the assembler's binout.txt (4004 ROM = 4096 bytes)

mem = [0] * SIZE
with open(HEX_FILE) as f:
    for n, line in enumerate(f, 1):
        line = line.strip()
        if not line:
            continue
        if line[0] != ":":
            raise ValueError(f"line {n}: missing ':'")
        raw = bytes.fromhex(line[1:])
        count, addr, rtype = raw[0], (raw[1] << 8) | raw[2], raw[3]
        data = raw[4:4 + count]
        if sum(raw) & 0xFF != 0:
            raise ValueError(f"line {n}: bad checksum")
        if rtype == 0x01:          # end-of-file record
            break
        if rtype != 0x00:
            continue               # ignore other record types
        for i, b in enumerate(data):
            if addr + i >= SIZE:
                raise ValueError(f"line {n}: address beyond {SIZE} bytes")
            mem[addr + i] = b

with open(OUT_FILE, "w") as out:
    for b in mem:
        out.write(f"{b:08b}\n")

print(f"Wrote {SIZE} lines to {OUT_FILE}")