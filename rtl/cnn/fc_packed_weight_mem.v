// Packed FC weight ROM: one word holds every parallel neuron weight for a batch/input
(* keep_hierarchy = "yes" *)
module fc_packed_weight_mem #(
    parameter DATA_WIDTH = 8,
    parameter IN_FEATURES = 256,
    parameter OUT_FEATURES = 120,
    parameter NUM_PARALLEL = 10,
    parameter MEM_INIT_FILE = "none",
    parameter NUM_BATCHES = OUT_FEATURES / NUM_PARALLEL,
    parameter BATCH_IDX_W = (NUM_BATCHES <= 1) ? 1 : $clog2(NUM_BATCHES),
    parameter INPUT_IDX_W = $clog2(IN_FEATURES),
    parameter WORD_WIDTH = NUM_PARALLEL * DATA_WIDTH
)(
    input wire clk,
    input wire rst,

    input wire [BATCH_IDX_W-1:0] batch_idx,
    input wire [INPUT_IDX_W-1:0] input_idx,
    output wire [WORD_WIDTH-1:0] weight_out
);

    localparam DEPTH = NUM_BATCHES * IN_FEATURES;
    localparam ADDR_WIDTH = (DEPTH <= 1) ? 1 : $clog2(DEPTH);
    localparam SRC_DEPTH = IN_FEATURES * OUT_FEATURES;

    wire [ADDR_WIDTH-1:0] read_addr;
    assign read_addr = batch_idx * IN_FEATURES + input_idx;

    reg [DATA_WIDTH-1:0] src_mem [0:SRC_DEPTH-1];
    (* rom_style = "block" *) reg [WORD_WIDTH-1:0] mem [0:DEPTH-1];
    reg [WORD_WIDTH-1:0] data_out;

    integer batch;
    integer inp;
    integer lane;
    integer src_addr;
    integer dst_addr;

    initial begin
        for (dst_addr = 0; dst_addr < SRC_DEPTH; dst_addr = dst_addr + 1) begin
            src_mem[dst_addr] = {DATA_WIDTH{1'b0}};
        end
        for (dst_addr = 0; dst_addr < DEPTH; dst_addr = dst_addr + 1) begin
            mem[dst_addr] = {WORD_WIDTH{1'b0}};
        end

        if (MEM_INIT_FILE != "none") begin
            $readmemh(MEM_INIT_FILE, src_mem);
        end

        for (batch = 0; batch < NUM_BATCHES; batch = batch + 1) begin
            for (inp = 0; inp < IN_FEATURES; inp = inp + 1) begin
                dst_addr = batch * IN_FEATURES + inp;
                for (lane = 0; lane < NUM_PARALLEL; lane = lane + 1) begin
                    src_addr = (batch * NUM_PARALLEL + lane) * IN_FEATURES + inp;
                    mem[dst_addr][lane*DATA_WIDTH +: DATA_WIDTH] = src_mem[src_addr];
                end
            end
        end
    end

    always @(posedge clk) begin
        if (rst) begin
            data_out <= {WORD_WIDTH{1'b0}};
        end else begin
            data_out <= mem[read_addr];
        end
    end

    assign weight_out = data_out;

endmodule
