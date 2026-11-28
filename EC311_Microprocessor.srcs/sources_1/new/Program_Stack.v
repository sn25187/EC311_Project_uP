module Program_Stack(
    // Timing signals
    input clk,
    input [2:0] phase, // part of machine instruction cycle
    input cycle, // 0 = first, 1 = second machine cycle of the instruction

    // Control signals
    input reset,
    input inc_inhibit, // 1 = skip the A3 increment (second cycle of JIN)

    // Data signals
    input [2:0] operation, // what operation is being run
    input [3:0] dataIn, // from internal bus (sampled in M1/M2)
    output reg [3:0] dataOut, // to internal bus (valid in A1/A2/A3, 0 otherwise)
    output outputEnable // high when this block is driving the bus
);

    // phases
    localparam PH_A1 = 3'd0, 
               PH_A2 = 3'd1,
               PH_A3 = 3'd2,
               PH_M1 = 3'd3,
               PH_M2 = 3'd4;
    // operations
    localparam OP_NONE = 3'd0,
               OP_JUN  = 3'd1,   // 2-word: 12-bit jump
               OP_JMS  = 3'd2,   // 2-word: 12-bit call
               OP_BBL  = 3'd3,   // return
               OP_JLOW = 3'd4;   // JCN / ISZ (taken) / JIN: replace low 8 bits only

    reg [1:0] stackPointer;
    reg [11:0] stack [0:3];
    wire [1:0] nextStack = stackPointer + 2'd1;
    wire [11:0] programCounter = stack[stackPointer];

    reg [3:0] hiHold; // parked address [11:8] from the first JUN/JMS word

    always @(posedge clk) begin
        if (reset) begin
            stackPointer <= 2'd0;
            hiHold <= 4'd0;
            stack[0] <= 12'd0;
            stack[1] <= 12'd0;
            stack[2] <= 12'd0;
            stack[3] <= 12'd0;
        end
        else begin
            case (phase)
                // PC increments after the address has gone out, every instruction cycle
                PH_A3: begin
                    if (!inc_inhibit)
                        stack[stackPointer] <= stack[stackPointer] + 12'd1;
                end

                // M1: second-cycle address bits [7:4]
                PH_M1: if (cycle == 1'b1) begin
                    case (operation)
                        OP_JUN: begin
                            stack[stackPointer][7:4] <= dataIn;
                            stack[stackPointer][11:8] <= hiHold;
                        end
                        OP_JMS: begin
                            stack[nextStack][7:4] <= dataIn;
                            stack[nextStack][11:8] <= hiHold;
                        end
                        OP_JLOW: 
                            stack[stackPointer][7:4] <= dataIn;  // page bits untouched
                        default: ;
                    endcase
                end

                // M2: first-cycle OPA / second-cycle address bits [3:0]
                PH_M2: begin
                    if (cycle == 1'b0) begin
                        if (operation == OP_JUN || operation == OP_JMS)
                            hiHold <= dataIn;                         // address [11:8], parked
                        else if (operation == OP_BBL)
                            stackPointer <= stackPointer - 2'd1;      // return address already in place
                    end
                    else begin
                        case (operation)
                            OP_JUN: 
                                stack[stackPointer][3:0] <= dataIn;
                            OP_JMS: begin
                                stack[nextStack][3:0] <= dataIn;
                                stackPointer <= nextStack;   // commit the push last
                            end
                            OP_JLOW: 
                                stack[stackPointer][3:0] <= dataIn;
                            default: ;
                        endcase
                    end
                end
                default: ;
            endcase
        end
    end

    // Address output: low nibble first, high nibble last
    always @(*) begin
        case (phase)
            PH_A1: 
                dataOut = programCounter[3:0];
            PH_A2: 
                dataOut = programCounter[7:4];
            PH_A3: 
                dataOut = programCounter[11:8];
            default: 
                dataOut = 4'b0000;
        endcase
    end

    assign outputEnable = (phase == PH_A1) || (phase == PH_A2) || (phase == PH_A3);
endmodule