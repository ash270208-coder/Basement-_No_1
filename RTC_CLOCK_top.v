`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 2026/08/14 15:44:12
// Design Name: 
// Module Name: RTC_CLOCK_top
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


module RTC_CLOCK_top(
    input sys_clk,
    input sys_reset_n,
    output scl,
    inout sda,
    //RGB LCD接口
    output          lcd_de,     //LCD数据使能信号
    output          lcd_hs,     //LCD 行同步信号
    output          lcd_vs,     //LCD 场同步信号
    output          lcd_clk,    //LCD 像素时钟
    inout   [23:0]  lcd_rgb,    //LCD RGB888颜色数据（LCD既要接受要显示的数据，同时未显示时要输出自己的型号相关数据）
    output          lcd_rst,
    output          lcd_bl
    
    );

    wire i2c_exec;
    wire bit_ctrl;
    wire i2c_rh_wl;
    wire [7:0] i2c_data_w;
    wire [15:0] i2c_addr;
    wire i2c_done;
    wire i2c_ack;
    wire dri_clk;
    wire [7:0] i2c_data_r;
    wire st_done;
    wire [7:0] sec;
    wire [7:0] min;
    wire [7:0] hour;
    wire [7:0] day;
    wire [7:0] mon;
    wire [7:0] year;
    
    i2c_drive i2c_drive(
        .sys_clk(sys_clk),
        .sys_reset_n(sys_reset_n),
        .i2c_exec(i2c_exec),
        .bit_ctrl(bit_ctrl),
        .i2c_rh_wl(i2c_rh_wl),
        .i2c_data_w(i2c_data_w),
        .i2c_addr(i2c_addr),
        .i2c_done(i2c_done),
        .i2c_ack(i2c_ack),
        .dri_clk(dri_clk),
        .i2c_data_r(i2c_data_r),
        .scl(scl),
        .sda(sda),
        .st_done(st_done)
    );


    PCF8563_ctrl PCF8563_ctrl_u(
        .dri_clk(dri_clk),
        .sys_reset_n(sys_reset_n),
        .i2c_done(i2c_done),
        .i2c_data_r(i2c_data_r),
        .i2c_exec(i2c_exec),
        .i2c_rh_wl(i2c_rh_wl),
        .bit_ctrl(bit_ctrl),
        .i2c_addr(i2c_addr),
        .i2c_data_w(i2c_data_w),
        .sec(sec),
        .min(min),
        .hour(hour),
        .day(day),
        .mon(mon),
        .year(year) 
    );

    RGB_LCD RGB_LCD_u(
        .sys_clk(sys_clk),
        .sys_reset_n(sys_reset_n),
        .sec(sec),
        .min(min),
        .hour(hour),
        .day(day),
        .mon(mon),
        .year(year), 
        .lcd_de(lcd_de),
        .lcd_hs(lcd_hs),
        .lcd_vs(lcd_vs),
        .lcd_clk(lcd_clk),
        .lcd_rgb(lcd_rgb),
        .lcd_rst(lcd_rst),
        .lcd_bl(lcd_bl)
    );



   
endmodule
