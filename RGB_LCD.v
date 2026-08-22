`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 2026/07/27 14:47:02
// Design Name: 
// Module Name: RGB_LCD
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


module RGB_LCD(
    input           sys_clk,
    input           sys_reset_n,
    input [7:0]     sec,
    input [7:0]     min,
    input [7:0]     hour,
    input [7:0]     day,
    input [7:0]     mon,
    input [7:0]     year, 

    //RGB LCD接口
    output          lcd_de,     //LCD数据使能信号
    output          lcd_hs,     //LCD 行同步信号
    output          lcd_vs,     //LCD 场同步信号
    output          lcd_clk,    //LCD 像素时钟
    inout   [23:0]  lcd_rgb,    //LCD RGB888颜色数据（LCD既要接受要显示的数据，同时未显示时要输出自己的型号相关数据）
    output          lcd_rst,
    output          lcd_bl

    );

wire    [15:0]  lcd_id;         //LCD屏ID
wire            lcd_pclk;       //LCD像素时钟
wire    [10:0]  pixel_xpos;     //当前像素点横坐标
wire    [10:0]  pixel_ypos;     //当前像素点纵坐标
wire    [10:0]  h_disp;         //LCD屏水平分辨率
wire    [10:0]  v_disp;         //LCD屏垂直分辨率
wire    [23:0]  pixel_data;     //像素数据
wire    [23:0]  lcd_rgb_o;      //输出的像素数据
wire    [23:0]  lcd_rgb_i;      //输入的像素数据



//像素数据方向切换 inout类型的变量无法自主生成输入或者输出BUF
assign lcd_rgb=lcd_de?lcd_rgb_o:{24{1'bz}};
assign lcd_rgb_i=lcd_rgb;

//读LCD ID模块
rd_id rd_id_u(
    .clk(sys_clk),
    .reset_n(sys_reset_n),
    .lcd_rgb(lcd_rgb_i),
    .lcd_id(lcd_id)
);

//时钟分频模块
clk_div clk_div_u (
    .clk(sys_clk),
    .reset_n(sys_reset_n),
    .lcd_id(lcd_id),
    .lcd_pclk(lcd_pclk)
);

//LCD显示模块
lcd_display lcd_display_u (
    .lcd_pclk(lcd_pclk),
    .reset_n(sys_reset_n),
    .pixel_xpos(pixel_xpos),
    .pixel_ypos(pixel_ypos),
    .h_disp(h_disp),
    .v_disp(v_disp),
    .pixel_data(pixel_data),
    .sec(sec),
    .min(min),
    .hour(hour),
    .day(day),
    .mon(mon),
    .year(year) 
);

//LCD驱动
lcd_driver lcd_driver_u(
    .lcd_pclk(lcd_pclk),
    .reset_n(sys_reset_n),    
    .lcd_id(lcd_id),     
    .pixel_data(pixel_data), 
    .pixel_xpos(pixel_xpos), 
    .pixel_ypos(pixel_ypos), 
    .h_disp(h_disp),     
    .v_disp(v_disp),  
//RGB LCD接口
    .lcd_de(lcd_de),     
    .lcd_hs(lcd_hs),     
    .lcd_vs(lcd_vs),     
    .lcd_bl(lcd_bl),     
    .lcd_clk(lcd_clk),    
    .lcd_rgb(lcd_rgb_o),    
    .lcd_rst (lcd_rst)
);
endmodule
