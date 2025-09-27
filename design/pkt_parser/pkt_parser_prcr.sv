`timescale 1ns/1ps

module pkt_parser_prcr #(
    parameter IN_DATA_WIDTH  = 128,//input data width from AXI stream interface is 16 Bytes per beat
    parameter IN_USER_WIDTH  = 3,
    parameter OUT_DATA_WIDTH = 128,
    parameter OUT_USER_WIDTH = 128
)(
    input  logic clk,
    input  logic rst_n,

    // AXI Stream slave input
    input  logic [IN_DATA_WIDTH-1:0]  s_axis_tdata,
    input  logic [IN_USER_WIDTH-1:0]  s_axis_tuser,
    input  logic                      s_axis_tvalid,
    output logic                      s_axis_tready,
    input  logic                      s_axis_tlast,
    input  logic [(IN_DATA_WIDTH/8)-1:0] s_axis_tkeep,

    // AXI Stream master output
    output logic [OUT_DATA_WIDTH-1:0] m_axis_tdata,
    output logic [OUT_USER_WIDTH-1:0] m_axis_tuser,
    output logic                      m_axis_tvalid,
    input  logic                      m_axis_tready,
    output logic                      m_axis_tlast,
    output logic [(OUT_DATA_WIDTH/8)-1:0] m_axis_tkeep
);

    localparam OUT_BYTES_PER_BEAT = OUT_DATA_WIDTH / 8;
    // localparam metadata_size = 22;
    localparam MAX_HEADER_SIZE = 40;
    localparam MAX_PKT_SIZE = 1024; // Maximum packet size to handle
    // State machine
    typedef enum logic [2:0] {
        IDLE,
        RECEIVE_PACKET,
        GET_PROCESED_HEADER_WAIT,
        OUTPUT_METADATA,
        OUTPUT_PAYLOAD
    } state_t;
    
    state_t current_state, next_state;
      logic [15:0] current_packet_length;
  logic [15:0] payload_output_counter;
    // Internal signals
    logic [7:0] header_buffer [0:MAX_HEADER_SIZE-1];
    logic [7:0] pkt_buffer [0:MAX_PKT_SIZE-1];
    
    logic [5:0] header_length;
    logic packet_is_ipv4;
    logic [15:0] bytes_received;
    logic metadata_done;
    logic [3:0] fifo_read_counter;
    logic [OUT_DATA_WIDTH-1:0] output_buffer;
    
    // FIFO signals
    logic fifo_wr_en;
    logic [MAX_PKT_SIZE-1:0] fifo_din;//the interface to the fifo is of max pkt size to hold the whole pkt
    logic len_fifo_rd_en;
    logic [MAX_PKT_SIZE-1:0] fifo_dout;//the output intf is also of max pkt size
    logic [MAX_PKT_SIZE-1:0] fifo_out_BUFFER;//THIS IS the output BUFFER; USE THIS TO HOLD THE DATA READ FROM FIFO THEN USE IT TO FORM THE OUTPUT BEAT ; BEAT BY BEAT FOR A PKT

    logic fifo_full;
    logic fifo_empty;
    logic [15:0] bytes_in_fifo;
    
    // Pipeline signals
    logic pipeline_start;
    logic pipeline_done;
    logic [127:0] parsed_src_addr;
    logic [15:0] parsed_protocol;
    logic [15:0] parsed_header_offset;
    logic [15:0] parsed_total_length;
    logic [7:0] metadata_size;
    logic [15:0]src_addr_len;
    // Output control
    logic [15:0] output_byte_counter;
    logic [7:0] metadata_bytes [0:metadata_size-1];

    // Instantiate delay FIFO for payload
    delay_fifo #(
        .WIDTH(8),
        .DEPTH(2048)
    ) payload_fifo (
        .clk(clk),
        .rst_n(rst_n),
        .wr_en(fifo_wr_en),
        .rd_en(data_fifo_rd_en),
        .din(fifo_din),
        .dout(fifo_dout),
        .full(fifo_full),
        .empty(fifo_empty),
        .count(bytes_in_fifo)
    );
    //for storing the length of each pkt so that while reading we know when to stop reading for a pkt from payload fifo
      delay_fifo #(
      .WIDTH(16),
      .DEPTH(2048)
  ) length_fifo (
      .clk(clk),
      .rst_n(rst_n),
      .wr_en(fifo_wr_en),
      .rd_en(len_fifo_rd_en),
      .din(bytes_received),
      .dout(packet_length),
      .full(),
      .empty(),
      .count()
  );
    // Instantiate metadata pipeline
    metadata_pipeline header_processor (
        .clk(clk),
        .rst_n(rst_n),
        .start(pipeline_start),
        .header_data(header_buffer),
        .header_length(header_length),
        .is_ipv4(packet_is_ipv4),
        .done(pipeline_done),
        .src_addr(parsed_src_addr),
        .protocol(parsed_protocol),
        .header_offset(parsed_header_offset),
        .total_length(parsed_total_length),
        .METADATA_SIZE(metadata_size),//not a fixed size anymore, get it directly from the pipeline
        .src_addr_len(src_addr_len)
    );
    
    
    // State register
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            current_state <= IDLE;
        end else begin
            current_state <= next_state;
        end
    end
    
    // Next state logic (combinational only)
    always_comb begin
        next_state = current_state;
        
        case (current_state)
            IDLE: begin
                if (s_axis_tvalid) begin
                    next_state = RECEIVE_PACKET;
                end
            end
            
            RECEIVE_PACKET: begin
                //what's the need of checking for s_axis_tlast here? as this could be a long packet, and we want to start transaction as soon as we have the t_valid and t_ready
                // if (s_axis_tvalid && s_axis_tlast && s_axis_tready) begin
                if (s_axis_tvalid &&  s_axis_tready &&s_axis_tlast) begin
                    next_state = GET_PROCESED_HEADER_WAIT;
                end
            end
            
            GET_PROCESED_HEADER_WAIT: begin
                if (pipeline_done) begin
                    next_state = OUTPUT_METADATA;
                end
            end
            
            OUTPUT_METADATA: begin
                if (output_byte_counter >= metadata_size && m_axis_tready) begin
                    next_state = OUTPUT_PAYLOAD;
                end
                
            end
            
            OUTPUT_PAYLOAD: begin
                if (bytes_in_fifo == 0 && m_axis_tready) begin
                    next_state = IDLE;
                end
            end
        endcase
    end
    
    // Main FSM control logic
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            s_axis_tready <= 1'b0;
            fifo_wr_en <= 1'b0;
            len_fifo_rd_en <= 1'b0;
            data_fifo_rd_en <= 1'b0;
            pipeline_start <= 1'b0;
            output_byte_counter <= 0;
            m_axis_tvalid <= 1'b0;
            m_axis_tlast <= 1'b0;
            m_axis_tkeep <= 0;
            m_axis_tdata <= 0;
            m_axis_tuser <= 0;
            header_length <= 0;
            packet_is_ipv4 <= 1'b0;
            bytes_received <= 0;
            metadata_done <= 1'b0;
            fifo_read_counter <= 0;
            output_buffer <= 0;
        end else begin
            // Default values
            fifo_wr_en <= 1'b0;
            len_fifo_rd_en <= 1'b0;
            data_fifo_rd_en <= 1'b0;
            pipeline_start <= 1'b0;
            m_axis_tvalid <= 1'b0;
            m_axis_tlast <= 1'b0;
            
            case (current_state)
                IDLE: begin
                    s_axis_tready <= 1'b1;
                    output_byte_counter <= 0;
                    bytes_received <= 0;
                    metadata_done <= 1'b0;
                    fifo_read_counter <= 0;
                end
                

                // In the RECEIVE_PACKET state, we are storing the header bytes. However, note that the Ethernet header is 14 bytes, and then the IP header starts
                RECEIVE_PACKET: begin
                    if (s_axis_tvalid && s_axis_tready) begin
                        // Store all bytes in FIFO
                        for (int i = 0; i < IN_DATA_WIDTH/8; i++) begin
                            if (s_axis_tkeep[i]) begin
                                //HERE WE DIRECTLY WRITE TO FIFO AS EACH BEAT RECIEVED BUT NOW WE WANT TO STORE WHOLE PKT FIRST THEN DIRECTLY WRITE WHOLE PKT TO FIFO
                                
                                
                                // fifo_din <= s_axis_tdata[i*8 +: 8];
                                // fifo_wr_en <= 1'b1;
                                
                                // Store first few bytes for header analysis
                                
                                    pkt_buffer[bytes_received] <= s_axis_tdata[i*8 +: 8];
                               
                            bytes_received <= bytes_received + 1;
                            end
                        end
                        //  The code currently uses bytes 12-13 for EtherType, which is correct for Ethernet.
                        if (s_axis_tlast) begin
                            s_axis_tready <= 1'b0;
                            // Extract EtherType from stored header
                            if (bytes_received >= 14) begin
                                logic [15:0] ethertype = {pkt_buffer[12], pkt_buffer[13]};
                                if (ethertype == 16'h0800) begin
                                     // Read IHL from header_buffer[14] (which is the lower 4 bits of the first IP byte) assuming that in first beat atleast ethernet header + some of ip header is recieved 

//ehternet header is 14 bytes, so header contains both ip and ethernet hdrs
                                    header_length <= 14+(pkt_buffer[14] & 4'hF) * 4;
                                    packet_is_ipv4 <= 1'b1;
                                    header_buffer[header_length-1:0] <= pkt_buffer[header_length-1:0];//copy only the header part to metadata pipleine input intf
                                    

                                end else if (ethertype == 16'h86DD) begin
                                    packet_is_ipv4 <= 1'b0;
                                    header_length <= 40;
                                    header_buffer[header_length-1:0] <= pkt_buffer[header_length-1:0];//copy only the header part to metadata pipleine input intf
                                end
                                fifo_din <= pkt_buffer;//whole packet is written to fifo at once
                                fifo_wr_en <= 1'b1;
                                // Start metadata processing pipeline
                                pipeline_start <= 1'b1;
                            end
                        end
                    end
                end
                
              




GET_PROCESED_HEADER_WAIT: begin
            //    if (metadata_done) begin
               
            //    end
            if (!data_fifo_empty && !length_fifo_empty) begin
// data_fifo_rd_en <= 1'b1;
// len_len_fifo_rd_en <= 1'b1;//No need  to read en as I enable it after delay cycles in delay_fifo 
payload_output_active <= 1'b1;
payload_output_counter <= 0;

fifo_out_BUFFER <= fifo_dout;//READ WHOLE PKT AT ONCE FROM FIFO DOUT
               
      current_packet_length <= packet_length;//READ THE LENGTH OF CURRENT PKT FROM LENGTH FIFO
   
        // Determine how many bytes we can read in this beat
        
            
    end
    always_comb begin
        int i;

        for (i = 0; i < src_addr_len; i++) begin
            metadata_bytes[i] = parsed_src_addr[src_addr_len - i*8 -: 8];
        end
        metadata_bytes[src_addr_len] = parsed_protocol[15:8];
        metadata_bytes[src_addr_len+1] = parsed_protocol[7:0];
        metadata_bytes[src_addr_len+2] = parsed_header_offset[15:8];
        metadata_bytes[src_addr_len+3] = parsed_header_offset[7:0];
        metadata_bytes[src_addr_len+4] = parsed_total_length[15:8];
        metadata_bytes[src_addr_len+5] = parsed_total_length[7:0];
    end
end


                // The calculation of bytes_this_beat in OUTPUT_METADATA state uses OUT_BYTES_PER_BEAT which is 16 (for 128-bit data, 8 bits per byte -> 16 bytes per beat). However, the metadata might be longer than 16 bytes. The code seems to handle that by outputting multiple beats.
                OUTPUT_METADATA: begin
                     // Format metadata bytes src_addr_len which is an output from the pipeline. However, note that the pipeline might not have completed when this block runs.  Ensure to  use the values only when the pipeline is done.

    //THIS WHOLE COMB BLOCK SHOULD RUN WHEN WE KNOW METADATA PPELINE IS DONE AND GENERATES OUTPTUT SO WE SETTLE THEM ACCORDING TO OUR NEEDS
    
                    if (m_axis_tready) begin
                        m_axis_tvalid <= 1'b1;
                        
                        // Output metadata in multiple beats if needed
                        automatic int bytes_remaining = metadata_size - output_byte_counter;
                        automatic int bytes_this_beat = (bytes_remaining > OUT_BYTES_PER_BEAT) ? OUT_BYTES_PER_BEAT : bytes_remaining;
                        
                        for (int i = 0; i < OUT_BYTES_PER_BEAT; i++) begin
                            if (i < bytes_this_beat) begin
                                m_axis_tdata[i*8 +: 8] <= metadata_bytes[output_byte_counter + i];
                                m_axis_tkeep[i] <= 1'b1;
                            end else begin
                                m_axis_tkeep[i] <= 1'b0;
                            end
                        end
                        
                        output_byte_counter <= output_byte_counter + bytes_this_beat;
                        m_axis_tlast <= (bytes_remaining <= OUT_BYTES_PER_BEAT) ? 1'b1 : 1'b0;
                        
                        if (bytes_remaining <= OUT_BYTES_PER_BEAT) begin
                            metadata_done <= 1'b1;
                        end
                    end
                end
                // when fifo_read_counter is 0, we set len_fifo_rd_en to 1 and then increment fifo_read_counter to 1. Then in the next cycle, we check if fifo_read_counter is less than OUT_BYTES_PER_BEAT and if so, we read again. This means we are spending multiple cycles to form one beat. This is acceptable but note that the FIFO is 8 bits wide and we are reading one byte per cycle. So for a 128-bit output, we need 16 cycles to form one beat.
                //  The payload output logic reads one byte at a time from the FIFO and accumulates them in output_buffer. This is inefficient and might not be necessary. We can read multiple bytes at once if the FIFO supports it, but note that the FIFO is 8 bits wide.
                

                //now AS FIFO DOUT IS OF MAX PKT BYTE SO WE CAN READ WHOLE PKT IN ONE CYCLE
                OUTPUT_PAYLOAD: begin
                    //as payload output  active is equal to m axis treadyso  we then read from fifo and then send to output in multiple cycles/beats
                    // if (!payload_output_active) begin
                         if (m_axis_tready) begin
automatic int bytes_available = bytes_in_fifo;
            //how can i make sure that i read only once from fifo dout and hold that value in a buffer and use that buffer to form the output beat in multiple cycles
            //so that i dont read multiple times from fifo dout and get different values each time
            //we can use a simple counter to keep track of how many bytes we have send to output from fifo out buffer and when counter is 0 we read whole pkt from fifo dout and hold that value in fifo out buffer
            //then we use that buffer to form the output transaction in multiple cycles
            // len_fifo_rd_en <= 1'b1;
            
  end
                         end
                
automatic int bytes_remaining = current_packet_length - payload_output_counter;
  automatic int bytes_this_beat = (bytes_remaining > OUT_BYTES_PER_BEAT) ? OUT_BYTES_PER_BEAT : bytes_remaining;
        // automatic int bytes_this_beat = (bytes_available > OUT_BYTES_PER_BEAT) ? OUT_BYTES_PER_BEAT : bytes_available;
        
        if (bytes_this_beat > 0) begin
            m_axis_tvalid <= 1'b1;
            m_axis_tdata[0 +: bytes_this_beat] <= fifo_out_BUFFER[0 +: bytes_this_beat];//read whole pkt at once from fifo dout

             //NO NEED FOR THIS LOOP NOW
            // // Read bytes from FIFO and format output
            // for (int i = 0; i < bytes_this_beat; i++) begin
            //     
            //     m_axis_tdata[i*8 +: 8] <= fifo_dout;
            //     m_axis_tkeep[i] <= 1'b1;
            // end
            
            // Set unused bytes to 0 with tkeep = 0
            for (int i = bytes_this_beat; i < OUT_BYTES_PER_BEAT; i++) begin
                m_axis_tdata[i*8 +: 8] <= 8'h0;
                m_axis_tkeep[i] <= 1'b0;
            end
            
            // Set tlast if this is the last beat
            m_axis_tlast <= (bytes_in_fifo <= OUT_BYTES_PER_BEAT) ? 1'b1 : 1'b0;
        end else begin
            // No data available
            m_axis_tvalid <= 1'b0;
            m_axis_tlast <= 1'b0;
        end
    end
end
            
        end

endmodule