module keyboard_to_letter(
    input [7:0] scancode,
    output reg [4:0] letter_index,
    output reg valid,
	 output reg is_delete,
	 output reg is_entered

);
    always @(*) begin
	
        valid = 1'b1;
		  is_delete=1'b0;
		  is_entered = 1'b0;
        case(scancode)
            8'b00011100: letter_index = 5'd0;  // A
            8'b00110010: letter_index = 5'd1;  // B
            8'b00100001: letter_index = 5'd2;  // C
            8'b00100011: letter_index = 5'd3;  // D
            8'b00100100: letter_index = 5'd4;  // E
            8'b00101011: letter_index = 5'd5;  // F
            8'b00110100: letter_index = 5'd6;  // G
            8'b00110011: letter_index = 5'd7;  // H
            8'b01000011: letter_index = 5'd8;  // I
            8'b00111011: letter_index = 5'd9;  // J
            8'b01000010: letter_index = 5'd10; // K
            8'b01001011: letter_index = 5'd11; // L
            8'b00111010: letter_index = 5'd12; // M
            8'b00110001: letter_index = 5'd13; // N
            8'b01000100: letter_index = 5'd14; // O
            8'b01001101: letter_index = 5'd15; // P
            8'b00010101: letter_index = 5'd16; // Q
            8'b00101101: letter_index = 5'd17; // R
            8'b00011011: letter_index = 5'd18; // S
            8'b00101100: letter_index = 5'd19; // T
            8'b00111100: letter_index = 5'd20; // U
            8'b00101010: letter_index = 5'd21; // V
            8'b00011101: letter_index = 5'd22; // W
            8'b00100010: letter_index = 5'd23; // X
            8'b00110101: letter_index = 5'd24; // Y
            8'b00011010: letter_index = 5'd25; // Z
				8'b01100110: begin // Delete key
                letter_index = 5'd26;
                is_delete = 1'b1;
                valid = 1'b1;
            end
				8'b01011010: begin //Enter key
					letter_index = 5'd27;
					is_entered = 1'b1;
					valid = 1'b1;
				end
            default: begin
                letter_index = 5'd26; // Space/invalid
                valid = 1'b0;
            end
        endcase
    end
endmodule