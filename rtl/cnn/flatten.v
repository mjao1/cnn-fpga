// flatten module
// Input: 16 channels, 4x4 feature maps (output of second pooling layer)
// Output: 256-element vector (16*4*4 = 256)

module flatten #(
    parameter IN_CHANNELS = 16,
    parameter IN_WIDTH = 4,
    parameter IN_HEIGHT = 4,
    parameter DATA_WIDTH = 8,
    parameter OUT_FEATURES = 256
)(
    input wire clk,
    input wire rst,
    input wire reload,
    input wire valid_in,
    input wire [(DATA_WIDTH*IN_CHANNELS)-1:0] data_in,  // Packed input from 16 channels
    output reg valid_out,
    output reg [DATA_WIDTH-1:0] data_out,
    output reg [7:0] addr_out                           // Address in flattened vector (0-255)
);

    localparam SPATIAL_COUNT = IN_WIDTH * IN_HEIGHT;
    localparam CH_IDX_W = $clog2(IN_CHANNELS);
    localparam SPATIAL_IDX_W = $clog2(SPATIAL_COUNT);
    localparam WORD_WIDTH = DATA_WIDTH * IN_CHANNELS;

    (* ram_style = "distributed" *)
    reg [WORD_WIDTH-1:0] flat_mem [0:SPATIAL_COUNT-1];

    reg [SPATIAL_IDX_W-1:0] flatten_count;
    reg [7:0] output_counter;
    reg flatten_done;

    wire flat_mem_we;
    wire [SPATIAL_IDX_W-1:0] read_spatial;
    wire [CH_IDX_W-1:0] read_channel;
    wire [WORD_WIDTH-1:0] flat_word;
    wire [DATA_WIDTH-1:0] data_out_d;

    assign flat_mem_we = !rst && !reload && !flatten_done && valid_in;
    assign read_spatial = output_counter[CH_IDX_W +: SPATIAL_IDX_W];
    assign read_channel = output_counter[CH_IDX_W-1:0];
    assign flat_word = flat_mem[read_spatial];
    assign data_out_d = flat_word[read_channel*DATA_WIDTH +: DATA_WIDTH];

    always @(posedge clk) begin
        if (flat_mem_we)
            flat_mem[flatten_count] <= data_in;
    end

    always @(posedge clk) begin
        if (rst) begin
            flatten_count <= 0;
            output_counter <= 0;
            flatten_done <= 1'b0;
            valid_out <= 1'b0;
            addr_out <= 8'd0;
        end else if (reload) begin
            flatten_count <= 0;
            output_counter <= 0;
            flatten_done <= 1'b0;
            valid_out <= 1'b0;
            addr_out <= 8'd0;
        end else begin
            if (!flatten_done) begin
                if (valid_in) begin
                    if (flatten_count == SPATIAL_COUNT - 1) begin
                        flatten_done <= 1'b1;
                    end else begin
                        flatten_count <= flatten_count + 1;
                    end
                end
            end else begin
                valid_out <= 1'b1;
                data_out <= data_out_d;
                addr_out <= output_counter;
                if (output_counter == OUT_FEATURES - 1) begin
                    output_counter <= 0;
                end else begin
                    output_counter <= output_counter + 1;
                end
            end
        end
    end

endmodule
