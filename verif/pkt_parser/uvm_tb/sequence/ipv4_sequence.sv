
class ipv4_sequence extends base_packet_sequence #(ipv4_packet_seq_item);
  `uvm_object_utils(ipv4_sequence)

  ipv4_packet_seq_item req;
  common_config        common_cfg;
  axi_stream_config   axi_cfg;
  function new(string name = "ipv4_sequence");
    super.new(name);
  endfunction
//
  virtual task pre_start();
    if (!uvm_config_db#(common_config)::get(this, "", "common_cfg", common_cfg))
      `uvm_fatal("ipv4_sequence", "Did not get common_config")
      
      if (!uvm_config_db#(axi_stream_config)::get(this, "", "axi_cfg", axi_cfg))
      `uvm_fatal("ipv6_sequence", "Did not get common_config")
  endtask
  
virtual task body();
int pay_size;
int min_packet_bytes = axi_cfg.min_packet_bytes;
int max_packet_bytes = axi_cfg.max_packet_bytes;
  `uvm_info(get_type_name(),
            $sformatf("Starting IPv4 sequence for %0d packets", common_cfg.num_packets),
            UVM_MEDIUM)

  for (int i = 0; i < common_cfg.num_packets; i++) begin
    // Create sequence item
    req = ipv4_packet_seq_item::type_id::create($sformatf("ipv4_pkt_%0d", i),  get_full_name());

    start_item(req);

    // Packet field assignments
    req.ip_version = 4;                 // IPv4 version
    req.ihl = 5;                        // IHL = 5 (20 bytes header)
    req.tos = $urandom_range(0, 255);   // Random TOS
    // req.total_length = 20 + $urandom_range(0, 1500); // Header + random payload
   
    req.ether_type = 16'h0800;                 // EtherType for IPv4
    req.identification = $urandom_range(0, 65535); // Random identification
    req.flags = 3'b010;                // Don't fragment flag
    req.frag_offset = 0;               // No fragmentation
    req.hdr_checksum = 0;          // NIC may not compute checksum
    
    req.ttl        = $urandom_range(64, 128);  // Random TTL between 64–128
    req.protocol = 8'h06; // TCP
    req.src_ip4    = 32'hC0A80001;              // 192.168.0.1
    req.dst_ip4    = 32'hC0A80002;              // 192.168.0.2
     pay_size = $urandom_range(min_packet_bytes, max_packet_bytes) - 14 - 20;
    req.payload = new[pay_size];
    foreach (req.payload[j]) req.payload[j] = $urandom;

// req.payload    = $urandom_range(min_packet_bytes, max_packet_bytes)-14-20; 
// foreach (req.payload[j]) req.payload[j] = $urandom;
    req.total_length = 20 + req.payload.size(); // Ipv4 Header + Ethernet header + 64 bytes payload
    finish_item(req);

    end
    `uvm_info("ipv4_sequence", "IPv4 sequence done", UVM_LOW)
  endtask
endclass


