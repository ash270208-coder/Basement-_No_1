`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 2026/07/27 15:29:12
// Design Name: 
// Module Name: clk_div
// Project Name: 
// Target Devices: 
// Tool Versions: 
// Description: 
// 
// Dependencies: 
// 
// Revision:
// Revision 0.01 - File Created
// Additional Comments:
// 
//////////////////////////////////////////////////////////////////////////////////


module clk_div(clk,reset_n,lcd_id,lcd_pclk);
input           clk;
input           reset_n;
input [15:0]    lcd_id;
output reg      lcd_pclk;

//不同像素的屏幕在一秒刷新60次的情况下所需要的时钟频率不同
reg clk_25m;
reg clk_12_5m;
reg div_4_cnt;

//时钟2分频 输出25MHz时钟
always @(posedge clk or negedge reset_n) begin
    if(!reset_n)
        clk_25m<=1'b0;
    else 
        clk_25m<=~clk_25m;
    
end

//时钟4分频 输出12.5MHz时钟
always @(posedge clk or negedge reset_n) begin
    if(!reset_n)begin
        clk_12_5m<=1'b0;
        div_4_cnt<=1'b0;
    end
    else begin
        div_4_cnt<=div_4_cnt+1'b1;
        if(div_4_cnt == 1'b1)
            clk_12_5m<=~clk_12_5m;
    end
end

always @(*) begin
    case (lcd_id)
        16'h4342:lcd_pclk=clk_12_5m;
        16'h7084:lcd_pclk=clk_25m;
        16'h7016:lcd_pclk=clk;
        16'h4384:lcd_pclk=clk_25m;
        16'h1018:lcd_pclk=clk;
        default: lcd_pclk=0;
    endcase
end

endmodule
