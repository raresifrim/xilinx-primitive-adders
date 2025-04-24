`timescale 1ns / 1ps

module adder4b_tb();
    
    logic [3:0] A,B;
    logic [3:0] A_reg,B_reg;
    logic CI;
    logic [3:0] S;
    logic [3:0] S_reg;
    logic CO, CO_reg;
    logic clk, ce, reset;
    
    fast_adder4b fast_adder4b_inst (.A(A), .B(B), .CI(CI), .S(S), .CO(CO));
    
    fastreg_adder4b fastreg_adder4b_inst (.clk(clk), .ce(ce), .reset(reset), 
                                          .A(A_reg), .B(B_reg), .CI(CI), 
                                          .S(S_reg), .CO(CO_reg));
                                            
                                            
    integer i,j,i_reg,j_reg;
    logic [4:0] result;
    logic [4:0] gold;
    logic [4:0] result_reg;
    logic [4:0] gold_reg;
    
    assign result = {CO,S};
    assign result_reg = {CO_reg,S_reg};
    assign gold = A + B + CI;
    
    //generate clk
    always #5 clk = ~clk;
    
    //model sequential adder
    always_ff @(posedge clk)
        gold_reg = A_reg + B_reg + CI;
    
    //test combinational adder
    initial begin
       #0 CI = 1;
       for (i=0;i<=4'hF;i=i+1) begin
        for(j=0;j<=4'hF;j=j+1) begin
            A = i; 
            B = j;
            #1 $display("RESULT VS EXPECTED: %d vs %d", result, gold);
            if(result != gold) begin
                $display("ERROR detected for %d + %d -> %d", i,j,result);
                $finish;       
            end
       end
       end
    end
    
    
    //test sequential adder
    initial begin
       #0 clk = 0; ce=1; reset=0;
       for (i_reg=0; i_reg<=4'hF; i_reg=i_reg+1) begin
        for(j_reg=0; j_reg<=4'hF; j_reg=j_reg+1) begin
            @(negedge clk);
            A_reg = i_reg; 
            B_reg = j_reg;
            @(posedge clk);
            #1 
            $display("RESULT VS EXPECTED: %d vs %d", result_reg, gold_reg);
            if(result_reg != gold_reg) begin
                $display("ERROR detected for %d + %d -> %d", i_reg,j_reg, result);
                $finish;       
            end
       end
       end
    end
    
endmodule


module adder_nb_tb();
    
    localparam N = 128;
    logic [N-1:0] MAX_VAL = {N{1'b1}};
    
    logic [N-1:0] A_reg,B_reg;
    logic CI_reg;
    logic [N-1:0] S_reg;
    logic CO_reg;
    logic clk, ce, reset;
    
    fastreg_adder #(.N(N)) fastreg_adder_inst (.clk(clk), .ce(ce), .reset(reset), 
                                      .A(A_reg), .B(B_reg), .CI(CI_reg), 
                                       .S(S_reg), .CO(CO_reg));
                                                                                    
    logic [N-1:0] i_reg;
    logic [N-1:0] j_reg;
    logic [N-1:0] Atemp, Btemp;
    logic CItemp;
    logic [N:0] result_reg;
    logic [N:0] gold_reg;
    
    assign result_reg = {CO_reg,S_reg};
    
    //generate clk
    always #5 clk = ~clk;
    
    //model clocked adder
    always_ff @(posedge clk) begin
        Atemp <= A_reg;
        Btemp <= B_reg;
        CItemp <= CI_reg;
        gold_reg = Atemp + Btemp + CItemp;
    end
    
    initial begin
        
       #0 clk = 0; ce=1; reset=0; CI_reg=0;
       for (i_reg=MAX_VAL-N; i_reg<=MAX_VAL; i_reg=i_reg+1) begin
        for(j_reg=0; j_reg<=MAX_VAL; j_reg=j_reg+1) begin
            @(negedge clk);
            A_reg = i_reg; 
            B_reg = j_reg;
            
            @(posedge clk);
            #1 
            $display("RESULT VS EXPECTED: %d vs %d", result_reg, gold_reg);
            
            if(result_reg != gold_reg) begin
                $display("ERROR detected for %d + %d -> %d", i_reg, j_reg, result_reg);
                $finish;       
            end
       end
       end
    end
    
endmodule


module adder_pipe_tb();
    
    localparam N = 128;
    logic [N-1:0] MAX_VAL = {N{1'b1}};
    
    logic [N-1:0] A,B;
    logic CI;
    logic [N-1:0] S;
    logic CO;
    logic clk, ce, reset;
    
    pipe_adder #(.N(N)) pipe_adder_inst (.clk(clk), .ce(ce), 
                                         .A(A), .B(B), .CI(CI), 
                                         .S(S), .CO(CO));
    
    
    delay_line #(.WIDTH(N+1),
                 .LENGTH(N/8 - 1) 
                 ) result_pipe(
                    clk, ce,
                    sum, expected
                 );
                                                                                    
    logic [N-1:0] i_reg;
    logic [N-1:0] j_reg;
    logic [N:0] result;
    logic [N:0] sum, expected;
    
    assign result = {CO,S};
    
    //generate clk
    always #5 clk = ~clk;
    
    //prepare expected result and push it into the delay line
    always_ff @(negedge clk)
        sum = A + B + CI;
    
    initial begin
       #0 clk = 0; ce=1; reset=0; CI=0;
       #100; //wait for global reset to kick in
       
       for (i_reg=MAX_VAL-N; i_reg<=MAX_VAL; i_reg=i_reg+1) begin
        for(j_reg=0; j_reg<=MAX_VAL; j_reg=j_reg+1) begin
            @(negedge clk);
            A = i_reg; 
            B = j_reg;
            
            @(posedge clk);
            #1 
            $display("RESULT VS EXPECTED: %d vs %d", result, expected);
            
            //here we compare current output with expected output
            if(result != expected) begin
                $display("ERROR detected for %d + %d -> %d", i_reg, j_reg, result);
                $finish;       
            end
       end
       end
    end
    
endmodule

module dyn_pipe_tb();
    
    localparam N = 128;
    localparam PIPE = 32;
    logic [N-1:0] MAX_VAL = {N{1'b1}};
    
    logic [N-1:0] A,B;
    logic CI;
    logic [N-1:0] S;
    logic CO;
    logic clk, ce, reset;
    
    pipe_dyn_adder #(.N(N),.PIPE(PIPE)) pipe_dyn_adder_inst (
                                         .clk(clk), .ce(ce), 
                                         .A(A), .B(B), .CI(CI), 
                                         .S(S), .CO(CO));
    
    
    delay_line #(.WIDTH(N+1),
                 .LENGTH(N/PIPE - 1) 
                 ) result_pipe(
                    clk, ce,
                    sum, expected
                 );
                                                                                    
    logic [N-1:0] i_reg;
    logic [N-1:0] j_reg;
    logic [N:0] result;
    logic [N:0] sum, expected;
    
    assign result = {CO,S};
    
    //generate clk
    always #5 clk = ~clk;
    
    //prepare expected result and push it into the delay line
    always_ff @(negedge clk)
        sum = A + B + CI;
    
    initial begin
       #0 clk = 0; ce=1; reset=0; CI=0;
       #100; //wait for global reset to kick in
       
       for (i_reg=MAX_VAL-N; i_reg<=MAX_VAL; i_reg=i_reg+1) begin
        for(j_reg=0; j_reg<=MAX_VAL; j_reg=j_reg+1) begin
            @(negedge clk);
            A = i_reg; 
            B = j_reg;
            
            @(posedge clk);
            #1 
            $display("RESULT VS EXPECTED: %d vs %d", result, expected);
            
            //here we compare current output with expected output
            if(result != expected) begin
                $display("ERROR detected for %d + %d -> %d", i_reg, j_reg, result);
                $finish;       
            end
       end
       end
    end
    
endmodule
