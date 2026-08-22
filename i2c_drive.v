`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 2026/08/07 08:53:39
// Design Name: 
// Module Name: i2c_drive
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

//三个时钟：sys_clk-----50分频 dri_clk 1M------- 4分频 scl 250k
//SDA信号只能在SCL的低电平更改数据，则需要一个比SCL更高频的时钟来驱动sda
module i2c_drive
    #(
        parameter CLK_FREQ =50_000_000,
        parameter I2C_FREQ =250_000,
        parameter SLAVE_ADDR = 7'b1010001//PCF8563的从机地址
        )//器件地址
    (
    input               sys_clk,
    input               sys_reset_n,
    input               i2c_exec,
    input               bit_ctrl,
    input               i2c_rh_wl,
    input [7:0]         i2c_data_w,
    input [15:0]        i2c_addr,
    output reg          i2c_done,
    output reg          i2c_ack,
    output reg          dri_clk,//1MHz
    output reg [7:0]    i2c_data_r,
    output reg          scl,
    inout               sda,//注意是双向线，使用三态门结构
    output      reg     st_done
    );

    localparam idle = 0;
    localparam st_sl_addr = 1;//发送器件地址+写命令
    localparam st_addr16 = 2;//发送读/写时的地址（16位）
    localparam st_addr8 = 3;//发送读/写时的地址（位）
    localparam st_data_wr = 4;
    localparam st_addr_rd = 5;//发送器件+读命令
    localparam st_data_rd = 6;//读数据状态
    localparam st_stop = 7;

    reg [2:0] current_state;
    reg [2:0] next_state;
  
    reg wr_flag;//读写信号临时存储,存i2c_rh_wl信号
    reg [15:0] addr_t;//地址临时存储
    reg [7:0] data_r;//读数据临时存储
    reg [7:0] data_wr_t;//写数据临时存储
    reg [9:0] clk_cnt;//分频产生dri_clk

    reg sda_dir;
    reg sda_out;
    reg [6:0] cnt;//分频产生scl
    wire sda_in;

    wire [8:0] clk_divide;

    assign clk_divide=(CLK_FREQ/I2C_FREQ)>>2'd2;//需要分频产生一个比I2C_FREQ频率更高的时钟，倍数计算,
                                                //尽管参数发升变化，scl和dri_clk的关系仍然是四倍

    assign sda=sda_dir?sda_out:1'bz;
    assign sda_in=sda;


always @(posedge sys_clk or negedge sys_reset_n) begin
    if(!sys_reset_n) begin
        clk_cnt<=10'd0;
        dri_clk<=1'b0;
    end
    else if(clk_cnt==clk_divide[8:1]-1) begin
        clk_cnt<=0;
        dri_clk<=~dri_clk;
    end
    else begin
        clk_cnt<=clk_cnt+1'd1;
        dri_clk<=dri_clk;
    end     
end


    always @(posedge dri_clk or negedge sys_reset_n) begin
        if(!sys_reset_n)
            current_state<=idle;
        else
            current_state<=next_state;
    end


    always @(*) begin
            next_state=idle;//防止latch
            case (current_state)
                idle:begin
                    if(i2c_exec)
                        next_state=st_sl_addr;
                    else
                        next_state=idle;
                end
                st_sl_addr:begin
                    if(st_done)begin
                        if(bit_ctrl)
                            next_state=st_addr16;
                        else
                            next_state=st_addr8;
                    end
                    else
                        next_state=st_sl_addr;
                    
                end
                st_addr16:begin
                    if(st_done)
                        next_state=st_addr8;
                    else
                        next_state=st_addr16;
                end
                st_addr8:begin
                    if(st_done) begin
                        if(wr_flag)//0 写 1 读
                            next_state=st_addr_rd;
                        else
                            next_state=st_data_wr;
                    end
                    else
                        next_state = st_addr8;        
                end
                st_data_wr:begin
                    if(st_done)
                        next_state=st_stop;
                    else
                        next_state=st_data_wr;
                end
                st_addr_rd:begin
                    if(st_done)
                        next_state=st_data_rd;
                    else
                        next_state=st_addr_rd;
                end
                st_data_rd:begin
                    if(st_done)
                        next_state=st_stop;
                    else
                        next_state=st_data_rd;
                end
                st_stop:begin   
                    if(st_done)
                        next_state=idle;
                    else
                        next_state=st_stop;
                end

                default: next_state=idle;
            endcase
        
    end

always @(posedge dri_clk or negedge sys_reset_n) begin
    if(!sys_reset_n) begin
        scl<=1'b1;
        sda_out<=1'b1;
        sda_dir<=1'b1;
        i2c_done<=1'b0;
        i2c_ack<=1'b0;
        cnt<=7'd0;
        st_done<=1'b0;
        data_r<=8'd0;
        i2c_data_r<=8'd0;
        wr_flag<=1'b0;
        addr_t<=16'd0;
        data_wr_t<=8'd0;
    end
    else begin
        case (current_state)
            idle:begin
                scl<=1'b1;
                sda_out<=1'b1;
                sda_dir<=1'b1;
                i2c_done<=1'b0;
                cnt<=7'd0;
                if(i2c_exec)begin
                    wr_flag<=i2c_rh_wl;
                    addr_t<=i2c_addr;
                    data_wr_t<=i2c_data_w;
                    i2c_ack <=1'b0;
                end
                //else时序逻辑不写这个else不会产生latch

            end 
            st_sl_addr:begin//发送器件地址+写命令
                cnt<=cnt+1'b1;
                case (cnt)//dri_clk每自增两次scl翻转一次，4分频生成scl
                    7'd1:sda_out<=1'b0;
                    7'd3:scl<=1'b0; 
                    7'd4:sda_out<=SLAVE_ADDR[6];
                    7'd5:scl<=1'b1;
                    7'd7:scl<=1'b0;
                    7'd8:sda_out<=SLAVE_ADDR[5];
                    7'd9:scl<=1'b1;
                    7'd11:scl<=1'b0;
                    7'd12:sda_out<=SLAVE_ADDR[4];
                    7'd13:scl<=1'b1;
                    7'd15:scl<=1'b0;
                    7'd16:sda_out<=SLAVE_ADDR[3];
                    7'd17:scl<=1'b1;
                    7'd19:scl<=1'b0;
                    7'd20:sda_out<=SLAVE_ADDR[2];
                    7'd21:scl<=1'b1;
                    7'd23:scl<=1'b0;
                    7'd24:sda_out<=SLAVE_ADDR[1];
                    7'd25:scl<=1'b1;
                    7'd27:scl<=1'b0;
                    7'd28:sda_out<=SLAVE_ADDR[0];
                    7'd29:scl<=1'b1;
                    7'd31:scl<=1'b0;
                    7'd32:sda_out<=1'b0;//读写控制位
                    7'd33:scl<=1'b1;
                    7'd35:scl<=1'b0;
                    7'd36:begin
                        sda_dir<=1'b0;
                        sda_out<=1'b1;
                    end
                    7'd37:scl<=1'b1;
                    7'd38:begin
                        st_done<=1'b1;
                        if(sda_in==1'b1)//如果从机应答错误，从机应答是低电平
                            i2c_ack<=1'b1;//高电平表示从机未应答
                    end
                    7'd39:begin
                        scl<=1'b0;
                        cnt<=7'd0;
                        st_done<=1'b0;
                    end
                
                    default:  ;
                endcase
            end
            st_addr16:begin
                cnt<=cnt+1'b1;
                case (cnt)
                    7'd0:begin
                        sda_out<=addr_t[15];
                        sda_dir<=1'b1;
                    end
                    7'd1:scl<=1'b1;
                    7'd3:scl<=1'b0; 
                    7'd4:sda_out<=addr_t[14];
                    7'd5:scl<=1'b1;
                    7'd7:scl<=1'b0;
                    7'd8:sda_out<=addr_t[13];
                    7'd9:scl<=1'b1;
                    7'd11:scl<=1'b0;
                    7'd12:sda_out<=addr_t[12];
                    7'd13:scl<=1'b1;
                    7'd15:scl<=1'b0;
                    7'd16:sda_out<=addr_t[11];
                    7'd17:scl<=1'b1;
                    7'd19:scl<=1'b0;
                    7'd20:sda_out<=addr_t[10];
                    7'd21:scl<=1'b1;
                    7'd23:scl<=1'b0;
                    7'd24:sda_out<=addr_t[9];
                    7'd25:scl<=1'b1;
                    7'd27:scl<=1'b0;
                    7'd28:sda_out<=addr_t[8];
                    7'd29:scl<=1'b1;
                    7'd31:scl<=1'b0;
                    7'd32:begin
                        sda_dir<=1'b0;
                        sda_out<=1'b1;
                    end
                    7'd33:scl<=1'b1;
                    7'd34:begin
                        st_done<=1'b1;
                        if(sda_in==1'b1)//如果从机应答错误，从机应答是低电平
                            i2c_ack<=1'b1;//高电平表示从机未应答
                    end
                    7'd35:begin
                        scl<=1'b0;
                        cnt<=7'd0;
                        st_done<=1'b0;
                    end
                
                    default:  ;
                endcase
            end
            st_addr8:begin
                cnt<=cnt+1'b1;
                case (cnt)
                    7'd0:begin
                        sda_out<=addr_t[7];
                        sda_dir<=1'b1;
                    end
                    7'd1:scl<=1'b1;
                    7'd3:scl<=1'b0; 
                    7'd4:sda_out<=addr_t[6];
                    7'd5:scl<=1'b1;
                    7'd7:scl<=1'b0;
                    7'd8:sda_out<=addr_t[5];
                    7'd9:scl<=1'b1;
                    7'd11:scl<=1'b0;
                    7'd12:sda_out<=addr_t[4];
                    7'd13:scl<=1'b1;
                    7'd15:scl<=1'b0;
                    7'd16:sda_out<=addr_t[3];
                    7'd17:scl<=1'b1;
                    7'd19:scl<=1'b0;
                    7'd20:sda_out<=addr_t[2];
                    7'd21:scl<=1'b1;
                    7'd23:scl<=1'b0;
                    7'd24:sda_out<=addr_t[1];
                    7'd25:scl<=1'b1;
                    7'd27:scl<=1'b0;
                    7'd28:sda_out<=addr_t[0];
                    7'd29:scl<=1'b1;
                    7'd31:scl<=1'b0;
                    7'd32:begin
                        sda_dir<=1'b0;
                        sda_out<=1'b1;
                    end
                    7'd33:scl<=1'b1;
                    7'd34:begin
                        st_done<=1'b1;
                        if(sda_in==1'b1)
                           i2c_ack<=1'b1;
                    end
                    7'd35:begin
                        scl<=1'b0;
                        cnt<=7'd0;
                        st_done<=1'b0;
                    end
                
                    default:  ;
                endcase
            end
            st_data_wr:begin
                cnt<=cnt+1'b1;
                case (cnt)
                    7'd0:begin
                        sda_out<=data_wr_t[7];
                        sda_dir<=1'b1;
                    end
                    7'd1:scl<=1'b1;
                    7'd3:scl<=1'b0; 
                    7'd4:sda_out<=data_wr_t[6];
                    7'd5:scl<=1'b1;
                    7'd7:scl<=1'b0;
                    7'd8:sda_out<=data_wr_t[5];
                    7'd9:scl<=1'b1;
                    7'd11:scl<=1'b0;
                    7'd12:sda_out<=data_wr_t[4];
                    7'd13:scl<=1'b1;
                    7'd15:scl<=1'b0;
                    7'd16:sda_out<=data_wr_t[3];
                    7'd17:scl<=1'b1;
                    7'd19:scl<=1'b0;
                    7'd20:sda_out<=data_wr_t[2];
                    7'd21:scl<=1'b1;
                    7'd23:scl<=1'b0;
                    7'd24:sda_out<=data_wr_t[1];
                    7'd25:scl<=1'b1;
                    7'd27:scl<=1'b0;
                    7'd28:sda_out<=data_wr_t[0];
                    7'd29:scl<=1'b1;
                    7'd31:scl<=1'b0;
                    7'd32:begin
                        sda_dir<=1'b0;
                        sda_out<=1'b1;
                    end
                    7'd33:scl<=1'b1;
                    7'd34:begin
                        st_done<=1'b1;
                        if(sda_in==1'b1)
                            i2c_ack<=1'b1;
                    end
                    7'd35:begin
                        scl<=1'b0;
                        cnt<=7'd0;
                        st_done<=1'b0;
                    end
                
                    default:  ;
                endcase
            end
            st_addr_rd:begin
                cnt<=cnt+1'b1;
                case (cnt)
                    7'd0:begin
                        sda_out<=1'b1;
                        sda_dir<=1'b1;
                    end
                    7'd1:scl<=1'b1;
                    7'd2:sda_out<=1'b0;//产生i2c起始信号
                    7'd3:scl<=1'b0; 
                    7'd4:sda_out<=SLAVE_ADDR[6];
                    7'd5:scl<=1'b1;
                    7'd7:scl<=1'b0;
                    7'd8:sda_out<=SLAVE_ADDR[5];
                    7'd9:scl<=1'b1;
                    7'd11:scl<=1'b0;
                    7'd12:sda_out<=SLAVE_ADDR[4];
                    7'd13:scl<=1'b1;
                    7'd15:scl<=1'b0;
                    7'd16:sda_out<=SLAVE_ADDR[3];
                    7'd17:scl<=1'b1;
                    7'd19:scl<=1'b0;
                    7'd20:sda_out<=SLAVE_ADDR[2];
                    7'd21:scl<=1'b1;
                    7'd23:scl<=1'b0;
                    7'd24:sda_out<=SLAVE_ADDR[1];
                    7'd25:scl<=1'b1;
                    7'd27:scl<=1'b0;
                    7'd28:sda_out<=SLAVE_ADDR[0];
                    7'd29:scl<=1'b1;
                    7'd31:scl<=1'b0;
                    7'd32:sda_out<=1'b1;//读写控制位，1是读
                    7'd33:scl<=1'b1;
                    7'd35:scl<=1'b0;
                    7'd36:begin
                        sda_dir<=1'b0;
                        sda_out<=1'b1;
                    end
                    7'd37:scl<=1'b1;
                    7'd38:begin
                        st_done<=1'b1;
                        if(sda_in==1'b1)//如果从机应答错误，从机应答是低电平
                            i2c_ack<=1'b1;//高电平表示从机未应答
                    end
                    7'd39:begin
                        scl<=1'b0;
                        cnt<=7'd0;
                        st_done<=1'b0;
                    end
                
                    default:  ;
                endcase
            end
            st_data_rd:begin
                    cnt<=cnt+1'b1;
                case (cnt)
                    7'd0:sda_dir<=1'b0;
                    7'd1:begin
                        data_r[7]<=sda_in;
                        scl<=1'b1;
                    end
                    7'd3:scl<=1'b0; 
                    7'd5:begin
                        scl<=1'b1;
                        data_r[6]<=sda_in;
                    end
                    7'd7:scl<=1'b0;
                    
                    7'd9:begin
                        scl<=1'b1;
                        data_r[5]<=sda_in;
                    end
                    7'd11:scl<=1'b0;
                    
                    7'd13:begin
                        scl<=1'b1;
                        data_r[4]<=sda_in;
                    end
                    
                    7'd15:scl<=1'b0;
                
                    7'd17:begin
                        scl<=1'b1;
                        data_r[3]<=sda_in;
                    end

                    7'd19:scl<=1'b0;
                  
                    7'd21:begin
                        scl<=1'b1;
                        data_r[2]<=sda_in;
                    end

                    7'd23:scl<=1'b0;
            
                    7'd25:begin
                        scl<=1'b1;
                        data_r[1]<=sda_in;
                    end
                    
                    7'd27:scl<=1'b0;
                   
                    7'd29:begin
                        scl<=1'b1;
                        data_r[0]<=sda_in;
                    end
                    7'd31:scl<=1'b0;
                    7'd32:begin
                        sda_dir<=1'b1;
                        sda_out<=1'b1;//主机非应答，告诉从机读完了不要再发数据,准备接受停止位
                    end
                    7'd33:scl<=1'b1;
                    7'd34:st_done<=1'b1;
                    7'd35:begin
                        scl<=1'b0;
                        cnt<=7'd0;
                        st_done<=1'b0;
                        i2c_data_r<=data_r;
                    end
                    
                
                    default:  ;
                endcase
            end
            st_stop:begin
                cnt<=cnt+1'd1;
                case (cnt)
                    7'd0:begin
                        sda_out<=1'b0;
                        sda_dir<=1'b1;
                    end 
                    7'd1:scl<=1'b1;
                    7'd3:sda_out<=1'b1;//发送停止信号
                    7'd15:st_done<=1'b1;
                    7'd16:begin
                        cnt<=7'd0;
                        st_done<=1'b0;
                        i2c_done<=1'b1;
                    end

                    default: ;
                endcase
                
            end

            default: ;
        endcase

    
    end
end
endmodule

















//尝试页写
//reg [7:0] w_cnt;
//reg [15:0] r_cnt;
//parameter R_MAX=32;
//
//always @(*) begin
//            next_state=idle;//防止latch
//            case (current_state)
//                idle:begin
//                    if(i2c_exec)
//                        next_state=st_sl_addr;
//                    else
//                        next_state=idle;
//                end
//                st_sl_addr:begin
//                    if(st_done)begin
//                        if(bit_ctrl)
//                            next_state=st_addr16;
//                        else
//                            next_state=st_addr8;
//                    end
//                    else
//                        next_state=st_sl_addr;
//                    
//                end
//                st_addr16:begin
//                    if(st_done)
//                        next_state=st_addr8;
//                    else
//                        next_state=st_addr16;
//                end
//                st_addr8:begin
//                    if(st_done) begin
//                        if(wr_flag)//0 写 1 读
//                            next_state=st_addr_rd;
//                        else
//                            next_state=st_data_wr;
//                    end
//                    else
//                        next_state = st_addr8;        
//                end
//                st_data_wr:begin
//                    if(st_done)
//                        if(w_cnt<31)
//                            next_state=st_data_wr;
//                        else
//                            next_state=st_stop;
//                    else
//                        next_state=st_data_wr;
//                end
//                st_addr_rd:begin
//                    if(st_done)
//                        next_state=st_data_rd;
//                    else
//                        next_state=st_addr_rd;
//                end
//                st_data_rd:begin
//                    if(st_done)
//                        if(r_cnt<R_MAX)
//                            next_state=st_data_rd;
//                        else
//                            next_state=st_stop;
//                    else
//                        next_state=st_data_rd;
//                end
//                st_stop:begin   
//                    if(st_done)
//                        next_state=idle;
//                    else
//                        next_state=st_stop;
//                end
//
//                default: next_state=idle;
//            endcase
//        
//    end
//
//
//
//
//always @(posedge dri_clk or negedge sys_reset_n) begin
//    if(!sys_reset_n) begin
//        scl<=1'b1;
//        sda_out<=1'b1;
//        sda_dir<=1'b1;
//        i2c_done<=1'b0;
//        i2c_ack<=1'b0;
//        cnt<=7'd0;
//        st_done<=1'b0;
//        data_r<=8'd0;
//        i2c_data_r<=8'd0;
//        wr_flag<=1'b0;
//        addr_t<=16'd0;
//        data_wr_t<=8'd0;
//        w_cnt<=8'd0;
//        r_cnt<=16'd0;
//    end
//    else begin
//        case (current_state)
//            idle:begin
//                scl<=1'b1;
//                sda_out<=1'b1;
//                sda_dir<=1'b1;
//                i2c_done<=1'b0;
//                cnt<=7'd0;
//                w_cnt<=8'd0;
//                r_cnt<=16'd0;
//                if(i2c_exec)begin
//                    wr_flag<=i2c_rh_wl;
//                    addr_t<=i2c_addr;
//                    data_wr_t<=i2c_data_w;
//                    i2c_ack <=1'b0;
//                end
//                //else时序逻辑不写这个else不会产生latch
//
//            end 
//            st_sl_addr:begin//发送器件地址+写命令
//                cnt<=cnt+1'b1;
//                case (cnt)//dri_clk每自增两次scl翻转一次，4分频生成scl
//                    7'd1:sda_out<=1'b0;
//                    7'd3:scl<=1'b0; 
//                    7'd4:sda_out<=SLAVE_ADDR[6];
//                    7'd5:scl<=1'b1;
//                    7'd7:scl<=1'b0;
//                    7'd8:sda_out<=SLAVE_ADDR[5];
//                    7'd9:scl<=1'b1;
//                    7'd11:scl<=1'b0;
//                    7'd12:sda_out<=SLAVE_ADDR[4];
//                    7'd13:scl<=1'b1;
//                    7'd15:scl<=1'b0;
//                    7'd16:sda_out<=SLAVE_ADDR[3];
//                    7'd17:scl<=1'b1;
//                    7'd19:scl<=1'b0;
//                    7'd20:sda_out<=SLAVE_ADDR[2];
//                    7'd21:scl<=1'b1;
//                    7'd23:scl<=1'b0;
//                    7'd24:sda_out<=SLAVE_ADDR[1];
//                    7'd25:scl<=1'b1;
//                    7'd27:scl<=1'b0;
//                    7'd28:sda_out<=SLAVE_ADDR[0];
//                    7'd29:scl<=1'b1;
//                    7'd31:scl<=1'b0;
//                    7'd32:sda_out<=1'b0;//读写控制位
//                    7'd33:scl<=1'b1;
//                    7'd35:scl<=1'b0;
//                    7'd36:begin
//                        sda_dir<=1'b0;
//                        sda_out<=1'b1;
//                    end
//                    7'd37:scl<=1'b1;
//                    7'd38:begin
//                        st_done<=1'b1;
//                        if(sda_in==1'b1)//如果从机应答错误，从机应答是低电平
//                            i2c_ack<=1'b1;//高电平表示从机未应答
//                    end
//                    7'd39:begin
//                        scl<=1'b0;
//                        cnt<=7'd0;
//                        st_done<=1'b0;
//                    end
//                
//                    default:  ;
//                endcase
//            end
//            st_addr16:begin
//                cnt<=cnt+1'b1;
//                case (cnt)
//                    7'd0:begin
//                        sda_out<=addr_t[15];
//                        sda_dir<=1'b1;
//                    end
//                    7'd1:scl<=1'b1;
//                    7'd3:scl<=1'b0; 
//                    7'd4:sda_out<=addr_t[14];
//                    7'd5:scl<=1'b1;
//                    7'd7:scl<=1'b0;
//                    7'd8:sda_out<=addr_t[13];
//                    7'd9:scl<=1'b1;
//                    7'd11:scl<=1'b0;
//                    7'd12:sda_out<=addr_t[12];
//                    7'd13:scl<=1'b1;
//                    7'd15:scl<=1'b0;
//                    7'd16:sda_out<=addr_t[11];
//                    7'd17:scl<=1'b1;
//                    7'd19:scl<=1'b0;
//                    7'd20:sda_out<=addr_t[10];
//                    7'd21:scl<=1'b1;
//                    7'd23:scl<=1'b0;
//                    7'd24:sda_out<=addr_t[9];
//                    7'd25:scl<=1'b1;
//                    7'd27:scl<=1'b0;
//                    7'd28:sda_out<=addr_t[8];
//                    7'd29:scl<=1'b1;
//                    7'd31:scl<=1'b0;
//                    7'd32:begin
//                        sda_dir<=1'b0;
//                        sda_out<=1'b1;
//                    end
//                    7'd33:scl<=1'b1;
//                    7'd34:begin
//                        st_done<=1'b1;
//                        if(sda_in==1'b1)//如果从机应答错误，从机应答是低电平
//                            i2c_ack<=1'b1;//高电平表示从机未应答
//                    end
//                    7'd35:begin
//                        scl<=1'b0;
//                        cnt<=7'd0;
//                        st_done<=1'b0;
//                    end
//                
//                    default:  ;
//                endcase
//            end
//            st_addr8:begin
//                cnt<=cnt+1'b1;
//                case (cnt)
//                    7'd0:begin
//                        sda_out<=addr_t[7];
//                        sda_dir<=1'b1;
//                    end
//                    7'd1:scl<=1'b1;
//                    7'd3:scl<=1'b0; 
//                    7'd4:sda_out<=addr_t[6];
//                    7'd5:scl<=1'b1;
//                    7'd7:scl<=1'b0;
//                    7'd8:sda_out<=addr_t[5];
//                    7'd9:scl<=1'b1;
//                    7'd11:scl<=1'b0;
//                    7'd12:sda_out<=addr_t[4];
//                    7'd13:scl<=1'b1;
//                    7'd15:scl<=1'b0;
//                    7'd16:sda_out<=addr_t[3];
//                    7'd17:scl<=1'b1;
//                    7'd19:scl<=1'b0;
//                    7'd20:sda_out<=addr_t[2];
//                    7'd21:scl<=1'b1;
//                    7'd23:scl<=1'b0;
//                    7'd24:sda_out<=addr_t[1];
//                    7'd25:scl<=1'b1;
//                    7'd27:scl<=1'b0;
//                    7'd28:sda_out<=addr_t[0];
//                    7'd29:scl<=1'b1;
//                    7'd31:scl<=1'b0;
//                    7'd32:begin
//                        sda_dir<=1'b0;
//                        sda_out<=1'b1;
//                    end
//                    7'd33:scl<=1'b1;
//                    7'd34:begin
//                        st_done<=1'b1;
//                        if(sda_in==1'b1)
//                            i2c_ack<=1'b1;
//                    end
//                    7'd35:begin
//                        scl<=1'b0;
//                        cnt<=7'd0;
//                        st_done<=1'b0;
//                    end
//                
//                    default:  ;
//                endcase
//            end
//            st_data_wr:begin
//                cnt<=cnt+1'b1;
//                case (cnt)
//                    7'd0:begin
//                        sda_out<=data_wr_t[7];
//                        sda_dir<=1'b1;
//                    end
//                    7'd1:scl<=1'b1;
//                    7'd3:scl<=1'b0; 
//                    7'd4:sda_out<=data_wr_t[6];
//                    7'd5:scl<=1'b1;
//                    7'd7:scl<=1'b0;
//                    7'd8:sda_out<=data_wr_t[5];
//                    7'd9:scl<=1'b1;
//                    7'd11:scl<=1'b0;
//                    7'd12:sda_out<=data_wr_t[4];
//                    7'd13:scl<=1'b1;
//                    7'd15:scl<=1'b0;
//                    7'd16:sda_out<=data_wr_t[3];
//                    7'd17:scl<=1'b1;
//                    7'd19:scl<=1'b0;
//                    7'd20:sda_out<=data_wr_t[2];
//                    7'd21:scl<=1'b1;
//                    7'd23:scl<=1'b0;
//                    7'd24:sda_out<=data_wr_t[1];
//                    7'd25:scl<=1'b1;
//                    7'd27:scl<=1'b0;
//                    7'd28:sda_out<=data_wr_t[0];
//                    7'd29:scl<=1'b1;
//                    7'd31:scl<=1'b0;
//                    7'd32:begin
//                        sda_dir<=1'b0;
//                        sda_out<=1'b1;
//                       
//                    end
//                    7'd33:scl<=1'b1;
//                    7'd34:begin
//                        st_done<=1'b1;
//                        if(sda_in==1'b1)
//                            i2c_ack<=1'b1;
//                    end
//                    7'd35:begin
//                        data_wr_t<=data_wr_t+8'd1;
//                        w_cnt<=w_cnt+8'd1;
//                        scl<=1'b0;
//                        cnt<=7'd0;
//                        st_done<=1'b0;
//                    end
//                
//                    default:  ;
//                endcase
//            end
//            st_addr_rd:begin
//                cnt<=cnt+1'b1;
//                case (cnt)
//                    7'd0:begin
//                        sda_out<=1'b1;
//                        sda_dir<=1'b1;
//                    end
//                    7'd1:scl<=1'b1;
//                    7'd2:sda_out<=1'b0;//产生i2c起始信号
//                    7'd3:scl<=1'b0; 
//                    7'd4:sda_out<=SLAVE_ADDR[6];
//                    7'd5:scl<=1'b1;
//                    7'd7:scl<=1'b0;
//                    7'd8:sda_out<=SLAVE_ADDR[5];
//                    7'd9:scl<=1'b1;
//                    7'd11:scl<=1'b0;
//                    7'd12:sda_out<=SLAVE_ADDR[4];
//                    7'd13:scl<=1'b1;
//                    7'd15:scl<=1'b0;
//                    7'd16:sda_out<=SLAVE_ADDR[3];
//                    7'd17:scl<=1'b1;
//                    7'd19:scl<=1'b0;
//                    7'd20:sda_out<=SLAVE_ADDR[2];
//                    7'd21:scl<=1'b1;
//                    7'd23:scl<=1'b0;
//                    7'd24:sda_out<=SLAVE_ADDR[1];
//                    7'd25:scl<=1'b1;
//                    7'd27:scl<=1'b0;
//                    7'd28:sda_out<=SLAVE_ADDR[0];
//                    7'd29:scl<=1'b1;
//                    7'd31:scl<=1'b0;
//                    7'd32:sda_out<=1'b1;//读写控制位，1是读
//                    7'd33:scl<=1'b1;
//                    7'd35:scl<=1'b0;
//                    7'd36:begin
//                        sda_dir<=1'b0;
//                        sda_out<=1'b1;
//                    end
//                    7'd37:scl<=1'b1;
//                    7'd38:begin
//                        st_done<=1'b1;
//                        if(sda_in==1'b1)//如果从机应答错误，从机应答是低电平
//                            i2c_ack<=1'b1;//高电平表示从机未应答
//                    end
//                    7'd39:begin
//                        scl<=1'b0;
//                        cnt<=7'd0;
//                        st_done<=1'b0;
//                    end
//                
//                    default:  ;
//                endcase
//            end
//            st_data_rd:begin
//                    cnt<=cnt+1'b1;
//                case (cnt)
//                    7'd0:sda_dir<=1'b0;
//                    7'd1:begin
//                        data_r[7]<=sda_in;
//                        scl<=1'b1;
//                    end
//                    7'd3:scl<=1'b0; 
//                    7'd5:begin
//                        scl<=1'b1;
//                        data_r[6]<=sda_in;
//                    end
//                    7'd7:scl<=1'b0;
//                    
//                    7'd9:begin
//                        scl<=1'b1;
//                        data_r[5]<=sda_in;
//                    end
//                    7'd11:scl<=1'b0;
//                    
//                    7'd13:begin
//                        scl<=1'b1;
//                        data_r[4]<=sda_in;
//                    end
//                    
//                    7'd15:scl<=1'b0;
//                
//                    7'd17:begin
//                        scl<=1'b1;
//                        data_r[3]<=sda_in;
//                    end
//
//                    7'd19:scl<=1'b0;
//                  
//                    7'd21:begin
//                        scl<=1'b1;
//                        data_r[2]<=sda_in;
//                    end
//
//                    7'd23:scl<=1'b0;
//            
//                    7'd25:begin
//                        scl<=1'b1;
//                        data_r[1]<=sda_in;
//                    end
//                    
//                    7'd27:scl<=1'b0;
//                   
//                    7'd29:begin
//                        scl<=1'b1;
//                        data_r[0]<=sda_in;
//                    end
//                    7'd31:scl<=1'b0;
//                    7'd32:begin
//                        sda_dir<=1'b1;
//                       
//                        if(r_cnt<R_MAX-1)
//                            sda_out<=1'b0;
//                        else
//                            sda_out<=1'b1;//主机非应答，告诉从机读完了不要再发数据,准备接受停止位
//                    end
//                    7'd33:scl<=1'b1;
//                    7'd34:st_done<=1'b1;
//                    7'd35:begin
//                        r_cnt<=r_cnt+16'd1;
//                        scl<=1'b0;
//                        cnt<=7'd0;
//                        st_done<=1'b0;
//                        i2c_data_r<=data_r;
//                    end
//                    
//                
//                    default:  ;
//                endcase
//            end
//            st_stop:begin
//                cnt<=cnt+1'b1;
//                case (cnt)
//                    7'd0:begin
//                        sda_out<=1'b0;
//                        sda_dir<=1'b1;
//                    end 
//                    7'd1:scl<=1'b1;
//                    7'd3:sda_out<=1'b1;//发送停止信号
//                    7'd15:st_done<=1'b1;
//                    7'd16:begin
//                        cnt<=7'd0;
//                        st_done<=1'b0;
//                        i2c_done<=1'b1;
//                    end
//
//                    default: ;
//                endcase
//                
//            end
//
//            default: ;
//        endcase
//
//    
//    end
//end
//
//
//
//
//
//
//
//
//
//
//endmodule
