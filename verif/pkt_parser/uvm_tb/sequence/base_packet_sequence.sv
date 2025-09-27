class base_packet_sequence #(type REQ = base_packet_seq_item) extends uvm_sequence #(REQ);
  `uvm_object_param_utils(base_packet_sequence#(REQ))

  REQ              pkt;
  common_config        common_cfg;
  int                  num_pkts;
  int                  i;

  function new(string name = "base_packet_sequence");
    super.new(name);
  endfunction

  virtual task pre_start();
    if (!uvm_config_db#(common_config)::get(this, "", "common_cfg", common_cfg))
      `uvm_fatal("base_packet_sequence", "Did not get common_config")
  endtask
//
  virtual task body();
    num_pkts = common_cfg.num_packets;

    `uvm_info("base_packet_sequence", $sformatf("Generating %0d packets", num_pkts), UVM_MEDIUM)
//
    for (i = 0; i < num_pkts; i++) begin
      pkt = REQ::type_id::create($sformatf("pkt_%0d", i));

      start_item(pkt);
      // Example raw Ethernet layer input fields (stimulus only, so no compare in scoreboard)
      
      pkt.dst_mac    = $urandom;
      pkt.src_mac    = $urandom;
      pkt.ether_type = 16'h0000; // Child seq will override
     
       // Example payload length
      finish_item(pkt);
    end

    `uvm_info("base_packet_sequence", "Done generating base packets", UVM_LOW)
  endtask 
endclass
