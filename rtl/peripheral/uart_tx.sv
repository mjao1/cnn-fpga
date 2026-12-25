// UART TX 8N1 LSB-first: idle high, start bit, 8 data bits, stop bit.

module uart_tx #(
    parameter int unsigned BAUD_DIV = 868
)(
    input  logic       clk_i,
    input  logic       rst_i,
    input  logic [7:0] data_i,
    input  logic       start_i,
    output logic       tx_o,
    output logic       busy_o
);

    localparam int unsigned TIM_W = $clog2(BAUD_DIV + 1);

    typedef enum logic [1:0] {
        ST_IDLE,
        ST_START,
        ST_DATA,
        ST_STOP
    } state_t;

    state_t state;
    logic [TIM_W-1:0] tim;
    logic [2:0] bit_idx;
    logic [7:0] shifter;
    logic tx_bit;
    logic tx_next_bit;
    logic [7:0] shifter_shift;

    state_t state_n;
    logic [TIM_W-1:0] tim_n;
    logic [2:0] bit_idx_n;
    logic [7:0] shifter_n;
    logic tx_o_n;
    logic busy_o_n;

    assign tx_bit = shifter[0];
    assign shifter_shift = {1'b0, shifter[7:1]};
    assign tx_next_bit = shifter_shift[0];

    always_comb begin
        state_n   = state;
        tim_n     = tim;
        bit_idx_n = bit_idx;
        shifter_n = shifter;
        tx_o_n    = tx_o;
        busy_o_n  = busy_o;

        case (state)
            ST_IDLE: begin
                tx_o_n   = 1'b1;
                busy_o_n = 1'b0;
                if (start_i) begin
                    state_n   = ST_START;
                    tim_n     = {TIM_W{1'b0}};
                    shifter_n = data_i;
                    tx_o_n    = 1'b0;
                    busy_o_n  = 1'b1;
                end
            end

            ST_START: begin
                if (tim == BAUD_DIV - 1) begin
                    state_n   = ST_DATA;
                    tim_n     = {TIM_W{1'b0}};
                    bit_idx_n = 3'd0;
                    tx_o_n    = tx_bit;
                end else begin
                    tim_n = tim + 1'b1;
                end
            end

            ST_DATA: begin
                if (tim == BAUD_DIV - 1) begin
                    tim_n     = {TIM_W{1'b0}};
                    shifter_n = shifter_shift;
                    if (bit_idx == 3'd7) begin
                        state_n = ST_STOP;
                        tx_o_n  = 1'b1;
                    end else begin
                        bit_idx_n = bit_idx + 1'b1;
                        tx_o_n    = tx_next_bit;
                    end
                end else begin
                    tim_n = tim + 1'b1;
                end
            end

            ST_STOP: begin
                if (tim == BAUD_DIV - 1) begin
                    state_n  = ST_IDLE;
                    tim_n    = {TIM_W{1'b0}};
                    tx_o_n   = 1'b1;
                    busy_o_n = 1'b0;
                end else begin
                    tim_n = tim + 1'b1;
                end
            end

            default: begin
                state_n  = ST_IDLE;
                tx_o_n   = 1'b1;
                busy_o_n = 1'b0;
            end
        endcase
    end

    always_ff @(posedge clk_i) begin
        if (rst_i) begin
            state   <= ST_IDLE;
            tim     <= {TIM_W{1'b0}};
            bit_idx <= 3'd0;
            shifter <= 8'd0;
            tx_o    <= 1'b1;
            busy_o  <= 1'b0;
        end else begin
            state   <= state_n;
            tim     <= tim_n;
            bit_idx <= bit_idx_n;
            shifter <= shifter_n;
            tx_o    <= tx_o_n;
            busy_o  <= busy_o_n;
        end
    end

endmodule
