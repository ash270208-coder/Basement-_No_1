`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 2026/07/27 14:53:21
// Design Name: 
// Module Name: rd_id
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


module rd_id( clk,reset_n,lcd_rgb,lcd_id);
input               clk;
input               reset_n;
input [23:0]        lcd_rgb;
output reg [15:0]   lcd_id;

reg rd_flag;


//获取LCD ID    M2:B7  M1:G7    M0:R7
always @(posedge clk or negedge reset_n) begin
    if(!reset_n)begin
        rd_flag<=1'b0;
        lcd_id<=16'd0;
    end
    else begin
        if(rd_flag<=1'b0)begin
            rd_flag<=1'b1;
            case ({lcd_rgb[7],lcd_rgb[15],lcd_rgb[23]})
                3'b000: lcd_id<=16'h4342;    //4.3'  RGB LCD   RES:480x272
                3'b001: lcd_id<=16'h7084;    //7'    RGB LCD   RES:800x480
                3'b010: lcd_id<=16'h7016;    //7'    RGB LCD   RES:1024x600
                3'b100: lcd_id<=16'h4384;    //4.3'  RGB LCD   RES:800x480
                3'b101: lcd_id<=16'h1018;    //10'   RGB LCD   RES:1280x800
                default: lcd_id<=16'h0;
            endcase
        end
    end
    
end
endmodule
