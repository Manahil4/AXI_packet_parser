// ipv6_packet_seq_item.sv
class ipv6_sequence extends base_packet_sequence #(ipv6_packet_seq_item);
  `uvm_object_utils(ipv6_sequence)
  ipv6_packet_seq_item req;
  common_config        common_cfg;
  axi_stream_config   axi_cfg;
  function new(string name = "ipv6_sequence");
    super.new(name);
  endfunction

  virtual task pre_start();
    if (!uvm_config_db#(common_config)::get(this, "", "common_cfg", common_cfg))
      `uvm_fatal("ipv6_sequence", "Did not get common_config")
      if (!uvm_config_db#(axi_stream_config)::get(this, "", "axi_cfg", axi_cfg))
      `uvm_fatal("ipv6_sequence", "Did not get common_config")
  endtask

  virtual task body();
  int pay_size;
  int min_packet_bytes = axi_cfg.min_packet_bytes;  
  int max_packet_bytes = axi_cfg.max_packet_bytes;
  `uvm_info("ipv6_sequence",
            $sformatf("Starting base_seq for %0d IPv6 packets", common_cfg.num_packets),
            UVM_MEDIUM)

  for (int i = 0; i < common_cfg.num_packets; i++) begin
    
    req = ipv6_packet_seq_item::type_id::create($sformatf("ipv6_pkt_%0d", i));

    start_item(req);
    //
      req.ip_version = 6; // IPv6 version
      req.traffic_class = $urandom_range(0, 255); // Random traffic class
      req.flow_label = $urandom_range(0, 1048575); // Random flow label
      
      req.ether_type = 16'h86DD; // IPv6 EtherType
     
      req.hop_limit  = $urandom_range(64, 128); // random in range
      req.src_ip    = 128'h2001_0db8_0000_0000_0000_0000_0000_0001;
      req.dst_ip    = 128'h2001_0db8_0000_0000_0000_0000_0000_0002;
      req.next_hdr = 8'h06; // TCP
      pay_size = $urandom_range(min_packet_bytes, max_packet_bytes) - 14 - 40;
    req.payload = new[pay_size];
    foreach (req.payload[j]) req.payload[j] = $urandom;    
    finish_item(req);
  end

  `uvm_info("ipv6_sequence", "IPv6 sequence done", UVM_LOW)
endtask

endclass

