`timescale 1ns / 1ps

module Basys3Top (
    input wire clk,
    input wire reset,
    input wire [15:0] switches_in,
    output wire [15:0] leds_out
);
    // W5 supplies 100 MHz. Toggling every 50 ticks yields a 1 MHz clock.
    reg [5:0] divider = 6'd0;
    reg cpu_clk_divided = 1'b0;
    always @(posedge clk) begin
        if (divider == 6'd49) begin
            divider <= 6'd0;
            cpu_clk_divided <= ~cpu_clk_divided;
        end else begin
            divider <= divider + 6'd1;
        end
    end

    wire cpu_clk;
    BUFG cpu_clock_buffer (.I(cpu_clk_divided), .O(cpu_clk));

    (* ASYNC_REG = "TRUE" *) reg [15:0] switches_meta = 16'b0;
    (* ASYNC_REG = "TRUE" *) reg [15:0] switches_sync = 16'b0;
    always @(posedge cpu_clk) begin
        switches_meta <= switches_in;
        switches_sync <= switches_meta;
    end

    // Hold reset for three edges so switch synchronization settles before boot.
    (* ASYNC_REG = "TRUE" *) reg [2:0] reset_sync = 3'b111;
    always @(posedge cpu_clk or posedge reset) begin
        if (reset)
            reset_sync <= 3'b111;
        else
            reset_sync <= {reset_sync[1:0], 1'b0};
    end

    TopLevelProcessor cpu (
        .clk(cpu_clk), .reset(reset_sync[2]),
        .switches_in(switches_sync), .leds_out(leds_out)
    );
endmodule
