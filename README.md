# Project Name: uP
#### Team Members: Catherine Chen, Zhixin (Lulu) Jin, Samuel Norton, Kevin Shin
#### Link to Video: https://drive.google.com/file/d/1xe1U5sOBf9dtUnoTJWV_D4lUdw7OZ04G/view?usp=sharing 

# Project Overview
The project goal was to emulate the Intel 4004 microprocessor and surrounding system on the Nexys A7 FPGA. On the FPGA side of implementation, Verilog descriptions of the Intel 4004 were written using the 4004's datasheet and assembly handbook as a basis.

To load programs onto the FPGA, a python assembler and UART transmitter was written to convert assembly code into machine code, before sending it to the FPGA. Additional Verilog modules were written to receive UART transmission and load it into the emulated processor's ROM. This required us to slightly break from intel's ROM design as it now needed to be writable, but overall this was a minor change. 

# How to Run
> Make sure the FPGA is fully set up before transmitting machine code

## ON PC
ASSEMBLER (EC311_Project_uP\assembly processing\Assembler.py)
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
Once turned on, the FPGA will wait for the machine code and sample when it senses data at its serial port. You can press the middle pushbutton on the FPGA to reset ROM in case you need to rewrite it. 

---
OUTPUTS (LEDs)
- the 4 output lines connected to chips 8, 9, and 10 of ROM are connected to the left-most 12 LEDs, and values can be written to these ports. 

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
	- lets the processor know when all loading is complete
- ALU.v
	- obtains 4bit operands from accumulator, temp register and carry from flag register.
	performs basic arithmetic and logical operations with results sent into the internal bus.
- Flags.v
	- stores carry for use within the ALU to affect certain opcode outputs
- Instruction_Decoder.v
	- decodes instruction opcode and operand fields.
	- generates control requests for the ALU, registers, stack, and memory operations.
- Microprocessor.v
	- connects the processor’s internal modules and data bus.
	- coordinates instruction execution using phase-gated control signals.
- Posedge_Detector.v
	- detects a rising transition on an input signal.
	- helps the loader recognize newly received data.
- Program_Stack.v
	- maintains the 12-bit program counter and subroutine return addresses.
	- handles address updates for jumps, subroutine calls, and returns.
- RAM_Chip.v
	- models one 4002-style RAM chip with data memory, status memory, and an output port.
	- saves bank and address selections and performs memory reads and writes.
- RAM.v
	- instantiates the RAM chips in banks.- combines chip outputs into one RAM data output and output-enable signal.
- Register_File.v
  	- contains sixteen 4-bit index registers.
  	-selects one register for reading or writing using selection and enable signals.
- Register.v
	- stores a 4-bit value on the rising clock edge when write enable is active.
	- supports synchronous active-high reset.
- ROM_Chip.v
	- models a 256-byte ROM chip with chip-selection and ROM I/O-port logic.
	- provides an alternative chip-level ROM implementation
- ROM.v
	- provides 4,096 bytes of program storage.
	- accepts program writes during loading and supplies instruction nibbles during execution.
- Timing_Generator.v
	- cycles through the eight processor phases: A1–A3, M1–M2, and X1–X3.
	- generates a synchronization signal during X3.
- Topsheet.v
	- connects the UART receiver, loader, processor, ROM, and RAM.
	- selects loader or processor access to ROM and combines external bus outputs.

# Additional Notes
## AI Usage
AI was used to help us understand the microprocessor's structure and how the intel4004 instruction set worked. After we understood the structure, we designed the functions, inputs, and outputs for the modules. The design was then given to AI to check for critical mistakes. After that, we scripted the modules, asking AI for syntax and logic help when we got stuck. Moreover, we used it to complete some partially written modules, in particular those that required more advancing coding concepts. AI was also used to generate testing assembly code as well as the results we could expect, which we edited for minor mistakes and to fit our assembly dialect. 

## Assembly Dialect
- include ":" after labels
- when mentioning register pairs, the numerical part must come before "P"
- must include "HALT: JUN HALT" at the end of the program if you wish to terminate it, as the 4004 instruction set has no HLT instruction. 
- don't include a START label unless you explicitly reference it with a JUN.