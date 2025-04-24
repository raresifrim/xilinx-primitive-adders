
module fast_adder#(
    parameter N = 128
)(
    input logic [N-1:0] A,B,
    input logic CI,
    output logic [N-1:0] S,
    output logic CO
);

 initial assert (N%4 == 0);
 
 localparam lastCarry = N/4;
 logic [lastCarry:0] CarryOuts;
 assign CarryOuts[0] = CI;
 
 genvar i; 
 generate
    for(i=0;i<N/4;i=i+1) begin
        fast_adder4b fa_inst(.A(A[i*4+3:i*4]),
                             .B(B[i*4+3:i*4]),
                             .CI(CarryOuts[i]),
                             .S(S[i*4+3:i*4]),
                             .CO(CarryOuts[i+1]));
    end
 endgenerate
 
 assign CO = CarryOuts[lastCarry];
 
endmodule

//regsitered adder on both input and ouput
module fastreg_adder#(
    parameter N=64
)(
    input clk, ce, reset,
    input wire [N-1:0] A,B,
    input wire CI,
    output reg [N-1:0] S,
    output reg CO
);
    
 reg CIreg;
 reg [N-1:0] Areg, Breg;;
 wire [N-1:0] Sreg;
 wire COreg;
 
 fast_adder #(.N(N)) fa_inst (.A(Areg), .B(Breg), .CI(CIreg), .S(Sreg), .CO(COreg));
 
 always_ff @(posedge clk) begin
    if(reset) begin
        S <= 0;
        CO <= 0;
        Areg <= 0;
        Breg <= 0;
        CIreg <= 0;
    end
    else if(ce) begin
        Areg <= A;
        Breg <= B;
        CIreg <= CI;
        S <= Sreg;
        CO <= COreg;
    end
end
 

endmodule