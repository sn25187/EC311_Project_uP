# Project Name: uP
#### Team Members: Catherine Chen, Zhixin (Lulu) Jin, Samuel Norton, Kevin Shin
#### Link to Video: TODO: LINK VIDEO

# Project Overview
the project goal was to emulate the Intel 4004 microprocessor and surrounding system on the Nexys A7 FPGA. On the FPGA side of implementation, Verilog descriptions of the Intel 4004 were written using the 4004's datasheet and assembly handbook as a basis.

To load programs onto the FPGA, a python assembler and UART transmitter was written to convert assembly code into machine code, before sending it to the FPGA. Additional Verilog modules were written to receive UART transmission and load it into the emulated processor's ROM. This required us to slightly break from intel's ROM design as it now needed to be writable, but overall this was a minor change. 

# How to Run
> Make sure the FPGA is fully set up before transmiting machine code


## ON PC
ASSSEMBLER (EC311_Project_uP\assembly processing\Assembler.py)
- requires
	- Python
	- a file named "asm.txt" in the directory, as assembly input code
- will output "binout.txt" into the directory as machine code output

---

UART TRANSMITTER (EC311_Project_uP\assembly processing\UART_Tx.py)
- software requirements:
	- Python
	- pyserial
	- a file named "binout.txt" in the directory, as machine code input
- serial requirements
	- make sure COM4 on your computer is connected to the FPGA. If that's not possible, you can edit the serPort variable's value to match the correct serial port
	- make sure the port listed is using baud rate 9.6 kHz. You can check and edit it in Device Manager
- simply run this file to begin the UART transmission process

## ON FPGA
Once turned on, the FPGA will wait for the machine code and sample when it when it senses data at its serial port. You can press the middle pushbutton on the FPGA to reset ROM in case you need to rewrite it. 

---
OUTPUTS (LEDs)
- the 4 output lines connected to chips 8, 9, and 10 of ROM are connected to the left-most 12 LEDs, and values can be written to these ports. 

- TODO: are there more details to add?

# Code Overview
...assembly processing/
- Assmebler.py
	- translates assembly code into machine code
- UART_Tx.py
	- transmits machine code from the PC to the FPGA through serial

.../EC311_Microprocessor.srcs/sources_1
/new/
- UART_Rx.v
	- samples instructions through the onboard USB port and organizes it into bytes
- Loader.v
	- loads instructions into ROM
	- lets the proccessor know when all loading is complete
- TODO: OTHER FILES

# Additional Notes
## AI Usage
AI was used to help us understand the microprocessor's structure and how the intel4004 instruction set worked. After we understood the strcutre, we designed the funtions, inputs, and outputs for the modules. The design was then given to AI to check for critical mistakes. After that, we scripted the modules, asking AI for syntax and logic help when we got stuck. AI was also used to generate testing assembly code as well as the results we could expect, which we edited for minor mistakes and to fit our assemly dialect. 

TODO: someone pls review this ^^
## Assembly Dialect
- include ":" after labels
- when mentioning register pairs, the numerical part must come before "P"
- must include "HALT: JUN HALT" at the end of the program if you wish to terinate it, as the 4004 instruction set has no HLT instruction. 