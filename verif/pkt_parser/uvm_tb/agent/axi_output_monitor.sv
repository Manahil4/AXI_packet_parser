class axi_output_monitor extends uvm_monitor;
  `uvm_component_utils(axi_output_monitor)

  // -----------------------------
  // Ports / VIF / Config
  // -----------------------------
  uvm_analysis_port#(output_item) mon_analysis_port;
  virtual axi_st_output.monitor_mp vif;
  axi_stream_config axi_cfg;
byte all_bytes[$];
  // -----------------------------
  // Constructor
  // -----------------------------
  function new(string name="axi_output_monitor", uvm_component parent=null);
    super.new(name, parent);
  endfunction

  // -----------------------------
  // Build
  // -----------------------------
  virtual function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    if (!uvm_config_db#(virtual axi_st_output.monitor_mp)::get(this, "", "vif", vif))
      `uvm_fatal("AXI_OUT_MONITOR", "Could not get AXI output interface")
    if (!uvm_config_db#(axi_stream_config)::get(this, "", "axi_cfg", axi_cfg))
      `uvm_fatal("AXI_OUT_MONITOR", "Could not get axi_stream_config")
    mon_analysis_port = new("mon_analysis_port", this);
  endfunction

  // -----------------------------
  // Main
  // -----------------------------
  virtual task main_phase(uvm_phase phase);
    super.main_phase(phase);
    collect_packets();
  endtask
//which one is correct as both have different ways big or little endian

// function automatic bit[((en-st)*8-1):0] concat16B(int st,int en){
//   bit[((en-st)*8-1):0] res='0;
// for(int ind=st;ind<en; ind++)
// {
//   res[((ind)*8)-1 +: 8]= all_bytes[ind];//concatenate
//   } 
//   return res;
// }endfunction

// function automatic bit [(en-st)*8-1:0] B_b_map(int st,int en);
//   bit [(en-st)*8-1:0] res;
//   for (int ind = st; ind < en; ind++) begin
//     res[((en-ind)*8)-1 -: 8] = all_bytes[ind];
//   end
//   return res;
// endfunction
  // -----------------------------
  // Packet collection
  // -----------------------------
  task collect_packets();
    output_item out_txn;
    int pay_bytes;
    const int META_BYTES = 22; 
    int current_beat;

    forever begin
      

      // Wait for first accepted beat of a packet
      @(posedge vif.clk iff (vif.rst_n && vif.tvalid && vif.tready));

      // Collect all accepted beats (respect tkeep)
      do begin
        int bpb = axi_cfg.bytes_per_beat(); // e.g., DATA_WIDTH/8
        for (int i = 0; i < bpb; i++) begin
          if (vif.tkeep[i])
            all_bytes.push_back(vif.tdata[i*8 +: 8]);
        end
        current_beat = vif.tlast;
        if (!current_beat)
          @(posedge vif.clk iff (vif.rst_n && vif.tvalid && vif.tready));
      end while (!current_beat);

      // Sanity: must at least contain metadata
      if (all_bytes.size() < META_BYTES) begin
        `uvm_error("AXI_OUT_MONITOR",$sformatf("Short packet: only %0d bytes, need >= %0d for metadata",all_bytes.size(), META_BYTES))
        continue;
      end

      // Build transaction
       out_txn = output_item::type_id::create("out_txn", this);

      // ---- Parse metadata (first 10 bytes, big-endian per field) ----
      out_txn.src_addr      = {all_bytes[0], all_bytes[1], all_bytes[2], all_bytes[3], all_bytes[4], all_bytes[5], all_bytes[6], all_bytes[7], all_bytes[8], all_bytes[9], all_bytes[10], all_bytes[11], all_bytes[12], all_bytes[13], all_bytes[14], all_bytes[15]};
      out_txn.protocol_type = {all_bytes[16], all_bytes[17]};
      out_txn.header_offset = {all_bytes[18], all_bytes[19]};
      out_txn.total_length  = {all_bytes[20], all_bytes[21]};

      // ---- Remaining bytes are payload ----
      pay_bytes = all_bytes.size() - META_BYTES;
      out_txn.payload_length = (pay_bytes < 0) ? 0 : pay_bytes;
      out_txn.payload = new[out_txn.payload_length];

      for (int i = 0; i < out_txn.payload_length; i++) begin
        out_txn.payload[i] = all_bytes[META_BYTES + i];
      end
      
      // Send once per packet
      mon_analysis_port.write(out_txn);


      `uvm_info("AXI_OUT_MONITOR",
                $sformatf("Captured packet: meta(src=%08h, proto=%04h, hdr_off=%0d, len=%0d), payload=%0d B",
                          out_txn.src_addr, out_txn.protocol_type,
                          out_txn.header_offset, out_txn.total_length,
                          out_txn.payload_length),
                UVM_MEDIUM)

    end
    all_bytes.delete(); // clear for next packet

  endtask

endclass
