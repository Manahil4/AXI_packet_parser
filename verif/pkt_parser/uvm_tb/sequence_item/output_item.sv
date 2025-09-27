class output_item extends uvm_sequence_item;
  // ============= Metadata ============
  rand bit [127:0]  src_addr;        // IPv4/6 address in network byte order
  rand bit [15:0]  protocol_type;   // e.g., 16'h0800 (IPv4), 16'h86DD (IPv6) or your custom
  rand bit [15:0]  header_offset;   // bytes from start-of-frame to payload start
  rand bit [15:0]  total_length;    // total bytes (per DUT definition)
  string      pkt_type;      // "ipv4", "ipv6", etc.
  // ============= Payload ============
  rand byte        payload[];       // variable-length payload after metadata
  rand int unsigned payload_length; // convenience

  function new(string name="output_item");
    super.new(name);
  endfunction

  `uvm_object_utils_begin(output_item)
    `uvm_field_int(src_addr,        UVM_ALL_ON)
    `uvm_field_int(protocol_type,   UVM_ALL_ON)
    `uvm_field_int(header_offset,   UVM_ALL_ON)
    `uvm_field_int(total_length,    UVM_ALL_ON)
    `uvm_field_string(pkt_type,     UVM_ALL_ON)
    `uvm_field_array_int(payload,   UVM_ALL_ON)
    `uvm_field_int(payload_length,  UVM_ALL_ON)
  `uvm_object_utils_end
endclass
