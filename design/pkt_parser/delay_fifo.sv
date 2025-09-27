//DELAYED MECHANISM NOT IMPLEMENTED YET
// Simple FIFO with delayed read enable mechanism

// module delay_fifo #(
//     parameter DATA_WIDTH = 8,
//     parameter DEPTH      = 16,
//     parameter DELAY_CYCLES = 4 // Number of clock cycles delay
// ) (
//     input  logic clk,
//     input  logic rst_n,
//     input  logic wr_en,
//     input  logic [DATA_WIDTH-1:0] data_in,
//     output logic rd_en, // Output read enable, asserted after delay
//     output logic [DATA_WIDTH-1:0] data_out,
//     output logic full,
//     output logic empty
// );

//     logic [DATA_WIDTH-1:0] fifo_mem [0:DEPTH-1];
//     logic [$clog2(DEPTH)-1:0] wr_ptr, rd_ptr;
//     logic [$clog2(DELAY_CYCLES):0] delay_counter; // For delayed read_en

//     // ... (FIFO memory and pointer logic) ...

//     // Delay mechanism for read enable
//     always_ff @(posedge clk or negedge rst_n) begin
//         if (!rst_n) begin
//             delay_counter <= '0;
//             rd_en <= 1'b0;
//         end else begin
//             if (wr_en && !full) begin // Data written, start delay counter
//                 delay_counter <= '0;
//             end else if (delay_counter < DELAY_CYCLES) begin
//                 delay_counter <= delay_counter + 1;
//             end

//             if (delay_counter == DELAY_CYCLES && !empty) begin
//                 rd_en <= 1'b1; // Assert read enable after delay
//             end else begin
//                 rd_en <= 1'b0;
//             end
//         end
//     end

//     // ... (Full/Empty logic and data_out assignment) ...

// endmodule
// Note: The above code is a template and does not include complete FIFO logic.
// below is a complete implementation of a simple FIFO without the delayed read enable mechanism.
`timescale 1ns/1ps

module delay_fifo #(
    parameter WIDTH = 1024,//that is the max packet size, so each entry can hold one full packet
    parameter DEPTH = 1024,
    parameter DELAY_CYCLES = 4 // Number of clock cycles delay
)(
    input  logic clk,
    input  logic rst_n,
    input  logic wr_en,
    input  logic rd_en,
    input  logic [WIDTH-1:0] din,
    output logic [WIDTH-1:0] dout,
    output logic full,
    output logic empty,
    output logic [15:0] count
);

    localparam ADDR_WIDTH = $clog2(DEPTH);
    logic [$clog2(DELAY_CYCLES):0] delay_counter; // For delayed read_en
    logic [WIDTH-1:0] memory [0:DEPTH-1];
    logic [ADDR_WIDTH-1:0] wr_ptr, rd_ptr;
    logic [ADDR_WIDTH:0] fifo_count;
                        
    // Write logic
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            wr_ptr <= 0;
        end else if (wr_en && !full) begin
            memory[wr_ptr] <= din;
            wr_ptr <= wr_ptr + 1;
        end
    end
    
    // Read logic only reads when rd_en is asserted  HERE NO NEEDS TO EXPLICITLY WAITS FOR DELAY CYCLES AS  IS DONE
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            rd_ptr <= 0;
            dout <= 0;
        end else begin
            
    //  if (wr_en && !full) begin // Data written, start delay counter
    //             delay_counter <= '0;
    //         end
            if (delay_counter < DELAY_CYCLES) begin
                delay_counter <= delay_counter + 1;
            end

        if ( !empty && delay_counter== DELAY_CYCLES) begin
            rd_en <= 1'b1; // Assert read enable after delay
            dout <= memory[rd_ptr];
            rd_ptr <= rd_ptr + 1;
        end
         else begin
                rd_en <= 1'b0;
            end
    end
    end
    // Counter logic
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            fifo_count <= 0;
        end else begin
            case ({wr_en && !full, rd_en && !empty})
                2'b01: fifo_count <= fifo_count - 1; // Read only
                2'b10: fifo_count <= fifo_count + 1; // Write only
                default: ; // Both or none: no change
            endcase
        end
    end
    
    // Flag logic
    assign full = (fifo_count == DEPTH);
    assign empty = (fifo_count == 0);
    assign count = fifo_count;

endmodule