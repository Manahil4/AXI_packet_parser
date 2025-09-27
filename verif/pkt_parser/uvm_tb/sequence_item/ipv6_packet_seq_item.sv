

`ifndef IPV6_PACKET_SEQ_ITEM_SV
`define IPV6_PACKET_SEQ_ITEM_SV
`include "base_packet_seq_item.sv"

class ipv6_packet_seq_item extends base_packet_seq_item;

  // ---------------------------
  // IPv6-specific INPUT fields (stimulus)
  // ---------------------------
  //below fields are not randomized in seq, so i commented them out
  rand bit [3:0]   ip_version;       // 6
  rand bit [7:0]   traffic_class;     // input
  rand bit [19:0]  flow_label;        // input
  rand bit [15:0]  payload_length;    // input (length after IPv6 header)
  rand bit [7:0]   next_hdr;
   
  //only these fields get value in seq
  rand bit [7:0]   hop_limit;         // input
  rand bit [127:0] src_ip;           // input
  rand bit [127:0] dst_ip;           // input


  `uvm_object_utils_begin(ipv6_packet_seq_item)
    // stimulus (no compare)
    `uvm_field_int(ip_version, UVM_ALL_ON | UVM_NOCOMPARE)
    `uvm_field_int(traffic_class, UVM_ALL_ON | UVM_NOCOMPARE)
    `uvm_field_int(flow_label, UVM_ALL_ON | UVM_NOCOMPARE)
    `uvm_field_int(payload_length, UVM_ALL_ON | UVM_NOCOMPARE)
    `uvm_field_int(next_hdr, UVM_ALL_ON |UVM_NOCOMPARE)
    `uvm_field_int(hop_limit, UVM_ALL_ON | UVM_NOCOMPARE)
    `uvm_field_int(src_ip, UVM_ALL_ON | UVM_NOCOMPARE)
    `uvm_field_int(dst_ip, UVM_ALL_ON | UVM_NOCOMPARE)

  `uvm_object_utils_end

  function new(string name = "ipv6_packet_seq_item");
    super.new(name);
  endfunction

  function ipv6_packet_seq_item clone();
    ipv6_packet_seq_item c;
    $cast(c, super.clone());
    return c;
  endfunction

  virtual function void display(string name = "ipv6_packet_seq_item");
  
  string msg;
    super.display(name);
    msg = $sformatf("IPv6 INPUT: src=%032h dst=%032h next_header=%0d payload_len=%0d\n",src_ip, dst_ip, next_hdr, payload_length);
    // msg = {msg, $sformatf("IPv6 PARSED: src=%032h dst=%032h next_hdr=%0d payload_len=%0d\n",
    //                       parsed_src_ip6, parsed_dst_ip6, parsed_next_header, parsed_payload_length)};
    `uvm_info(name, msg, UVM_MEDIUM)
  endfunction

endclass : ipv6_packet_seq_item

`endif // IPV6_PACKET_SEQ_ITEM_SV
