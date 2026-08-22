`timescale 1ns / 1ps
module top_module(
    input clk, 
    input btnS,
    input btnL, 
    input [9:0] sw,
    output [6:0] sseg,
    output dp,
    output [3:0] an
    );
    wire tick, start_pulse, reset_pulse;
    wire [3:0] S1, S0, M1, M0;
    
    clk_div c0(.clk(clk), .tick(tick));
    stopwatch s0(.clk(clk), .tick(tick), .btnS(start_pulse), .btnL(reset_pulse), .sw_mode(sw[9:8]),
        .sw_preset_tens(sw[7:4]), .sw_preset_ones(sw[3:0]),
        .M0(M0), .M1(M1), .S0(S0), .S1(S1));
        
    display di0(.clk(clk), .M0(M0), .M1(M1), .S0(S0), .S1(S1), .sseg(sseg), .an(an), 
        .dp(dp));
        
    debouncer deStart(.clk(clk), .btn(btnS), .pulse(start_pulse));
    debouncer deReset(.clk(clk), .btn(btnL), .pulse(reset_pulse));
endmodule

module clk_div(
    input clk,
    output reg tick
);
    reg [19:0] count = 0;
    always @(posedge clk) begin
        if(count == 999999) begin
            count <= 0; tick <= 1;
        end
        else begin 
            count <= count + 1; 
            tick <= 0; 
        end
    end
endmodule

module display (
    input clk,
    input [3:0] M0, M1, S0, S1,
    output reg [6:0] sseg,
    output reg [3:0] an,
    output dp
);
    reg [16:0] ref = 0;
    reg [3:0] dig;
    
    assign dp = (an == 4'b1011) ? 0: 1;
    always @ (posedge clk) ref <= ref + 1;
    
    always @(*) begin
        case (ref [16:15])
            2'b00: begin an = 4'b1110; dig = M0; end
            2'b01: begin an = 4'b1101; dig = M1; end
            2'b10: begin an = 4'b1011; dig = S0; end
            2'b11: begin an = 4'b0111; dig = S1; end
        endcase
        
        case (dig)
            4'd0: sseg = 7'b1000000;
            4'd1: sseg = 7'b1111001;
            4'd2: sseg = 7'b0100100;
            4'd3: sseg = 7'b0110000;
            4'd4: sseg = 7'b0011001;
            4'd5: sseg = 7'b0010010;
            4'd6: sseg = 7'b0000010;
            4'd7: sseg = 7'b1111000;
            4'd8: sseg = 7'b0000000;
            4'd9: sseg = 7'b0010000;
            default: sseg = 7'b1111111;
        endcase 
    end
endmodule

module stopwatch(
    input clk, tick, btnS, btnL,
    input [1:0] sw_mode,
    input [3:0] sw_preset_tens, sw_preset_ones,
    output reg [3:0] M0=0, M1=0, S0=0, S1=0
);

    reg run = 0;

    wire up = (sw_mode == 2'b00 || sw_mode == 2'b10);
    wire [3:0] lt = (sw_preset_tens > 9) ? 9 : sw_preset_tens;
    wire [3:0] lo = (sw_preset_ones > 9) ? 9 : sw_preset_ones;
    wire [15:0] time_now = {S1, S0, M1, M0};

    always @(posedge clk) begin
        if (btnL) begin
            run <= 0;
            case (sw_mode)
                2'b00: {S1, S0, M1, M0} <= 16'h0000;
                2'b01: {S1, S0, M1, M0} <= 16'h9999;
                2'b10: {S1, S0, M1, M0} <= {lt, lo, 8'h00};
                2'b11: {S1, S0, M1, M0} <= {lt, lo, 8'h00};
            endcase
        end
        else if (btnS) begin
            run <= ~run;
        end
        else if (run && tick && up && (time_now == 16'h9999)) begin
            run <= 0;
        end
        else if (run && tick && !up && (time_now == 16'h0000)) begin
            run <= 0;
        end
        else if (run && tick && up) begin
            if (M0 == 9) begin
                M0 <= 0;
                if (M1 == 9) begin
                    M1 <= 0;
                    if (S0 == 9) begin
                        S0 <= 0;
                        S1 <= S1 + 1;
                    end else begin
                        S0 <= S0 + 1;
                    end
                end else begin
                    M1 <= M1 + 1;
                end
            end else begin
                M0 <= M0 + 1;
            end
        end
        else if (run && tick && !up) begin
            if (M0 == 0) begin
                M0 <= 9;
                if (M1 == 0) begin
                    M1 <= 9;
                    if (S0 == 0) begin
                        S0 <= 9;
                        S1 <= S1 - 1;
                    end else begin
                        S0 <= S0 - 1;
                    end
                end else begin
                    M1 <= M1 - 1;
                end
            end else begin
                M0 <= M0 - 1;
            end
        end
    end
endmodule

module debouncer(
    input clk,
    input btn,
    output pulse
);
    reg [2:0] shift = 3'b000;
    always @(posedge clk) begin
        shift <= {shift[1:0], btn};
    end  
    assign pulse = (shift == 3'b001);    
endmodule
