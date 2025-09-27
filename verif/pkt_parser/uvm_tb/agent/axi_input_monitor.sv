class axi_input_monitor extends uvm_monitor;
  `uvm_component_utils(axi_input_monitor)
  //as ipv4/6 are childs of base_packet_seq_item, so we can use base_packet_seq_item as type, then we can use $cast to cast it to ipv4/6 pkt
  //and then we can use the fields of ipv4/6 pkt, as they are derived from base_packet_seq_item
  //
  uvm_analysis_port #(base_packet_seq_item) mon_analysis_port;
  virtual axi_st_input.monitor_mp vif;
  axi_stream_config axi_cfg;
  //global as B_b_map and capture packet func both accesses it
  byte pkt[$];

  function new(string name = "axi_input_monitor", uvm_component parent = null);
    super.new(name, parent);
  endfunction
  
axi_st_input_intf

  virtual function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    // To either this (if you want to use the full path):
   if (!uvm_config_db#(virtual axi_st_input.monitor_mp)::get(this, "", "vif", vif))
        `uvm_fatal("MON", "AXI input interface not found")
    if (!uvm_config_db#(axi_stream_config)::get(this, "", "axi_cfg", axi_cfg))
      `uvm_fatal("MON", "Config object not found")
    mon_analysis_port = new("mon_analysis_port", this);
  endfunction
  

  //___RUN PHASE___
  virtual task main_phase(uvm_phase phase);
    super.main_phase(phase);
    collect_data();
  endtask

// function automatic bit [(en-st)*8-1:0] B_b_map(int st,int en);
//   bit [(en-st)*8-1:0] res;
//   for (int ind = st; ind < en; ind++) begin
//     res[((en-ind)*8)-1 -: 8] = pkt[ind];
//   end
//   return res;
// endfunction

//___DATA COLLECTION TASK___
  task collect_data();
    forever begin
      // Wait for start of packet (first valid beat)
      @(posedge vif.clk iff (vif.tvalid && vif.tready && vif.rst_n));
      
      // Capture the entire packet
      capture_packet();
      
      
    end
  endtask
  task capture_packet();
    int beat_count;
    bit is_last_beat;
    bit [15:0] ether_type;
    ipv4_packet_seq_item p4;
    ipv6_packet_seq_item p6;
    bit [15:0] f;
    bit [31:0] f6;
    beat_count = 0;
    is_last_beat = 0;
    
    do begin
        // Capture current beat
        for (int i = 0; i < axi_cfg.bytes_per_beat; i++) begin
            if (vif.tkeep[i]) begin
                pkt.push_back(vif.tdata[i*8+:8]);
            end
        end
        beat_count++;
        
        // Check if this is the last beat
        is_last_beat = vif.tlast;
        
        // If not last, wait for the next accepted beat
        if (!is_last_beat) begin
            @(posedge vif.clk iff (vif.rst_n && vif.tvalid && vif.tready));
        end
    end while (!is_last_beat); // Use the stored value, not the current vif value,

  //the problem in  
  //       // If not last, wait for the next accepted beat
  //       if (!vif.tlast) begin
  //         @(posedge vif.clk iff (vif.rst_n && vif.tvalid && vif.tready));
  //       end
        //  IF  THIS CURRENT  BEAT  IS  NOT TLAST ENABLED   SO  WE  TAKE  A   NEWER   CLK MEANS NEWN  BEAT  , MIGHT BE  THIS  NEW BEAT IS LAST SO we will get out of do -WHILE    loop    AND   WE CAN'T GET DATA   FRO M   LAST BEAT 
  //   } while (!vif.tlast);

    // Extract EtherType using function
    // ether_type = B_b_map(12,14);
    //bit [15:0] ether_type = {pkt[12], pkt[13]}; // old manual mapping

    p4= ipv4_packet_seq_item::type_id::create("p4");
    p6= ipv6_packet_seq_item::type_id::create("p6");

    if (ether_type == 16'h0800) begin
      // Ethernet header fields
      // p4.dst_mac    = B_b_map(0,6);
      p4.dst_mac  = {pkt[0], pkt[1], pkt[2], pkt[3], pkt[4], pkt[5]};

      // p4.src_mac    = B_b_map(6,12);
      p4.src_mac  = {pkt[6], pkt[7], pkt[8], pkt[9], pkt[10], pkt[11]};

      // p4.ether_type = B_b_map(12,14);
      p4.ether_type= {pkt[12], pkt[13]};

      // {p4.ip_version, p4.ihl} = B_b_map(14,15);
      {p4.ip_version, p4.ihl} = pkt[14];

      // p4.tos         = B_b_map(15,16);
      p4.tos       = pkt[15];

      // p4.total_length= B_b_map(16,18);
      p4.total_length= {pkt[16], pkt[17]};

      // p4.identification = B_b_map(18,20);
      p4.identification= {pkt[18], pkt[19]};

      // f = B_b_map(20,22);
       f = {pkt[20], pkt[21]};
      p4.flags       = f[15:13];
      p4.frag_offset = f[12:0];

      // p4.ttl         = B_b_map(22,23);
      p4.ttl       = pkt[22];

      // p4.protocol    = B_b_map(23,24);
      p4.protocol  = pkt[23];

      // p4.hdr_checksum= B_b_map(24,26);
      p4.hdr_checksum= {pkt[24], pkt[25]};

      // p4.src_ip4     = B_b_map(26,30);
      p4.src_ip4    = {pkt[26], pkt[27], pkt[28], pkt[29]};

      // p4.dst_ip4     = B_b_map(30,34);
      p4.dst_ip4    = {pkt[30], pkt[31], pkt[32], pkt[33]};

      // Payload: skip 14B Ethernet + 20B IPv4
      p4.payload = new[pkt.size() - 14 - 20];
      for (int i = 34; i < pkt.size(); i++) begin
        p4.payload[i-34] = pkt[i];
      end

      mon_analysis_port.write(p4);
      p4.display("AXI_INPUT_MONITOR");
      pkt.delete();
    end

    else if (ether_type == 16'h86DD) begin
      // p6.dst_mac    = B_b_map(0,6);
      p6.dst_mac  = {pkt[0], pkt[1], pkt[2], pkt[3], pkt[4], pkt[5]};

      // p6.src_mac    = B_b_map(6,12);
      p6.src_mac  = {pkt[6], pkt[7], pkt[8], pkt[9], pkt[10], pkt[11]};

      // p6.ether_type = B_b_map(12,14);
      p6.ether_type= {pkt[12], pkt[13]};

      // f6  = B_b_map(14,18);
      f6 = {pkt[14], pkt[15], pkt[16], pkt[17]};
      p6.ip_version    = f6[31:28];
      p6.traffic_class = f6[27:20];
      p6.flow_label    = f6[19:0];

      // p6.payload_length= B_b_map(18,20);
      p6.payload_length= {pkt[18], pkt[19]};

      // p6.next_hdr      = B_b_map(20,21);
      p6.next_hdr     = pkt[20];

      // p6.hop_limit     = B_b_map(21,22);
      p6.hop_limit    = pkt[21];
      // p6.src_ip6       = B_b_map(22, 38);
      p6.src_ip={pkt[22], pkt[23], pkt[24], pkt[25], pkt[26],pkt[27], pkt[28], pkt[29], pkt[30], pkt[31], pkt[32], pkt[33], pkt[34], pkt[35], pkt[36], pkt[37]};
      // p6.dst_ip6       = B_b_map(38,54); 
      p6.dst_ip={pkt[38], pkt[39], pkt[40], pkt[41], pkt[42],pkt[43], pkt[44], pkt[45], pkt[46], pkt[47], pkt[48], pkt[49], pkt[50], pkt[51], pkt[52], pkt[53]};
    p6.payload = new[pkt.size() - 14 - 40]; //
    for (int i = 54; i < pkt.size(); i++) begin
        p6.payload[i-54] = pkt[i];// writing in packet.payload from index 0, so i-54, while getting  from index 54 of pkt, so we are skipping the ethernet header and ipv4 header
    end


    
    mon_analysis_port.write(p6); // send ipv6 object

     p6.display("AXI_INPUT_MONITOR");
     
  pkt.delete();
end
  endtask
endclass
            
