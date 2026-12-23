// Memory wrapper for FC3 (output) layer weights
`ifndef WEIGHTS_DIR
`ifdef __ICARUS__
`define WEIGHTS_DIR "weights_mem/"
`else
`define WEIGHTS_DIR ""
`endif
`endif
module fc3_weight_mem #(
    parameter DATA_WIDTH = 8,
    parameter IN_FEATURES = 84,
    parameter OUT_FEATURES = 10,
    parameter NUM_PARALLEL = 10,
    parameter NUM_BATCHES = OUT_FEATURES / NUM_PARALLEL,
    parameter BATCH_IDX_W = (NUM_BATCHES <= 1) ? 1 : $clog2(NUM_BATCHES),
    parameter INPUT_IDX_W = $clog2(IN_FEATURES)
)(
    input wire clk,
    input wire rst,
    
    input wire [BATCH_IDX_W-1:0] batch_idx,
    input wire [INPUT_IDX_W-1:0] input_idx,
    output wire [NUM_PARALLEL*DATA_WIDTH-1:0] weight_out
);

    fc_packed_weight_mem #(
        .DATA_WIDTH(DATA_WIDTH),
        .IN_FEATURES(IN_FEATURES),
        .OUT_FEATURES(OUT_FEATURES),
        .NUM_PARALLEL(NUM_PARALLEL),
        .MEM_INIT_FILE({`WEIGHTS_DIR, "fc3_weights.mem"})
    ) weight_mem (
        .clk(clk),
        .rst(rst),
        .batch_idx(batch_idx),
        .input_idx(input_idx),
        .weight_out(weight_out)
    );

endmodule 
