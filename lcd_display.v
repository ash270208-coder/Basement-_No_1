`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 2026/07/27 14:53:46
// Design Name: 
// Module Name: lcd_display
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


module lcd_display(
    input                   lcd_pclk,
    input                   reset_n,
    input [7:0]             sec,
    input [7:0]             min,
    input [7:0]             hour,
    input [7:0]             day,
    input [7:0]             mon,
    input [7:0]             year, 
    input [10:0]            pixel_xpos,     //当前像素点横坐标
    input [10:0]            pixel_ypos,     //当前像素点纵坐标
    input [10:0]            h_disp,         //LCD水平分辨率
    input [10:0]            v_disp,         //LCD垂直分辨率
    output  reg [23:0]      pixel_data      //像素数据
    );


//parameter define
parameter WHITE =24'hFFFFFF ;   //白色
parameter BLACK =24'h000000 ;   //黑色
parameter RED   =24'hFF0000 ;   //红色
parameter GREEN =24'h00FF00 ;   //绿色
parameter BLUE  =24'h0000FF ;   //蓝色
parameter INDIGO = 24'h0C567D;//靛蓝
parameter CHIXAING = 24'hFD5354;//赤香

parameter CHAR_X_START = 50;
parameter CHAR_Y_START = 50;
parameter CHAR_WIDTH   =24;
parameter CHAR_HEIGHT = 48;

reg [1151:0] char [0:9];

always @(posedge lcd_pclk) begin
    char[0]<=1152'h000000000000000000000000000000000000000000000000007E0001C3800380C00300E00600600E00700C00301C00381C00381C003818001C38001C38001C38001C38001C38001C38001C38001C38001C38001C38001C38001C1800181C00381C00381C00380C00300E00700600600300E00380C000C380007E00000000000000000000000000000000000000000000;//0的字模
    char[1]<=1152'h000000000000000000000000000000000000000000000000000400000C00001C0003FC00001C00001C00001C00001C00001C00001C00001C00001C00001C00001C00001C00001C00001C00001C00001C00001C00001C00001C00001C00001C00001C00001C00001C00001C00001C00001C00001C00003E0003FFE0000000000000000000000000000000000000000000;//1的字模
    char[2]<=1152'h000000000000000000000000000000000000000000000000007F000183C00600E00C00700C00701C00381C00381C00381E00381E00380E00380000700000700000E00000E00001C0000380000700000E00001C0000380000700000E00001C0000380000700080600080C00181C00103800703FFFF03FFFF03FFFF0000000000000000000000000000000000000000000;//2的字模
    char[3]<=1152'h000000000000000000000000000000000000000000000000007E000183800201C00400E00C00E00C00700E00700E00700600700000700000600000E00000C0000180000700007C000007000001C00000E00000700000300000380000380000380C00381E00381E00381E00301C00700C00600600C003038000FE00000000000000000000000000000000000000000000;//3的字模
    char[4]<=1152'h000000000000000000000000000000000000000000000000000180000380000380000780000F80000B8000138000138000238000638000438000C3800083800103800303800203800603800403800C03801803801803803003803FFFFC0003800003800003800003800003800003800003800003800007C0007FFC000000000000000000000000000000000000000000;//4的字模
    char[5]<=1152'h00000000000000000000000000000000000000000000000007FFF007FFF007FFF00400000400000400000400000400000C00000C00000C00000C00000C7F000CFF800D81E00F00E00E00700C00700000780000380000380000380000380C00381E00381E00381E00301C00700C00700C00E00600C003838000FE00000000000000000000000000000000000000000000;//5的字模
    char[6]<=1152'h000000000000000000000000000000000000000000000000001F8000E0400180600300700600700600700C00000C00001C00001C0000180000180000383F0038FFC039C1E03B00703E00383C00383C001C38001C38001C38001C38001C38001C18001C1C001C1C00180C00380E003807003003806001C1C0007F00000000000000000000000000000000000000000000;//6的字模
    char[7]<=1152'h0000000000000000000000000000000000000000000000000FFFF80FFFF80FFFF00E00300C00201800401800C0100080000180000100000300000200000600000600000C00000C0000180000180000180000380000300000700000700000700000700000F00000F00000F00000F00000F00000F00000F000006000000000000000000000000000000000000000000000;//7的字模
    char[8]<=1152'h000000000000000000000000000000000000000000000000007F000381C00700E00E00700E00701C00381C00381C00381C00381E00381E00300F007007C0E007E1C001FB8000FE0003BF00070FC00E03E00C01E01C00F01C00703800783800383800383800383800381800301C00700C00600600C003818000FE00000000000000000000000000000000000000000000;//8的字模
    char[9]<=1152'h00000000000000000000000000000000000000000000000000FC000383000601800E00C01C00601C00601800703800303800303800383800383800383800383800383C00781C00F81C00B81E01B80F873807FE3801F8380000700000700000700000700000600000E00E00C00E01C00E03800E0700060E0001F800000000000000000000000000000000000000000000;//9的字模
    
end


always @(posedge lcd_pclk or negedge reset_n) begin
    if(!reset_n)
        pixel_data<=BLACK;
    //固定显示2
    else if((pixel_xpos>=CHAR_X_START-1'd1)&&(pixel_xpos<CHAR_X_START+CHAR_WIDTH-1'd1)
            &&(pixel_ypos>=CHAR_Y_START)&&(pixel_ypos<CHAR_Y_START+CHAR_HEIGHT))begin
                if(char[2][23-(pixel_xpos-CHAR_X_START+1'd1)+(47-(pixel_ypos-CHAR_Y_START))*24]==1)
                    pixel_data<=BLACK;
                else
                    pixel_data<=WHITE;
        
    end
    //固定显示0
    else if((pixel_xpos>=CHAR_X_START+CHAR_WIDTH-1'd1)&&(pixel_xpos<CHAR_X_START+2*CHAR_WIDTH-1'd1)
            &&(pixel_ypos>=CHAR_Y_START)&&(pixel_ypos<CHAR_Y_START+CHAR_HEIGHT))begin
                if(char[0][23-(pixel_xpos-CHAR_X_START+1'd1-CHAR_WIDTH)+(47-(pixel_ypos-CHAR_Y_START))*24]==1)
                    pixel_data<=BLACK;
                else
                    pixel_data<=WHITE;
    end
    //显示year的高位
    else if((pixel_xpos>=CHAR_X_START+2*CHAR_WIDTH-1'd1)&&(pixel_xpos<CHAR_X_START+3*CHAR_WIDTH-1'd1)
            &&(pixel_ypos>=CHAR_Y_START)&&(pixel_ypos<CHAR_Y_START+CHAR_HEIGHT))begin
                if(char[year[7:4]][23-(pixel_xpos-CHAR_X_START+1'd1-2*CHAR_WIDTH)+(47-(pixel_ypos-CHAR_Y_START))*24]==1)
                    pixel_data<=BLACK;
                else
                    pixel_data<=WHITE;
    end
    //显示year的低位
    else if((pixel_xpos>=CHAR_X_START+3*CHAR_WIDTH-1'd1)&&(pixel_xpos<CHAR_X_START+4*CHAR_WIDTH-1'd1)
            &&(pixel_ypos>=CHAR_Y_START)&&(pixel_ypos<CHAR_Y_START+CHAR_HEIGHT))begin
                if(char[year[3:0]][23-(pixel_xpos-CHAR_X_START+1'd1-3*CHAR_WIDTH)+(47-(pixel_ypos-CHAR_Y_START))*24]==1)
                    pixel_data<=BLACK;
                else
                    pixel_data<=WHITE;
    end
    //固定显示空格
    else if((pixel_xpos>=CHAR_X_START+4*CHAR_WIDTH-1'd1)&&(pixel_xpos<CHAR_X_START+5*CHAR_WIDTH-1'd1)
            &&(pixel_ypos>=CHAR_Y_START)&&(pixel_ypos<CHAR_Y_START+CHAR_HEIGHT))begin
                    pixel_data<=WHITE;
    end
    //显示月高位
    else if((pixel_xpos>=CHAR_X_START+5*CHAR_WIDTH-1'd1)&&(pixel_xpos<CHAR_X_START+6*CHAR_WIDTH-1'd1)
            &&(pixel_ypos>=CHAR_Y_START)&&(pixel_ypos<CHAR_Y_START+CHAR_HEIGHT))begin
                if(char[mon[7:4]][23-(pixel_xpos-CHAR_X_START+1'd1-5*CHAR_WIDTH)+(47-(pixel_ypos-CHAR_Y_START))*24]==1)
                    pixel_data<=BLACK;
                else
                    pixel_data<=WHITE;
    end
    //显示月低位
    else if((pixel_xpos>=CHAR_X_START+6*CHAR_WIDTH-1'd1)&&(pixel_xpos<CHAR_X_START+7*CHAR_WIDTH-1'd1)
            &&(pixel_ypos>=CHAR_Y_START)&&(pixel_ypos<CHAR_Y_START+CHAR_HEIGHT))begin
                if(char[mon[3:0]][23-(pixel_xpos-CHAR_X_START+1'd1-6*CHAR_WIDTH)+(47-(pixel_ypos-CHAR_Y_START))*24]==1)
                    pixel_data<=BLACK;
                else
                    pixel_data<=WHITE;
    end
    //固定显示空格
    else if((pixel_xpos>=CHAR_X_START+7*CHAR_WIDTH-1'd1)&&(pixel_xpos<CHAR_X_START+8*CHAR_WIDTH-1'd1)
            &&(pixel_ypos>=CHAR_Y_START)&&(pixel_ypos<CHAR_Y_START+CHAR_HEIGHT))begin
                    pixel_data<=WHITE;
    end
    //显示日高位
    else if((pixel_xpos>=CHAR_X_START+8*CHAR_WIDTH-1'd1)&&(pixel_xpos<CHAR_X_START+9*CHAR_WIDTH-1'd1)
            &&(pixel_ypos>=CHAR_Y_START)&&(pixel_ypos<CHAR_Y_START+CHAR_HEIGHT))begin
                if(char[day[7:4]][23-(pixel_xpos-CHAR_X_START+1'd1-8*CHAR_WIDTH)+(47-(pixel_ypos-CHAR_Y_START))*24]==1)
                    pixel_data<=BLACK;
                else
                    pixel_data<=WHITE;
    end
    //显示日低位
    else if((pixel_xpos>=CHAR_X_START+9*CHAR_WIDTH-1'd1)&&(pixel_xpos<CHAR_X_START+10*CHAR_WIDTH-1'd1)
            &&(pixel_ypos>=CHAR_Y_START)&&(pixel_ypos<CHAR_Y_START+CHAR_HEIGHT))begin
                if(char[day[3:0]][23-(pixel_xpos-CHAR_X_START+1'd1-9*CHAR_WIDTH)+(47-(pixel_ypos-CHAR_Y_START))*24]==1)
                    pixel_data<=BLACK;
                else
                    pixel_data<=WHITE;
    end
    //第二行显示时高位
    else if((pixel_xpos>=CHAR_X_START-1'd1)&&(pixel_xpos<CHAR_X_START+CHAR_WIDTH-1'd1)
            &&(pixel_ypos>=CHAR_Y_START+CHAR_HEIGHT)&&(pixel_ypos<CHAR_Y_START+2*CHAR_HEIGHT))begin
                if(char[hour[7:4]][23-(pixel_xpos-CHAR_X_START+1'd1)+(47-(pixel_ypos-CHAR_Y_START-CHAR_HEIGHT))*24]==1)
                    pixel_data<=BLACK;
                else
                    pixel_data<=WHITE;
        
    end
    //显示时的低位
    else if((pixel_xpos>=CHAR_X_START+CHAR_WIDTH-1'd1)&&(pixel_xpos<CHAR_X_START+2*CHAR_WIDTH-1'd1)
            &&(pixel_ypos>=CHAR_Y_START+CHAR_HEIGHT)&&(pixel_ypos<CHAR_Y_START+2*CHAR_HEIGHT))begin
                if(char[hour[3:0]][23-(pixel_xpos-CHAR_X_START+1'd1-CHAR_WIDTH)+(47-(pixel_ypos-CHAR_Y_START-CHAR_HEIGHT))*24]==1)
                    pixel_data<=BLACK;
                else
                    pixel_data<=WHITE;
    end
    //显示空格
    else if((pixel_xpos>=CHAR_X_START+2*CHAR_WIDTH-1'd1)&&(pixel_xpos<CHAR_X_START+3*CHAR_WIDTH-1'd1)
            &&(pixel_ypos>=CHAR_Y_START+CHAR_HEIGHT)&&(pixel_ypos<CHAR_Y_START+2*CHAR_HEIGHT))begin
                    pixel_data<=WHITE;
    end
    //显示分高位
    else if((pixel_xpos>=CHAR_X_START+3*CHAR_WIDTH-1'd1)&&(pixel_xpos<CHAR_X_START+4*CHAR_WIDTH-1'd1)
            &&(pixel_ypos>=CHAR_Y_START+CHAR_HEIGHT)&&(pixel_ypos<CHAR_Y_START+2*CHAR_HEIGHT))begin
                if(char[min[7:4]][23-(pixel_xpos-CHAR_X_START+1'd1-3*CHAR_WIDTH)+(47-(pixel_ypos-CHAR_Y_START-CHAR_HEIGHT))*24]==1)
                    pixel_data<=BLACK;
                else
                    pixel_data<=WHITE;
    end
    //显示分低位
    else if((pixel_xpos>=CHAR_X_START+4*CHAR_WIDTH-1'd1)&&(pixel_xpos<CHAR_X_START+5*CHAR_WIDTH-1'd1)
            &&(pixel_ypos>=CHAR_Y_START+CHAR_HEIGHT)&&(pixel_ypos<CHAR_Y_START+2*CHAR_HEIGHT))begin
                if(char[min[3:0]][23-(pixel_xpos-CHAR_X_START+1'd1-4*CHAR_WIDTH)+(47-(pixel_ypos-CHAR_Y_START-CHAR_HEIGHT))*24]==1)
                    pixel_data<=BLACK;
                else
                    pixel_data<=WHITE;
    end
    //显示空格
    else if((pixel_xpos>=CHAR_X_START+5*CHAR_WIDTH-1'd1)&&(pixel_xpos<CHAR_X_START+6*CHAR_WIDTH-1'd1)
            &&(pixel_ypos>=CHAR_Y_START+CHAR_HEIGHT)&&(pixel_ypos<CHAR_Y_START+2*CHAR_HEIGHT))begin
                    pixel_data<=WHITE;
    end
    //显示秒高位
    else if((pixel_xpos>=CHAR_X_START+6*CHAR_WIDTH-1'd1)&&(pixel_xpos<CHAR_X_START+7*CHAR_WIDTH-1'd1)
            &&(pixel_ypos>=CHAR_Y_START+CHAR_HEIGHT)&&(pixel_ypos<CHAR_Y_START+2*CHAR_HEIGHT))begin
                if(char[sec[7:4]][23-(pixel_xpos-CHAR_X_START+1'd1-6*CHAR_WIDTH)+(47-(pixel_ypos-CHAR_Y_START-CHAR_HEIGHT))*24]==1)
                    pixel_data<=BLACK;
                else
                    pixel_data<=WHITE;
    end
    //显示秒低位
    else if((pixel_xpos>=CHAR_X_START+7*CHAR_WIDTH-1'd1)&&(pixel_xpos<CHAR_X_START+8*CHAR_WIDTH-1'd1)
            &&(pixel_ypos>=CHAR_Y_START+CHAR_HEIGHT)&&(pixel_ypos<CHAR_Y_START+2*CHAR_HEIGHT))begin
                if(char[sec[3:0]][23-(pixel_xpos-CHAR_X_START+1'd1-7*CHAR_WIDTH)+(47-(pixel_ypos-CHAR_Y_START-CHAR_HEIGHT))*24]==1)
                    pixel_data<=BLACK;
                else
                    pixel_data<=WHITE;
    end
    else
        pixel_data<=WHITE;
end







endmodule
