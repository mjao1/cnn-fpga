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
    input  logic                                 clk,
    input  logic                                 rst,
    input  logic                                 reload,
    input  logic                                 valid_in,
    input  logic [(DATA_WIDTH*IN_CHANNELS)-1:0]  data_in,

    output logic                                 valid_out,
    output logic [DATA_WIDTH-1:0]                data_out,
    output logic [7:0]                           addr_out
);

    localparam SPATIAL_COUNT = IN_WIDTH * IN_HEIGHT;
    localparam CH_IDX_W = $clog2(IN_CHANNELS);
    localparam SPATIAL_IDX_W = $clog2(SPATIAL_COUNT);
    localparam WORD_WIDTH = DATA_WIDTH * IN_CHANNELS;

    (* ram_style = "distributed" *)
    logic [WORD_WIDTH-1:0] flat_mem [0:SPATIAL_COUNT-1];

    logic [SPATIAL_IDX_W-1:0] flatten_count;
    logic [7:0] output_counter;
    logic flatten_done;

    logic [SPATIAL_IDX_W-1:0] flatten_count_n;
    logic [7:0] output_counter_n;
    logic flatten_done_n;
    logic valid_out_n;
    logic [DATA_WIDTH-1:0] data_out_n;
    logic [7:0] addr_out_n;

    logic flat_mem_we;
    logic [SPATIAL_IDX_W-1:0] read_spatial;
    logic [CH_IDX_W-1:0] read_channel;
    logic [WORD_WIDTH-1:0] flat_word;
    logic [DATA_WIDTH-1:0] data_out_d;

    assign flat_mem_we = !rst && !reload && !flatten_done && valid_in;
    assign read_spatial = output_counter[CH_IDX_W +: SPATIAL_IDX_W];
    assign read_channel = output_counter[CH_IDX_W-1:0];
    assign flat_word = flat_mem[read_spatial];
    assign data_out_d = flat_word[read_channel*DATA_WIDTH +: DATA_WIDTH];

    always_ff @(posedge clk) begin
        if (flat_mem_we) begin
            flat_mem[flatten_count] <= data_in;
        end
    end

    always_comb begin
        flatten_count_n = flatten_count;
        output_counter_n = output_counter;
        flatten_done_n = flatten_done;
        valid_out_n = valid_out;
        data_out_n = data_out;
        addr_out_n = addr_out;

        if (reload) begin
            flatten_count_n = '0;
            output_counter_n = 8'd0;
            flatten_done_n = 1'b0;
            valid_out_n = 1'b0;
            addr_out_n = 8'd0;
        end else if (!flatten_done) begin
            if (valid_in) begin
                if (flatten_count == SPATIAL_COUNT - 1) begin
                    flatten_done_n = 1'b1;
                end else begin
                    flatten_count_n = flatten_count + 1'b1;
                end
            end
        end else begin
            valid_out_n = 1'b1;
            data_out_n = data_out_d;
            addr_out_n = output_counter;
            if (output_counter == OUT_FEATURES - 1) begin
                output_counter_n = 8'd0;
            end else begin
                output_counter_n = output_counter + 8'd1;
            end
        end
    end

    always_ff @(posedge clk) begin
        if (rst) begin
            flatten_count <= '0;
            output_counter <= 8'd0;
            flatten_done <= 1'b0;
            valid_out <= 1'b0;
            addr_out <= 8'd0;
        end else begin
            flatten_count <= flatten_count_n;
            output_counter <= output_counter_n;
            flatten_done <= flatten_done_n;
            valid_out <= valid_out_n;
            data_out <= data_out_n;
            addr_out <= addr_out_n;
        end
    end

endmodule
