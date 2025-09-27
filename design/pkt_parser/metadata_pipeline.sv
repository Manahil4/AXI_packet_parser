`timescale 1ns/1ps

module metadata_pipeline (
    input  logic clk,
    input  logic rst_n,
    input  logic start,
    input  logic [7:0] header_data [0:53],
    input  logic [5:0] header_length,
    input  logic is_ipv4,
    output logic done,
    output logic [127:0] src_addr,
    output logic [15:0] protocol,
    output logic [15:0] header_offset,
    output logic [15:0] total_length,
    output logic [7:0] METADATA_SIZE,
    output logic [15:0] src_addr_len
);

    typedef enum logic [3:0] {
        IDLE,
        STAGE1,
        STAGE2,
        STAGE3,
        STAGE4
    } pipeline_state_t;
    
    pipeline_state_t state;
    
    // Pipeline registers
    logic [127:0] src_addr_reg;
    logic [15:0] protocol_reg;
    logic [15:0] header_offset_reg;
    logic [15:0] total_length_reg;
    
    // Stage 1: Extract source address
    logic [127:0] stage1_src_addr;
    always_comb begin
        if (is_ipv4) begin
            // IPv4: source address is at bytes 12-15 (0-based index)
            stage1_src_addr = {96'h0, header_data[26], header_data[27],header_data[28], header_data[29]};
        end else begin
            // IPv6: source address is at bytes 8-23 (0-based index)
            stage1_src_addr = {header_data[22], header_data[23], header_data[24], header_data[25],header_data[26], header_data[27], header_data[28], header_data[29],header_data[30], header_data[31], header_data[32], header_data[33],header_data[34], header_data[35], header_data[36], header_data[37]};
        end
    end
    
    // Stage 2: Extract protocol
    logic [15:0] stage2_protocol;
    always_comb begin
        if (is_ipv4) begin
            // IPv4: protocol is at byte 9 (0-based index)
            stage2_protocol = {8'h0, header_data[23]};
        end else begin
            // IPv6: next header is at byte 6 (0-based index)
            stage2_protocol = {8'h0, header_data[20]};
        end
    end
    
    // Stage 3: Calculate header offset
    logic [15:0] stage3_header_offset;logic [3:0] ihl;
    always_comb begin
        if (is_ipv4) begin
            // IPv4: header length is in the IHL field (bits 0-3 of byte 0)
             ihl = header_data[14][3:0];
            stage3_header_offset = 14 + (ihl * 4); // Ethernet + IP header
        end else begin
            // IPv6: fixed header size
            stage3_header_offset = 14 + 40; // Ethernet + IPv6 header
        end
    end
    
    // Stage 4: Calculate total length
    logic [15:0] stage4_total_length;
    always_comb begin
        if (is_ipv4) begin
            // IPv4: total length is at bytes 2-3 (0-based index)
            stage4_total_length = {header_data[16], header_data[17]};
        end else begin
            // IPv6: payload length is at bytes 4-5 (0-based index)
            // Total length = IPv6 header (40) + payload length
            stage4_total_length = 40 + {header_data[18], header_data[19]};
        end
    end
    
    // Pipeline control
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state <= IDLE;
            src_addr_reg <= 0;
            protocol_reg <= 0;
            header_offset_reg <= 0;
            total_length_reg <= 0;
            done <= 1'b0;
        end else begin
            case (state)
                IDLE: begin
                    done <= 1'b0;
                    if (start) begin
                        state <= STAGE1;
                        src_addr_reg <= stage1_src_addr;
                    end
                end
                
                STAGE1: begin
                    state <= STAGE2;
                    protocol_reg <= stage2_protocol;
                end
                
                STAGE2: begin
                    state <= STAGE3;
                    header_offset_reg <= stage3_header_offset;
                end
                
                STAGE3: begin
                    state <= STAGE4;
                    total_length_reg <= stage4_total_length;
                end
                
                STAGE4: begin
                    state <= IDLE;
                    done <= 1'b1;
                    // Output the final results
                    src_addr <= src_addr_reg;
                    protocol <= protocol_reg;
                    header_offset <= header_offset_reg;
                    total_length <= total_length_reg;
                    src_addr_len <= is_ipv4 ? 4 : 16;//this fieldquotes the length of src_addr in bytes
                    // Calculate METADATA_SIZE based on src_addr_len in Bytes
                    METADATA_SIZE <= (src_addr_len+16+16+16)/8;//src_addr + protocol + header_offset + total_length
                end
            endcase
        end
    end

endmodule