// led_running_light.v
// 可综合的循环流水灯模块：每到达分频计数值，亮灯位置左移一位。
module led_running_light #(
    parameter integer LED_COUNT  = 8,
    parameter integer CLK_FREQ_HZ = 50_000_000,
    parameter integer STEP_HZ     = 2
) (
    input  wire                 clk,
    input  wire                 rst_n,
    output reg  [LED_COUNT-1:0] led
);

    localparam integer DIV_MAX = CLK_FREQ_HZ / STEP_HZ - 1;
    localparam integer CNT_WIDTH = (DIV_MAX > 0) ? $clog2(DIV_MAX + 1) : 1;

    reg [CNT_WIDTH-1:0] div_cnt;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            div_cnt <= {CNT_WIDTH{1'b0}};
            led     <= {{(LED_COUNT-1){1'b0}}, 1'b1};
        end else if (div_cnt == DIV_MAX) begin
            div_cnt <= {CNT_WIDTH{1'b0}};
            led     <= {led[LED_COUNT-2:0], led[LED_COUNT-1]};
        end else begin
            div_cnt <= div_cnt + 1'b1;
        end
    end

endmodule
