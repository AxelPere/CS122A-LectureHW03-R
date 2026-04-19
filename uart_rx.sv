`include "clock_mul.sv"

module uart_rx (
    input clk,
    input rx,
    output reg rx_ready,
    output reg [7:0] rx_data
);

parameter SRC_FREQ = 76800;
parameter BAUDRATE = 9600;

localparam DATA_BITS = 8;
localparam 
    INIT = 0, 
    IDLE = 1,
    RX_DATA = 2,
    STOP = 3;

wire out_clk;

clock_mul #(
    .SRC_FREQ(SRC_FREQ),
    .OUT_FREQ(BAUDRATE)
) clock_mul_inst (
    .src_clk(clk),
    .out_clk(out_clk)
);

reg done_uart_clk;
reg done_sys_clk_1, done_sys_clk_2;

// CROSS CLOCK DOMAIN: runs on system clock
always_ff @(posedge clk) begin
    done_sys_clk_1 <= done_uart_clk;
    done_sys_clk_2 <= done_sys_clk_1;
    rx_ready <= done_sys_clk_1 && ~done_sys_clk_2;
end

// STATE MACHINE: runs on UART clock
integer state = INIT;
integer bit_count = 0;

always_ff @(posedge out_clk) begin
    case (state)
        INIT: begin
            done_uart_clk <= 1'b0;
            bit_count <= 0;
            state <= IDLE;
        end

        IDLE: begin
            done_uart_clk <= 1'b0;
            if (!rx) begin
                state <= RX_DATA;
            end
        end

        RX_DATA: begin
            if (bit_count < DATA_BITS) begin
                rx_data[bit_count] <= rx;
                bit_count <= bit_count + 1;
                state <= RX_DATA;
            end else begin
                bit_count <= 0;
                state <= STOP;
            end
        end

        STOP: begin
            if (rx) begin
                done_uart_clk <= 1'b1;
            end
            state <= IDLE;
        end

        default: state <= INIT;
    endcase
end

endmodule