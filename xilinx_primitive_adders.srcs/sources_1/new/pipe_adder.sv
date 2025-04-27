`timescale 1ns / 1ps

//this adder takes N as an arbitrary width for the addition
//and splits the addition into M stages as M = N/8
//where each stage contains an 8-bit adders
module pipe_adder#(
    parameter N = 128,
    //YES => only compress A and B into same pipe regs
    //ALL => compress A and B into same pipe regs and input regs
    //NO  => let vivado place A and B as it sees fit
    parameter string COMPRESSED_PIPE = "ALL"
)(
    input logic clk, ce,
    input logic [N-1:0] A,B,
    input logic CI,
    output logic [N-1:0] S,
    output logic CO
);
 
 //only pipeline every 8-bit adder (compatible with both ultrascale + 7-series)
 //we limit up to 17 stages because of the delay line => max 17*8=136-bit adder  
 initial begin
    assert(N % 8 == 0);
    assert(N / 8 <= 17);
    assert(COMPRESSED_PIPE == "YES" || COMPRESSED_PIPE == "ALL" || COMPRESSED_PIPE == "NO");
 end
 
 //register for initial inputs 
 logic [N-1:0] A_reg,B_reg;
 logic CI_reg; 
 
 localparam stages = N/8;
   
 logic [stages-1:0] CarryOuts_pipe;
 wire [stages-1:0] CarryOuts_wire;
 assign CarryOuts_wire[0] = CI_reg;
 
 wire [7:0] A_pipe [0:stages-1];
 wire [7:0] B_pipe [0:stages-1];
 wire [7:0] S_pipe [0:stages-1];
 
 genvar i;
 generate
    //register initial inputs
    if(COMPRESSED_PIPE == "ALL") begin
        delay_line_compressed #(
                    .WIDTH(N),
                    .LENGTH(1) 
                    ) AB0_pipe(
                    .clk(clk), .ce(ce),
                    .DATA_IN1(A), .DATA_OUT1(A_reg),
                    .DATA_IN2(B), .DATA_OUT2(B_reg));
        
        delay_line #(.WIDTH(1),
                    .LENGTH(1) 
                    ) C0_pipe(
                    clk, ce,
                    CI, CI_reg);
    end
    else begin
        delay_line #(.WIDTH(N),
                    .LENGTH(1) 
                    ) A0_pipe(
                    clk, ce,
                    A, A_reg);
                      
        delay_line #(.WIDTH(N),
                    .LENGTH(1) 
                    ) B0_pipe(
                    clk, ce,
                    B, B_reg);
                    
        delay_line #(.WIDTH(1),
                    .LENGTH(1) 
                    ) C0_pipe(
                    clk, ce,
                    CI, CI_reg);
    end
    
    for(i=0;i<stages;i=i+1) begin
        if(COMPRESSED_PIPE == "YES" || COMPRESSED_PIPE == "ALL") begin
            delay_line_compressed #(.WIDTH(8),
                                    .LENGTH(i))
                                  AB_pipe(
                                    clk, ce,
                                    A_reg[8*i+7:8*i],
                                    A_pipe[i],
                                    B_reg[8*i+7:8*i],
                                    B_pipe[i]  
                                  );
        end 
        else begin
            delay_line #(.WIDTH(8),
                     .LENGTH(i) 
                    ) A_pipe(
                      clk, ce,
                      A_reg[8*i+7:8*i],
                      A_pipe[i]);
                      
            delay_line #(.WIDTH(8),
                     .LENGTH(i) 
                    ) B_pipe(
                      clk, ce,
                      B_reg[8*i+7:8*i],
                      B_pipe[i]);

        end
    end
    
    
    for(i=0;i<stages;i=i+1) begin
       delay_line #(.WIDTH(8),
                     .LENGTH(stages-i-1) 
                    ) S_pipe(
                      clk, ce,
                      S_pipe[i],
                      S[8*i+7:8*i]);
    end
    
    for(i=0;i<stages-1;i=i+1) begin
        delay_line #(.WIDTH(1),
                     .LENGTH(1) 
                    ) CO_pipe(
                      clk, ce,
                      CarryOuts_pipe[i],
                      CarryOuts_wire[i+1]);
    end
    
    for(i=0;i<stages;i=i+1) begin 
        fast_adder #(.N(8)) fa_inst(.A(A_pipe[i]),
                                    .B(B_pipe[i]),
                                    .CI(CarryOuts_wire[i]),
                                    .S(S_pipe[i]),
                                    .CO(CarryOuts_pipe[i]));
    end
 endgenerate
 
 assign CO = CarryOuts_pipe[stages-1];


endmodule


//this pipelined adder takes N as the adder width
//and PIPE as the pipe width of the stage
//example N=128,PIPE=32 
//  -> 128-bit adder with 32-bit stages
//  -> 4 pipeline stages
//  -> 32-bit adders per stage 
module pipe_dyn_adder#(
    parameter N = 128,
    parameter PIPE = 32,
    //YES => only compress A and B into same pipe regs
    //ALL => compress A and B into same pipe regs and input regs
    //NO  => let vivado place A and B as it sees fit
    parameter string COMPRESSED_PIPE = "NO"
)(
    input logic clk, ce,
    input logic [N-1:0] A,B,
    input logic CI,
    output logic [N-1:0] S,
    output logic CO
);
 
 //only pipeline if N and PIPE are compatible
 //should only use pipe width multiple of 4 
 //we limit up to 17 stages because of the delay line  
 initial begin
    assert(N % PIPE == 0);
    assert(N / PIPE <= 17);
    assert(PIPE % 4 == 0);
    assert(COMPRESSED_PIPE == "YES" || COMPRESSED_PIPE == "ALL" || COMPRESSED_PIPE == "NO");
 end
 
 //register for initial inputs 
 logic [N-1:0] A_reg,B_reg;
 logic CI_reg; 
 
 localparam stages = N/PIPE;
 localparam MAX_BOUND = PIPE-1;
   
 logic [stages-1:0] CarryOuts_pipe;
 wire [stages-1:0] CarryOuts_wire;
 assign CarryOuts_wire[0] = CI_reg;
 
 wire [MAX_BOUND:0] A_pipe [0:stages-1];
 wire [MAX_BOUND:0] B_pipe [0:stages-1];
 wire [MAX_BOUND:0] S_pipe [0:stages-1];
 
 
 genvar i;
 generate
    //register initial inputs
    if(COMPRESSED_PIPE == "ALL") begin
        delay_line_compressed #(
                    .WIDTH(N),
                    .LENGTH(1) 
                    ) AB0_pipe(
                    .clk(clk), .ce(ce),
                    .DATA_IN1(A), .DATA_OUT1(A_reg),
                    .DATA_IN2(B), .DATA_OUT2(B_reg));
        
        delay_line #(.WIDTH(1),
                    .LENGTH(1) 
                    ) C0_pipe(
                    clk, ce,
                    CI, CI_reg);
    end
    else begin
        delay_line #(.WIDTH(N),
                    .LENGTH(1) 
                    ) A0_pipe(
                    clk, ce,
                    A, A_reg);
                      
        delay_line #(.WIDTH(N),
                    .LENGTH(1) 
                    ) B0_pipe(
                    clk, ce,
                    B, B_reg);
                    
        delay_line #(.WIDTH(1),
                    .LENGTH(1) 
                    ) C0_pipe(
                    clk, ce,
                    CI, CI_reg);
    end
      
    for(i=0;i<stages;i=i+1) begin
        if(COMPRESSED_PIPE == "YES" || COMPRESSED_PIPE == "ALL") begin
            delay_line_compressed #(.WIDTH(PIPE),
                                    .LENGTH(i))
                                  AB_pipe(
                                    clk, ce,
                                    A_reg[PIPE*i+MAX_BOUND:PIPE*i],
                                    A_pipe[i],
                                    B_reg[PIPE*i+MAX_BOUND:PIPE*i],
                                    B_pipe[i]  
                                  );
        end 
        else begin
            delay_line #(.WIDTH(PIPE),
                     .LENGTH(i) 
                    ) A_pipe(
                      clk, ce,
                      A_reg[PIPE*i+MAX_BOUND:PIPE*i],
                      A_pipe[i]);
                      
            delay_line #(.WIDTH(PIPE),
                     .LENGTH(i) 
                    ) B_pipe(
                      clk, ce,
                      B_reg[PIPE*i+MAX_BOUND:PIPE*i],
                      B_pipe[i]);
        end

    end
    
    
    for(i=0;i<stages;i=i+1) begin
       delay_line #(.WIDTH(PIPE),
                     .LENGTH(stages-i-1) 
                    ) S_pipe(
                      clk, ce,
                      S_pipe[i],
                      S[PIPE*i+MAX_BOUND:PIPE*i]);
    end
    
    for(i=0;i<stages-1;i=i+1) begin
        delay_line #(.WIDTH(1),
                     .LENGTH(1) 
                    ) CO_pipe(
                      clk, ce,
                      CarryOuts_pipe[i],
                      CarryOuts_wire[i+1]);
    end
    
    for(i=0;i<stages;i=i+1) begin 
        fast_adder #(.N(PIPE)) fa_inst(.A(A_pipe[i]),
                                    .B(B_pipe[i]),
                                    .CI(CarryOuts_wire[i]),
                                    .S(S_pipe[i]),
                                    .CO(CarryOuts_pipe[i]));
    end
 endgenerate
 
 assign CO = CarryOuts_pipe[stages-1];


endmodule
