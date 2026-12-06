# CUSTOMIZABLES
assemblyFile = "asm.txt"

# CONSTANTS
NO_MOD = {
    "NOP": 0x00,
    "WRM": 0xE0, "WMP": 0xE1, "WRR": 0xE2, "WPM": 0xE3,
    "WR0": 0xE4, "WR1": 0xE5, "WR2": 0xE6, "WR3": 0xE7,
    "SBM": 0xE8, "RDM": 0xE9, "RDR": 0xEA, "ADM": 0xEB,
    "RD0": 0xEC, "RD1": 0xED, "RD2": 0xEE, "RD3": 0xEF,
    "CLB": 0xF0, "CLC": 0xF1, "IAC": 0xF2, "CMC": 0xF3,
    "CMA": 0xF4, "RAL": 0xF5, "RAR": 0xF6, "TCC": 0xF7,
    "DAC": 0xF8, "TCS": 0xF9, "STC": 0xFA, "DAA": 0xFB,
    "KBP": 0xFC, "DCL": 0xFD,
}

REG_OPS = {"INC": 0x60, "ADD": 0x80, "SUB": 0x90, "LD": 0xA0, "XCH": 0xB0}
IMM_OPS = {"BBL": 0xC0, "LDM": 0xD0}
PAIR_OPS = {"SRC": 0x21, "FIN": 0x30, "JIN": 0x31} 
TWO_BYTE = {"JCN":0x10, "FIM":0x20, "JUN":0x40, "JMS":0x50, "ISZ":0x70}

# FUNCTIONS =====================================================

# strips the input
def getModVal(mod):
    if(len(mod) == 0):
        return mod
    if(mod.isdigit()):
        return bin(int(mod))[2:]
    elif(mod in labmap):
        return labmap.get(mod)
    elif(mod in asmConsts):
        return bin(asmConsts.get(mod))[2:]
    elif(mod[0] == '$'):
        return bin(int(mod[1:], 16))[2:]
    elif(mod[0] == '%'):
        return bin(int(mod[1:], 8))[2:]
    else:
        return mod


# REMOVE ALL COMMENTS ============================================
cmtRmvd = []
asmConsts = dict()



# omit comments and cosntants from pass 1 and pass 2
with open(assemblyFile, "r", encoding="utf-8") as input:
    for line in input:
        curr = line.partition(";")[0]
        if(len(curr.strip()) != 0):
            if("=" in curr and not("*" in curr)):
                varName, _, val = curr.rpartition("=")
                asmConsts.setdefault(varName.strip(), int(val.strip()))
            else:
                cmtRmvd.append(curr.strip())

# TRANSLATE TO BINARY & FIND ADDRESS OF EACH LABEL ===============

adct = 0 # address counter
labmap = dict() # maps label name to the location in memory
trunct = [] # truncated inputs

# pass 1: find label's values
for line in cmtRmvd:
    if(line[0] == "*"):
        adct = int(line.rpartition("=")[2])
        trunct.append(line)
        continue
    label, _, instr = line.rpartition(":")
    mnemonic, _, mod = instr.partition(" ")

    # if there is a label, add it to the dictionary
    if(label != ''): 
        labmap.setdefault(label, bin(adct)[2:].zfill(12))

    trunct.append(instr)

    if(mnemonic in TWO_BYTE):
        adct += 2
    else:
        adct += 1

# pass 2: turn everything into binary   
temp = ["00000000"]*4096

adct = 0
for line in trunct:
    if(adct >= 4096):
        raise ValueError("program size too large")

    # parse the instruction
    mnemonic, _, mod = line.partition(" ")

    mnemonic = mnemonic.strip()
    mod = mod.strip()

    curr = 0b0

    if(mnemonic in NO_MOD):
        curr = NO_MOD.get(mnemonic)
        curr = bin(curr)[2:]
        temp[adct] = curr.zfill(8)

    elif(mnemonic in REG_OPS):
        modval = getModVal(mod)
        curr = REG_OPS.get(mnemonic)+int(modval, 2)
        curr = bin(curr)[2:]
        temp[adct] = curr.zfill(8)

    elif(mnemonic in PAIR_OPS):
        modval = bin(2*int(mod[0]))[2:]
        curr = PAIR_OPS.get(mnemonic)+int(modval, 2)
        curr = bin(curr)[2:]
        temp[adct] = curr.zfill(8)

    elif(mnemonic in IMM_OPS): 
        modval = getModVal(mod)
        curr = IMM_OPS.get(mnemonic)+int(modval, 2)
        curr = bin(curr)[2:]
        temp[adct] = curr.zfill(8)
        
    elif(mnemonic in TWO_BYTE): 
        first, _, second = mod.partition(",")
        
        if(mnemonic == "FIM"):
            first = str(int(first.replace("P", ""))*2)
        
        firstval = getModVal(first.strip())
        secondval = getModVal(second.strip())

        if(mnemonic == "JUN" or mnemonic == "JMS"):
            firstval = firstval[:4]
            secondval = firstval[4:]


        if(mnemonic == "JCN" or mnemonic == "ISZ"):
            secondval = secondval.zfill(12)
            if(second.strip() in labmap):
                page = bin(adct+2)[2:].zfill(12)[:4]
                if(secondval[:4] != page):
                    raise ValueError(f"Error in {line}: target address {second} must be in page {page}, but it points to page {secondval[:4]}")
                else:
                    secondval = secondval[4:]

        curr = TWO_BYTE.get(mnemonic)+int(firstval, 2)
        curr = bin(curr)[2:].zfill(8)
        temp[adct] = curr.zfill(8)
        adct += 1
        temp[adct] = secondval.zfill(8)
    elif(line[0] == "*"):
        adct = int(line.rpartition("=")[2])
        continue
    else:
        if(len(mnemonic) != 0):
            raise ValueError(f"Invalid Mnemonic: {mnemonic}")

    adct += 1


with open("binout.txt", "w", encoding="utf-8") as binout:
    for i in range(0, len(temp)):
        print(temp[i], file=binout)