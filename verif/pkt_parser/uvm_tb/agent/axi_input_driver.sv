
class axi_input_driver extends uvm_driver #(base_packet_seq_item);
  `uvm_component_utils(axi_input_driver)
  // ...Here seqItm is just a handle of base type.
  // Constructor
  function new(string name = "axi_input_driver", uvm_component parent = null);
    super.new(name, parent);
  endfunction
virtual axi_st_input.driver_mp vif;
base_packet_seq_item seqItm;
axi_stream_config   axi_cfg;

// But the object returned by the sequencer is actually an instance of IPv4 or IPv6 child (because your stitched sequence generated that).

virtual function void build_phase(uvm_phase phase);
super.build_phase(phase);
seqItm = base_packet_seq_item::type_id:: create("seqItm", this);

if( !uvm_config_db#(virtual axi_st_input.driver_mp)::get(this, "", "vif", vif))
`uvm_fatal("axi_inp_drvr", "Couldn't get vif")

if (!uvm_config_db#(axi_stream_config)::get(this, "", "axi_cfg", axi_cfg))
      `uvm_fatal("ipv6_sequence", "Did not get common_config")
endfunction


// In SystemVerilog (and OOP in general), a base class handle can point to any derived object. That’s polymorphism.
  virtual task main_phase(uvm_phase phase);
    super.main_phase(phase);
    forever begin
      seq_item_port.get_next_item(seqItm);   // could be ipv4 or ipv6
      drive_packet(seqItm);
      seq_item_port.item_done();
    end
  endtask
// Think of base_packet_seq_item as a generic “Packet”.

// Driver only knows: “I will receive some kind of packet.”

// At runtime, you hand it a IPv4Packet or IPv6Packet object.

// Initially, driver only sees “it’s a Packet.”

// With $cast, driver says: “Oh, this is actually an IPv4 packet — let me use IPv4 fields.”
  task drive_packet(base_packet_seq_item seqItm);
  ipv4_packet_seq_item p4;
  ipv6_packet_seq_item p6;
  byte packet_bytes[];             // queue — auto grows with push_back()
  int hdr_start=14;
  int bytes_per_beat;
  int num_beats;
  int start_byte, remaining, bytes_this_beat;
  int beat;
  int i, j;


  packet_bytes = new[14];
  // 1. Pack Ethernet header
  for (j=0; j<6; j++)
    packet_bytes[0+j] = seqItm.dst_mac[(47-(8*j)) -: 8];
  for (j=0; j<6; j++)
    packet_bytes[6+j] = seqItm.src_mac[(47-(8*j)) -: 8];
  for (j=0; j<2; j++)
    packet_bytes[12+j] = seqItm.ether_type[(15-(8*j)) -: 8];
  
//below is manual approach of above loops
//   packet_bytes[0] = seqItm.dst_mac[47:40];
// packet_bytes[1] = seqItm.dst_mac[39:32];
// packet_bytes[2] = seqItm.dst_mac[31:24];
// packet_bytes[3] = seqItm.dst_mac[23:16];
// packet_bytes[4] = seqItm.dst_mac[15:8];
// packet_bytes[5] = seqItm.dst_mac[7:0];

   
if ($cast(p4, seqItm)) begin
  // IPv4 header is minimum 20 bytes (no options)
 
  
  packet_bytes = new[14 + 20 + p4.payload.size()](packet_bytes);  
  // Version + IHL + TOS
  packet_bytes[hdr_start+0] = {p4.ip_version, p4.ihl}; 
  packet_bytes[hdr_start+1] = p4.tos;

  // Total Length
  packet_bytes[hdr_start+2] = p4.total_length[15:8];
  packet_bytes[hdr_start+3] = p4.total_length[7:0];

  // Identification
  packet_bytes[hdr_start+4] = p4.identification[15:8];
  packet_bytes[hdr_start+5] = p4.identification[7:0];

  // Flags + Fragment Offset
  packet_bytes[hdr_start+6] = {p4.flags, p4.frag_offset[12:8]};
  packet_bytes[hdr_start+7] = p4.frag_offset[7:0];


  // Header checksum
  packet_bytes[hdr_start+10] = p4.hdr_checksum[15:8];
  packet_bytes[hdr_start+11] = p4.hdr_checksum[7:0];
  packet_bytes[hdr_start+9]  = p4.protocol;

  // TTL + Protocol
  packet_bytes[hdr_start+8]  = p4.ttl;
  // Source IP
  for ( j=0; j<4; j++)
    packet_bytes[hdr_start+12+j] = p4.src_ip4[(31-(8*j)) -: 8];

  // packet_bytes[hdr_start+12] = p4.src_ip4[31:24];
  // packet_bytes[hdr_start+13] = p4.src_ip4[23:16];
  // packet_bytes[hdr_start+14] = p4.src_ip4[15:8];
  // packet_bytes[hdr_start+15] = p4.src_ip4[7:0];

  // Dest IP
for ( j=0; j<4; j++)
    packet_bytes[hdr_start+16+j] = p4.dst_ip4[(31-(8*j)) -: 8];

  // packet_bytes[hdr_start+16] = p4.dst_ip4[31:24];
  // packet_bytes[hdr_start+17] = p4.dst_ip4[23:16];
  // packet_bytes[hdr_start+18] = p4.dst_ip4[15:8];
  // packet_bytes[hdr_start+19] = p4.dst_ip4[7:0];

  // Append payload after header, as payload is variable length, so i use foreach, so without knowing the size, i can iterate through each byte of payload
  foreach (p4.payload[i])
    packet_bytes[hdr_start+20+i] = p4.payload[i];
end

    
else if ($cast(p6, seqItm)) begin
 
  packet_bytes = new[14 + 40 + p6.payload.size()](packet_bytes); // IPv6 fixed header = 40B

  // Version + Traffic Class + Flow Label
  packet_bytes[hdr_start+0] = {p6.ip_version, p6.traffic_class[7:4]};
  packet_bytes[hdr_start+1] = {p6.traffic_class[3:0], p6.flow_label[19:16]};
  packet_bytes[hdr_start+2] = p6.flow_label[15:8];
  packet_bytes[hdr_start+3] = p6.flow_label[7:0];

  // Payload length
  packet_bytes[hdr_start+4] = p6.payload_length[15:8];
  packet_bytes[hdr_start+5] = p6.payload_length[7:0];

  // Next header + Hop limit
  packet_bytes[hdr_start+7] = p6.hop_limit;
  packet_bytes[hdr_start+6] = p6.next_hdr;
  // Source IPv6 address (16B)
  for ( j=0; j<16; j++)
    packet_bytes[hdr_start+8+j] = p6.src_ip[(127-(8*j)) -: 8];

  // Dest IPv6 address (16B)
  for (j=0; j<16; j++)
    packet_bytes[hdr_start+24+j] = p6.dst_ip[(127-(8*j)) -: 8];

  // Append payload after header
  foreach (p6.payload[i])
    packet_bytes[hdr_start+40+i] = p6.payload[i];
end


  // 5. AXI beat transfer
  bytes_per_beat = axi_cfg.DATA_WIDTH/8;
  //taking ceiling of packet size/ data bus width
  num_beats = (packet_bytes.size() + bytes_per_beat - 1) / bytes_per_beat;

  for ( beat = 0; beat < num_beats; beat++) begin
    start_byte = beat * bytes_per_beat;
     remaining = packet_bytes.size() - start_byte;
if (remaining < bytes_per_beat)
  bytes_this_beat = remaining; // last beat
else
  bytes_this_beat = bytes_per_beat; // full beat

    // Wait for ready
    do begin
      vif.tvalid <= 1;
      @(posedge vif.clk);
    end while (!vif.tready);

    // Drive
    vif.tdata <= '0;
    vif.tkeep <= '0;
    for (int i = 0; i < bytes_this_beat; i++) begin
      vif.tdata[i*8+:8] <= packet_bytes[start_byte+i];
      vif.tkeep[i] <= 1;
    end
    vif.tlast <= (beat == num_beats-1);
    vif.tuser <= (beat == 0); 
  end

  // Cleanup
  vif.tvalid <= 0;
  vif.tlast  <= 0;
  vif.tdata  <= 0;
  vif.tkeep  <= 0;
  vif.tuser  <= 0;
endtask
  
endclass
