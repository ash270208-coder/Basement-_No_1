`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 2026/08/13 16:42:25
// Design Name: 
// Module Name: PCF8563_ctrl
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

//PCF8563芯片和EEPROM不同，EEPROM需要的写数据后等待5ms将数据真正烧入芯片，然后才能再次写，PCF8563不需要
//避雷点
//PCF86853中读出来的8位数据不全是代表数据的有效位，如秒的第8位是VL位，分的第八位是保留位未使用，时和日的第七位第八位都是保留位，这些需要去看相应芯片的手册才能知道
module PCF8563_ctrl
#(
    parameter TIME_INIT = 48'h26_08_15_17_10_00 ,
    parameter MCNT =400_000,
    parameter WR_WAIT_TIME = 250_000
)
(
        input               dri_clk,//不要用系统时钟，若用系统时钟，则i2c_exec只会拉高一个系统时钟周期，根本无法覆盖一个dri_clk周期,dri_clk期间采样到有效i2c_exec的几率很低
                                    //快时钟到慢时钟传递信息是有风险的
        input               sys_reset_n,
        input               i2c_done,
        input [7:0]         i2c_data_r,
        output  reg         i2c_exec,
        output  reg         i2c_rh_wl,
        output              bit_ctrl,
        output reg [15:0]    i2c_addr,
        output reg [7:0]    i2c_data_w,

        //连接RGB
        output reg [7:0]    sec,
        output reg [7:0]    min,
        output reg [7:0]    hour,
        output reg [7:0]    day,
        output reg [7:0]    mon,
        output reg [7:0]    year 

    );

    assign bit_ctrl=1'b0;

    reg [3:0] flow_cnt;
    
    reg [19:0] time_cnt;

   
//一段式状态机
    always @(posedge dri_clk or negedge sys_reset_n) begin
        if(!sys_reset_n) begin
            sec<=8'd0;
            min<=8'd0;
            hour<=8'd0;
            day<=8'd0;
            mon<=8'd0;
            year<=8'd0;
            i2c_exec<=1'd0;
            i2c_rh_wl<=1'd0;
            i2c_addr<=16'd0;
            i2c_data_w<=8'd0;
            flow_cnt<=4'd0;
            time_cnt<=20'd0;
        end
        else begin
            i2c_exec<=1'd0;

            case (flow_cnt) 
                4'd0:begin
                    if(time_cnt==MCNT-1)begin
                        time_cnt<=20'd0;
                        flow_cnt<=4'd1;
                    end
                    else
                        time_cnt<=time_cnt+20'd1;
                end
                4'd1:begin
                    
                        flow_cnt<=4'd2;
                        i2c_exec<=1'b1;
                        if(!i2c_rh_wl) begin
                            i2c_addr<=16'h02;
                            i2c_data_w<=TIME_INIT[7:0];
                        end
                        else begin
                            i2c_addr<=16'h02;
                        end
                
                end
                4'd2:begin
                    
                    if(i2c_done)begin
                        flow_cnt<=4'd3;
                        sec<=i2c_data_r[6:0];
                    end
                    
                end
                4'd3:begin
                    
                        flow_cnt<=4'd4;
                        i2c_exec<=1'b1;
                        if(!i2c_rh_wl) begin
                            i2c_addr<=16'h03;
                            i2c_data_w<=TIME_INIT[15:8];
                        end
                        else begin
                            i2c_addr<=16'h03;
                        end
                
                end
                4'd4:begin
                    
                    if(i2c_done) begin
                        flow_cnt<=4'd5;
                        min<=i2c_data_r[6:0];
                    end
                    
                end
                4'd5:begin
                    
                        flow_cnt<=4'd6;
                        i2c_exec<=1'b1;
                        if(!i2c_rh_wl) begin
                            i2c_addr<=16'h04;
                            i2c_data_w<=TIME_INIT[23:16];
                        end
                        else begin
                            i2c_addr<=16'h04;
                        end
                
                end
                4'd6:begin
                    
                    if(i2c_done) begin
                        flow_cnt<=4'd7;
                        hour<=i2c_data_r[5:0];
                    end
                    
                end
                4'd7:begin
                    
                        flow_cnt<=4'd8;
                        i2c_exec<=1'b1;
                        if(!i2c_rh_wl) begin
                            i2c_addr<=16'h05;
                            i2c_data_w<=TIME_INIT[31:24];
                        end
                        else begin
                            i2c_addr<=16'h05;
                        end
                
                end
                4'd8:begin
                    
                    if(i2c_done) begin
                        flow_cnt<=4'd9;
                        day<=i2c_data_r[5:0];
                    end
                    
                end
                4'd9:begin
                   
                        flow_cnt<=4'd10;
                        i2c_exec<=1'b1;
                        if(!i2c_rh_wl) begin
                            i2c_addr<=16'h07;
                            i2c_data_w<=TIME_INIT[39:32];
                        end
                        else begin
                            i2c_addr<=16'h07;
                        end

                
                end
                4'd10:begin
                   
                    if(i2c_done) begin
                        flow_cnt<=4'd11;
                        mon<=i2c_data_r[4:0];
                    end
                    
                end
                4'd11:begin
                    
                        flow_cnt<=4'd12;
                        i2c_exec<=1'b1;
                        if(!i2c_rh_wl) begin
                            i2c_addr<=16'h08;
                            i2c_data_w<=TIME_INIT[47:40];
                        end
                        else begin
                            i2c_addr<=16'h08;
                        end
                
                end
                4'd12:begin
                    
                    if(i2c_done) begin
                        year<=i2c_data_r;
                        if(!i2c_rh_wl) begin
                            i2c_rh_wl<=1'b1;
                            flow_cnt<=4'd1;
                        end
                        else
                            flow_cnt<=4'd1;
                    end
                    
                end    

             
                
                default:  ;
            endcase
        end
        
    end



endmodule
