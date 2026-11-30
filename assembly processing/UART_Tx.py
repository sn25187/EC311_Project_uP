import serial

# CUSTOMIZABLES
prgm = "binout.txt" # mahcine code program file name
serPort = 'COM3' # serial port
baudrate = 115200 
timeout = 1 # unit: seconds

# Initialize the serial port 
ser = serial.Serial(serPort, baudrate=baudrate, timeout=timeout)

lines = []
with open(prgm, "r", encoding="utf-8") as file:
    lines = [l.strip() for l in file]


numBytes = len(lines)

if(numBytes > 4096):
    raise ValueError("assembly file too large!!")

# find the upper half and the lower half
higher = int(numBytes/256)
lower = numBytes % 256

higher = bin(higher)[2:].zfill(8)
lower = bin(lower)[2:].zfill(8)

# turn each into a binary number, then turn them into raw bytes, then write to serial
ser.write(bytes([int(higher, 2)])) 
ser.write(bytes([int(lower, 2)])) 

#ok moving on to actual data
for byte in lines:
    if(len(byte) != 0):
        ser.write(bytes([int(byte, 2)])) 

ser.flush() # ensure all bits have left before closing serial
ser.close()