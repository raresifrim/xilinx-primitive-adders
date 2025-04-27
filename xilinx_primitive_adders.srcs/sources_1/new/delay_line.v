module delay_line#(
                   parameter WIDTH=17,
                   parameter LENGTH=1 
                   )(
                   input  wire clk, ce,
                   input  wire [WIDTH-1:0] DATA_IN,
                   output wire [WIDTH-1:0] DATA_OUT);

//this module delays a provided input of WIDTH bits by a number of LENGTH cycles
//in order to obtain high frequencies, a resgister is added as the last delay cycle
//this is used to sync the inputs and outputs of the 64bit multiplier modules   

generate
   if(LENGTH == 0) begin
        assign DATA_OUT = DATA_IN; //no delay 
   end
   else if(LENGTH == 1) begin//only one delay cycle => we use a register direclty asit is faster
        
        genvar i;
        for(i=0; i<WIDTH;i=i+1) begin
            FDRE FDRE_inst (
                .Q(DATA_OUT[i]),   // 1-bit output: Data
                .C(clk),   // 1-bit input: Clock
                .CE(ce), // 1-bit input: Clock enable
                .D(DATA_IN[i]),   // 1-bit input: Data
                .R(1'b0)    // 1-bit input: Synchronous reset
            );
        end
        
   end
   else begin //else we use a SRL+REG for fast delay line
        
        wire A3, A2, A1, A0;
        assign {A3, A2, A1, A0} = LENGTH - 2; //we subtract one as last delay cycle will be done through register 
        wire [WIDTH-1:0] SLR_WIRE;            //the second subtract is because the idex starts from 0
       
        genvar i;
        for(i=0; i<WIDTH;i=i+1) begin
            FDRE FDRE_inst (
                .Q(DATA_OUT[i]),   // 1-bit output: Data
                .C(clk),   // 1-bit input: Clock
                .CE(ce), // 1-bit input: Clock enable
                .D(SLR_WIRE[i]),   // 1-bit input: Data
                .R(1'b0)    // 1-bit input: Synchronous reset
            );
        end
        
        for(i=0; i<WIDTH;i=i+1) begin
            SRL16E #(
                .INIT(16'h0000),        // Initial contents of shift register
                .IS_CLK_INVERTED(1'b0)  // Optional inversion for CLK
            )
            SRL16E_inst (
                .Q(SLR_WIRE[i]),  // 1-bit output: SRL Data
                .CE(ce),            // 1-bit input: Clock enable
                .CLK(clk),          // 1-bit input: Clock
                .D(DATA_IN[i]),     // 1-bit input: SRL Data
                // Depth Selection inputs: A0-A3 select SRL depth
                .A0(A0),
                .A1(A1),
                .A2(A2),
                .A3(A3) 
            );
        end
   end
endgenerate
    
endmodule

//a compressed shift register using a single LUT to infer two SRL16 primitives for two given inputs
module delay_line_compressed#(
                   parameter WIDTH=17,
                   parameter LENGTH=1 
                   )(
                   input  wire clk, ce,
                   input  wire [WIDTH-1:0] DATA_IN1,
                   output wire [WIDTH-1:0] DATA_OUT1,
                   input  wire [WIDTH-1:0] DATA_IN2,
                   output wire [WIDTH-1:0] DATA_OUT2);

//this module delays a provided input of WIDTH bits by a number of LENGTH cycles
//in order to obtain high frequencies, a resgister is added as the last delay cycle
//this is used to sync the inputs and outputs of the 64bit multiplier modules   

generate
   if(LENGTH == 0) begin
        assign DATA_OUT1 = DATA_IN1; //no delay 
        assign DATA_OUT2 = DATA_IN2; //no delay 
   end
   else if(LENGTH == 1) begin//only one delay cycle => we use a register direclty asit is faster
        genvar i;
        for(i=0; i<WIDTH;i=i+4) begin
            (*KEEP_HIERARCHY="YES"*) dual_ff4b d4bff_inst(
                    .Q1(DATA_OUT1[i+3:i]),
                    .Q2(DATA_OUT2[i+3:i]),
                    .CE(ce),
                    .CLK(clk),
                    .D1(DATA_IN1[i+3:i]),
                    .D2(DATA_IN2[i+3:i])
                );
        end
   end
   else begin //else we use a SRL+REG for fast delay line
        
        wire [3:0] A;
        assign A = LENGTH - 2; //we subtract one as last delay cycle will be done through register 
        wire [WIDTH-1:0] W1,W2;
        reg [WIDTH-1:0] DATA_REG1, DATA_REG2;
        
        genvar i;
        for(i=0; i<WIDTH;i=i+4) begin
            (*KEEP_HIERARCHY="YES"*) dual_4bdelay 
            d4bdelay_inst(
                    .Q1(W1[i+3:i]),
                    .Q2(W2[i+3:i]),
                    .CE(ce),
                    .CLK(clk),
                    .D1(DATA_IN1[i+3:i]),
                    .D2(DATA_IN2[i+3:i]),
                    .A(A)
            );
        end
        
        always@(posedge clk) begin
            if(ce) begin
                DATA_REG1 <= W1;
                DATA_REG2 <= W2;
            end
        end
        
        assign DATA_OUT1 = DATA_REG1;
        assign DATA_OUT2 = DATA_REG2;
   end
endgenerate
    
endmodule

//create 4-bit dual input delays
//currently optimized for 7-series
(* DONT_TOUCH = "TRUE" *)module dual_4bdelay(
                        input CLK, CE,
                        input [3:0] A,
                        input [3:0] D1, D2,
                        output [3:0] Q1, Q2
                    );
                   
    (*BEL="A5LUT", RLOC = "X0Y0" *) SRL16E #(
                .INIT(16'h0000),        // Initial contents of shift register
                .IS_CLK_INVERTED(1'b0)  // Optional inversion for CLK
            )
            SRL16E_instA5 (
                .Q(Q1[0]),  // 1-bit output: SRL Data
                .CE(CE),            // 1-bit input: Clock enable
                .CLK(CLK),          // 1-bit input: Clock
                .D(D1[0]),     // 1-bit input: SRL Data
                // Depth Selection inputs: A0-A3 select SRL depth
                .A0(A[0]),
                .A1(A[1]),
                .A2(A[2]),
                .A3(A[3]) 
            );
            
    (*BEL="A6LUT", RLOC = "X0Y0" *) SRL16E #(
                .INIT(16'h0000),        // Initial contents of shift register
                .IS_CLK_INVERTED(1'b0)  // Optional inversion for CLK
            )
            SRL16E_instA6 (
                .Q(Q2[0]),  // 1-bit output: SRL Data
                .CE(CE),            // 1-bit input: Clock enable
                .CLK(CLK),          // 1-bit input: Clock
                .D(D2[0]),     // 1-bit input: SRL Data
                // Depth Selection inputs: A0-A3 select SRL depth
                .A0(A[0]),
                .A1(A[1]),
                .A2(A[2]),
                .A3(A[3]) 
            );
    
   (*BEL="B5LUT", RLOC = "X0Y0" *) SRL16E #(
                .INIT(16'h0000),        // Initial contents of shift register
                .IS_CLK_INVERTED(1'b0)  // Optional inversion for CLK
            )
            SRL16E_instB5 (
                .Q(Q1[1]),  // 1-bit output: SRL Data
                .CE(CE),            // 1-bit input: Clock enable
                .CLK(CLK),          // 1-bit input: Clock
                .D(D1[1]),     // 1-bit input: SRL Data
                // Depth Selection inputs: A0-A3 select SRL depth
                .A0(A[0]),
                .A1(A[1]),
                .A2(A[2]),
                .A3(A[3]) 
            );
            
    (*BEL="B6LUT", RLOC = "X0Y0" *) SRL16E #(
                .INIT(16'h0000),        // Initial contents of shift register
                .IS_CLK_INVERTED(1'b0)  // Optional inversion for CLK
            )
            SRL16E_instB6 (
                .Q(Q2[1]),  // 1-bit output: SRL Data
                .CE(CE),            // 1-bit input: Clock enable
                .CLK(CLK),          // 1-bit input: Clock
                .D(D2[1]),     // 1-bit input: SRL Data
                // Depth Selection inputs: A0-A3 select SRL depth
                .A0(A[0]),
                .A1(A[1]),
                .A2(A[2]),
                .A3(A[3]) 
            );
  (*BEL="C5LUT", RLOC = "X0Y0" *) SRL16E #(
                .INIT(16'h0000),        // Initial contents of shift register
                .IS_CLK_INVERTED(1'b0)  // Optional inversion for CLK
            )
            SRL16E_instC5 (
                .Q(Q1[2]),  // 1-bit output: SRL Data
                .CE(CE),            // 1-bit input: Clock enable
                .CLK(CLK),          // 1-bit input: Clock
                .D(D1[2]),     // 1-bit input: SRL Data
                // Depth Selection inputs: A0-A3 select SRL depth
                .A0(A[0]),
                .A1(A[1]),
                .A2(A[2]),
                .A3(A[3]) 
            );
            
    (*BEL="C6LUT", RLOC = "X0Y0" *) SRL16E #(
                .INIT(16'h0000),        // Initial contents of shift register
                .IS_CLK_INVERTED(1'b0)  // Optional inversion for CLK
            )
            SRL16E_instC6 (
                .Q(Q2[2]),  // 1-bit output: SRL Data
                .CE(CE),            // 1-bit input: Clock enable
                .CLK(CLK),          // 1-bit input: Clock
                .D(D2[2]),     // 1-bit input: SRL Data
                // Depth Selection inputs: A0-A3 select SRL depth
                .A0(A[0]),
                .A1(A[1]),
                .A2(A[2]),
                .A3(A[3]) 
            );
    
    (*BEL="D5LUT", RLOC = "X0Y0" *) SRL16E #(
                .INIT(16'h0000),        // Initial contents of shift register
                .IS_CLK_INVERTED(1'b0)  // Optional inversion for CLK
            )
            SRL16E_instD5 (
                .Q(Q1[3]),  // 1-bit output: SRL Data
                .CE(CE),            // 1-bit input: Clock enable
                .CLK(CLK),          // 1-bit input: Clock
                .D(D1[3]),     // 1-bit input: SRL Data
                // Depth Selection inputs: A0-A3 select SRL depth
                .A0(A[0]),
                .A1(A[1]),
                .A2(A[2]),
                .A3(A[3]) 
            );
            
    (*BEL="D6LUT", RLOC = "X0Y0" *) SRL16E #(
                .INIT(16'h0000),        // Initial contents of shift register
                .IS_CLK_INVERTED(1'b0)  // Optional inversion for CLK
            )
            SRL16E_instD6 (
                .Q(Q2[3]),  // 1-bit output: SRL Data
                .CE(CE),            // 1-bit input: Clock enable
                .CLK(CLK),          // 1-bit input: Clock
                .D(D2[3]),     // 1-bit input: SRL Data
                // Depth Selection inputs: A0-A3 select SRL depth
                .A0(A[0]),
                .A1(A[1]),
                .A2(A[2]),
                .A3(A[3]) 
            );
endmodule

//dual 4-bit flip-flops
(*DONT_TOUCH="TRUE"*) module dual_ff4b(
                            input CLK, CE,
                            input [3:0] D1, D2,
                            output [3:0] Q1,Q2 
                            );

    (*BEL="AFF1", RLOC="X0Y0"*) FDRE 
    FDRE_instAFF1 (
                .Q(Q1[0]),   // 1-bit output: Data
                .C(CLK),   // 1-bit input: Clock
                .CE(CE), // 1-bit input: Clock enable
                .D(D1[0]),   // 1-bit input: Data
                .R(1'b0)    // 1-bit input: Synchronous reset
            );
    (*BEL="AFF2", RLOC = "X0Y0"*)FDRE 
    FDRE_instAFF2 (
                .Q(Q2[0]),   // 1-bit output: Data
                .C(CLK),   // 1-bit input: Clock
                .CE(CE), // 1-bit input: Clock enable
                .D(D2[0]),   // 1-bit input: Data
                .R(1'b0)    // 1-bit input: Synchronous reset
            );
    (*BEL="BFF1", RLOC="X0Y0"*)FDRE 
    FDRE_instBFF1 (
                .Q(Q1[1]),   // 1-bit output: Data
                .C(CLK),   // 1-bit input: Clock
                .CE(CE), // 1-bit input: Clock enable
                .D(D1[1]),   // 1-bit input: Data
                .R(1'b0)    // 1-bit input: Synchronous reset
            );
    (*BEL="BFF2", RLOC = "X0Y0"*)FDRE 
    FDRE_instBFF2 (
                .Q(Q2[1]),   // 1-bit output: Data
                .C(CLK),   // 1-bit input: Clock
                .CE(CE), // 1-bit input: Clock enable
                .D(D2[1]),   // 1-bit input: Data
                .R(1'b0)    // 1-bit input: Synchronous reset
            );
    (*BEL="CFF1", RLOC="X0Y0"*)FDRE 
    FDRE_instCFF1 (
                .Q(Q1[2]),   // 1-bit output: Data
                .C(CLK),   // 1-bit input: Clock
                .CE(CE), // 1-bit input: Clock enable
                .D(D1[2]),   // 1-bit input: Data
                .R(1'b0)    // 1-bit input: Synchronous reset
            );
    (*BEL="CFF2", RLOC = "X0Y0"*)FDRE 
    FDRE_instCFF2 (
                .Q(Q2[2]),   // 1-bit output: Data
                .C(CLK),   // 1-bit input: Clock
                .CE(CE), // 1-bit input: Clock enable
                .D(D2[2]),   // 1-bit input: Data
                .R(1'b0)    // 1-bit input: Synchronous reset
            );
    (*BEL="DFF1", RLOC="X0Y0"*)FDRE 
    FDRE_instDFF1 (
                .Q(Q1[3]),   // 1-bit output: Data
                .C(CLK),   // 1-bit input: Clock
                .CE(CE), // 1-bit input: Clock enable
                .D(D1[3]),   // 1-bit input: Data
                .R(1'b0)    // 1-bit input: Synchronous reset
            );
    (*BEL="DFF2", RLOC = "X0Y0"*)FDRE 
    FDRE_instDFF2 (
                .Q(Q2[3]),   // 1-bit output: Data
                .C(CLK),   // 1-bit input: Clock
                .CE(CE), // 1-bit input: Clock enable
                .D(D2[3]),   // 1-bit input: Data
                .R(1'b0)    // 1-bit input: Synchronous reset
            );

endmodule