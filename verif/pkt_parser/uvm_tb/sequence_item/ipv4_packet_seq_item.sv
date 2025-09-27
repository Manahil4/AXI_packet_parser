// ipv4_packet_seq_item.sv
`ifndef IPV4_PACKET_SEQ_ITEM_SV
`define IPV4_PACKET_SEQ_ITEM_SV
`include "base_packet_seq_item.sv"

class ipv4_packet_seq_item extends base_packet_seq_item;

  function new(string name = "ipv4_packet_seq_item");
    super.new(name);
  endfunction

  function ipv4_packet_seq_item clone();
    ipv4_packet_seq_item c;
    $cast(c, super.clone());
    return c;
  endfunction
  // ---------------------------
  // IPv4-specific INPUT fields (stimulus)
  // ---------------------------
  //below are not allocated any value in seq so i comment these fields
  rand bit [3:0]   ip_version;      // 4
  rand bit [3:0]   ihl;             // header length in 32-bit words (input)
  rand bit [7:0]   tos;             // type of service (input)
  rand bit [15:0]  total_length;    // total length (header + payload) (input)
  rand bit [15:0]  identification;  // input
  rand bit [2:0]   flags;           // input
  rand bit [12:0]  frag_offset;     // input
  rand bit [7:0]   ttl;             // input
  rand bit [ 7:0]  protocol;
  rand bit [15:0]  hdr_checksum;    // input (may be zero if NIC doesn't compute)
  
  
  //below fields are only define in ipv4 seq
  rand bit [31:0]  src_ip4;         // input
  rand bit [31:0]  dst_ip4;         // input

  // ---------------------------
  `uvm_object_utils_begin(ipv4_packet_seq_item)
    // inherit base fields via UVM macros (they are registered in base class)
    // IPv4 stimulus (do not compare)
    `uvm_field_int(ip_version, UVM_ALL_ON | UVM_NOCOMPARE)
    `uvm_field_int(ihl,        UVM_ALL_ON | UVM_NOCOMPARE)
    `uvm_field_int(tos,        UVM_ALL_ON | UVM_NOCOMPARE)
    `uvm_field_int(total_length, UVM_ALL_ON | UVM_NOCOMPARE)
    `uvm_field_int(identification, UVM_ALL_ON | UVM_NOCOMPARE)
    `uvm_field_int(flags,      UVM_ALL_ON | UVM_NOCOMPARE)
    `uvm_field_int(frag_offset,UVM_ALL_ON | UVM_NOCOMPARE)
   
    `uvm_field_int(ttl,        UVM_ALL_ON | UVM_NOCOMPARE)
    `uvm_field_int(protocol, UVM_ALL_ON | UVM_NOCOMPARE)
    `uvm_field_int(hdr_checksum, UVM_ALL_ON | UVM_NOCOMPARE)
    
    `uvm_field_int(src_ip4,    UVM_ALL_ON | UVM_NOCOMPARE)
    `uvm_field_int(dst_ip4,    UVM_ALL_ON | UVM_NOCOMPARE)

  `uvm_object_utils_end


  // virtual function void display(string name = "ipv4_packet_seq_item");
  //   super.display(name);
  //   string msg;
  //   msg = $sformatf("IPv4 INPUT: src=%08h dst=%08h ttl=%0d proto=%0d ihl=%0d total_len=%0d\n",src_ip4, dst_ip4, ttl, protocol, ihl, total_length);
  //   msg = {msg, $sformatf("IPv4 PARSED: src=%08h dst=%08h ttl=%0d proto=%0d ihl=%0d\n",parsed_src_ip4, parsed_dst_ip4, parsed_ttl, parsed_protocol, parsed_ihl)};
  //   `uvm_info(name, msg, UVM_MEDIUM)
  // endfunction

  virtual function void display(string name = "");
  
  string msg;
  super.display(name);

  msg = $sformatf("IPv4 INPUT: src=%08h dst=%08h ttl=%0d proto=%0d ihl=%0d total_len=%0d\n",src_ip4, dst_ip4, ttl, protocol, ihl, total_length);
  // msg = {msg, $sformatf("IPv4 PARSED: src=%08h dst=%08h ttl=%0d proto=%0d ihl=%0d\n",parsed_src_ip4, parsed_dst_ip4, parsed_ttl, parsed_protocol, parsed_ihl)};
  `uvm_info(get_type_name(), msg, UVM_MEDIUM)
endfunction


endclass : ipv4_packet_seq_item

`endif // IPV4_PACKET_SEQ_ITEM_SV
