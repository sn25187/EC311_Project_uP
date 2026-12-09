Project Name: uP
Team Members: Catherine Chen, Zhixin (Lulu) Jin, Samuel Norton, Kevin Shin
Link to Video:

Project Overview: the project goal was to emulate the Intel 4004 microprocessor and surrounding system on the Nexys A7 FPGA. On the FPGA side of implementation, Verilog descriptions of the Intel 4004 were written using the 4004's datasheet and assembly handbook as a basis.

To load programs onto the FPGA, a python assembler and UART transmitter was written to convert assembly code into machine code, before sending it to the FPGA. Additional Verilog modules were written to receive UART transmission and load it into the emulated processor's ROM. This required us to slightly break from intel's ROM design as it now needed to be writable, but overall this was a minor change. 

How to Use:

Code Overview: