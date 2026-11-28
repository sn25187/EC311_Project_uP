import warnings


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
PAIR_OPS = {"SRC": 0x21, "FIN": 0x30, "JIN": 0x31}   # opcode | (pair << 1)

# JCN condition bits: 8 = invert, 4 = acc zero, 2 = carry, 1 = test pin zero
#COND_BITS = {"N": 8, "Z": 4, "C": 2, "T": 1}  # what's this for?
#JCN_ALIASES = {"JT": 0x1, "JNT": 0x9, "JC": 0x2, "JNC": 0xA, "JZ": 0x4, "JNZ": 0xC}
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
    return mod


# REMOVE ALL COMMENTS ============================================
cmtRmvd = []
asmConsts = dict()

with open(assemblyFile, "r", encoding="utf-8") as input:
    for line in input:
        if("=" in line and not("*" in line)):
            varName, _, val = line.rpartition("=")
            asmConsts.setdefault(varName.strip(), int(val.strip()))
        else:
            curr = line.partition(";")[0]
            if(len(curr) != 0):
                cmtRmvd.append(curr.strip())
        

# TRANSLATE TO BINARY & FIND ADDRESS OF EACH LABEL ===============

adct = 0 # address counter
labmap = dict() # maps label name to the location in memory
trunct = [] # truncated inputs

# pass 1: find label's values
for line in cmtRmvd:
    if(line[0] == "*"):
        adct = int(line.rpartition("=")[2])
        continue
    label, _, instr = line.rpartition("\t")
    mnemonic, _, mod = instr.partition(" ")

    # if there is a label, add it to the dictionary
    if(label != ''): 
        labmap.setdefault(label, bin(adct)[2:])

    trunct.append(instr)

    if(mnemonic in TWO_BYTE):
        adct += 2
    else:
        adct += 1


# pass 2: turn everything into binary   

temp = [] # stores binary translations
for line in trunct:
    # parse the instruction
    mnemonic, _, mod = line.partition(" ")

    mnemonic = mnemonic.strip()
    mod = mod.strip()

    curr = 0b0

    if(mnemonic in NO_MOD):
        curr = NO_MOD.get(mnemonic)
        curr = bin(curr)[2:]
        temp.append(curr.zfill(8))

    elif(mnemonic in REG_OPS):
        modval = getModVal(mod)
        curr = REG_OPS.get(mnemonic)+int(modval, 2)
        curr = bin(curr)[2:]
        temp.append(curr.zfill(8))

    elif(mnemonic in PAIR_OPS):
        modval = bin(2*int(mod[0]))[2:]
        curr = PAIR_OPS.get(mnemonic)+int(modval, 2)
        curr = bin(curr)[2:]
        temp.append(curr.zfill(8))

    elif(mnemonic in IMM_OPS): 
        modval = bin(int(mod[0]))[2:]
        curr = IMM_OPS.get(mnemonic)+int(modval, 2)
        curr = bin(curr)[2:]
        temp.append(curr.zfill(8))
        
    elif(mnemonic in TWO_BYTE): 
        first, _, second = mod.partition(",")
        
        if(mnemonic == "FIM"):
            first = first[0]
        
        firstval = getModVal(first.strip())
        secondval = getModVal(second.strip())

        curr = TWO_BYTE.get(mnemonic)+int(firstval, 2)
        curr = bin(curr)[2:].zfill(8)
        temp.append(curr)
        temp.append(secondval.zfill(8))

        
    else:
        warnings.warn(f"Mnemonic {mnemonic} is invalid")
    
    

with open("binout.txt", "w", encoding="utf-8") as binout:
    for i in range(0, len(temp)):
        print(temp[i], file=binout)

# * means set the counter to the number it indicates
# $ marks the end of the program when it's at the end of it