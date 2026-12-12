`timescale 1ns / 1ps

module addressDecoder (
    input wire clk,
    input wire rst,
    input wire [31:0] address,
    input wire readEnable,
    input wire writeEnable,
    input wire byteUnsigned,
    input wire [31:0] writeData,
    input wire [15:0] switches_in,
    output reg [31:0] readData,
    output reg [15:0] leds_out
);
    localparam [31:0] LED_ADDR = 32'h00000100, SWITCH_ADDR = 32'h00000200;
    // RAM and the MMIO registers supply a word to either LW or LBU.
    wire [31:0] word_address = {address[31:2], 2'b00};
    wire ram_select = word_address < LED_ADDR;
    wire [31:0] ram_data;
    reg [31:0] word_data;

    DataMemory dm_inst (
        .clk(clk), .MemWrite(writeEnable && ram_select && !rst),
        .address(word_address), .write_data(writeData), .read_data(ram_data)
    );

    always @(posedge clk or posedge rst) begin
        if (rst)
            leds_out <= 16'b0;
        else if (writeEnable && address == LED_ADDR)
            leds_out <= writeData[15:0];
    end

    always @(*) begin
        if (ram_select)
            word_data = ram_data;
        else if (word_address == LED_ADDR)
            word_data = {16'b0, leds_out};
        else if (word_address == SWITCH_ADDR)
            word_data = {16'b0, switches_in};
        else
            word_data = 32'b0;

        readData = 32'b0;
        if (readEnable) begin
            if (byteUnsigned) begin
                // Little-endian byte selection; the high bits stay zero.
                case (address[1:0])
                    2'd0: readData = {24'b0, word_data[7:0]};
                    2'd1: readData = {24'b0, word_data[15:8]};
                    2'd2: readData = {24'b0, word_data[23:16]};
                    2'd3: readData = {24'b0, word_data[31:24]};
                endcase
            end else begin
                readData = word_data;
            end
        end
    end
endmodule
