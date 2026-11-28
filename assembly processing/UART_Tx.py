import serial
import time

# CUSTOMIZABLES
prgm = "binout.txt" # mahcine code program file name
serPort = 'COM3' # serial port
baudrate = 9600 # TODO: update later to fit the FPGA clk
timeout = 1 # unit: seconds

# Initialize the serial port 
ser = serial.Serial(serPort, baudrate=baudrate, timeout=timeout)

with open(prgm, "r", encoding="utf-8") as file:
    # calculate the number of bytes the FPGA should be expecting
    numBytes = sum(1 for _ in file)

    if(numBytes > 4096):
        raise ValueError("assembly file too large!!")

    # find the upper half and the lower half
    higher = int(numBytes/256)
    lower = numBytes % 256

    # turn them into the right format by:
        # 1. reverse the order of the instruction cuz UART transmits LSB first
        # 2. turn each into binary (and remove "0b" from the left)
        # 3. pad zeros to the left to make sure it's 8 bits long
    higher = bin(higher)[2:].zfill(8)
    lower = bin(lower)[2:].zfill(8)

    # turn each into a binary number, then turn them into raw bytes, then write to serial
    ser.write(bytes([int(higher, 2)])) 
    ser.write(bytes([int(lower, 2)])) 

    #ok moving on to actual data
    for byte in file:
        ser.write(bytes([int(byte.strip(), 2)])) 

ser.flush() # ensure all bits have left before closing serial
ser.close()