`timescale 1ns / 1ps

module fast_adder4b(
    input logic [3:0] A,B,
    input logic CI,
    output logic [3:0] S,
    output logic CO
);

 logic [3:0] P, G;
 logic [3:0] CarryOuts;
 
 assign P = A ^ B;
 assign G = A & B;
 assign CO = CarryOuts[3];
 
 CARRY4 CARRY4_inst (
      .CO(CarryOuts),         // 4-bit carry out
      .O(S),           // 4-bit carry chain XOR data out
      .CI(CI),         // 1-bit carry cascade input
      .CYINIT(0),      // 1-bit carry initialization
      .DI(G),         // 4-bit carry-MUX data in
      .S(P)            // 4-bit carry-MUX select input
   );

endmodule

//regsitered adder on the output
module fastreg_adder4b(
    input clk, ce, reset,
    input logic [3:0] A,B,
    input logic CI,
    output logic [3:0] S,
    output logic CO
);

 logic [3:0] Stemp;
 logic COtemp;
 fast_adder4b fa_inst(.A(A), .B(B), .CI(CI), .S(Stemp), .CO(COtemp));
 
 always_ff @(posedge clk) begin
    if(reset) begin
        S <= 0;
        CO <= 0;
    end
    else if(ce) begin
        S <= Stemp;
        CO <= COtemp;
    end
end
 

endmodule

